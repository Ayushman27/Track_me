import { z } from 'zod';
import { NotificationType } from '@prisma/client';

export const sendNotificationSchema = z.object({
  body: z.object({
    userId: z.string().uuid('User ID must be a valid UUID'),
    title: z.string().min(1, 'Title is required'),
    body: z.string().min(1, 'Body is required'),
    type: z.nativeEnum(NotificationType).optional(),
  }),
});

export const notificationIdSchema = z.object({
  params: z.object({
    id: z.string().uuid('Notification ID must be a valid UUID'),
  }),
});

export const registerFcmTokenSchema = z.object({
  body: z.object({
    deviceToken: z.string().min(1, 'Device Token is required'),
    deviceInfo: z.string().optional(),
  }),
});
