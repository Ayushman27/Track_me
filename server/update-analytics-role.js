const fs = require('fs');
const path = require('path');

const filePath = path.join(__dirname, 'src/modules/analytics/analytics.repository.ts');
let content = fs.readFileSync(filePath, 'utf8');

// Add RoleName to import
if (!content.includes('RoleName')) {
  content = content.replace(
    "import { AttendanceStatus, TaskStatus, ReportStatus, TaskPriority } from '@prisma/client';",
    "import { AttendanceStatus, TaskStatus, ReportStatus, TaskPriority, RoleName } from '@prisma/client';"
  );
}

// Update getDashboardAnalytics
content = content.replace(
  'const totalEmployees = await prisma.user.count({\n      where: { deletedAt: null, companyId },\n    });',
  'const totalEmployees = await prisma.user.count({\n      where: { deletedAt: null, companyId, role: { name: { not: RoleName.ADMIN } } },\n    });'
);

// Update getProductivityAnalytics
content = content.replace(
  'const employeesTasks = await prisma.user.findMany({\n      where: {\n        deletedAt: null,\n        companyId,\n      },',
  'const employeesTasks = await prisma.user.findMany({\n      where: {\n        deletedAt: null,\n        companyId,\n        role: { name: { not: RoleName.ADMIN } }\n      },'
);

// Update getAdminAnalyticsFull
content = content.replace(
  'const employees = await prisma.user.findMany({\n      where: {\n        deletedAt: null,\n        companyId,\n      },',
  'const employees = await prisma.user.findMany({\n      where: {\n        deletedAt: null,\n        companyId,\n        role: { name: { not: RoleName.ADMIN } }\n      },'
);

fs.writeFileSync(filePath, content, 'utf8');
console.log('Successfully updated analytics.repository.ts with RoleName exclusion.');
