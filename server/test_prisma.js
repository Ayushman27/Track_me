const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();
async function test() {
  try {
    const role = await prisma.role.findFirst({ where: { name: 'ADMIN' } });
    console.log('Role:', role);
    await prisma.user.create({
      data: {
        phoneNumber: '+911234567890',
        firstName: 'Pravat',
        lastName: 'Doe',
        email: 'pravat@gmail.com',
        password: 'hashedpassword',
        roleId: role ? role.id : 'missing',
      }
    });
    console.log('Success');
  } catch (e) {
    console.log('Error name:', e.name);
    console.log('Error code:', e.code);
    console.log('Error message:', e.message);
  } finally {
    await prisma.$disconnect();
  }
}
test();
