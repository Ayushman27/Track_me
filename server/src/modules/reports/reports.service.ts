import { ReportsRepository } from './reports.repository';
import { AppError } from '../../utils/AppError';
import { AuditService } from '../audit/audit.service';
import { ReportStatus, NotificationType } from '@prisma/client';
import { NotificationsService } from '../notifications/notifications.service';
import prisma from '../../config/db';

export class ReportsService {
  private reportsRepository = new ReportsRepository();

  async createReport(
    data: {
      employeeId: string;
      summary: string;
      tasksCompleted?: string;
      planForTomorrow?: string;
      challenges?: string;
      reportDate?: string | Date;
      attachments?: { fileUrl: string; fileName: string; fileType?: string }[];
    },
    creatorId: string
  ) {
    const reportDate = data.reportDate ? new Date(data.reportDate) : new Date();

    const report = await this.reportsRepository.createReport({
      employeeId: data.employeeId,
      summary: data.summary,
      tasksCompleted: data.tasksCompleted,
      planForTomorrow: data.planForTomorrow,
      challenges: data.challenges,
      reportDate,
      status: ReportStatus.SUBMITTED,
      attachments: data.attachments,
    });

    await AuditService.logEvent({
      userId: creatorId,
      action: 'SUBMIT_DAILY_REPORT',
      details: `Submitted daily report ${report.id} for date ${reportDate.toISOString()}`,
    });

    try {
      const admins = await prisma.user.findMany({
        where: { role: { name: 'ADMIN' }, isActive: true },
        select: { id: true },
      });

      const recipientIds = Array.from(new Set([...admins.map(a => a.id)]));

      for (const id of recipientIds) {
        if (id !== creatorId) {
          await NotificationsService.createNotification(
            id,
            'New Daily Report Submitted',
            `A new daily report has been submitted.`,
            NotificationType.REPORT
          ).catch(() => {});
        }
      }
    } catch (_) {}

    return report;
  }

  async getReportById(id: string) {
    const report = await this.reportsRepository.findById(id);
    if (!report) {
      throw new AppError('Daily report not found.', 404);
    }
    return report;
  }

  async updateReport(
    id: string,
    data: {
      summary?: string;
      tasksCompleted?: string;
      planForTomorrow?: string;
      challenges?: string;
      status?: ReportStatus;
      rejectionReason?: string;
    },
    userId: string
  ) {
    const existing = await this.reportsRepository.findById(id);
    if (!existing) {
      throw new AppError('Daily report not found.', 404);
    }

    const updated = await this.reportsRepository.updateReport(id, data);

    await AuditService.logEvent({
      userId,
      action: 'UPDATE_DAILY_REPORT',
      details: `Updated daily report ${id}`,
    });

    return updated;
  }

  async getAllReports(filters: {
    businessId?: string;
    employeeId?: string;
    status?: ReportStatus;
    startDateStr?: string;
    endDateStr?: string;
    limitStr?: string;
    offsetStr?: string;
  }) {
    const startDate = filters.startDateStr ? new Date(filters.startDateStr) : undefined;
    const endDate = filters.endDateStr ? new Date(filters.endDateStr) : undefined;
    const limit = filters.limitStr ? parseInt(filters.limitStr, 10) : 20;
    const offset = filters.offsetStr ? parseInt(filters.offsetStr, 10) : 0;

    return this.reportsRepository.findAllReports({
      businessId: filters.businessId,
      employeeId: filters.employeeId,
      status: filters.status,
      startDate,
      endDate,
      limit,
      offset,
    });
  }

  async getStatistics(businessId?: string) {
    return this.reportsRepository.getStatistics(businessId);
  }
}
