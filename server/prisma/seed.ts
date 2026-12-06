import 'dotenv/config';
import { PrismaClient, RoleName } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  const hashedPassword = await bcrypt.hash('password123', 10);

  // Clean up old default seed users by updating their phone numbers to prevent conflicts
  console.log('Migrating old seed users...');
  await prisma.user.updateMany({
    where: { phoneNumber: '+1111111111' },
    data: { phoneNumber: '+911111111111' },
  });
  await prisma.user.updateMany({
    where: { phoneNumber: '+2222222222' },
    data: { phoneNumber: '+912222222222' },
  });
  await prisma.user.updateMany({
    where: { phoneNumber: '+3333333333' },
    data: { phoneNumber: '+913333333333' },
  });

  console.log('Seeding roles...');
  const roles = await Promise.all(
    Object.values(RoleName).map(async (roleName) => {
      return prisma.role.upsert({
        where: { name: roleName },
        update: {},
        create: { name: roleName },
      });
    })
  );
  console.log('Roles seeded:', roles.map(r => r.name));

  const adminRole = roles.find((r) => r.name === RoleName.ADMIN)!;
  const managerRole = roles.find((r) => r.name === RoleName.MANAGER)!;
  const employeeRole = roles.find((r) => r.name === RoleName.EMPLOYEE)!;

  console.log('Seeding default Admin...');
  const admin = await prisma.user.upsert({
    where: { phoneNumber: '+911111111111' },
    update: {
      password: hashedPassword,
    },
    create: {
      phoneNumber: '+911111111111',
      firstName: 'System',
      lastName: 'Admin',
      email: 'admin@trackme.com',
      password: hashedPassword,
      roleId: adminRole.id,
      department: 'IT',
    },
  });
  console.log('Admin seeded:', admin.phoneNumber);

  console.log('Seeding default Manager...');
  const manager = await prisma.user.upsert({
    where: { phoneNumber: '+912222222222' },
    update: {
      password: hashedPassword,
    },
    create: {
      phoneNumber: '+912222222222',
      firstName: 'Jane',
      lastName: 'Doe',
      email: 'manager@trackme.com',
      password: hashedPassword,
      roleId: managerRole.id,
      department: 'Engineering',
    },
  });
  console.log('Manager seeded:', manager.phoneNumber);

  console.log('Seeding default Employee...');
  const employee = await prisma.user.upsert({
    where: { phoneNumber: '+913333333333' },
    update: {
      password: hashedPassword,
    },
    create: {
      phoneNumber: '+913333333333',
      firstName: 'John',
      lastName: 'Smith',
      email: 'employee@trackme.com',
      password: hashedPassword,
      roleId: employeeRole.id,
      managerId: manager.id,
      department: 'Engineering',
    },
  });
  console.log('Employee seeded:', employee.phoneNumber);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
