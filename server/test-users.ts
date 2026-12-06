import prisma from './src/config/db';

async function testUsers() {
  const users = await prisma.user.findMany({
    select: { id: true, firstName: true, email: true, companyId: true }
  });
  console.table(users);
}

testUsers().finally(() => prisma.$disconnect());
