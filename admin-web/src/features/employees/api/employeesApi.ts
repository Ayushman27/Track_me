import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface Employee {
  id: string;
  phoneNumber: string;
  firstName: string;
  lastName: string;
  email: string | null;
  role: {
    id: string;
    name: 'ADMIN' | 'MANAGER' | 'EMPLOYEE';
  };
  managerId: string | null;
  manager: {
    id: string;
    firstName: string;
    lastName: string;
    phoneNumber: string;
  } | null;
  department: string | null;
  designation: string | null;
  primaryLocation: string | null;
  employeeId: string | null;
  isActive: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface EmployeesResponse {
  total: number;
  page: number;
  limit: number;
  totalPages: number;
  users: Employee[];
}

export interface GetEmployeesFilters {
  roleName?: 'ADMIN' | 'MANAGER' | 'EMPLOYEE';
  managerId?: string;
  department?: string;
  search?: string;
  page?: number | string;
  limit?: number | string;
}

export const employeesApi = {
  getEmployees: async (filters: GetEmployeesFilters = {}): Promise<EmployeesResponse> => {
    const params = { ...filters };
    const res = await apiClient.get(API_ENDPOINTS.EMPLOYEES, { params });
    return res.data?.data || res.data;
  },

  getEmployee: async (id: string): Promise<Employee> => {
    const res = await apiClient.get(API_ENDPOINTS.EMPLOYEE_DETAILS(id));
    return res.data?.data || res.data;
  },

  createEmployee: async (data: any): Promise<Employee> => {
    const res = await apiClient.post(API_ENDPOINTS.EMPLOYEES, data);
    return res.data?.data || res.data;
  },

  updateEmployee: async (id: string, data: any): Promise<Employee> => {
    const res = await apiClient.patch(API_ENDPOINTS.EMPLOYEE_DETAILS(id), data);
    return res.data?.data || res.data;
  },

  deleteEmployee: async (id: string): Promise<{ message: string }> => {
    const res = await apiClient.delete(API_ENDPOINTS.EMPLOYEE_DETAILS(id));
    return res.data?.data || res.data;
  },

  restoreEmployee: async (id: string): Promise<Employee> => {
    const res = await apiClient.patch(API_ENDPOINTS.EMPLOYEE_RESTORE(id));
    return res.data?.data || res.data;
  },

  getManagers: async (): Promise<Employee[]> => {
    const res = await apiClient.get(API_ENDPOINTS.EMPLOYEES, {
      params: { roleName: 'MANAGER', limit: 100 },
    });
    const responseData = res.data?.data || res.data;
    return responseData.users || [];
  },
};
