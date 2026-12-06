import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { TasksService } from './tasks.service';
import { sendResponse } from '../../utils/response';
import { RoleName, TaskStatus, TaskPriority } from '@prisma/client';

export class TasksController {
  private tasksService = new TasksService();

  createTask = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const creatorId = req.user!.userId;
      const businessId = req.user!.businessId;
      const task = await this.tasksService.createTask(req.body, creatorId, businessId);
      sendResponse(res, 201, true, 'Task created successfully', task);
    } catch (error) {
      next(error);
    }
  };

  updateTask = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const { userId, role, businessId } = req.user!;
      const task = await this.tasksService.updateTask(id, req.body, userId, role, businessId);
      sendResponse(res, 200, true, 'Task updated successfully', task);
    } catch (error) {
      next(error);
    }
  };

  approveTask = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const { userId, businessId } = req.user!;
      const task = await this.tasksService.approveTask(id, userId, businessId);
      sendResponse(res, 200, true, 'Task approved successfully', task);
    } catch (error) {
      next(error);
    }
  };

  rejectTask = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const { userId, businessId } = req.user!;
      const task = await this.tasksService.rejectTask(id, userId, businessId);
      sendResponse(res, 200, true, 'Task rejected successfully', task);
    } catch (error) {
      next(error);
    }
  };

  addComment = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const { userId } = req.user!;
      const { content } = req.body;
      const comment = await this.tasksService.addComment(id, userId, content);
      sendResponse(res, 201, true, 'Comment added successfully', comment);
    } catch (error) {
      next(error);
    }
  };

  getTask = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const businessId = req.user!.businessId;
      const task = await this.tasksService.getTaskById(id, businessId);
      sendResponse(res, 200, true, 'Task retrieved successfully', task);
    } catch (error) {
      next(error);
    }
  };

  getTasks = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { role, userId, businessId } = req.user!;
      const query = req.query as { status?: TaskStatus; priority?: TaskPriority; assignedToId?: string; createdById?: string };

      // Employees can only view tasks assigned to them (within their business)
      if (role === RoleName.EMPLOYEE || role === RoleName.MANAGER) {
        query.assignedToId = userId;
      }

      const tasks = await this.tasksService.getTasks({ ...query, businessId });
      sendResponse(res, 200, true, 'Tasks retrieved successfully', tasks);
    } catch (error) {
      next(error);
    }
  };

  updateTaskStatus = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const { status } = req.body;
      const { userId, role, businessId } = req.user!;
      const task = await this.tasksService.updateTaskStatus(id, status, userId, role, businessId);
      sendResponse(res, 200, true, 'Task status updated successfully', task);
    } catch (error) {
      next(error);
    }
  };

  deleteTask = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const { userId, businessId } = req.user!;
      await this.tasksService.deleteTask(id, userId, businessId);
      sendResponse(res, 200, true, 'Task deleted successfully', null);
    } catch (error) {
      next(error);
    }
  };

  searchLocations = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const query = req.query.q as string;
      const results = await this.tasksService.searchLocations(query);
      sendResponse(res, 200, true, 'Location suggestions retrieved successfully', results);
    } catch (error) {
      next(error);
    }
  };
}
