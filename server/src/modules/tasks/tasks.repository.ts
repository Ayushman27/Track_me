import prisma from '../../config/db';
import { TaskStatus, TaskPriority } from '@prisma/client';

export class TasksRepository {
  async findById(id: string) {
    return prisma.task.findUnique({
      where: { id },
      include: {
        assignedTo: {
          select: { id: true, firstName: true, lastName: true, phoneNumber: true },
        },
        createdBy: {
          select: { id: true, firstName: true, lastName: true, phoneNumber: true },
        },
        comments: {
          include: {
            user: { select: { id: true, firstName: true, lastName: true } },
          },
          orderBy: { createdAt: 'asc' },
        },
      },
    });
  }

  async createTask(data: {
    title: string;
    description?: string;
    priority: TaskPriority;
    dueDate?: Date;
    assignedToId: string;
    createdById: string;
    businessId?: string;
    locationName?: string;
    locationLink?: string;
  }) {
    return prisma.task.create({
      data: {
        title: data.title,
        description: data.description,
        priority: data.priority,
        dueDate: data.dueDate,
        assignedToId: data.assignedToId,
        createdById: data.createdById,
        locationName: data.locationName,
        locationLink: data.locationLink,
      },
      include: {
        assignedTo: true,
        createdBy: true,
      },
    });
  }

  async updateTask(
    id: string,
    data: {
      title?: string;
      description?: string;
      status?: TaskStatus;
      priority?: TaskPriority;
      dueDate?: Date;
      assignedToId?: string;
      locationName?: string;
      locationLink?: string;
    }
  ) {
    return prisma.task.update({
      where: { id },
      data,
      include: {
        assignedTo: true,
        createdBy: true,
      },
    });
  }

  async addComment(taskId: string, userId: string, comment: string) {
    return prisma.taskComment.create({
      data: {
        taskId,
        userId,
        comment,
      },
      include: {
        user: {
          select: { id: true, firstName: true, lastName: true },
        },
      },
    });
  }

  async getTasks(filters: {
    businessId?: string;
    status?: TaskStatus;
    priority?: TaskPriority;
    assignedToId?: string;
    createdById?: string;
  }) {
    const where: any = {};
    if (filters.status) where.status = filters.status;
    if (filters.priority) where.priority = filters.priority;
    if (filters.assignedToId) where.assignedToId = filters.assignedToId;
    if (filters.createdById) where.createdById = filters.createdById;

    return prisma.task.findMany({
      where,
      include: {
        assignedTo: {
          select: { id: true, firstName: true, lastName: true },
        },
        createdBy: {
          select: { id: true, firstName: true, lastName: true },
        },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async deleteTask(id: string) {
    return prisma.task.delete({
      where: { id },
    });
  }
}
