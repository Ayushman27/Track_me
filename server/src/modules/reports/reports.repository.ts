import prisma from '../../config/db';
import { ReportStatus } from '@prisma/client';

export class ReportsRepository {
  async findById(id: string) {
    return prisma.dailyReport.findUnique({
      where: { id },
      include: {
        employee: {
          select: { id: true, firstName: true, lastName: true, phoneNumber: true },
        },
        approvedBy: {
          select: { id: true, firstName: true, lastName: true, phoneNumber: true },
        },
        attachments: true,
      },
    });
  }

  async createReport(data: {
    employeeId: string;
    businessId?: string;
    summary: string;
    tasksCompleted?: string;
    planForTomorrow?: string;
    challenges?: string;
    reportDate: Date;
    status?: ReportStatus;
    attachments?: { fileUrl: string; fileName: string; fileType?: string }[];
  }) {
    const status = data.status ?? ReportStatus.SUBMITTED;
    
    return prisma.dailyReport.create({
      data: {
        employeeId: data.employeeId,
        summary: data.summary,
        tasksCompleted: data.tasksCompleted,
        planForTomorrow: data.planForTomorrow,
        challenges: data.challenges,
        reportDate: data.reportDate,
        status,
        attachments: data.attachments
          ? {
              createMany: {
                data: data.attachments,
              },
            }
          : undefined,
      },
      include: {
        employee: {
          select: { id: true, firstName: true, lastName: true },
        },
        attachments: true,
      },
    });
  }

  async updateReport(
    id: string,
    data: {
      summary?: string;
      tasksCompleted?: string;
      planForTomorrow?: string;
      challenges?: string;
      status?: ReportStatus;
      approvedById?: string;
      rejectionReason?: string;
    }
  ) {
    return prisma.dailyReport.update({
      where: { id },
      data,
      include: {
        employee: {
          select: { id: true, firstName: true, lastName: true },
        },
        approvedBy: {
          select: { id: true, firstName: true, lastName: true },
        },
        attachments: true,
      },
    });
  }

  async findAllReports(filters: {
    businessId?: string;
    employeeId?: string;
    status?: ReportStatus;
    startDate?: Date;
    endDate?: Date;
    limit?: number;
    offset?: number;
  }) {
    const where: any = {};
    if (filters.employeeId) where.employeeId = filters.employeeId;
    if (filters.status) where.status = filters.status;
    if (filters.startDate || filters.endDate) {
      where.reportDate = {};
      if (filters.startDate) where.reportDate.gte = filters.startDate;
      if (filters.endDate) where.reportDate.lte = filters.endDate;
    }

    const [total, reports] = await prisma.$transaction([
      prisma.dailyReport.count({ where }),
      prisma.dailyReport.findMany({
        where,
        include: {
          employee: {
            select: { id: true, firstName: true, lastName: true },
          },
          approvedBy: {
            select: { id: true, firstName: true, lastName: true },
          },
          attachments: true,
        },
        orderBy: { reportDate: 'desc' },
        take: filters.limit,
        skip: filters.offset,
      }),
    ]);

    return { total, reports };
  }

  async deleteReport(id: string) {
    return prisma.dailyReport.delete({
      where: { id },
    });
  }

  async getStatistics(_businessId?: string) {
    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
    const endOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999);

    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0);
    const endOfMonth = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999);

    const [pending, approved, rejected, submittedToday, thisMonth] = await prisma.$transaction([
      prisma.dailyReport.count({ where: { status: ReportStatus.SUBMITTED } }),
      prisma.dailyReport.count({ where: { status: ReportStatus.APPROVED } }),
      prisma.dailyReport.count({ where: { status: ReportStatus.REJECTED } }),
      prisma.dailyReport.count({
        where: {
          status: ReportStatus.SUBMITTED,
          reportDate: { gte: startOfToday, lte: endOfToday },
        },
      }),
      prisma.dailyReport.count({
        where: {
          reportDate: { gte: startOfMonth, lte: endOfMonth },
        },
      }),
    ]);

    return {
      pendingReports: pending,
      approved,
      rejected,
      submittedToday,
      reportsThisMonth: thisMonth,
    };
  }
}
