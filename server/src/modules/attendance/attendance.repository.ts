import prisma from '../../config/db';
import { AttendanceStatus } from '@prisma/client';

export class AttendanceRepository {
  async findActiveAttendance(employeeId: string) {
    const today = new Date();
    const todayStart = new Date(today.getFullYear(), today.getMonth(), today.getDate(), 0, 0, 0, 0);
    const todayEnd = new Date(today.getFullYear(), today.getMonth(), today.getDate(), 23, 59, 59, 999);

    return prisma.attendance.findFirst({
      where: {
        employeeId,
        checkOutTime: null,
        attendanceDate: {
          gte: todayStart,
          lte: todayEnd,
        },
      },
      orderBy: {
        checkInTime: 'desc',
      },
    });
  }

  async findTodayAttendance(employeeId: string, todayStart: Date, todayEnd: Date) {
    return prisma.attendance.findFirst({
      where: {
        employeeId,
        attendanceDate: {
          gte: todayStart,
          lte: todayEnd,
        },
      },
      orderBy: {
        createdAt: 'desc',
      },
    });
  }

  async checkIn(data: {
    employeeId: string;
    businessId?: string;
    attendanceDate: Date;
    checkInTime: Date;
    checkInLatitude: Float64Array | number;
    checkInLongitude: Float64Array | number;
    checkInSelfieUrl: string;
    attendanceStatus: AttendanceStatus;
    remarks?: string;
  }) {
    return prisma.attendance.create({
      data: {
        employeeId: data.employeeId,
        attendanceDate: data.attendanceDate,
        checkInTime: data.checkInTime,
        checkInLatitude: Number(data.checkInLatitude),
        checkInLongitude: Number(data.checkInLongitude),
        checkInSelfieUrl: data.checkInSelfieUrl,
        attendanceStatus: data.attendanceStatus,
        remarks: data.remarks,
      },
    });
  }

  async checkOut(
    attendanceId: string,
    data: {
      checkOutTime: Date;
      checkOutLatitude: Float64Array | number;
      checkOutLongitude: Float64Array | number;
      checkOutSelfieUrl: string;
      workingMinutes: number;
      remarks?: string;
    }
  ) {
    return prisma.attendance.update({
      where: { id: attendanceId },
      data: {
        checkOutTime: data.checkOutTime,
        checkOutLatitude: Number(data.checkOutLatitude),
        checkOutLongitude: Number(data.checkOutLongitude),
        checkOutSelfieUrl: data.checkOutSelfieUrl,
        workingMinutes: data.workingMinutes,
        remarks: data.remarks,
      },
    });
  }

  async findHistoryByEmployee(employeeId: string, startDate?: Date, endDate?: Date) {
    const where: any = { employeeId };
    if (startDate || endDate) {
      where.attendanceDate = {};
      if (startDate) where.attendanceDate.gte = startDate;
      if (endDate) where.attendanceDate.lte = endDate;
    }

    return prisma.attendance.findMany({
      where,
      orderBy: { attendanceDate: 'desc' },
    });
  }

  async findAll(filters: {
    businessId?: string;
    employeeId?: string;
    startDate?: Date;
    endDate?: Date;
    attendanceStatus?: AttendanceStatus;
  }) {
    const where: any = {};
    if (filters.employeeId) where.employeeId = filters.employeeId;
    if (filters.attendanceStatus) where.attendanceStatus = filters.attendanceStatus;

    if (filters.startDate || filters.endDate) {
      where.attendanceDate = {};
      if (filters.startDate) where.attendanceDate.gte = filters.startDate;
      if (filters.endDate) where.attendanceDate.lte = filters.endDate;
    }

    const attendances = await prisma.attendance.findMany({
      where,
      include: {
        employee: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
            phoneNumber: true,
            department: true,
            designation: true,
          },
        },
      },
      orderBy: { attendanceDate: 'desc' },
    });

    const result: any[] = [];
    const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;

    for (const att of attendances) {
      const attDateIST = new Date(new Date(att.attendanceDate).getTime() + IST_OFFSET_MS);
      const year = attDateIST.getUTCFullYear();
      const month = attDateIST.getUTCMonth();
      const day = attDateIST.getUTCDate();

      const startOfDayIST = new Date(Date.UTC(year, month, day, 0, 0, 0, 0) - IST_OFFSET_MS);
      const endOfDayIST = new Date(Date.UTC(year, month, day, 23, 59, 59, 999) - IST_OFFSET_MS);

      const tasksForDay = await prisma.task.findMany({
        where: {
          assignedToId: att.employeeId,
          createdAt: { gte: startOfDayIST, lte: endOfDayIST },
        },
        select: { status: true }
      });

      const totalTasks = tasksForDay.length;
      const completedTasks = tasksForDay.filter(t => t.status === 'COMPLETED' || t.status === 'APPROVED').length;

      result.push({
        ...att,
        totalTasks,
        completedTasks,
      });
    }

    return result;
  }

  async getOverview(_businessId?: string, todayStart?: Date, todayEnd?: Date) {
    const start = todayStart || new Date();
    const end = todayEnd || new Date();

    const totalEmployees = await prisma.user.count({
      where: { deletedAt: null },
    });

    const todayAttendances = await prisma.attendance.findMany({
      where: {
        attendanceDate: {
          gte: start,
          lte: end,
        }
      },
      orderBy: { createdAt: 'desc' }
    });

    const uniqueAttendances = new Map<string, any>();
    for (const att of todayAttendances) {
      if (!uniqueAttendances.has(att.employeeId)) {
        uniqueAttendances.set(att.employeeId, att);
      }
    }
    const uniqueAttsList = Array.from(uniqueAttendances.values());

    const presentCount = uniqueAttsList.filter(a => a.attendanceStatus !== 'ABSENT').length;
    const lateCount = uniqueAttsList.filter(a => a.attendanceStatus === 'LATE').length;
    const absentCount = Math.max(0, totalEmployees - presentCount);

    return {
      totalEmployees,
      presentCount,
      lateCount,
      absentCount,
    };
  }

  async getTodayEmployeesAttendance(_businessId?: string, todayStart?: Date, todayEnd?: Date) {
    const start = todayStart || new Date();
    const end = todayEnd || new Date();

    const users = await prisma.user.findMany({
      where: { deletedAt: null },
      select: {
        id: true,
        firstName: true,
        lastName: true,
        phoneNumber: true,
        department: true,
        attendances: {
          where: {
            attendanceDate: {
              gte: start,
              lte: end,
            }
          },
          orderBy: { createdAt: 'desc' }
        }
      }
    });

    return users.map(emp => {
      const att = emp.attendances[0] || null;
      return {
        id: emp.id,
        firstName: emp.firstName,
        lastName: emp.lastName,
        phoneNumber: emp.phoneNumber,
        department: emp.department,
        status: att ? att.attendanceStatus : 'ABSENT',
        checkInTime: att ? att.checkInTime : null,
        checkOutTime: att ? att.checkOutTime : null,
      };
    });
  }
}
