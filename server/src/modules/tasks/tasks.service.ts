import { TasksRepository } from './tasks.repository';
import { AppError } from '../../utils/AppError';
import { TaskStatus, TaskPriority, RoleName, NotificationType } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { NotificationsService } from '../notifications/notifications.service';
import { AttendanceService } from '../attendance/attendance.service';

async function resolveAndEnrichLocation(locationName?: string, locationLink?: string) {
  let name = locationName ? locationName.trim() : '';
  let link = locationLink ? locationLink.trim() : '';

  return { name, link };
}

export class TasksService {
  private tasksRepository = new TasksRepository();

  async createTask(
    data: {
      title: string;
      description?: string;
      priority: TaskPriority;
      dueDate?: string;
      assignedToId: string;
      locationName?: string;
      locationLink?: string;
    },
    createdById: string,
    _businessId?: string
  ) {
    const dueDate = data.dueDate ? new Date(data.dueDate) : undefined;
    const resolved = await resolveAndEnrichLocation(data.locationName, data.locationLink);

    const task = await this.tasksRepository.createTask({
      ...data,
      dueDate,
      locationName: resolved.name || data.locationName,
      locationLink: resolved.link || data.locationLink,
      createdById,
    });

    await AuditService.logEvent({
      userId: createdById,
      action: 'CREATE_TASK',
      details: `Created task ${task.id} assigned to ${data.assignedToId}`,
    });

    try {
      await NotificationsService.createNotification(
        data.assignedToId,
        'New Task Assigned',
        `You have been assigned a new task: "${task.title}". Priority: ${task.priority}.`,
        NotificationType.TASK
      ).catch(() => {});
    } catch (_) {}

    return task;
  }

  async updateTask(
    id: string,
    data: {
      title?: string;
      description?: string;
      status?: TaskStatus;
      priority?: TaskPriority;
      dueDate?: string;
      assignedToId?: string;
      locationName?: string;
      locationLink?: string;
    },
    userId: string,
    userRole: string,
    _businessId?: string
  ) {
    const task = await this.tasksRepository.findById(id);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }

    if (userRole === RoleName.EMPLOYEE || userRole === RoleName.MANAGER) {
      if (task.assignedToId !== userId) {
        throw new AppError('You are not authorized to update this task.', 403);
      }
      if (data.title || data.description || data.priority || data.dueDate || data.assignedToId) {
        throw new AppError('Employees can only update the task status.', 403);
      }
    }

    const dueDate = data.dueDate ? new Date(data.dueDate) : undefined;
    const resolved = await resolveAndEnrichLocation(
      data.locationName !== undefined ? data.locationName : task.locationName || undefined,
      data.locationLink !== undefined ? data.locationLink : task.locationLink || undefined
    );

    const updated = await this.tasksRepository.updateTask(id, {
      title: data.title,
      description: data.description,
      status: data.status,
      priority: data.priority,
      dueDate,
      assignedToId: data.assignedToId,
      locationName: resolved.name,
      locationLink: resolved.link,
    });

    await AuditService.logEvent({
      userId,
      action: 'UPDATE_TASK',
      details: `Updated task ${id}`,
    });

    return updated;
  }

  async approveTask(id: string, userId: string, _businessId?: string) {
    const task = await this.tasksRepository.findById(id);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }

    const updated = await this.tasksRepository.updateTask(id, {
      status: TaskStatus.APPROVED,
    });

    await AuditService.logEvent({
      userId,
      action: 'APPROVE_TASK',
      details: `Approved task ${id}`,
    });

    return updated;
  }

  async rejectTask(id: string, userId: string, _businessId?: string) {
    const task = await this.tasksRepository.findById(id);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }

    const updated = await this.tasksRepository.updateTask(id, {
      status: TaskStatus.REJECTED,
    });

    await AuditService.logEvent({
      userId,
      action: 'REJECT_TASK',
      details: `Rejected task ${id}`,
    });

    try {
      await NotificationsService.createNotification(
        task.createdById,
        'Task Rejected',
        `Employee has rejected the task: "${task.title}".`,
        NotificationType.TASK
      ).catch(() => {});
    } catch (_) {}

    return updated;
  }

  async addComment(taskId: string, userId: string, content: string) {
    const task = await this.tasksRepository.findById(taskId);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }

    const comment = await this.tasksRepository.addComment(taskId, userId, content);

    await AuditService.logEvent({
      userId,
      action: 'ADD_TASK_COMMENT',
      details: `Added comment to task ${taskId}`,
    });

    return comment;
  }

  async getTasks(filters: { businessId?: string; status?: TaskStatus; priority?: TaskPriority; assignedToId?: string; createdById?: string }) {
    return this.tasksRepository.getTasks(filters);
  }

  async getTaskById(id: string, _businessId?: string) {
    const task = await this.tasksRepository.findById(id);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }
    return task;
  }

  async updateTaskStatus(id: string, status: TaskStatus, userId: string, userRole: string, _businessId?: string) {
    const task = await this.tasksRepository.findById(id);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }
    if (userRole === RoleName.EMPLOYEE || userRole === RoleName.MANAGER) {
      if (task.assignedToId !== userId) {
        throw new AppError('You are not authorized to update this task.', 403);
      }
      if (status === TaskStatus.IN_PROGRESS || status === TaskStatus.COMPLETED) {
        const attendanceService = new AttendanceService();
        const todayStatus = await attendanceService.getTodayStatus(userId);
        if (!todayStatus.clockedIn || todayStatus.clockedOut) {
          throw new AppError('You are not clocked in yet. Please do clock in first to accept or start tasks.', 400);
        }
      }
    }

    const updated = await this.tasksRepository.updateTask(id, { status });

    await AuditService.logEvent({
      userId,
      action: 'UPDATE_TASK_STATUS',
      details: `Updated task status of ${id} to ${status}`,
    });

    return updated;
  }

  async deleteTask(id: string, userId: string, _businessId?: string) {
    const task = await this.tasksRepository.findById(id);
    if (!task) {
      throw new AppError('Task not found.', 404);
    }

    await this.tasksRepository.deleteTask(id);

    await AuditService.logEvent({
      userId,
      action: 'DELETE_TASK',
      details: `Deleted task ${id}`,
    });
  }

  async searchLocations(_query: string) {
    return [];
  }
}
