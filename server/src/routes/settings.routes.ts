import { Router } from 'express';
import { RoleName } from '@prisma/client';
import { SettingsController } from '../modules/settings/settings.controller';
import { authenticate } from '../middleware/auth.middleware';
import { authorize } from '../middleware/role.middleware';

const router = Router();
const settingsController = new SettingsController();

// Apply authentication to all settings routes
router.use(authenticate);

/**
 * @openapi
 * /settings:
 *   get:
 *     summary: Retrieve organization settings (Authenticated users)
 *     tags: [Settings]
 *     security:
 *       - bearerAuth: []
 */
router.get('/', settingsController.getSettings);

/**
 * @openapi
 * /settings:
 *   put:
 *     summary: Update organization settings (Admin only)
 *     tags: [Settings]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               workingHours:
 *                 type: string
 *                 example: "09:00-18:00"
 *               officeLocations:
 *                 type: array
 *                 items:
 *                   type: object
 *                 example: []
 *               holidayCalendar:
 *                 type: array
 *                 items:
 *                   type: object
 *                 example: []
 *               notificationPreferences:
 *                 type: object
 *                 example: {}
 *               organizationProfile:
 *                 type: object
 *                 example: {}
 */
router.put('/', authorize([RoleName.ADMIN]), settingsController.updateSettings);

export default router;
