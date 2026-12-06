import prisma from '../../config/db';
import { AttendanceStatus, TaskStatus } from '@prisma/client';

export class AnalyticsRepository {
  async getDashboardAnalytics(_businessId?: string) {
    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
    const endOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999);

    const totalEmployees = await prisma.user.count({
      where: { deletedAt: null },
    });

    const [presentCount, lateCount, totalTasks, completedTasks, averageHoursResult] = await prisma.$transaction([
      prisma.attendance.count({
        where: {
          attendanceDate: { gte: startOfToday, lte: endOfToday },
          attendanceStatus: { in: [AttendanceStatus.PRESENT, AttendanceStatus.HALF_DAY] },
          employee: { deletedAt: null },
        },
      }),
      prisma.attendance.count({
        where: {
          attendanceDate: { gte: startOfToday, lte: endOfToday },
          attendanceStatus: AttendanceStatus.LATE,
          employee: { deletedAt: null },
        },
      }),
      prisma.task.count({
        where: {
          assignedTo: { deletedAt: null },
        }
      }),
      prisma.task.count({
        where: {
          status: { in: [TaskStatus.COMPLETED, TaskStatus.APPROVED] },
          assignedTo: { deletedAt: null },
        }
      }),
      prisma.attendance.aggregate({
        _avg: { workingMinutes: true },
        where: {
          employee: { deletedAt: null },
        }
      }),
    ]);

    const presentTotal = presentCount + lateCount;
    const attendanceRate = totalEmployees > 0 ? (presentTotal / totalEmployees) * 100 : 0;
    const taskCompletionRate = totalTasks > 0 ? (completedTasks / totalTasks) * 100 : 0;
    const avgMins = averageHoursResult._avg?.workingMinutes || 0;
    const averageWorkingHours = Number((avgMins / 60).toFixed(1));

    return {
      attendanceRate: Number(attendanceRate.toFixed(1)),
      taskCompletionRate: Number(taskCompletionRate.toFixed(1)),
      averageWorkingHours,
      totalEmployees,
    };
  }

  async getAttendanceAnalytics(params: { businessId?: string; startDate: Date; endDate: Date }) {
    const { startDate, endDate } = params;

    const attendances = await prisma.attendance.findMany({
      where: {
        attendanceDate: { gte: startDate, lte: endDate },
        employee: { deletedAt: null },
      },
      include: {
        employee: { select: { id: true, firstName: true, lastName: true, department: true } },
      },
    });

    return attendances;
  }

  async getTaskAnalytics(params: { businessId?: string; startDate: Date; endDate: Date }) {
    const { startDate, endDate } = params;

    const tasks = await prisma.task.findMany({
      where: {
        createdAt: { gte: startDate, lte: endDate },
        assignedTo: { deletedAt: null },
      },
      include: {
        assignedTo: { select: { id: true, firstName: true, lastName: true, department: true } },
      },
    });

    return tasks;
  }

  async getReportAnalytics(params: { businessId?: string; startDate: Date; endDate: Date }) {
    const { startDate, endDate } = params;

    const reports = await prisma.dailyReport.findMany({
      where: {
        reportDate: { gte: startDate, lte: endDate },
        employee: { deletedAt: null },
      },
      include: {
        employee: { select: { id: true, firstName: true, lastName: true, department: true } },
      },
    });

    return reports;
  }

  async getEmployeePerformanceAnalytics(params: { businessId?: string; employeeId: string; startDate: Date; endDate: Date }) {
    const { employeeId, startDate, endDate } = params;

    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
    const endOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999);

    const sevenDaysAgo = new Date(now);
    sevenDaysAgo.setDate(now.getDate() - 6);
    sevenDaysAgo.setHours(0, 0, 0, 0);

    const [attendances, tasks, reports, todayAttendance] = await prisma.$transaction([
      prisma.attendance.findMany({
        where: {
          employeeId,
          attendanceDate: { gte: startDate, lte: endDate },
        },
        orderBy: { attendanceDate: 'asc' },
      }),
      prisma.task.findMany({
        where: {
          assignedToId: employeeId,
          createdAt: { gte: startDate, lte: endDate },
        },
      }),
      prisma.dailyReport.findMany({
        where: {
          employeeId,
          reportDate: { gte: startDate, lte: endDate },
        },
      }),
      prisma.attendance.findFirst({
        where: {
          employeeId,
          OR: [
            { attendanceDate: { gte: startOfToday, lte: endOfToday } },
            { checkInTime: { gte: startOfToday, lte: endOfToday } },
          ],
        },
        orderBy: { checkInTime: 'desc' },
      }),
    ]);

    // Calculate today working hours
    let todayWorkingHours = 0;
    if (todayAttendance && todayAttendance.checkInTime) {
      if (todayAttendance.checkOutTime) {
        const diffMs = new Date(todayAttendance.checkOutTime).getTime() - new Date(todayAttendance.checkInTime).getTime();
        todayWorkingHours = Number((diffMs / (1000 * 60 * 60)).toFixed(2));
      } else {
        const diffMs = now.getTime() - new Date(todayAttendance.checkInTime).getTime();
        todayWorkingHours = Number((diffMs / (1000 * 60 * 60)).toFixed(2));
      }
    } else if (todayAttendance && todayAttendance.workingMinutes > 0) {
      todayWorkingHours = Number((todayAttendance.workingMinutes / 60).toFixed(2));
    }

    const todayScore = Math.min(100, Math.round((todayWorkingHours / 8) * 100));

    const totalTasks = tasks.length;
    const completedTasks = tasks.filter(t => t.status === TaskStatus.COMPLETED || t.status === TaskStatus.APPROVED).length;
    const taskCompletionRate = totalTasks > 0 ? Number(((completedTasks / totalTasks) * 100).toFixed(1)) : 100;

    const validAttendances = attendances.filter(a => a.attendanceStatus !== AttendanceStatus.ABSENT);
    const totalAttendanceDays = attendances.length;
    const attendanceRate = totalAttendanceDays > 0 ? Number(((validAttendances.length / totalAttendanceDays) * 100).toFixed(1)) : 100;

    const totalWorkingMins = attendances.reduce((acc, curr) => acc + (curr.workingMinutes || 0), 0);
    const activeDaysCount = attendances.filter(a => (a.workingMinutes || 0) > 0 || a.checkInTime).length || 1;
    const averageFocusHours = Number((totalWorkingMins / activeDaysCount / 60).toFixed(1)) || 0;

    const trend: number[] = [];
    for (let i = 0; i < 7; i++) {
      const d = new Date(sevenDaysAgo);
      d.setDate(sevenDaysAgo.getDate() + i);
      const dayStart = new Date(d.getFullYear(), d.getMonth(), d.getDate(), 0, 0, 0, 0);
      const dayEnd = new Date(d.getFullYear(), d.getMonth(), d.getDate(), 23, 59, 59, 999);

      const dayAtt = attendances.find(a => {
        const attDate = a.attendanceDate ? new Date(a.attendanceDate) : (a.checkInTime ? new Date(a.checkInTime) : null);
        return attDate && attDate >= dayStart && attDate <= dayEnd;
      });

      let dayMins = dayAtt?.workingMinutes || 0;
      if (dayMins === 0 && dayAtt?.checkInTime && dayAtt?.checkOutTime) {
        dayMins = Math.round((new Date(dayAtt.checkOutTime).getTime() - new Date(dayAtt.checkInTime).getTime()) / 60000);
      }
      const dayProd = Math.min(100, Math.round(((dayMins / 60) / 8) * 100));
      trend.push(dayProd);
    }

    const weeklyAvg = Math.round(trend.reduce((a, b) => a + b, 0) / 7);
    const monthlyAvg = Math.round(attendanceRate * 0.5 + taskCompletionRate * 0.5);

    return {
      today: todayScore,
      weekly: weeklyAvg,
      monthly: monthlyAvg,
      hoursWorked: todayWorkingHours,
      attendanceRate,
      trend,
      taskCompletionRate,
      averageFocusHours,
      attendances,
      tasks,
      reports,
    };
  }

  async getOverviewAnalytics(_businessId?: string) {
    const now = new Date();
    const sevenDaysAgo = new Date(now);
    sevenDaysAgo.setDate(now.getDate() - 7);

    const [employees, reports] = await prisma.$transaction([
      prisma.user.findMany({
        where: { deletedAt: null },
        select: {
          id: true,
          firstName: true,
          lastName: true,
          department: true,
          attendances: {
            where: { attendanceDate: { gte: sevenDaysAgo } },
          },
          assignedTasks: {
            where: { createdAt: { gte: sevenDaysAgo } },
          },
        },
      }),
      prisma.dailyReport.findMany({
        where: {
          reportDate: { gte: sevenDaysAgo },
          employee: { deletedAt: null },
        },
      }),
    ]);

    return { employees, reports };
  }
}
