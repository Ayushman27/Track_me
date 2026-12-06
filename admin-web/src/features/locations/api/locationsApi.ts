import { apiClient } from '../../../lib/apiClient';
import { API_ENDPOINTS } from '../../../config/endpoints';

export interface LocationData {
  id: string;
  employeeId: string;
  latitude: number;
  longitude: number;
  accuracy: number;
  batteryPercentage: number;
  networkStatus: string;
  timestamp: string;
}

export interface ActiveEmployeeLocation {
  employeeId: string;
  firstName: string;
  lastName: string;
  phoneNumber: string;
  department: string;
  designation: string;
  location: LocationData | null;
}

export interface HistoryLocationLog {
  id: string;
  employeeId: string;
  latitude: number;
  longitude: number;
  accuracy: number;
  batteryPercentage: number;
  networkStatus: string;
  address: string;
  status: 'AT_OFFICE' | 'MOVING';
  timestamp: string;
}

export const locationsApi = {
  getCurrentLocations: async (): Promise<ActiveEmployeeLocation[]> => {
    const res = await apiClient.get(API_ENDPOINTS.LOCATIONS_CURRENT);
    return res.data?.data || res.data || [];
  },

  getLocationHistory: async (employeeId: string, startDate?: string, endDate?: string): Promise<HistoryLocationLog[]> => {
    const res = await apiClient.get(API_ENDPOINTS.LOCATIONS_HISTORY, {
      params: { employeeId, startDate, endDate },
    });
    return res.data?.data || res.data || [];
  },
};
