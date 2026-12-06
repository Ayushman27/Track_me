import { Router } from 'express';
import authRouter from '../modules/auth/auth.routes';
import uploadRouter from '../modules/upload/upload.routes';
import auditRouter from '../modules/audit/audit.routes';
import employeeRouter from './employee.routes';
import adminRouter from './admin.routes';
import dashboardRouter from './dashboard.routes';
import analyticsRouter from './analytics.routes';
import settingsRouter from './settings.routes';

const router = Router();

router.use('/auth', authRouter);
router.use('/upload', uploadRouter);
router.use('/audit', auditRouter);
router.use('/employee', employeeRouter);
router.use('/admin', adminRouter);
router.use('/dashboard', dashboardRouter);
router.use('/analytics', analyticsRouter);
router.use('/settings', settingsRouter);

export default router;
