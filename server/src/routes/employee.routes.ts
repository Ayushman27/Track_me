import { Router } from 'express';
import { RoleName } from '@prisma/client';

// Controllers
import { AttendanceController } from '../modules/attendance/attendance.controller';
import { TasksController } from '../modules/tasks/tasks.controller';
import { LocationsController } from '../modules/locations/locations.controller';
import { ReportsController } from '../modules/reports/reports.controller';
import { NotificationsController } from '../modules/notifications/notifications.controller';
import { UsersController } from '../modules/users/users.controller';
import { AnalyticsController } from '../modules/analytics/analytics.controller';

// Middlewares
import { authenticate } from '../middleware/auth.middleware';
import { authorize } from '../middleware/role.middleware';
import { validateRequest } from '../middleware/validate.middleware';

// Validators
import { attendanceHistorySchema } from '../modules/attendance/attendance.validator';
import { taskIdSchema, createTaskSchema } from '../modules/tasks/tasks.validator';
import { updateLocationSchema, getLocationHistorySchema } from '../modules/locations/locations.validator';
import { createReportSchema, getReportByIdSchema, getReportsQuerySchema, updateReportSchema } from '../modules/reports/reports.validator';
import { registerFcmTokenSchema, notificationIdSchema } from '../modules/notifications/notifications.validator';
import { updateProfileSchema } from '../modules/users/users.validator';

const router = Router();

const attendanceController = new AttendanceController();
const tasksController = new TasksController();
const locationsController = new LocationsController();
const reportsController = new ReportsController();
const notificationsController = new NotificationsController();
const usersController = new UsersController();
const analyticsController = new AnalyticsController();

// Apply authentication and EMPLOYEE role validation to all endpoints below
router.use(authenticate);

// Analytics/Productivity Routes (Accessible by Employee for self, Admin/Manager for others)
router.get('/productivity', authorize([RoleName.EMPLOYEE, RoleName.ADMIN, RoleName.MANAGER]), analyticsController.getPersonalProductivity);

router.use(authorize([RoleName.EMPLOYEE, RoleName.MANAGER]));

// ==========================================
// 1. Attendance Routes
// ==========================================
/**
 * @openapi
 * /employee/attendance/check-in:
 *   post:
 *     summary: Clock in for the day (Employee only)
 *     tags: [Employee / Attendance]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - checkInLatitude
 *               - checkInLongitude
 *               - checkInSelfieUrl
 *             properties:
 *               checkInLatitude:
 *                 type: number
 *                 example: 12.9716
 *               checkInLongitude:
 *                 type: number
 *                 example: 77.5946
 *               checkInSelfieUrl:
 *                 type: string
 *                 example: "https://example.com/selfie.jpg"
 *               remarks:
 *                 type: string
 *                 example: "Clocking in from office"
 */
router.post('/attendance/check-in', attendanceController.checkIn);

/**
 * @openapi
 * /employee/attendance/check-out:
 *   post:
 *     summary: Clock out for the day (Employee only)
 *     tags: [Employee / Attendance]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - checkOutLatitude
 *               - checkOutLongitude
 *               - checkOutSelfieUrl
 *             properties:
 *               checkOutLatitude:
 *                 type: number
 *                 example: 12.9716
 *               checkOutLongitude:
 *                 type: number
 *                 example: 77.5946
 *               checkOutSelfieUrl:
 *                 type: string
 *                 example: "https://example.com/checkout-selfie.jpg"
 *               remarks:
 *                 type: string
 *                 example: "Leaving office"
 */
router.post('/attendance/check-out', attendanceController.checkOut);

/**
 * @openapi
 * /employee/attendance/today:
 *   get:
 *     summary: Get today's attendance status (Employee only)
 *     tags: [Employee / Attendance]
 *     security:
 *       - bearerAuth: []
 */
router.get('/attendance/today', attendanceController.getTodayStatus);

/**
 * @openapi
 * /employee/attendance/history:
 *   get:
 *     summary: Get attendance history (Employee only)
 *     tags: [Employee / Attendance]
 *     security:
 *       - bearerAuth: []
 */
router.get('/attendance/history', validateRequest(attendanceHistorySchema), attendanceController.getHistory);

// ==========================================
// 2. Tasks Routes
// ==========================================
/**
 * @openapi
 * /employee/tasks:
 *   get:
 *     summary: Retrieve list of tasks assigned to current employee (Employee only)
 *     tags: [Employee / Tasks]
 *     security:
 *       - bearerAuth: []
 */
router.get('/tasks', tasksController.getTasks);

/**
 * @openapi
 * /employee/tasks:
 *   post:
 *     summary: Create a new task for self (Employee only)
 *     tags: [Employee / Tasks]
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
 *               description:
 *                 type: string
 *               priority:
 *                 type: string
 *               assignedToId:
 *                 type: string
 */
router.post('/tasks', validateRequest(createTaskSchema), tasksController.createTask);

/**
 * @openapi
 * /employee/tasks/{id}:
 *   get:
 *     summary: Get task details (Employee only)
 *     tags: [Employee / Tasks]
 *     security:
 *       - bearerAuth: []
 */
router.get('/tasks/:id', validateRequest(taskIdSchema), tasksController.getTask);

/**
 * @openapi
 * /employee/tasks/{id}/reject:
 *   post:
 *     summary: Reject a task (Employee only)
 *     tags: [Employee / Tasks]
 *     security:
 *       - bearerAuth: []
 */
router.post('/tasks/:id/reject', validateRequest(taskIdSchema), tasksController.rejectTask);

/**
 * @openapi
 * /employee/tasks/{id}/status:
 *   patch:
 *     summary: Update task status (Employee only)
 *     tags: [Employee / Tasks]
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
 *             required:
 *               - status
 *             properties:
 *               status:
 *                 type: string
 *                 enum: [PENDING, IN_PROGRESS, COMPLETED, REJECTED, APPROVED]
 *                 example: "IN_PROGRESS"
 *               remarks:
 *                 type: string
 *                 example: "Started working on this task"
 */
router.patch('/tasks/:id/status', tasksController.updateTaskStatus);

// ==========================================
// 3. Location Tracking Routes
// ==========================================
/**
 * @openapi
 * /employee/locations/update:
 *   post:
 *     summary: Track / update employee location (Employee only)
 *     tags: [Employee / Locations]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - latitude
 *               - longitude
 *               - accuracy
 *               - batteryPercentage
 *               - networkStatus
 *             properties:
 *               latitude:
 *                 type: number
 *                 example: 12.9716
 *               longitude:
 *                 type: number
 *                 example: 77.5946
 *               accuracy:
 *                 type: number
 *                 example: 10
 *               batteryPercentage:
 *                 type: number
 *                 example: 95
 *               networkStatus:
 *                 type: string
 *                 example: "WIFI"
 */
router.post('/locations/update', validateRequest(updateLocationSchema), locationsController.updateLocation);
router.post('/location/update', validateRequest(updateLocationSchema), locationsController.updateLocation);

/**
 * @openapi
 * /employee/locations/history:
 *   get:
 *     summary: Get self location tracking history (Employee only)
 *     tags: [Employee / Locations]
 *     security:
 *       - bearerAuth: []
 */
router.get('/locations/history', validateRequest(getLocationHistorySchema), locationsController.getLocationHistory);
router.get('/location/history', validateRequest(getLocationHistorySchema), locationsController.getLocationHistory);

/**
 * @openapi
 * /employee/locations/current:
 *   get:
 *     summary: Get self current location (Employee only)
 *     tags: [Employee / Locations]
 *     security:
 *       - bearerAuth: []
 */
router.get('/locations/current', locationsController.getCurrentLocations);
router.get('/location/current', locationsController.getCurrentLocations);

// ==========================================
// 4. Daily Reports Routes
// ==========================================
/**
 * @openapi
 * /employee/reports:
 *   post:
 *     summary: Submit a new daily report (Employee only)
 *     tags: [Employee / Reports]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - content
 *               - reportDate
 *             properties:
 *               content:
 *                 type: string
 *                 example: "Completed the core endpoints for the attendance feature and ran tests."
 *               reportDate:
 *                 type: string
 *                 format: date
 *                 example: "2026-06-29"
 *               attachments:
 *                 type: array
 *                 items:
 *                   type: object
 *                   required:
 *                     - fileUrl
 *                     - fileName
 *                   properties:
 *                     fileUrl:
 *                       type: string
 *                       example: "https://example.com/report-attachment.pdf"
 *                     fileName:
 *                       type: string
 *                       example: "report.pdf"
 *                     fileType:
 *                       type: string
 *                       example: "application/pdf"
 */
router.post('/reports', validateRequest(createReportSchema), reportsController.createReport);

/**
 * @openapi
 * /employee/reports:
 *   get:
 *     summary: Retrieve list of self daily reports (Employee only)
 *     tags: [Employee / Reports]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports', validateRequest(getReportsQuerySchema), reportsController.getReports);

/**
 * @openapi
 * /employee/reports/{id}:
 *   get:
 *     summary: Get self daily report details by ID (Employee only)
 *     tags: [Employee / Reports]
 *     security:
 *       - bearerAuth: []
 */
router.get('/reports/:id', validateRequest(getReportByIdSchema), reportsController.getReport);

/**
 * @openapi
 * /employee/reports/{id}:
 *   put:
 *     summary: Update a daily report draft (Employee only)
 *     tags: [Employee / Reports]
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
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               title:
 *                 type: string
 *                 example: "Updated Report Title"
 *               description:
 *                 type: string
 *                 example: "Updated Report Description"
 *               workSummary:
 *                 type: string
 *                 example: "Updated work summary."
 *               hoursWorked:
 *                 type: number
 *                 example: 8.5
 *               isDraft:
 *                 type: boolean
 *                 example: false
 *   delete:
 *     summary: Delete a daily report draft (Employee only)
 *     tags: [Employee / Reports]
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
router.put('/reports/:id', validateRequest(updateReportSchema), reportsController.updateReport);
router.delete('/reports/:id', validateRequest(getReportByIdSchema), reportsController.deleteReport);

// ==========================================
// 5. Notifications Routes
// ==========================================
/**
 * @openapi
 * /employee/notifications:
 *   get:
 *     summary: Fetch self notifications (Employee only)
 *     tags: [Employee / Notifications]
 *     security:
 *       - bearerAuth: []
 */
router.get('/notifications', notificationsController.getUserNotifications);

/**
 * @openapi
 * /employee/notifications/read-all:
 *   patch:
 *     summary: Mark all notifications as read (Employee only)
 *     tags: [Employee / Notifications]
 *     security:
 *       - bearerAuth: []
 */
router.patch('/notifications/read-all', notificationsController.markAllAsRead);

/**
 * @openapi
 * /employee/notifications/{id}/read:
 *   patch:
 *     summary: Mark notification as read (Employee only)
 *     tags: [Employee / Notifications]
 *     security:
 *       - bearerAuth: []
 */
router.patch('/notifications/:id/read', validateRequest(notificationIdSchema), notificationsController.markAsRead);
router.patch('/notifications/:id/unread', validateRequest(notificationIdSchema), notificationsController.markAsUnread);

/**
 * @openapi
 * /employee/notifications/{id}:
 *   delete:
 *     summary: Delete a notification (Employee only)
 *     tags: [Employee / Notifications]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *         description: Notification ID
 */
router.delete('/notifications/:id', validateRequest(notificationIdSchema), notificationsController.deleteNotification);

/**
 * @openapi
 * /employee/notifications/register-token:
 *   post:
 *     summary: Register FCM token for push notifications (Employee only)
 *     tags: [Employee / Notifications]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - fcmToken
 *             properties:
 *               fcmToken:
 *                 type: string
 *                 example: "fcm-token-123456"
 */
router.post('/notifications/register-token', validateRequest(registerFcmTokenSchema), notificationsController.registerFcmToken);

// ==========================================
// 6. Profile Routes
// ==========================================
/**
 * @openapi
 * /employee/profile:
 *   patch:
 *     summary: Update profile of authenticated employee (Employee only)
 *     tags: [Employee / Profile]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               firstName:
 *                 type: string
 *                 example: "John"
 *               lastName:
 *                 type: string
 *                 example: "Smith"
 *               email:
 *                 type: string
 *                 example: "john.smith@example.com"
 *               password:
 *                 type: string
 *                 example: "newpassword123"
 */
router.patch('/profile', validateRequest(updateProfileSchema), usersController.updateProfile);

export default router;
