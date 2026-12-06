const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function main() {
  const adminRole = await prisma.role.findUnique({
    where: { name: 'ADMIN' }
  });

  if (!adminRole) {
    console.error('ADMIN role not found');
    process.exit(1);
  }

  // Find the user by phone number or ID. Since we don't know the exact phone number, 
  // we can just promote the first user or a specific one if provided via args.
  const phone = process.argv[2];
  
  if (phone) {
    const user = await prisma.user.update({
      where: { phoneNumber: phone },
      data: { roleId: adminRole.id }
    });
    console.log(`User ${user.phoneNumber} promoted to ADMIN`);
  } else {
    // Promote the first user found
    const firstUser = await prisma.user.findFirst();
    if (firstUser) {
      const user = await prisma.user.update({
        where: { id: firstUser.id },
        data: { roleId: adminRole.id }
      });
      console.log(`First user (${user.phoneNumber}) promoted to ADMIN`);
    } else {
      console.log('No users found in the database');
    }
  }
}

main()
  .catch(e => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
