import { Router } from 'express';
import { chatController } from '../controllers/chatController.js';
import { authenticate } from '../middleware/auth.js';

const router = Router();

router.use(authenticate);

router.get('/projects/:projectId/channels', chatController.getChannels);
router.post('/projects/:projectId/channels', chatController.createChannel);
router.get('/channels/:channelId/messages', chatController.getMessages);
router.post('/channels/:channelId/messages', chatController.sendMessage);
router.delete('/messages/:messageId', chatController.deleteMessage);
router.get('/channels/:channelId/stream', chatController.streamMessages);
router.get('/stats', chatController.getRealtimeStats);

export default router;
