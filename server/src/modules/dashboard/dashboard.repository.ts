import prisma from '../../config/db';
import { AttendanceStatus, TaskStatus, ReportStatus } from '@prisma/client';

export class DashboardRepository {
  async getEmployeeDashboardData(employeeId: string) {
    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
    const endOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999);
    
    const yesterday = new Date(now);
    yesterday.setDate(now.getDate() - 1);
    const startOfYesterday = new Date(yesterday.getFullYear(), yesterday.getMonth(), yesterday.getDate(), 0, 0, 0, 0);
    const endOfYesterday = new Date(yesterday.getFullYear(), yesterday.getMonth(), yesterday.getDate(), 23, 59, 59, 999);

    const sevenDaysAgo = new Date(now);
    sevenDaysAgo.setDate(now.getDate() - 7);
    const startOfSevenDaysAgo = new Date(sevenDaysAgo.getFullYear(), sevenDaysAgo.getMonth(), sevenDaysAgo.getDate(), 0, 0, 0, 0);

    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0);
    const endOfMonth = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999);

    const [
      todayAttendance,
      yesterdayAttendance,
      weeklyAttendances,
      monthlyAttendance,
      pendingTasksCount,
      inProgressTasksCount,
      completedTasksCount,
      overdueTasksCount,
      unreadNotificationsCount,
      todayReport,
      latestLocation,
      recentTasks,
      todayTasks,
    ] = await prisma.$transaction([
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
      prisma.attendance.findFirst({
        where: {
          employeeId,
          OR: [
            { attendanceDate: { gte: startOfYesterday, lte: endOfYesterday } },
            { checkInTime: { gte: startOfYesterday, lte: endOfYesterday } },
          ],
        },
        orderBy: { checkInTime: 'desc' },
      }),
      prisma.attendance.findMany({
        where: {
          employeeId,
          OR: [
            { attendanceDate: { gte: startOfSevenDaysAgo, lte: endOfToday } },
            { checkInTime: { gte: startOfSevenDaysAgo, lte: endOfToday } },
          ],
        },
      }),
      prisma.attendance.findMany({
        where: {
          employeeId,
          attendanceDate: { gte: startOfMonth, lte: endOfMonth },
        },
        select: {
          attendanceStatus: true,
        },
      }),
      prisma.task.count({
        where: {
          assignedToId: employeeId,
          status: TaskStatus.PENDING,
          dueDate: { gte: now },
        },
      }),
      prisma.task.count({
        where: {
          assignedToId: employeeId,
          status: TaskStatus.IN_PROGRESS,
          dueDate: { gte: now },
        },
      }),
      prisma.task.count({
        where: {
          assignedToId: employeeId,
          status: { in: [TaskStatus.COMPLETED, TaskStatus.APPROVED] },
        },
      }),
      prisma.task.count({
        where: {
          assignedToId: employeeId,
          status: { notIn: [TaskStatus.COMPLETED, TaskStatus.APPROVED] },
          dueDate: { lt: now },
        },
      }),
      prisma.notification.count({
        where: {
          userId: employeeId,
          isRead: false,
        },
      }),
      prisma.dailyReport.findFirst({
        where: {
          employeeId,
          reportDate: { gte: startOfToday, lte: endOfToday },
        },
        select: {
          status: true,
        },
      }),
      prisma.employeeLocation.findFirst({
        where: { employeeId },
        orderBy: { timestamp: 'desc' },
      }),
      prisma.task.findMany({
        where: { assignedToId: employeeId },
        take: 2,
        orderBy: { updatedAt: 'desc' },
        select: {
          id: true,
          title: true,
          status: true,
        },
      }),
      prisma.task.findMany({
        where: {
          assignedToId: employeeId,
          OR: [
            { createdAt: { gte: startOfToday, lte: endOfToday } },
            { updatedAt: { gte: startOfToday, lte: endOfToday } },
          ],
        },
        orderBy: { updatedAt: 'asc' },
        select: {
          id: true,
          title: true,
          status: true,
          updatedAt: true,
        },
      }),
    ]);

    const attendanceSummary = {
      present: 0,
      absent: 0,
      late: 0,
      halfDay: 0,
    };
    for (const record of monthlyAttendance) {
      if (record.attendanceStatus === AttendanceStatus.PRESENT) attendanceSummary.present++;
      else if (record.attendanceStatus === AttendanceStatus.ABSENT) attendanceSummary.absent++;
      else if (record.attendanceStatus === AttendanceStatus.LATE) attendanceSummary.late++;
      else if (record.attendanceStatus === AttendanceStatus.HALF_DAY) attendanceSummary.halfDay++;
    }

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

    let yesterdayWorkingHours = 0;
    if (yesterdayAttendance && yesterdayAttendance.checkInTime) {
      if (yesterdayAttendance.checkOutTime) {
        const diffMs = new Date(yesterdayAttendance.checkOutTime).getTime() - new Date(yesterdayAttendance.checkInTime).getTime();
        yesterdayWorkingHours = Number((diffMs / (1000 * 60 * 60)).toFixed(2));
      } else {
        yesterdayWorkingHours = Number((yesterdayAttendance.workingMinutes / 60).toFixed(2));
      }
    } else if (yesterdayAttendance && yesterdayAttendance.workingMinutes > 0) {
      yesterdayWorkingHours = Number((yesterdayAttendance.workingMinutes / 60).toFixed(2));
    }

    const totalWeeklyMins = weeklyAttendances.reduce((acc, curr) => {
      if (curr.workingMinutes > 0) return acc + curr.workingMinutes;
      if (curr.checkInTime && curr.checkOutTime) {
        return acc + Math.round((new Date(curr.checkOutTime).getTime() - new Date(curr.checkInTime).getTime()) / 60000);
      }
      return acc;
    }, 0);
    const avgWeekHours = Number((totalWeeklyMins / 7 / 60).toFixed(2));

    let percentageChange = 0;
    if (yesterdayWorkingHours > 0) {
      percentageChange = Number((((todayWorkingHours - yesterdayWorkingHours) / yesterdayWorkingHours) * 100).toFixed(1));
    } else if (todayWorkingHours > 0) {
      percentageChange = 100;
    }

    const workLogs = [];
    if (todayAttendance && todayAttendance.checkInTime) {
      workLogs.push({
        id: `clock-in-${todayAttendance.id}`,
        timestamp: todayAttendance.checkInTime,
        title: 'Clock In',
        description: todayAttendance.remarks || 'Clocked in for today\'s shift',
        type: 'CLOCK_IN',
      });
      if (todayAttendance.checkOutTime) {
        workLogs.push({
          id: `clock-out-${todayAttendance.id}`,
          timestamp: todayAttendance.checkOutTime,
          title: 'Clock Out',
          description: `Total active work: ${todayWorkingHours} hours`,
          type: 'CLOCK_OUT',
        });
      }
    }

    for (const task of todayTasks) {
      workLogs.push({
        id: `task-${task.id}-${task.updatedAt.getTime()}`,
        timestamp: task.updatedAt,
        title: task.status === TaskStatus.COMPLETED ? `Completed Task: ${task.title}` : `Started/Updated Task: ${task.title}`,
        description: `Status: ${task.status}`,
        type: task.status === TaskStatus.COMPLETED ? 'TASK_COMPLETED' : 'TASK_STARTED',
      });
    }

    workLogs.sort((a, b) => new Date(a.timestamp).getTime() - new Date(b.timestamp).getTime());

    return {
      attendanceSummary,
      todayWorkingHours,
      yesterdayWorkingHours,
      avgWeekHours,
      percentageChange,
      workLogs,
      pendingTasks: pendingTasksCount,
      inProgressTasks: inProgressTasksCount,
      completedTasks: completedTasksCount,
      overdueTasks: overdueTasksCount,
      recentTasks: recentTasks.map(t => ({
        id: t.id,
        title: t.title,
        isCompleted: t.status === TaskStatus.COMPLETED || t.status === TaskStatus.APPROVED,
      })),
      notificationCount: unreadNotificationsCount,
      todayReportStatus: todayReport ? todayReport.status : 'NOT_SUBMITTED',
      currentLocationStatus: latestLocation
        ? {
            latitude: latestLocation.latitude,
            longitude: latestLocation.longitude,
            accuracy: latestLocation.accuracy,
            batteryPercentage: latestLocation.batteryPercentage,
            networkStatus: latestLocation.networkStatus,
            timestamp: latestLocation.timestamp,
          }
        : null,
    };
  }

  async getAdminDashboardData(adminId: string, _businessId?: string) {
    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 0, 0, 0, 0);
    const endOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59, 999);

    const totalEmployees = await prisma.user.count({
      where: { deletedAt: null },
    });

    const [
      presentCount,
      lateCount,
      pendingTasksCount,
      inProgressTasksCount,
      completedTasksCount,
      overdueTasksCount,
      totalTasksCount,
      pendingReportsCount,
      totalReportsCount,
      unreadNotificationsCount,
      workingEmployeesCount,
      recentActivities,
    ] = await prisma.$transaction([
      prisma.attendance.count({
        where: {
          attendanceDate: { gte: startOfToday, lte: endOfToday },
          attendanceStatus: { in: [AttendanceStatus.PRESENT, AttendanceStatus.HALF_DAY] },
        },
      }),
      prisma.attendance.count({
        where: {
          attendanceDate: { gte: startOfToday, lte: endOfToday },
          attendanceStatus: AttendanceStatus.LATE,
        },
      }),
      prisma.task.count({
        where: {
          status: TaskStatus.PENDING,
          dueDate: { gte: now },
        },
      }),
      prisma.task.count({
        where: {
          status: TaskStatus.IN_PROGRESS,
          dueDate: { gte: now },
        },
      }),
      prisma.task.count({
        where: {
          status: { in: [TaskStatus.COMPLETED, TaskStatus.APPROVED] },
        },
      }),
      prisma.task.count({
        where: {
          status: { notIn: [TaskStatus.COMPLETED, TaskStatus.APPROVED] },
          dueDate: { lt: now },
        },
      }),
      prisma.task.count({}),
      prisma.dailyReport.count({
        where: {
          status: ReportStatus.SUBMITTED,
        },
      }),
      prisma.dailyReport.count({}),
      prisma.notification.count({
        where: {
          userId: adminId,
          isRead: false,
        },
      }),
      prisma.user.count({
        where: {
          deletedAt: null,
          attendances: {
            some: {
              attendanceDate: { gte: startOfToday, lte: endOfToday },
              attendanceStatus: { in: [AttendanceStatus.PRESENT, AttendanceStatus.HALF_DAY, AttendanceStatus.LATE] }
            }
          },
          assignedTasks: {
            some: {
              status: TaskStatus.IN_PROGRESS,
            },
          },
        },
      }),
      prisma.auditLog.findMany({
        take: 5,
        orderBy: { createdAt: 'desc' },
        include: {
          user: {
            select: {
              firstName: true,
              lastName: true,
            },
          },
        },
      }),
    ]);

    const workingTotal = workingEmployeesCount;
    const presentTotal = presentCount + lateCount;
    const computedAvailableCount = Math.max(0, presentTotal - workingTotal);
    const computedAbsentCount = Math.max(0, totalEmployees - presentTotal);

    const attendancePercentage = totalEmployees > 0
      ? Number(((presentTotal / totalEmployees) * 100).toFixed(2))
      : 0;

    return {
      presentEmployees: presentTotal,
      absentEmployees: computedAbsentCount,
      lateEmployees: lateCount,
      workingEmployees: workingTotal,
      availableEmployees: computedAvailableCount,
      pendingTasks: pendingTasksCount,
      inProgressTasks: inProgressTasksCount,
      completedTasks: completedTasksCount,
      overdueTasks: overdueTasksCount,
      totalTasks: totalTasksCount,
      pendingReports: pendingReportsCount,
      totalReports: totalReportsCount,
      todayAttendancePercentage: attendancePercentage,
      totalEmployees,
      unreadNotifications: unreadNotificationsCount,
      recentActivities: recentActivities.map((log: any) => ({
        id: log.id,
        user: log.user ? `${log.user.firstName || ''} ${log.user.lastName || ''}`.trim() || 'System' : 'System',
        userName: log.user ? `${log.user.firstName || ''} ${log.user.lastName || ''}`.trim() || 'System' : 'System',
        action: log.action,
        details: log.details || null,
        time: log.createdAt,
        timestamp: log.createdAt,
      })),
    };
  }
}
