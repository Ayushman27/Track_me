const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function main() {
  const locations = await prisma.employeeLocation.findMany({
    where: {
      employeeId: 'c2d15a5d-41f2-423c-9c11-bdf7e4cf2d54',
      timestamp: {
        gte: new Date('2026-08-04T00:00:00Z'),
        lte: new Date('2026-08-04T23:59:59Z')
      }
    },
    orderBy: { timestamp: 'asc' }
  });
  console.log('Locations count:', locations.length);
  console.log('Locations:', locations.map(l => ({
    id: l.id,
    timestamp: l.timestamp.toISOString(),
    localTime: new Date(l.timestamp).toLocaleString(),
    accuracy: l.accuracy,
    latitude: l.latitude,
    longitude: l.longitude
  })));
}

main()
  .catch(e => console.error(e))
  .finally(async () => {
    await prisma.$disconnect();
  });
