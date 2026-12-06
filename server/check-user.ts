import prisma from './src/config/db';

async function check() {
  const admin = await prisma.user.findFirst({ where: { email: 'admin@trackme.com' } });
  console.log('Old Admin CompanyId:', admin?.companyId);

  const ayushman = await prisma.user.findFirst({ where: { email: 'ayushmanpatro@hutechsolutions.in' } });
  console.log('Ayushman CompanyId:', ayushman?.companyId);

  const uni = await prisma.user.findFirst({ where: { email: 'uni@gmail.com' } });
  console.log('Uni CompanyId:', uni?.companyId);
}
check().finally(() => prisma.$disconnect());
