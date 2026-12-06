import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { UsersService } from './users.service';
import { sendResponse } from '../../utils/response';
import { RoleName } from '@prisma/client';

export class UsersController {
  private usersService = new UsersService();

  createUser = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const creatorId = req.user!.userId;
      const { phoneNumber, firstName, lastName, email, password, roleName, managerId, department, designation, primaryLocation } = req.body;

      const newUser = await this.usersService.createUser(
        {
          phoneNumber,
          firstName,
          lastName,
          email,
          password,
          roleName,
          managerId,
          department,
          designation,
          primaryLocation,
        },
        creatorId
      );

      sendResponse(res, 201, true, 'User created successfully', newUser);
    } catch (error) {
      next(error);
    }
  };

  getUser = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const user = await this.usersService.getUserById(id);
      sendResponse(res, 200, true, 'User retrieved successfully', user);
    } catch (error) {
      next(error);
    }
  };

  updateUser = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const updaterId = req.user!.userId;

      const updatedUser = await this.usersService.updateUser(id, req.body, updaterId);
      sendResponse(res, 200, true, 'User updated successfully', updatedUser);
    } catch (error) {
      next(error);
    }
  };

  deleteUser = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const deleterId = req.user!.userId;

      const result = await this.usersService.deleteUser(id, deleterId);
      sendResponse(res, 200, true, result.message);
    } catch (error) {
      next(error);
    }
  };

  restoreUser = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const restorerId = req.user!.userId;

      const restoredUser = await this.usersService.restoreUser(id, restorerId);
      sendResponse(res, 200, true, 'User restored successfully', restoredUser);
    } catch (error) {
      next(error);
    }
  };

  getAllUsers = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const filters = req.query as {
        roleName?: RoleName;
        managerId?: string;
        department?: string;
        search?: string;
        page?: string;
        limit?: string;
      };
      const users = await this.usersService.getAllUsers(filters);
      sendResponse(res, 200, true, 'Users retrieved successfully', users);
    } catch (error) {
      next(error);
    }
  };

  updateProfile = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const userId = req.user!.userId;
      const updatedUser = await this.usersService.updateUser(userId, req.body, userId);
      sendResponse(res, 200, true, 'Profile updated successfully', updatedUser);
    } catch (error) {
      next(error);
    }
  };
}
