import { execute, queryAll, queryOne, transaction } from '../config/database.js';

export const notificationService = {
  createNotification({ userId, title, message, type = 'system', metadata = null }) {
    if (!userId || !title || !message) {
      const err = new Error('User ID, title, and message are required for notifications.');
      err.statusCode = 400;
      throw err;
    }

    const res = execute(
      `INSERT INTO notifications (user_id, title, message, type, metadata)
       VALUES (?, ?, ?, ?, ?);`,
      [
        userId,
        title.trim(),
        message.trim(),
        type,
        typeof metadata === 'object' && metadata !== null ? JSON.stringify(metadata) : metadata,
      ]
    );

    return this.getNotificationById(Number(res.lastInsertRowid));
  },

  getNotificationById(id) {
    return queryOne('SELECT * FROM notifications WHERE id = ?;', [id]);
  },

  getUserNotifications(userId, { unreadOnly = false, limit = 50 } = {}) {
    let sql = 'SELECT * FROM notifications WHERE user_id = ?';
    const params = [userId];

    if (unreadOnly) {
      sql += ' AND is_read = 0';
    }

    sql += ' ORDER BY created_at DESC LIMIT ?;';
    params.push(limit);

    const items = queryAll(sql, params);
    const unreadCount = queryOne(
      'SELECT COUNT(*) as count FROM notifications WHERE user_id = ? AND is_read = 0;',
      [userId]
    )?.count || 0;

    return {
      items,
      unreadCount,
    };
  },

  markAsRead(notificationId, userId) {
    const notif = queryOne('SELECT * FROM notifications WHERE id = ? AND user_id = ?;', [notificationId, userId]);
    if (!notif) {
      const err = new Error('Notification not found.');
      err.statusCode = 404;
      throw err;
    }

    execute('UPDATE notifications SET is_read = 1 WHERE id = ?;', [notificationId]);
    return { success: true, message: 'Notification marked as read.' };
  },

  markAllAsRead(userId) {
    execute('UPDATE notifications SET is_read = 1 WHERE user_id = ? AND is_read = 0;', [userId]);
    return { success: true, message: 'All notifications marked as read.' };
  },

  deleteNotification(notificationId, userId) {
    const notif = queryOne('SELECT * FROM notifications WHERE id = ? AND user_id = ?;', [notificationId, userId]);
    if (!notif) {
      const err = new Error('Notification not found.');
      err.statusCode = 404;
      throw err;
    }

    execute('DELETE FROM notifications WHERE id = ?;', [notificationId]);
    return { success: true, message: 'Notification deleted.' };
  },

  hasRecentNotification(userId, type, metaFragment, withinDays = 1) {
    const existing = queryOne(
      `SELECT id FROM notifications
       WHERE user_id = ? AND type = ? AND metadata LIKE ?
         AND created_at >= datetime('now', ?)
       LIMIT 1;`,
      [userId, type, `%${metaFragment}%`, `-${Math.max(1, Number(withinDays) || 1)} days`]
    );
    return Boolean(existing);
  },

  runScheduledChecks({ inactivityDays = 7 } = {}) {
    const days = Math.max(1, parseInt(inactivityDays, 10) || 7);
    let overdueAlerts = 0;
    let milestoneAlerts = 0;
    let inactivityAlerts = 0;

    // 1. Overdue tasks
    const overdueTasks = queryAll(
      `SELECT t.id, t.title, t.project_id, t.assigned_to_id, t.deadline, p.name as project_name
       FROM tasks t
       JOIN projects p ON t.project_id = p.id
       WHERE t.status != 'Completed'
         AND t.deadline IS NOT NULL
         AND datetime(t.deadline) < datetime('now')
         AND t.assigned_to_id IS NOT NULL;`
    );

    for (const task of overdueTasks) {
      if (!this.hasRecentNotification(task.assigned_to_id, 'overdue', `"taskId":${task.id}`, 1)) {
        this.createNotification({
          userId: task.assigned_to_id,
          title: 'Task Overdue',
          message: `Task "${task.title}" in project "${task.project_name}" is past its deadline.`,
          type: 'overdue',
          metadata: { taskId: task.id, projectId: task.project_id },
        });
        overdueAlerts++;
      }
    }

    // 2. Approaching or overdue milestones (within 48 hours)
    const dueMilestones = queryAll(
      `SELECT m.id, m.title, m.project_id, m.due_date, p.team_id, p.name as project_name
       FROM milestones m
       JOIN projects p ON m.project_id = p.id
       WHERE m.status != 'completed'
         AND m.due_date IS NOT NULL
         AND datetime(m.due_date) <= datetime('now', '+48 hours');`
    );

    for (const ms of dueMilestones) {
      if (!ms.team_id) continue;
      const isPast = new Date(ms.due_date) < new Date();
      const members = queryAll('SELECT user_id FROM team_members WHERE team_id = ?;', [ms.team_id]);

      for (const m of members) {
        if (!this.hasRecentNotification(m.user_id, 'milestone', `"milestoneId":${ms.id}`, 1)) {
          this.createNotification({
            userId: m.user_id,
            title: isPast ? 'Milestone Overdue' : 'Milestone Due Soon',
            message: isPast
              ? `Milestone "${ms.title}" in project "${ms.project_name}" is past its due date.`
              : `Milestone "${ms.title}" in project "${ms.project_name}" is due within 48 hours.`,
            type: 'milestone',
            metadata: { milestoneId: ms.id, projectId: ms.project_id },
          });
          milestoneAlerts++;
        }
      }
    }

    // 3. Inactive active projects
    const inactiveWindow = `-${days} days`;
    const inactiveProjects = queryAll(
      `SELECT p.id, p.name, p.team_id
       FROM projects p
       WHERE p.status = 'active'
         AND p.updated_at < datetime('now', ?)
         AND NOT EXISTS (
           SELECT 1 FROM contributions c
           WHERE c.project_id = p.id AND c.recorded_at >= datetime('now', ?)
         )
         AND NOT EXISTS (
           SELECT 1 FROM tasks t
           WHERE t.project_id = p.id AND t.updated_at >= datetime('now', ?)
         );`,
      [inactiveWindow, inactiveWindow, inactiveWindow]
    );

    for (const proj of inactiveProjects) {
      if (!proj.team_id) continue;
      const members = queryAll('SELECT user_id FROM team_members WHERE team_id = ?;', [proj.team_id]);

      for (const m of members) {
        if (!this.hasRecentNotification(m.user_id, 'inactivity', `"projectId":${proj.id}`, days)) {
          this.createNotification({
            userId: m.user_id,
            title: 'Project Inactivity Alert',
            message: `Project "${proj.name}" has had no recorded activity in the last ${days} days.`,
            type: 'inactivity',
            metadata: { projectId: proj.id, inactivityDays: days },
          });
          inactivityAlerts++;
        }
      }
    }

    return {
      overdueAlerts,
      milestoneAlerts,
      inactivityAlerts,
      totalSent: overdueAlerts + milestoneAlerts + inactivityAlerts,
    };
  },
};
