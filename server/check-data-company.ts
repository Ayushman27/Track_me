import prisma from './src/config/db';

async function checkDataCompanyId() {
  const tasks = await prisma.task.count({ where: { companyId: null } });
  const attendances = await prisma.attendance.count({ where: { companyId: null } });
  const reports = await prisma.dailyReport.count({ where: { companyId: null } });
  
  console.log(`Tasks with null companyId: ${tasks}`);
  console.log(`Attendances with null companyId: ${attendances}`);
  console.log(`Reports with null companyId: ${reports}`);
}

checkDataCompanyId().finally(() => prisma.$disconnect());
