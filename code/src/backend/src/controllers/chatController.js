import { chatService } from '../services/chatService.js';
import { realtimeService } from '../services/realtimeService.js';
import { assertProjectAccess } from '../utils/accessControl.js';

export const chatController = {
  getChannels(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const channels = chatService.getChannels(projectId, req.user.id);
      res.status(200).json({
        success: true,
        data: channels,
      });
    } catch (error) {
      next(error);
    }
  },

  createChannel(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const { name, slug, icon } = req.body;
      const channel = chatService.createChannel({
        projectId,
        name,
        slug,
        icon,
        userId: req.user.id,
      });

      res.status(201).json({
        success: true,
        data: channel,
      });
    } catch (error) {
      next(error);
    }
  },

  getMessages(req, res, next) {
    try {
      const channelId = parseInt(req.params.channelId, 10);
      const limit = req.query.limit ? parseInt(req.query.limit, 10) : 50;
      const before = req.query.before ? parseInt(req.query.before, 10) : null;
      const messages = chatService.getMessages(channelId, { limit, before, userId: req.user.id });
      res.status(200).json({
        success: true,
        data: messages,
      });
    } catch (error) {
      next(error);
    }
  },

  sendMessage(req, res, next) {
    try {
      const channelId = parseInt(req.params.channelId, 10);
      const { message } = req.body;
      const sent = chatService.sendMessage({
        channelId,
        senderId: req.user.id,
        message,
      });

      res.status(201).json({
        success: true,
        data: sent,
      });
    } catch (error) {
      next(error);
    }
  },

  deleteMessage(req, res, next) {
    try {
      const messageId = parseInt(req.params.messageId, 10);
      const result = chatService.deleteMessage({
        messageId,
        userId: req.user.id,
        userRole: req.user.role,
      });

      res.status(200).json({
        success: true,
        data: result,
      });
    } catch (error) {
      next(error);
    }
  },

  streamMessages(req, res, next) {
    try {
      const channelId = parseInt(req.params.channelId, 10);
      const channel = chatService.getChannelById(channelId);
      if (!channel) {
        return res.status(404).json({
          success: false,
          message: `Channel ${channelId} not found.`,
        });
      }
      assertProjectAccess(channel.project_id, req.user.id);

      // Configure SSE response headers
      res.setHeader('Content-Type', 'text/event-stream');
      res.setHeader('Cache-Control', 'no-cache, no-transform');
      res.setHeader('Connection', 'keep-alive');
      res.setHeader('X-Accel-Buffering', 'no');
      res.flushHeaders?.();

      realtimeService.addSseClient(channelId, res, req.user);
    } catch (error) {
      next(error);
    }
  },

  getRealtimeStats(req, res) {
    res.status(200).json({
      success: true,
      data: realtimeService.getStats(),
    });
  },
};
