import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface ReportAttachment {
  id: string;
  dailyReportId: string;
  fileUrl: string;
  fileName: string;
  fileType: string | null;
  createdAt: string;
}

export interface DailyReport {
  id: string;
  employeeId: string;
  employee: {
    id: string;
    firstName: string;
    lastName: string;
    phoneNumber: string;
  };
  content: string;
  reportDate: string;
  createdAt: string;
  updatedAt: string;
  title: string;
  description: string | null;
  workSummary: string | null;
  hoursWorked: number;
  submissionDate: string | null;
  status: 'DRAFT' | 'SUBMITTED' | 'APPROVED' | 'REJECTED';
  isDraft: boolean;
  approvedById: string | null;
  approvedBy: {
    id: string;
    firstName: string;
    lastName: string;
  } | null;
  approvedAt: string | null;
  attachments: ReportAttachment[];
}

export interface ReportsResponse {
  total: number;
  page: number;
  limit: number;
  totalPages: number;
  reports: DailyReport[];
}

export interface GetReportsFilters {
  employeeId?: string;
  startDate?: string;
  endDate?: string;
  status?: 'DRAFT' | 'SUBMITTED' | 'APPROVED' | 'REJECTED';
  page?: number | string;
  limit?: number | string;
}

export interface ReportStats {
  totalCount: number;
  pendingCount: number;
  approvedCount: number;
  rejectedCount: number;
}

export const reportsApi = {
  getReports: async (filters: GetReportsFilters = {}): Promise<ReportsResponse> => {
    const res = await apiClient.get(API_ENDPOINTS.REPORTS, { params: filters });
    return res.data?.data || res.data;
  },

  getReport: async (id: string): Promise<DailyReport> => {
    const res = await apiClient.get(API_ENDPOINTS.REPORT_DETAILS(id));
    return res.data?.data || res.data;
  },

  approveReport: async (id: string): Promise<DailyReport> => {
    const res = await apiClient.patch(API_ENDPOINTS.REPORT_APPROVE(id));
    return res.data?.data || res.data;
  },

  rejectReport: async (id: string): Promise<DailyReport> => {
    const res = await apiClient.patch(API_ENDPOINTS.REPORT_REJECT(id));
    return res.data?.data || res.data;
  },

  getStatistics: async (): Promise<ReportStats> => {
    const res = await apiClient.get(API_ENDPOINTS.REPORTS_STATISTICS);
    return res.data?.data || res.data;
  },
};
