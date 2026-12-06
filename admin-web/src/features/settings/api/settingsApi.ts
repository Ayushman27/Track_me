import { apiClient } from '../../../lib/apiClient';

export interface OfficeLocation {
  name: string;
  latitude: number;
  longitude: number;
  radiusMeters: number;
}

export interface Holiday {
  date: string;
  name: string;
}

export interface OrgSettings {
  id: string;
  workingHours: string; // e.g. "09:00-18:00"
  officeLocations: OfficeLocation[];
  holidayCalendar: Holiday[];
  notificationPreferences: {
    emailOnLateClockIn?: boolean;
    emailOnReportSubmission?: boolean;
    trackingFrequencyMinutes?: number;
  };
  organizationProfile: {
    companyName?: string;
    contactEmail?: string;
    timezone?: string;
  };
  createdAt: string;
  updatedAt: string;
}

export const settingsApi = {
  getSettings: async (): Promise<OrgSettings> => {
    const res = await apiClient.get('/settings');
    return res.data?.data || res.data;
  },

  updateSettings: async (data: Partial<OrgSettings>): Promise<OrgSettings> => {
    const res = await apiClient.put('/settings', data);
    return res.data?.data || res.data;
  },
};
