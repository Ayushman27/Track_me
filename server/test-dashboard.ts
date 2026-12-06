import { DashboardRepository } from './src/modules/dashboard/dashboard.repository';
import prisma from './src/config/db';

async function main() {
  const admins = await prisma.user.findMany({ where: { role: { name: 'ADMIN' } }, select: { id: true, firstName: true, companyId: true } });
  
  if (admins.length > 0) {
    const admin = admins[admins.length - 1];
    if (admin.companyId) {
      const repo = new DashboardRepository();
      const data = await repo.getAdminDashboardData(admin.id, admin.companyId);
      console.log('Recent Activities for', admin.firstName, data.recentActivities);
    }
  }
}
main().catch(console.error).finally(() => prisma.$disconnect());
