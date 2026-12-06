import prisma from './src/config/db';

async function updateUsersCompany() {
  const result = await prisma.user.updateMany({
    where: {
      companyId: null,
    },
    data: {
      companyId: 'CMP-001',
    },
  });
  console.log(`Updated ${result.count} users with companyId 'CMP-001'`);
}

updateUsersCompany().finally(() => prisma.$disconnect());
