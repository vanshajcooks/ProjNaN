import { execute, queryAll, queryOne } from '../config/database.js';
import { realtimeService } from './realtimeService.js';
import { assertProjectAccess } from '../utils/accessControl.js';

export const chatService = {
  getChannels(projectId, userId = null) {
    if (userId) assertProjectAccess(projectId, userId);
    let channels = queryAll(
      `SELECT cc.*,
              (SELECT COUNT(*) FROM chat_messages WHERE channel_id = cc.id) as message_count
       FROM chat_channels cc
       WHERE cc.project_id = ?
       ORDER BY cc.id ASC;`,
      [projectId]
    );

    // Auto-seed default channels if none exist yet for this project
    if (channels.length === 0) {
      const project = queryOne('SELECT id FROM projects WHERE id = ?;', [projectId]);
      if (project) {
        execute(
          `INSERT INTO chat_channels (project_id, name, slug, icon) VALUES
             (?, 'General', 'general', '💬'),
             (?, 'Development', 'development', '💻'),
             (?, 'Tasks', 'tasks', '✓');`,
          [projectId, projectId, projectId]
        );
        channels = queryAll(
          `SELECT cc.*,
                  (SELECT COUNT(*) FROM chat_messages WHERE channel_id = cc.id) as message_count
           FROM chat_channels cc
           WHERE cc.project_id = ?
           ORDER BY cc.id ASC;`,
          [projectId]
        );
      }
    }

    return channels;
  },

  createChannel({ projectId, name, slug, icon = '💬', userId = null }) {
    if (!projectId || !name || !name.trim()) {
      const err = new Error('Project ID and channel name are required.');
      err.statusCode = 400;
      throw err;
    }
    if (userId) assertProjectAccess(projectId, userId);

    const channelSlug = slug
      ? slug.trim().toLowerCase().replace(/[^a-z0-9_-]/g, '-')
      : name.trim().toLowerCase().replace(/[^a-z0-9_-]/g, '-');

    const existing = queryOne(
      'SELECT id FROM chat_channels WHERE project_id = ? AND slug = ?;',
      [projectId, channelSlug]
    );
    if (existing) {
      const err = new Error(`Channel with slug "${channelSlug}" already exists in this project.`);
      err.statusCode = 409;
      throw err;
    }

    const result = execute(
      `INSERT INTO chat_channels (project_id, name, slug, icon)
       VALUES (?, ?, ?, ?);`,
      [projectId, name.trim(), channelSlug, icon || '💬']
    );

    const created = queryOne('SELECT * FROM chat_channels WHERE id = ?;', [result.lastInsertRowid]);
    return {
      ...created,
      message_count: 0,
    };
  },

  getChannelById(channelId) {
    return queryOne('SELECT * FROM chat_channels WHERE id = ?;', [channelId]);
  },

  getMessages(channelId, { limit = 50, before = null, userId = null } = {}) {
    if (userId) {
      const channel = queryOne('SELECT id, project_id FROM chat_channels WHERE id = ?;', [channelId]);
      if (!channel) {
        const err = new Error('Channel not found.');
        err.statusCode = 404;
        throw err;
      }
      assertProjectAccess(channel.project_id, userId);
    }
    const lim = Math.min(Math.max(parseInt(limit, 10) || 50, 1), 100);

    let sql = `
      SELECT cm.id, cm.channel_id, cm.sender_id, cm.message, cm.created_at,
             u.name as sender_name, u.avatar as sender_avatar
      FROM chat_messages cm
      JOIN users u ON cm.sender_id = u.id
      WHERE cm.channel_id = ?
    `;
    const params = [channelId];

    if (before) {
      sql += ' AND cm.id < ?';
      params.push(parseInt(before, 10));
    }

    sql += ' ORDER BY cm.created_at ASC LIMIT ?;';
    params.push(lim);

    const messages = queryAll(sql, params);

    return messages.map((m) => ({
      id: m.id,
      channelId: m.channel_id,
      sender: m.sender_name,
      initials: m.sender_avatar,
      message: m.message,
      senderId: m.sender_id,
      createdAt: m.created_at,
      time: new Date(m.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
    }));
  },

  sendMessage({ channelId, senderId, message }) {
    if (!channelId || !message || !message.trim()) {
      const err = new Error('Channel ID and message content are required.');
      err.statusCode = 400;
      throw err;
    }

    const channel = queryOne('SELECT id, project_id FROM chat_channels WHERE id = ?;', [channelId]);
    if (!channel) {
      const err = new Error('Channel not found.');
      err.statusCode = 404;
      throw err;
    }
    assertProjectAccess(channel.project_id, senderId);

    const result = execute(
      `INSERT INTO chat_messages (channel_id, sender_id, message)
       VALUES (?, ?, ?);`,
      [channelId, senderId, message.trim()]
    );

    const sender = queryOne('SELECT id, name, avatar FROM users WHERE id = ?;', [senderId]);

    const createdMessage = {
      id: Number(result.lastInsertRowid),
      channelId: Number(channelId),
      sender: sender?.name || 'You',
      initials: sender?.avatar || 'U',
      senderId,
      message: message.trim(),
      createdAt: new Date().toISOString(),
      time: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
    };

    // Broadcast to live SSE & WebSocket subscribers on this channel
    realtimeService.broadcastToChannel(channelId, 'chat_message', createdMessage);

    return createdMessage;
  },

  deleteMessage({ messageId, userId, userRole }) {
    const msg = queryOne('SELECT * FROM chat_messages WHERE id = ?;', [messageId]);
    if (!msg) {
      const err = new Error('Message not found.');
      err.statusCode = 404;
      throw err;
    }

    // Only sender or teacher can delete
    if (msg.sender_id !== userId && userRole !== 'teacher') {
      const err = new Error('You do not have permission to delete this message.');
      err.statusCode = 403;
      throw err;
    }

    execute('DELETE FROM chat_messages WHERE id = ?;', [messageId]);

    // Broadcast deletion event
    realtimeService.broadcastToChannel(msg.channel_id, 'message_deleted', {
      messageId: Number(messageId),
      channelId: Number(msg.channel_id),
    });

    return { success: true, messageId: Number(messageId) };
  },
};
