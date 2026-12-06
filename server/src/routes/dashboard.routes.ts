import { Router } from 'express';
import { RoleName } from '@prisma/client';
import { DashboardController } from '../modules/dashboard/dashboard.controller';
import { authenticate } from '../middleware/auth.middleware';
import { authorize } from '../middleware/role.middleware';

const router = Router();
const dashboardController = new DashboardController();

// Apply authentication to all dashboard routes
router.use(authenticate);

/**
 * @openapi
 * /dashboard/employee:
 *   get:
 *     summary: Retrieve employee dashboard statistics (Employee only)
 *     tags: [Dashboard]
 *     security:
 *       - bearerAuth: []
 */
router.get('/employee', authorize([RoleName.EMPLOYEE, RoleName.MANAGER]), dashboardController.getEmployeeDashboard);

/**
 * @openapi
 * /dashboard/admin:
 *   get:
 *     summary: Retrieve admin/manager dashboard statistics (Admin/Manager only)
 *     tags: [Dashboard]
 *     security:
 *       - bearerAuth: []
 */
router.get('/admin', authorize([RoleName.ADMIN, RoleName.MANAGER]), dashboardController.getAdminDashboard);

export default router;
