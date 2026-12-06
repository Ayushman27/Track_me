import prisma from './src/config/db';

async function updateDataCompanyId() {
  const tasks = await prisma.task.updateMany({
    where: { companyId: null },
    data: { companyId: 'CMP-001' }
  });
  const attendances = await prisma.attendance.updateMany({
    where: { companyId: null },
    data: { companyId: 'CMP-001' }
  });
  const reports = await prisma.dailyReport.updateMany({
    where: { companyId: null },
    data: { companyId: 'CMP-001' }
  });
  
  console.log(`Updated ${tasks.count} Tasks with companyId 'CMP-001'`);
  console.log(`Updated ${attendances.count} Attendances with companyId 'CMP-001'`);
  console.log(`Updated ${reports.count} Reports with companyId 'CMP-001'`);
}

updateDataCompanyId().finally(() => prisma.$disconnect());
