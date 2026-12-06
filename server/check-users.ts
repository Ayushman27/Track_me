import prisma from './src/config/db';

async function checkUsers() {
  const users = await prisma.user.findMany({
    select: {
      id: true,
      email: true,
      companyId: true,
      role: { select: { name: true } }
    }
  });
  console.table(users);
}

checkUsers().finally(() => prisma.$disconnect());
