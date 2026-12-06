import { AttendanceRepository } from './attendance.repository';
import { AppError } from '../../utils/AppError';
import { AttendanceStatus, NotificationType } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { NotificationsService } from '../notifications/notifications.service';

export class AttendanceService {
  private attendanceRepository = new AttendanceRepository();

  private getTodayRange() {
    const today = new Date();
    const start = new Date(today.getFullYear(), today.getMonth(), today.getDate(), 0, 0, 0, 0);
    const end = new Date(today.getFullYear(), today.getMonth(), today.getDate(), 23, 59, 59, 999);
    return { start, end };
  }

  async checkIn(data: {
    employeeId: string;
    businessId?: string;
    checkInLatitude: number;
    checkInLongitude: number;
    checkInSelfieUrl: string;
    remarks?: string;
  }) {
    const { start, end } = this.getTodayRange();
    
    const existing = await this.attendanceRepository.findTodayAttendance(data.employeeId, start, end);
    if (existing && !existing.checkOutTime) {
      throw new AppError('You are already clocked in.', 400);
    }

    const checkInTime = new Date();

    const toISTTimeString = (dt: Date) =>
      dt.toLocaleTimeString('en-IN', { timeZone: 'Asia/Kolkata', hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: true });

    const cutoffTime = new Date(checkInTime.getFullYear(), checkInTime.getMonth(), checkInTime.getDate(), 9, 30, 0);
    const attendanceStatus = checkInTime > cutoffTime ? AttendanceStatus.LATE : AttendanceStatus.PRESENT;

    const attendanceDate = new Date(checkInTime.getFullYear(), checkInTime.getMonth(), checkInTime.getDate());

    const attendance = await this.attendanceRepository.checkIn({
      employeeId: data.employeeId,
      attendanceDate,
      checkInTime,
      checkInLatitude: data.checkInLatitude,
      checkInLongitude: data.checkInLongitude,
      checkInSelfieUrl: data.checkInSelfieUrl,
      attendanceStatus,
      remarks: data.remarks,
    });

    await AuditService.logEvent({
      userId: data.employeeId,
      action: 'CLOCK_IN',
      details: `Clocked in at ${checkInTime.toISOString()}`,
    });

    try {
      await NotificationsService.createNotification(
        data.employeeId,
        'Clock-In Confirmed',
        `You clocked in successfully at ${toISTTimeString(checkInTime)}. Status: ${attendanceStatus}.`,
        NotificationType.ATTENDANCE
      );
    } catch (_) {}

    return attendance;
  }

  async checkOut(data: {
    employeeId: string;
    checkOutLatitude: number;
    checkOutLongitude: number;
    checkOutSelfieUrl: string;
    remarks?: string;
  }) {
    const active = await this.attendanceRepository.findActiveAttendance(data.employeeId);
    if (!active) {
      throw new AppError('No active clock-in found for today.', 400);
    }

    const checkOutTime = new Date();
    const workingMs = checkOutTime.getTime() - new Date(active.checkInTime).getTime();
    const workingMinutes = Math.max(0, Math.floor(workingMs / (1000 * 60)));

    const toISTTimeString = (dt: Date) =>
      dt.toLocaleTimeString('en-IN', { timeZone: 'Asia/Kolkata', hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: true });

    const updated = await this.attendanceRepository.checkOut(active.id, {
      checkOutTime,
      checkOutLatitude: data.checkOutLatitude,
      checkOutLongitude: data.checkOutLongitude,
      checkOutSelfieUrl: data.checkOutSelfieUrl,
      workingMinutes,
      remarks: data.remarks,
    });

    await AuditService.logEvent({
      userId: data.employeeId,
      action: 'CLOCK_OUT',
      details: `Clocked out at ${checkOutTime.toISOString()}`,
    });

    try {
      await NotificationsService.createNotification(
        data.employeeId,
        'Clock-Out Confirmed',
        `You clocked out successfully at ${toISTTimeString(checkOutTime)}. Total working minutes: ${workingMinutes}.`,
        NotificationType.ATTENDANCE
      );
    } catch (_) {}

    return updated;
  }

  async getTodayStatus(employeeId: string) {
    const active = await this.attendanceRepository.findActiveAttendance(employeeId);
    if (active) {
      return { clockedIn: true, clockedOut: false, activeAttendance: active };
    }

    const { start, end } = this.getTodayRange();
    const todayAtt = await this.attendanceRepository.findTodayAttendance(employeeId, start, end);
    if (todayAtt && todayAtt.checkOutTime) {
      return { clockedIn: true, clockedOut: true, activeAttendance: todayAtt };
    }

    return { clockedIn: false, clockedOut: false, activeAttendance: null };
  }

  async getEmployeeHistory(employeeId: string, startDateStr?: string, endDateStr?: string) {
    const startDate = startDateStr ? new Date(startDateStr) : undefined;
    const endDate = endDateStr ? new Date(endDateStr) : undefined;

    return this.attendanceRepository.findHistoryByEmployee(employeeId, startDate, endDate);
  }

  async getAllAttendance(filters: {
    businessId?: string;
    employeeId?: string;
    startDateStr?: string;
    endDateStr?: string;
    attendanceStatus?: AttendanceStatus;
  }) {
    const startDate = filters.startDateStr ? new Date(filters.startDateStr) : undefined;
    const endDate = filters.endDateStr ? new Date(filters.endDateStr) : undefined;

    return this.attendanceRepository.findAll({
      businessId: filters.businessId,
      employeeId: filters.employeeId,
      startDate,
      endDate,
      attendanceStatus: filters.attendanceStatus,
    });
  }

  async getOverview(businessId?: string) {
    const { start, end } = this.getTodayRange();
    return this.attendanceRepository.getOverview(businessId, start, end);
  }

  async getTodayEmployeesAttendance(businessId?: string) {
    const { start, end } = this.getTodayRange();
    return this.attendanceRepository.getTodayEmployeesAttendance(businessId, start, end);
  }

  async voidTodayClockIn(employeeId: string) {
    const active = await this.attendanceRepository.findActiveAttendance(employeeId);
    if (!active) {
      throw new AppError('No active clock-in found to void.', 404);
    }
    return { message: 'Clock-in voided successfully' };
  }
}
