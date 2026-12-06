import { NotificationsRepository } from './notifications.repository';
import { AppError } from '../../utils/AppError';
import prisma from '../../config/db';
import { NotificationType, RoleName } from '@prisma/client';

export class NotificationsService {
  private notificationsRepository = new NotificationsRepository();

  async sendNotification(data: { userId: string; title: string; body: string; type?: NotificationType }) {
    return this.notificationsRepository.createNotification(data);
  }

  async getUserNotifications(userId: string) {
    return this.notificationsRepository.getUserNotifications(userId);
  }

  async markAsRead(id: string, userId: string) {
    const notification = await this.notificationsRepository.findById(id);
    if (!notification) {
      throw new AppError('Notification not found.', 404);
    }

    if (notification.userId !== userId) {
      throw new AppError('Forbidden: You can only update your own notifications.', 403);
    }

    return this.notificationsRepository.markAsRead(id);
  }

  async markAsUnread(id: string, userId: string) {
    const notification = await this.notificationsRepository.findById(id);
    if (!notification) {
      throw new AppError('Notification not found.', 404);
    }

    if (notification.userId !== userId) {
      throw new AppError('Forbidden: You can only update your own notifications.', 403);
    }

    return this.notificationsRepository.markAsUnread(id);
  }

  async markAllAsRead(userId: string) {
    return this.notificationsRepository.markAllAsRead(userId);
  }

  async deleteNotification(id: string, userId: string, role: RoleName) {
    const notification = await this.notificationsRepository.findById(id);
    if (!notification) {
      throw new AppError('Notification not found.', 404);
    }

    // Employees can only delete their own notifications
    if ((role === RoleName.EMPLOYEE || role === RoleName.MANAGER) && notification.userId !== userId) {
      throw new AppError('Forbidden: You can only delete your own notifications.', 403);
    }

    return this.notificationsRepository.deleteNotification(id);
  }

  async registerFcmToken(userId: string, deviceToken: string, deviceInfo?: string) {
    const session = await prisma.deviceSession.findFirst({
      where: { userId, isActive: true },
      orderBy: { createdAt: 'desc' }
    });

    if (session) {
      return prisma.deviceSession.update({
        where: { id: session.id },
        data: { deviceToken, deviceInfo }
      });
    } else {
      return prisma.deviceSession.create({
        data: {
          userId,
          deviceToken,
          deviceInfo,
          refreshToken: `fallback_session_${Math.random().toString(36).substring(2)}`
        }
      });
    }
  }

  // Static helper to send notification from other services easily without manual instantiation
  static async createNotification(userId: string, title: string, body: string, type: NotificationType) {
    const repo = new NotificationsRepository();
    try {
      await repo.createNotification({ userId, title, body, type });
    } catch (error) {
      console.error('Failed to create automated notification:', error);
    }
  }
}
