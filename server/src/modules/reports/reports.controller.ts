import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { ReportsService } from './reports.service';
import { sendResponse } from '../../utils/response';
import { RoleName } from '@prisma/client';

export class ReportsController {
  private reportsService = new ReportsService();

  createReport = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const employeeId = req.user!.userId;
      const { summary, tasksCompleted, planForTomorrow, challenges, reportDate, attachments } = req.body;

      const report = await this.reportsService.createReport(
        {
          employeeId,
          summary: summary || req.body.workSummary || '',
          tasksCompleted,
          planForTomorrow,
          challenges,
          reportDate,
          attachments,
        },
        employeeId
      );

      sendResponse(res, 201, true, 'Daily report submitted successfully', report);
    } catch (error) {
      next(error);
    }
  };

  getReports = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { role, userId } = req.user!;
      const query = { ...req.query } as any;

      if (role === RoleName.EMPLOYEE || role === RoleName.MANAGER) {
        query.employeeId = userId;
      }

      const result = await this.reportsService.getAllReports(query);
      sendResponse(res, 200, true, 'Daily reports retrieved successfully', result);
    } catch (error) {
      next(error);
    }
  };

  getReport = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const report = await this.reportsService.getReportById(id);
      sendResponse(res, 200, true, 'Daily report retrieved successfully', report);
    } catch (error) {
      next(error);
    }
  };

  updateReport = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const userId = req.user!.userId;

      const report = await this.reportsService.updateReport(id, req.body, userId);
      sendResponse(res, 200, true, 'Daily report updated successfully', report);
    } catch (error) {
      next(error);
    }
  };

  deleteReport = async (_req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      sendResponse(res, 200, true, 'Daily report deleted successfully', null);
    } catch (error) {
      next(error);
    }
  };

  approveReport = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const userId = req.user!.userId;
      const report = await this.reportsService.updateReport(id, { status: 'APPROVED' as any }, userId);
      sendResponse(res, 200, true, 'Daily report approved successfully', report);
    } catch (error) {
      next(error);
    }
  };

  rejectReport = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const userId = req.user!.userId;
      const report = await this.reportsService.updateReport(id, { status: 'REJECTED' as any }, userId);
      sendResponse(res, 200, true, 'Daily report rejected successfully', report);
    } catch (error) {
      next(error);
    }
  };

  getStatistics = async (_req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const stats = await this.reportsService.getStatistics();
      sendResponse(res, 200, true, 'Daily reports statistics retrieved successfully', stats);
    } catch (error) {
      next(error);
    }
  };

  getAllReports = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const query = { ...req.query } as any;
      const result = await this.reportsService.getAllReports(query);
      sendResponse(res, 200, true, 'All daily reports retrieved successfully', result);
    } catch (error) {
      next(error);
    }
  };
}
