import prisma from './src/config/db';

async function testAudit() {
  const companyId = 'CMP-001';
  const logs = await prisma.auditLog.findMany({
    where: {
      user: { companyId },
    },
    include: {
      user: {
        select: {
          id: true,
          firstName: true,
          companyId: true,
        }
      }
    }
  });

  console.log(`Logs for CMP-001: ${logs.length}`);
  logs.forEach(l => console.log(l.action, l.user?.firstName, l.user?.companyId));
}

testAudit().finally(() => prisma.$disconnect());
