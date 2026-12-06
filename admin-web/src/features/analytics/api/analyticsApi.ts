import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface AdminAnalyticsData {
  employees: {
    total: number;
    working: number;
    available: number;
    onLeave: number;
    absent: number;
    attendanceRate: number;
  };
  tasks: {
    total: number;
    completed: number;
    pending: number;
    inProgress: number;
    overdue: number;
    completionRate: number;
  };
  reports: {
    total: number;
    pending: number;
    approved: number;
  };
  weeklyTrends: number[]; // attendance rate per day (7 days)
}

export interface EmployeeProductivity {
  employeeId: string;
  firstName: string;
  lastName: string;
  totalTasks: number;
  completedTasks: number;
  taskCompletionRate: number;
  totalHoursWorked: number;
}

export const analyticsApi = {
  getAdminAnalytics: async (): Promise<AdminAnalyticsData> => {
    const res = await apiClient.get(API_ENDPOINTS.ANALYTICS);
    return res.data?.data || res.data;
  },

  getProductivityAnalytics: async (): Promise<EmployeeProductivity[]> => {
    const res = await apiClient.get('/analytics/productivity');
    return res.data?.data || res.data || [];
  },

  getAttendanceAnalytics: async (startDate?: string, endDate?: string) => {
    const res = await apiClient.get('/analytics/attendance', {
      params: { startDate, endDate },
    });
    return res.data?.data || res.data;
  },
};
