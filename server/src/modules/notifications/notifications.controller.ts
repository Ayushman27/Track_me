import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { NotificationsService } from './notifications.service';
import { sendResponse } from '../../utils/response';
import { RoleName } from '@prisma/client';

export class NotificationsController {
  private notificationsService = new NotificationsService();

  sendNotification = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const notification = await this.notificationsService.sendNotification(req.body);
      sendResponse(res, 201, true, 'Notification sent successfully', notification);
    } catch (error) {
      next(error);
    }
  };

  getUserNotifications = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const userId = req.user!.userId;
      const notifications = await this.notificationsService.getUserNotifications(userId);
      sendResponse(res, 200, true, 'Notifications retrieved successfully', notifications);
    } catch (error) {
      next(error);
    }
  };

  markAsRead = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const userId = req.user!.userId;
      const notification = await this.notificationsService.markAsRead(id, userId);
      sendResponse(res, 200, true, 'Notification marked as read', notification);
    } catch (error) {
      next(error);
    }
  };

  markAsUnread = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const userId = req.user!.userId;
      const notification = await this.notificationsService.markAsUnread(id, userId);
      sendResponse(res, 200, true, 'Notification marked as unread', notification);
    } catch (error) {
      next(error);
    }
  };

  markAllAsRead = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const userId = req.user!.userId;
      await this.notificationsService.markAllAsRead(userId);
      sendResponse(res, 200, true, 'All notifications marked as read');
    } catch (error) {
      next(error);
    }
  };

  deleteNotification = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const userId = req.user!.userId;
      const role = req.user!.role as RoleName;
      await this.notificationsService.deleteNotification(id, userId, role);
      sendResponse(res, 200, true, 'Notification deleted successfully');
    } catch (error) {
      next(error);
    }
  };

  registerFcmToken = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const userId = req.user!.userId;
      const { deviceToken, deviceInfo } = req.body;
      const result = await this.notificationsService.registerFcmToken(userId, deviceToken, deviceInfo);
      sendResponse(res, 200, true, 'Device token registered successfully', result);
    } catch (error) {
      next(error);
    }
  };
}
