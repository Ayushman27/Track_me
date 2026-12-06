import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface AttendanceOverview {
  totalEmployees: number;
  presentCount: number;
  lateCount: number;
  absentCount: number;
}

export interface TodayAttendanceStatus {
  id: string; // employee ID
  firstName: string;
  lastName: string;
  phoneNumber: string;
  department: string | null;
  status: 'PRESENT' | 'ABSENT' | 'LATE' | 'HALF_DAY';
  checkInTime: string | null;
  checkOutTime: string | null;
}

export interface AttendanceHistoryRecord {
  id: string;
  employeeId: string;
  attendanceDate: string;
  checkInTime: string;
  checkOutTime: string | null;
  checkInLatitude: number;
  checkInLongitude: number;
  checkOutLatitude: number | null;
  checkOutLongitude: number | null;
  checkInSelfieUrl: string;
  checkOutSelfieUrl: string | null;
  workingMinutes: number;
  attendanceStatus: 'PRESENT' | 'ABSENT' | 'LATE' | 'HALF_DAY';
  remarks: string | null;
  employee: {
    id: string;
    firstName: string;
    lastName: string;
    phoneNumber: string;
  };
  totalTasks: number;
  completedTasks: number;
}

export interface AttendanceHistoryFilters {
  employeeId?: string;
  startDate?: string;
  endDate?: string;
}

export const attendanceApi = {
  getOverview: async (): Promise<AttendanceOverview> => {
    const res = await apiClient.get(API_ENDPOINTS.ATTENDANCE_OVERVIEW);
    return res.data?.data || res.data;
  },

  getTodayList: async (): Promise<TodayAttendanceStatus[]> => {
    const res = await apiClient.get(API_ENDPOINTS.ATTENDANCE_EMPLOYEES);
    return res.data?.data || res.data || [];
  },

  getHistory: async (filters: AttendanceHistoryFilters = {}): Promise<AttendanceHistoryRecord[]> => {
    const res = await apiClient.get(API_ENDPOINTS.ATTENDANCE_HISTORY, {
      params: filters,
    });
    return res.data?.data || res.data || [];
  },

  voidClockIn: async (employeeId: string): Promise<{ message: string }> => {
    const res = await apiClient.post(API_ENDPOINTS.ATTENDANCE_VOID_CLOCKIN(employeeId));
    return res.data?.data || res.data;
  },
};
