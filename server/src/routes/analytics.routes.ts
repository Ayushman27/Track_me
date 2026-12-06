import { Router } from 'express';
import { RoleName } from '@prisma/client';
import { AnalyticsController } from '../modules/analytics/analytics.controller';
import { authenticate } from '../middleware/auth.middleware';
import { authorize } from '../middleware/role.middleware';

const router = Router();
const analyticsController = new AnalyticsController();

// Globally apply authentication and Admin/Manager authorization
router.use(authenticate);
router.use(authorize([RoleName.ADMIN, RoleName.MANAGER]));

/**
 * @openapi
 * /analytics/dashboard:
 *   get:
 *     summary: Retrieve dashboard metrics overview (Admin/Manager only)
 *     tags: [Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/dashboard', analyticsController.getDashboardAnalytics);

/**
 * @openapi
 * /analytics/attendance:
 *   get:
 *     summary: Retrieve attendance metrics (Admin/Manager only)
 *     tags: [Analytics]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: startDate
 *         schema:
 *           type: string
 *           format: date-time
 *         description: Start date filter
 *       - in: query
 *         name: endDate
 *         schema:
 *           type: string
 *           format: date-time
 *         description: End date filter
 */
router.get('/attendance', analyticsController.getAttendanceAnalytics);

/**
 * @openapi
 * /analytics/tasks:
 *   get:
 *     summary: Retrieve tasks metrics (Admin/Manager only)
 *     tags: [Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/tasks', analyticsController.getTasksAnalytics);

/**
 * @openapi
 * /analytics/reports:
 *   get:
 *     summary: Retrieve daily reports metrics (Admin/Manager only)
 *     tags: [Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports', analyticsController.getReportsAnalytics);

/**
 * @openapi
 * /analytics/productivity:
 *   get:
 *     summary: Retrieve employee productivity metrics (Admin/Manager only)
 *     tags: [Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/productivity', analyticsController.getProductivityAnalytics);

export default router;
