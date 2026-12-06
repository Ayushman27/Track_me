import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { AnalyticsService } from './analytics.service';
import { sendResponse } from '../../utils/response';

export class AnalyticsController {
  private analyticsService = new AnalyticsService();

  getDashboardAnalytics = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const data = await this.analyticsService.getDashboardAnalytics(businessId);
      sendResponse(res, 200, true, 'Dashboard analytics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  getAttendanceAnalytics = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const { startDate, endDate } = req.query as { startDate?: string; endDate?: string };
      const data = await this.analyticsService.getAttendanceAnalytics(startDate, endDate, businessId);
      sendResponse(res, 200, true, 'Attendance analytics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  getTasksAnalytics = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const data = await this.analyticsService.getTasksAnalytics(businessId);
      sendResponse(res, 200, true, 'Tasks analytics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  getReportsAnalytics = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const data = await this.analyticsService.getReportsAnalytics(businessId);
      sendResponse(res, 200, true, 'Reports analytics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  getProductivityAnalytics = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const data = await this.analyticsService.getProductivityAnalytics(businessId);
      sendResponse(res, 200, true, 'Productivity analytics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  getPersonalProductivity = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const queryUserId = req.query.userId as string;
      const requesterRole = req.user!.role;
      const requesterId = req.user!.userId;

      let targetUserId = requesterId;
      if (
        queryUserId &&
        queryUserId !== 'undefined' &&
        queryUserId !== 'null' &&
        queryUserId.trim() !== '' &&
        (requesterRole === 'ADMIN' || requesterRole === 'MANAGER')
      ) {
        targetUserId = queryUserId.trim();
      }

      if (!targetUserId) {
        targetUserId = requesterId;
      }

      const data = await this.analyticsService.getPersonalProductivity(targetUserId);
      sendResponse(res, 200, true, 'Productivity analytics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  // Keep backward compatibility for getAnalytics endpoint in admin routes if needed
  getAnalytics = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const data = await this.analyticsService.getAdminAnalyticsFull(businessId);
      sendResponse(res, 200, true, 'Analytics metrics retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };
}
