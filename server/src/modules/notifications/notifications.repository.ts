import prisma from '../../config/db';
import { NotificationType } from '@prisma/client';

export class NotificationsRepository {
  async findById(id: string) {
    return prisma.notification.findUnique({
      where: { id },
    });
  }

  async createNotification(data: { userId: string; title: string; body: string; type?: NotificationType }) {
    return prisma.notification.create({
      data: {
        userId: data.userId,
        title: data.title,
        body: data.body,
        type: data.type || NotificationType.SYSTEM,
      },
    });
  }

  async getUserNotifications(userId: string) {
    return prisma.notification.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
    });
  }

  async markAsRead(id: string) {
    return prisma.notification.update({
      where: { id },
      data: { isRead: true },
    });
  }

  async markAsUnread(id: string) {
    return prisma.notification.update({
      where: { id },
      data: { isRead: false },
    });
  }

  async markAllAsRead(userId: string) {
    return prisma.notification.updateMany({
      where: { userId, isRead: false },
      data: { isRead: true },
    });
  }

  async deleteNotification(id: string) {
    return prisma.notification.delete({
      where: { id },
    });
  }
}
