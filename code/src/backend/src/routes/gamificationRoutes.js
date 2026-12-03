import { Router } from 'express';
import { gamificationController } from '../controllers/gamificationController.js';
import { authenticate } from '../middleware/auth.js';
import { authorizeRoles } from '../middleware/rbac.js';

const router = Router();

router.use(authenticate);

router.get('/arena', gamificationController.getArena);
router.post('/arena', authorizeRoles('teacher'), gamificationController.createChallenge);
router.put('/arena/:id', authorizeRoles('teacher'), gamificationController.updateChallenge);
router.delete('/arena/:id', authorizeRoles('teacher'), gamificationController.deleteChallenge);
router.post('/arena/:id/accept', authorizeRoles('student'), gamificationController.acceptChallenge);
router.post('/arena/:id/complete', authorizeRoles('student'), gamificationController.completeChallenge);
router.get('/leaderboard', gamificationController.getLeaderboard);
router.get('/achievements', gamificationController.getAchievements);

export default router;
