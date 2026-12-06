import { AnalyticsRepository } from './analytics.repository';

export class AnalyticsService {
  private analyticsRepository = new AnalyticsRepository();

  async getDashboardAnalytics(businessId?: string) {
    return this.analyticsRepository.getDashboardAnalytics(businessId);
  }

  async getAttendanceAnalytics(startDateStr?: string, endDateStr?: string, businessId?: string) {
    const endDate = endDateStr ? new Date(endDateStr) : new Date();
    const startDate = startDateStr ? new Date(startDateStr) : new Date(endDate.getTime() - 30 * 24 * 60 * 60 * 1000);
    return this.analyticsRepository.getAttendanceAnalytics({ startDate, endDate, businessId });
  }

  async getTasksAnalytics(businessId?: string) {
    const endDate = new Date();
    const startDate = new Date(endDate.getTime() - 30 * 24 * 60 * 60 * 1000);
    return this.analyticsRepository.getTaskAnalytics({ startDate, endDate, businessId });
  }

  async getReportsAnalytics(businessId?: string) {
    const endDate = new Date();
    const startDate = new Date(endDate.getTime() - 30 * 24 * 60 * 60 * 1000);
    return this.analyticsRepository.getReportAnalytics({ startDate, endDate, businessId });
  }

  async getProductivityAnalytics(businessId?: string) {
    return this.analyticsRepository.getOverviewAnalytics(businessId);
  }

  async getPersonalProductivity(userId: string) {
    const endDate = new Date();
    const startDate = new Date(endDate.getTime() - 30 * 24 * 60 * 60 * 1000);
    return this.analyticsRepository.getEmployeePerformanceAnalytics({ employeeId: userId, startDate, endDate });
  }

  async getAdminAnalyticsFull(businessId?: string) {
    return this.analyticsRepository.getOverviewAnalytics(businessId);
  }
}
