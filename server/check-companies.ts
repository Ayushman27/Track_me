import prisma from './src/config/db';

async function checkCompanies() {
  const companies = await prisma.company.findMany();
  console.table(companies);
}

checkCompanies().finally(() => prisma.$disconnect());
