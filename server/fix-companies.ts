import prisma from './src/config/db';

async function fixCompanies() {
  const oldAdminId = '6ef6e4c3-c65f-4b95-b31a-12520b722470'; // admin@trackme.com
  const newAdminId = '1c081c88-e690-4582-bcd6-6ad86cec09a1'; // uni@gmail.com
  
  // 1. Create a new company for the old admin
  const oldCompany = await prisma.company.create({
    data: {
      id: 'CMP-002',
      name: 'Legacy Company',
      adminId: oldAdminId,
    }
  });
  console.log(`Created new company: ${oldCompany.id}`);

  // 2. Re-assign all users (except newAdmin) to CMP-002
  const userResult = await prisma.user.updateMany({
    where: {
      id: { not: newAdminId },
    },
    data: {
      companyId: 'CMP-002',
    }
  });
  console.log(`Moved ${userResult.count} users to CMP-002`);

  // 3. Re-assign all data where the creator/employee is NOT newAdmin to CMP-002
  // We'll fetch all tasks and update them
  const allTasks = await prisma.task.findMany();
  let taskCount = 0;
  for (const task of allTasks) {
    if (task.createdById !== newAdminId) {
      await prisma.task.update({ where: { id: task.id }, data: { companyId: 'CMP-002' }});
      taskCount++;
    }
  }
  console.log(`Moved ${taskCount} tasks to CMP-002`);

  const allAttendances = await prisma.attendance.findMany();
  let attCount = 0;
  for (const att of allAttendances) {
    if (att.employeeId !== newAdminId) {
      await prisma.attendance.update({ where: { id: att.id }, data: { companyId: 'CMP-002' }});
      attCount++;
    }
  }
  console.log(`Moved ${attCount} attendances to CMP-002`);

  const allReports = await prisma.dailyReport.findMany();
  let repCount = 0;
  for (const rep of allReports) {
    if (rep.employeeId !== newAdminId) {
      await prisma.dailyReport.update({ where: { id: rep.id }, data: { companyId: 'CMP-002' }});
      repCount++;
    }
  }
  console.log(`Moved ${repCount} reports to CMP-002`);

  // Ensure newAdmin has CMP-001 properly set
  await prisma.user.update({
    where: { id: newAdminId },
    data: { companyId: 'CMP-001' }
  });
}

fixCompanies().finally(() => prisma.$disconnect());
