import { DashboardRepository } from './dashboard.repository';

export class DashboardService {
  private dashboardRepository = new DashboardRepository();

  async getEmployeeDashboard(employeeId: string) {
    return this.dashboardRepository.getEmployeeDashboardData(employeeId);
  }

  async getAdminDashboard(adminId: string, businessId: string) {
    return this.dashboardRepository.getAdminDashboardData(adminId, businessId);
  }
}
