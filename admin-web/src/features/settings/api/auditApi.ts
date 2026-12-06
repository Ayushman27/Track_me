import { apiClient } from '../../../lib/apiClient';

export interface AuditLog {
  id: string;
  userId: string | null;
  action: string;
  details: string | null;
  ipAddress: string | null;
  userAgent: string | null;
  createdAt: string;
  user: {
    id: string;
    firstName: string;
    lastName: string;
    phoneNumber: string;
  } | null;
}

export interface AuditLogFilters {
  userId?: string;
  action?: string;
  limit?: number;
  offset?: number;
}

export const auditApi = {
  getLogs: async (filters: AuditLogFilters = {}): Promise<AuditLog[]> => {
    const res = await apiClient.get('/audit', { params: filters });
    return res.data?.data || res.data || [];
  },
};
