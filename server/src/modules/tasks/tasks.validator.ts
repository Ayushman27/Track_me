import { z } from 'zod';
import { TaskStatus, TaskPriority } from '@prisma/client';

export const createTaskSchema = z.object({
  body: z.object({
    title: z.string().min(1, 'Title is required'),
    description: z.string().optional(),
    priority: z.nativeEnum(TaskPriority),
    dueDate: z.string().datetime().or(z.string().date()).optional(),
    assignedToId: z.string().min(1, 'Assigned To is required'),
    attachments: z.array(
      z.object({
        fileUrl: z.string().min(1),
        fileName: z.string().min(1),
        fileType: z.string().optional(),
      })
    ).optional(),
    locationName: z.string().optional(),
    locationLink: z.string().optional(),
  }),
});

export const updateTaskSchema = z.object({
  params: z.object({
    id: z.string().min(1, 'Task ID is required'),
  }),
  body: z.object({
    title: z.string().min(1).optional(),
    description: z.string().optional(),
    status: z.nativeEnum(TaskStatus).optional(),
    priority: z.nativeEnum(TaskPriority).optional(),
    dueDate: z.string().datetime().or(z.string().date()).optional(),
    assignedToId: z.string().min(1).optional(),
    locationName: z.string().optional(),
    locationLink: z.string().optional(),
  }),
});

export const taskIdSchema = z.object({
  params: z.object({
    id: z.string().min(1, 'Task ID is required'),
  }),
});

export const addTaskAttachmentSchema = z.object({
  params: z.object({
    id: z.string().min(1, 'Task ID is required'),
  }),
  body: z.object({
    fileUrl: z.string().min(1),
    fileName: z.string().min(1),
    fileType: z.string().optional(),
  }),
});

export const addCommentSchema = z.object({
  params: z.object({
    id: z.string().min(1, 'Task ID is required'),
  }),
  body: z.object({
    content: z.string().min(1, 'Comment content cannot be empty'),
  }),
});

export const getTasksQuerySchema = z.object({
  query: z.object({
    status: z.nativeEnum(TaskStatus).optional(),
    priority: z.nativeEnum(TaskPriority).optional(),
    assignedToId: z.string().min(1).optional(),
    createdById: z.string().min(1).optional(),
  }),
});

export const updateTaskStatusSchema = z.object({
  params: z.object({
    id: z.string().uuid('Task ID must be a valid UUID'),
  }),
  body: z.object({
    status: z.nativeEnum(TaskStatus),
  }),
});

