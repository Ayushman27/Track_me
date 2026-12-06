import { Response, NextFunction } from 'express';
import { AttendanceService } from './attendance.service';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { sendResponse } from '../../utils/response';
import { RoleName } from '@prisma/client';

export class AttendanceController {
  private attendanceService = new AttendanceService();

  checkIn = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { userId, businessId } = req.user!;
      const { checkInLatitude, checkInLongitude, checkInSelfieUrl, remarks } = req.body;

      const attendance = await this.attendanceService.checkIn({
        employeeId: userId,
        businessId,
        checkInLatitude,
        checkInLongitude,
        checkInSelfieUrl,
        remarks,
      });

      sendResponse(res, 201, true, 'Clocked in successfully', attendance);
    } catch (error) {
      next(error);
    }
  };

  checkOut = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { userId } = req.user!;
      const { checkOutLatitude, checkOutLongitude, checkOutSelfieUrl, remarks } = req.body;

      const attendance = await this.attendanceService.checkOut({
        employeeId: userId,
        checkOutLatitude,
        checkOutLongitude,
        checkOutSelfieUrl,
        remarks,
      });

      sendResponse(res, 200, true, 'Clocked out successfully', attendance);
    } catch (error) {
      next(error);
    }
  };

  getTodayStatus = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { userId } = req.user!;
      const status = await this.attendanceService.getTodayStatus(userId);
      sendResponse(res, 200, true, 'Today\'s status retrieved successfully', status);
    } catch (error) {
      next(error);
    }
  };

  getHistory = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { role, userId } = req.user!;
      const query = req.query as { employeeId?: string; startDate?: string; endDate?: string };

      let targetUserId = query.employeeId || userId;
      if (role === RoleName.EMPLOYEE || role === RoleName.MANAGER) {
        targetUserId = userId;
      }

      const history = await this.attendanceService.getEmployeeHistory(targetUserId, query.startDate, query.endDate);
      sendResponse(res, 200, true, 'Attendance history retrieved successfully', history);
    } catch (error) {
      next(error);
    }
  };

  getOverview = async (_req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const overview = await this.attendanceService.getOverview();
      sendResponse(res, 200, true, 'Attendance overview retrieved successfully', overview);
    } catch (error) {
      next(error);
    }
  };

  getEmployeeAttendanceList = async (_req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const list = await this.attendanceService.getTodayEmployeesAttendance();
      sendResponse(res, 200, true, 'Employee attendance list retrieved successfully', list);
    } catch (error) {
      next(error);
    }
  };
}
