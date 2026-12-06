import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface DashboardData {
  totalEmployees: number;
  presentEmployees: number;
  absentEmployees: number;
  lateEmployees: number;
  workingEmployees: number;
  availableEmployees: number;
  pendingTasks: number;
  inProgressTasks: number;
  completedTasks: number;
  overdueTasks: number;
  totalTasks: number;
  pendingReports: number;
  totalReports: number;
  todayAttendancePercentage: number;
  unreadNotifications: number;
  recentActivities: Array<{
    id: string;
    action: string;
    details: string | null;
    timestamp: string;
    userName: string;
  }>;
}

export const dashboardApi = {
  getAdminStats: async (): Promise<DashboardData> => {
    const res = await apiClient.get(API_ENDPOINTS.DASHBOARD_ADMIN);
    return res.data?.data || res.data;
  },
};
