import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { DashboardService } from './dashboard.service';
import { sendResponse } from '../../utils/response';

export class DashboardController {
  private dashboardService = new DashboardService();

  getEmployeeDashboard = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const employeeId = req.user!.userId;
      const data = await this.dashboardService.getEmployeeDashboard(employeeId);
      sendResponse(res, 200, true, 'Employee dashboard data retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };

  getAdminDashboard = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const adminId = req.user!.userId;
      const businessId = req.user!.businessId;
      const data = await this.dashboardService.getAdminDashboard(adminId, businessId);
      sendResponse(res, 200, true, 'Admin dashboard data retrieved successfully', data);
    } catch (error) {
      next(error);
    }
  };
}
