import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface TaskAttachment {
  id: string;
  taskId: string;
  fileUrl: string;
  fileName: string;
  fileType: string | null;
  createdAt: string;
}

export interface TaskComment {
  id: string;
  taskId: string;
  userId: string;
  content: string;
  createdAt: string;
  user: {
    id: string;
    firstName: string;
    lastName: string;
  };
}

export interface Task {
  id: string;
  title: string;
  description: string | null;
  status: 'PENDING' | 'IN_PROGRESS' | 'COMPLETED' | 'REJECTED' | 'APPROVED';
  priority: 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL';
  dueDate: string | null;
  locationName: string | null;
  locationLink: string | null;
  assignedToId: string;
  assignedTo: {
    id: string;
    firstName: string;
    lastName: string;
  };
  createdById: string;
  createdBy: {
    id: string;
    firstName: string;
    lastName: string;
  };
  createdAt: string;
  updatedAt: string;
  attachments: TaskAttachment[];
  comments?: TaskComment[]; // Handled inline if retrieved
}

export interface TaskFilters {
  status?: 'PENDING' | 'IN_PROGRESS' | 'COMPLETED' | 'REJECTED' | 'APPROVED';
  priority?: 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL';
  assignedToId?: string;
}

export const tasksApi = {
  getTasks: async (filters: TaskFilters = {}): Promise<Task[]> => {
    const res = await apiClient.get(API_ENDPOINTS.TASKS, { params: filters });
    return res.data?.data || res.data || [];
  },

  createTask: async (data: any): Promise<Task> => {
    const res = await apiClient.post(API_ENDPOINTS.TASKS, data);
    return res.data?.data || res.data;
  },

  updateTask: async (id: string, data: any): Promise<Task> => {
    const res = await apiClient.patch(API_ENDPOINTS.TASK_DETAILS(id), data);
    return res.data?.data || res.data;
  },

  deleteTask: async (id: string): Promise<void> => {
    await apiClient.delete(API_ENDPOINTS.TASK_DETAILS(id));
  },

  searchLocations: async (q: string): Promise<Array<{ title: string; address?: string; link?: string }>> => {
    const res = await apiClient.get(API_ENDPOINTS.LOCATION_SUGGESTIONS, { params: { q } });
    return res.data?.data || res.data || [];
  },

  addAttachment: async (id: string, fileData: { fileUrl: string; fileName: string; fileType?: string }): Promise<TaskAttachment> => {
    const res = await apiClient.post(API_ENDPOINTS.TASK_ATTACHMENTS(id), fileData);
    return res.data?.data || res.data;
  },
};
