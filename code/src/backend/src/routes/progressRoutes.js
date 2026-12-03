import { Router } from 'express';
import { progressController } from '../controllers/progressController.js';
import { authenticate } from '../middleware/auth.js';
import { authorizeRoles } from '../middleware/rbac.js';

const router = Router();

router.use(authenticate);

router.get('/dashboard', progressController.getDashboard);
router.get('/contributions', progressController.getContributions);
router.get('/contributions/project/:projectId', progressController.getProjectContributions);
router.get('/analytics/:projectId', progressController.getProjectAnalytics);
router.post('/contributions', authorizeRoles('teacher'), progressController.recordContribution);

export default router;
