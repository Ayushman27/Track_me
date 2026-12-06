import { LocationsRepository } from './locations.repository';

export class LocationsService {
  private locationsRepository = new LocationsRepository();

  async updateLocation(data: {
    employeeId: string;
    latitude: number;
    longitude: number;
    accuracy: number;
    batteryPercentage: number;
    networkStatus: string;
    timestamp?: string;
  }) {
    const timestamp = data.timestamp ? new Date(data.timestamp) : undefined;
    
    return this.locationsRepository.addLocation({
      ...data,
      businessId: '',
      timestamp,
    });
  }

  async getCurrentLocations(_businessId?: string, employeeIds?: string[]) {
    return this.locationsRepository.getLatestLocations('', employeeIds);
  }

  async getLocationHistory(employeeId: string, startDateStr?: string, endDateStr?: string) {
    const endDate = endDateStr ? new Date(endDateStr) : new Date();
    const startDate = startDateStr ? new Date(startDateStr) : new Date(endDate.getTime() - 24 * 60 * 60 * 1000);

    return this.locationsRepository.getLocationHistory(employeeId, startDate, endDate);
  }
}
