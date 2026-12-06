import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';
import type { UserProfile } from '../../../store/authStore';

// Normalizes API user payloads to a consistent UserProfile interface
export const normalizeUser = (apiUser: any): UserProfile => {
  if (!apiUser) {
    throw new Error('User data is missing in API response');
  }

  let roleName: 'ADMIN' | 'MANAGER' | 'EMPLOYEE' = 'EMPLOYEE';
  
  if (apiUser.role) {
    if (typeof apiUser.role === 'object' && apiUser.role.name) {
      roleName = apiUser.role.name as any;
    } else if (typeof apiUser.role === 'string') {
      roleName = apiUser.role as any;
    }
  } else if (apiUser.roleName) {
    roleName = apiUser.roleName as any;
  }

  return {
    id: apiUser.id,
    phoneNumber: apiUser.phoneNumber || '',
    firstName: apiUser.firstName || '',
    lastName: apiUser.lastName || '',
    email: apiUser.email || null,
    roleName,
    department: apiUser.department || null,
    designation: apiUser.designation || null,
    isActive: apiUser.isActive !== undefined ? apiUser.isActive : true,
  };
};

export const authApi = {
  login: async (credentials: any) => {
    const res = await apiClient.post(API_ENDPOINTS.LOGIN, credentials);
    const data = res.data?.data || res.data;
    
    return {
      user: normalizeUser(data.user),
      accessToken: data.accessToken,
      refreshToken: data.refreshToken,
    };
  },
  
  getProfile: async () => {
    const res = await apiClient.get(API_ENDPOINTS.PROFILE);
    const data = res.data?.data || res.data;
    return normalizeUser(data);
  },
  
  changePassword: async (passwords: any) => {
    const res = await apiClient.post(API_ENDPOINTS.CHANGE_PASSWORD, passwords);
    return res.data;
  },
};
