const { PrismaClient } = require('@prisma/client');
const fs = require('fs');

const prisma = new PrismaClient();

async function main() {
  console.log("Starting database backup...");
  const data = {};
  
  console.log("Fetching roles...");
  data.roles = await prisma.role.findMany();
  
  console.log("Fetching users...");
  data.users = await prisma.user.findMany();
  
  console.log("Fetching tasks...");
  data.tasks = await prisma.task.findMany();
  
  console.log("Fetching attendance...");
  data.attendance = await prisma.attendance.findMany();
  
  console.log("Fetching reports...");
  data.reports = await prisma.dailyReport.findMany();
  
  console.log("Saving data backup to db_backup_data.json...");
  fs.writeFileSync('db_backup_data.json', JSON.stringify(data, null, 2));
  
  console.log("Saving schema backup to schema_backup.prisma...");
  const schema = fs.readFileSync('prisma/schema.prisma', 'utf-8');
  fs.writeFileSync('schema_backup.prisma', schema);
  
  console.log("Backup successfully completed!");
}

main().catch(console.error).finally(() => prisma.$disconnect());
