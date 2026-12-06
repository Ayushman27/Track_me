import { Router } from 'express';
import { RoleName } from '@prisma/client';

// Controllers
import { UsersController } from '../modules/users/users.controller';
import { AttendanceController } from '../modules/attendance/attendance.controller';
import { TasksController } from '../modules/tasks/tasks.controller';
import { ReportsController } from '../modules/reports/reports.controller';
import { AnalyticsController } from '../modules/analytics/analytics.controller';
import { AuditController } from '../modules/audit/audit.controller';
import { SettingsController } from '../modules/settings/settings.controller';
import { LocationsController } from '../modules/locations/locations.controller';
import { NotificationsController } from '../modules/notifications/notifications.controller';

// Middlewares
import { authenticate } from '../middleware/auth.middleware';
import { authorize } from '../middleware/role.middleware';
import { validateRequest } from '../middleware/validate.middleware';

// Validators
import { createUserSchema, updateUserSchema, getUserByIdSchema, getUsersQuerySchema } from '../modules/users/users.validator';
import { createTaskSchema, updateTaskSchema, getTasksQuerySchema, taskIdSchema } from '../modules/tasks/tasks.validator';
import { getReportsQuerySchema, getReportByIdSchema, approveRejectReportSchema } from '../modules/reports/reports.validator';
import { getAuditLogsSchema } from '../modules/audit/audit.validator';
import { getCurrentLocationsSchema, getLocationHistorySchema, getEmployeeLocationParamsSchema } from '../modules/locations/locations.validator';
import { sendNotificationSchema, notificationIdSchema, registerFcmTokenSchema } from '../modules/notifications/notifications.validator';
import { attendanceHistorySchema } from '../modules/attendance/attendance.validator';

const router = Router();

const usersController = new UsersController();
const attendanceController = new AttendanceController();
const tasksController = new TasksController();
const reportsController = new ReportsController();
const analyticsController = new AnalyticsController();
const auditController = new AuditController();
const settingsController = new SettingsController();
const locationsController = new LocationsController();
const notificationsController = new NotificationsController();

// Globally apply authentication and ADMIN/MANAGER role validation to this router
router.use(authenticate);
router.use(authorize([RoleName.ADMIN, RoleName.MANAGER]));

// ==========================================
// 1. Employee Management
// ==========================================
/**
 * @openapi
 * /admin/users:
 *   get:
 *     summary: Retrieve list of employees (Admin/Manager only)
 *     tags: [Admin / Employee Management]
 *     security:
 *       - bearerAuth: []
 */
router.get('/users', validateRequest(getUsersQuerySchema), usersController.getAllUsers);

/**
 * @openapi
 * /admin/users/{id}:
 *   get:
 *     summary: Get employee details by ID (Admin/Manager only)
 *     tags: [Admin / Employee Management]
 *     security:
 *       - bearerAuth: []
 */
router.get('/users/:id', validateRequest(getUserByIdSchema), usersController.getUser);

/**
 * @openapi
 * /admin/users:
 *   post:
 *     summary: Create a new employee (Admin/Manager only)
 *     tags: [Admin / Employee Management]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - phoneNumber
 *               - firstName
 *               - lastName
 *               - roleName
 *             properties:
 *               phoneNumber:
 *                 type: string
 *                 example: "+3333333333"
 *               firstName:
 *                 type: string
 *                 example: "Jane"
 *               lastName:
 *                 type: string
 *                 example: "Doe"
 *               email:
 *                 type: string
 *                 example: "jane.doe@example.com"
 *               password:
 *                 type: string
 *                 example: "password123"
 *               roleName:
 *                 type: string
 *                 enum: [ADMIN, MANAGER, EMPLOYEE]
 *                 example: "EMPLOYEE"
 *               managerId:
 *                 type: string
 *                 format: uuid
 *                 example: "8b7fa345-4567-4567-4567-1234567890ab"
 *               department:
 *                 type: string
 *                 example: "Engineering"
 */
router.post('/users', validateRequest(createUserSchema), usersController.createUser);

/**
 * @openapi
 * /admin/users/{id}:
 *   patch:
 *     summary: Update employee details by ID (Admin/Manager only)
 *     tags: [Admin / Employee Management]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: User ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               phoneNumber:
 *                 type: string
 *                 example: "+3333333333"
 *               firstName:
 *                 type: string
 *                 example: "Jane"
 *               lastName:
 *                 type: string
 *                 example: "Doe"
 *               email:
 *                 type: string
 *                 example: "jane.doe@example.com"
 *               password:
 *                 type: string
 *                 example: "newpassword123"
 *               roleName:
 *                 type: string
 *                 enum: [ADMIN, MANAGER, EMPLOYEE]
 *                 example: "EMPLOYEE"
 *               managerId:
 *                 type: string
 *                 format: uuid
 *                 example: "8b7fa345-4567-4567-4567-1234567890ab"
 *               department:
 *                 type: string
 *                 example: "Product"
 *               isActive:
 *                 type: boolean
 *                 example: true
 */
router.patch('/users/:id', validateRequest(updateUserSchema), usersController.updateUser);

/**
 * @openapi
 * /admin/users/{id}:
 *   delete:
 *     summary: Delete a user by ID (Admin only)
 *     tags: [Admin / Employee Management]
 *     security:
 *       - bearerAuth: []
 */
router.delete('/users/:id', validateRequest(getUserByIdSchema), usersController.deleteUser);

/**
 * @openapi
 * /admin/users/{id}/restore:
 *   patch:
 *     summary: Restore a soft-deleted employee by ID (Admin only)
 *     tags: [Admin / Employee Management]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: User ID
 */
router.patch('/users/:id/restore', validateRequest(getUserByIdSchema), usersController.restoreUser);

// ==========================================
// 2. Attendance Overview
// ==========================================
/**
 * @openapi
 * /admin/attendance/overview:
 *   get:
 *     summary: Get today's attendance summary (Admin/Manager only)
 *     tags: [Admin / Attendance Overview]
 *     security:
 *       - bearerAuth: []
 */
router.get('/attendance/overview', attendanceController.getOverview);

/**
 * @openapi
 * /admin/attendance/employees:
 *   get:
 *     summary: Get live list of employee attendance status for today (Admin/Manager only)
 *     tags: [Admin / Attendance Overview]
 *     security:
 *       - bearerAuth: []
 */
router.get('/attendance/employees', attendanceController.getEmployeeAttendanceList);

/**
 * @openapi
 * /admin/attendance/history:
 *   get:
 *     summary: Get attendance history (Admin/Manager only)
 *     tags: [Admin / Attendance Overview]
 *     security:
 *       - bearerAuth: []
 */
router.get('/attendance/history', validateRequest(attendanceHistorySchema), attendanceController.getHistory);

/**
 * @openapi
 * /admin/attendance/void-clock-in/{employeeId}:
 *   post:
 *     summary: Void (close) an employee's open clock-in for today (Admin only)
 *     tags: [Admin / Attendance Overview]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 */


// ==========================================
// 3. Task Management
// ==========================================
/**
 * @openapi
 * /admin/tasks/location-suggestions:
 *   get:
 *     summary: Search for location suggestions via SerpApi (Admin/Manager only)
 *     tags: [Admin / Task Management]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: q
 *         schema:
 *           type: string
 *         required: true
 *         description: The location search query
 */
router.get('/tasks/location-suggestions', tasksController.searchLocations);

/**
 * @openapi
 * /admin/tasks:
 *   get:
 *     summary: Retrieve list of tasks (Admin/Manager only)
 *     tags: [Admin / Task Management]
 *     security:
 *       - bearerAuth: []
 */
router.get('/tasks', validateRequest(getTasksQuerySchema), tasksController.getTasks);

/**
 * @openapi
 * /admin/tasks:
 *   post:
 *     summary: Create a new task (Admin/Manager only)
 *     tags: [Admin / Task Management]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - title
 *               - priority
 *               - assignedToId
 *             properties:
 *               title:
 *                 type: string
 *                 example: "Verify API endpoints"
 *               description:
 *                 type: string
 *                 example: "Run verification checks on attendance and location APIs"
 *               priority:
 *                 type: string
 *                 enum: [LOW, MEDIUM, HIGH, CRITICAL]
 *                 example: "HIGH"
 *               assignedToId:
 *                 type: string
 *                 format: uuid
 *                 example: "8b7fa345-4567-4567-4567-1234567890ab"
 *               dueDate:
 *                 type: string
 *                 format: date-time
 *                 example: "2026-06-30T18:30:00.000Z"
 */
router.post('/tasks', validateRequest(createTaskSchema), tasksController.createTask);

/**
 * @openapi
 * /admin/tasks/{id}:
 *   patch:
 *     summary: Update task details by ID (Admin/Manager only)
 *     tags: [Admin / Task Management]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: Task ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               title:
 *                 type: string
 *                 example: "Verify API endpoints"
 *               description:
 *                 type: string
 *                 example: "Run verification checks on attendance and location APIs"
 *               status:
 *                 type: string
 *                 enum: [PENDING, IN_PROGRESS, COMPLETED, REJECTED, APPROVED]
 *                 example: "IN_PROGRESS"
 *               priority:
 *                 type: string
 *                 enum: [LOW, MEDIUM, HIGH, CRITICAL]
 *                 example: "CRITICAL"
 *               assignedToId:
 *                 type: string
 *                 format: uuid
 *                 example: "8b7fa345-4567-4567-4567-1234567890ab"
 *               dueDate:
 *                 type: string
 *                 format: date-time
 *                 example: "2026-06-30T18:30:00.000Z"
 */
router.patch('/tasks/:id', validateRequest(updateTaskSchema), tasksController.updateTask);

/**
 * @openapi
 * /admin/tasks/{id}:
 *   delete:
 *     summary: Delete a task (Admin/Manager only)
 *     tags: [Admin / Task Management]
 *     security:
 *       - bearerAuth: []
 */
router.delete('/tasks/:id', validateRequest(taskIdSchema), tasksController.deleteTask);

// ==========================================
// 4. Reports & Analytics
// ==========================================
/**
 * @openapi
 * /admin/reports:
 *   get:
 *     summary: Retrieve daily reports (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports', validateRequest(getReportsQuerySchema), reportsController.getReports);

/**
 * @openapi
 * /admin/reports/statistics:
 *   get:
 *     summary: Get daily reports statistics (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports/statistics', reportsController.getStatistics);

/**
 * @openapi
 * /admin/reports/all:
 *   get:
 *     summary: Retrieve all daily reports (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports/all', validateRequest(getReportsQuerySchema), reportsController.getAllReports);

/**
 * @openapi
 * /admin/reports/{id}:
 *   get:
 *     summary: Get daily report by ID (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports/:id', validateRequest(getReportByIdSchema), reportsController.getReport);
router.delete('/reports/:id', validateRequest(getReportByIdSchema), reportsController.deleteReport);

/**
 * @openapi
 * /admin/reports/{id}/approve:
 *   patch:
 *     summary: Approve a daily report (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: Report ID
 */
router.patch('/reports/:id/approve', validateRequest(approveRejectReportSchema), reportsController.approveReport);

/**
 * @openapi
 * /admin/reports/{id}/reject:
 *   patch:
 *     summary: Reject a daily report (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: Report ID
 */
router.patch('/reports/:id/reject', validateRequest(approveRejectReportSchema), reportsController.rejectReport);

/**
 * @openapi
 * /admin/analytics:
 *   get:
 *     summary: Retrieve dashboard metrics (Admin/Manager only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/analytics', analyticsController.getAnalytics);

/**
 * @openapi
 * /admin/audit:
 *   get:
 *     summary: Retrieve system audit logs (Admin only)
 *     tags: [Admin / Reports & Analytics]
 *     security:
 *       - bearerAuth: []
 */
router.get('/audit', validateRequest(getAuditLogsSchema), auditController.getLogs);

// ==========================================
// 5. Settings
// ==========================================
/**
 * @openapi
 * /admin/settings:
 *   get:
 *     summary: Retrieve system configurations (Admin/Manager only)
 *     tags: [Admin / Settings]
 *     security:
 *       - bearerAuth: []
 */
router.get('/settings', settingsController.getSettings);

/**
 * @openapi
 * /admin/settings:
 *   patch:
 *     summary: Update system configurations (Admin/Manager only)
 *     tags: [Admin / Settings]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               theme:
 *                 type: string
 *                 example: "dark"
 *               gpsTrackingIntervalMinutes:
 *                 type: number
 *                 example: 15
 *               notificationsEnabled:
 *                 type: boolean
 *                 example: true
 *               maintenanceMode:
 *                 type: boolean
 *                 example: false
 */
router.patch('/settings', settingsController.updateSettings);

// ==========================================
// 6. Location Tracking
// ==========================================
/**
 * @openapi
 * /admin/locations/current:
 *   get:
 *     summary: Get current locations of employees (Admin/Manager only)
 *     tags: [Admin / Location Tracking]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: employeeIds
 *         schema:
 *           type: string
 *         description: Comma-separated list of employee IDs (optional)
 *     responses:
 *       200:
 *         description: Current locations retrieved successfully
 *       401:
 *         description: Unauthorized
 *       403:
 *         description: Forbidden
 */
router.get('/locations/current', validateRequest(getCurrentLocationsSchema), locationsController.getCurrentLocations);

/**
 * @openapi
 * /admin/locations/history:
 *   get:
 *     summary: Get employee location tracking history (Admin/Manager only)
 *     tags: [Admin / Location Tracking]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: query
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: Employee ID
 *       - in: query
 *         name: startDate
 *         schema:
 *           type: string
 *         description: Start date filter (optional)
 *       - in: query
 *         name: endDate
 *         schema:
 *           type: string
 *         description: End date filter (optional)
 *     responses:
 *       200:
 *         description: History retrieved successfully
 *       401:
 *         description: Unauthorized
 *       403:
 *         description: Forbidden
 */
router.get('/locations/history', validateRequest(getLocationHistorySchema), locationsController.getLocationHistory);

/**
 * @openapi
 * /admin/location/employee/{id}:
 *   get:
 *     summary: Get employee current location (Admin/Manager only)
 *     tags: [Admin / Location Tracking]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: Employee ID
 */
router.get('/location/employee/:id', validateRequest(getEmployeeLocationParamsSchema), locationsController.getEmployeeCurrentLocation);

// ==========================================
// 7. Notification Routes
// ==========================================
/**
 * @openapi
 * /admin/notifications:
 *   get:
 *     summary: Retrieve admin/manager notifications (Admin/Manager only)
 *     tags: [Admin / Notifications]
 *     security:
 *       - bearerAuth: []
 *   post:
 *     summary: Send notification to a specific user (Admin/Manager only)
 *     tags: [Admin / Notifications]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - userId
 *               - title
 *               - body
 *             properties:
 *               userId:
 *                 type: string
 *                 format: uuid
 *                 example: "123e4567-e89b-12d3-a456-426614174000"
 *               title:
 *                 type: string
 *                 example: "System Update"
 *               body:
 *                 type: string
 *                 example: "Please update your location tracking settings."
 *               type:
 *                 type: string
 *                 enum: [ATTENDANCE, TASK, REPORT, SYSTEM, EMPLOYEE, ADMIN]
 *                 example: "SYSTEM"
 */
router.get('/notifications', notificationsController.getUserNotifications);
router.post('/notifications', validateRequest(sendNotificationSchema), notificationsController.sendNotification);

/**
 * @openapi
 * /admin/notifications/read-all:
 *   patch:
 *     summary: Mark all notifications as read (Admin/Manager only)
 *     tags: [Admin / Notifications]
 *     security:
 *       - bearerAuth: []
 */
router.patch('/notifications/read-all', notificationsController.markAllAsRead);

/**
 * @openapi
 * /admin/notifications/{id}/read:
 *   patch:
 *     summary: Mark a notification as read by ID (Admin/Manager only)
 *     tags: [Admin / Notifications]
 *     security:
 *       - bearerAuth: []
 */
router.patch('/notifications/:id/read', validateRequest(notificationIdSchema), notificationsController.markAsRead);
router.patch('/notifications/:id/unread', validateRequest(notificationIdSchema), notificationsController.markAsUnread);

/**
 * @openapi
 * /admin/notifications/{id}:
 *   delete:
 *     summary: Delete a notification (Admin/Manager only)
 *     tags: [Admin / Notifications]
 *     security:
 *       - bearerAuth: []
 */
router.delete('/notifications/:id', validateRequest(notificationIdSchema), notificationsController.deleteNotification);

router.post('/notifications/register-token', validateRequest(registerFcmTokenSchema), notificationsController.registerFcmToken);

export default router;
