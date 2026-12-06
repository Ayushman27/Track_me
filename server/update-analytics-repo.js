const fs = require('fs');
const path = require('path');

const filePath = path.join(__dirname, 'src/modules/analytics/analytics.repository.ts');
let content = fs.readFileSync(filePath, 'utf8');

// 1. getDashboardAnalytics
content = content.replace('async getDashboardAnalytics() {', 'async getDashboardAnalytics(companyId: string) {');
content = content.replace(/totalEmployees = await prisma\.user\.count\(\{\s*where: \{\s*deletedAt: null,\s*\},/g, 'totalEmployees = await prisma.user.count({\n      where: { deletedAt: null, companyId },');
content = content.replace(/employee: \{\s*deletedAt: null,\s*\}/g, 'employee: { deletedAt: null, companyId }');
content = content.replace(/assignedTo: \{\s*deletedAt: null,\s*\}/g, 'assignedTo: { deletedAt: null, companyId }');

// 2. getAttendanceAnalytics
content = content.replace('async getAttendanceAnalytics(startDate: Date, endDate: Date) {', 'async getAttendanceAnalytics(companyId: string, startDate: Date, endDate: Date) {');
content = content.replace(/attendanceDate: \{ gte: startDate, lte: endDate \},/g, 'attendanceDate: { gte: startDate, lte: endDate }, employee: { companyId },');

// 3. getTasksAnalytics
content = content.replace('async getTasksAnalytics() {', 'async getTasksAnalytics(companyId: string) {');
content = content.replace(/const tasks = await prisma\.task\.findMany\(\{/g, 'const tasks = await prisma.task.findMany({\n      where: { companyId },');

// 4. getReportsAnalytics
content = content.replace('async getReportsAnalytics() {', 'async getReportsAnalytics(companyId: string) {');
content = content.replace(/const reports = await prisma\.dailyReport\.findMany\(\{\s*select:/g, 'const reports = await prisma.dailyReport.findMany({\n      where: { companyId },\n      select:');

// 5. getProductivityAnalytics
content = content.replace('async getProductivityAnalytics() {', 'async getProductivityAnalytics(companyId: string) {');
content = content.replace(/const employeesTasks = await prisma\.user\.findMany\(\{\s*where: \{\s*deletedAt: null,\s*\}/g, 'const employeesTasks = await prisma.user.findMany({\n      where: {\n        deletedAt: null,\n        companyId,\n      }');

// 6. getPersonalProductivity
content = content.replace('async getPersonalProductivity(userId: string) {', 'async getPersonalProductivity(userId: string, companyId: string) {');
content = content.replace(/where: \{ assignedToId: userId \}/g, 'where: { assignedToId: userId, companyId }');
content = content.replace(/where: \{ employeeId: userId \}/g, 'where: { employeeId: userId, companyId }');
content = content.replace(/where: \{ employeeId: userId, attendanceDate: \{ gte: sevenDaysAgo, lte: endOfToday \} \}/g, 'where: { employeeId: userId, companyId, attendanceDate: { gte: sevenDaysAgo, lte: endOfToday } }');
content = content.replace(/where: \{ employeeId: userId, attendanceDate: \{ gte: startOfMonth, lte: endOfToday \} \}/g, 'where: { employeeId: userId, companyId, attendanceDate: { gte: startOfMonth, lte: endOfToday } }');

// 7. getAdminAnalyticsFull
content = content.replace('async getAdminAnalyticsFull() {', 'async getAdminAnalyticsFull(companyId: string) {');
content = content.replace(/const employees = await prisma\.user\.findMany\(\{\s*where: \{\s*deletedAt: null,\s*\}/g, 'const employees = await prisma.user.findMany({\n      where: {\n        deletedAt: null,\n        companyId,\n      }');
content = content.replace(/const reports = await prisma\.dailyReport\.findMany\(\{\s*where: \{\s*employee: \{\s*deletedAt: null,\s*\}\s*\}\s*\}\);/g, 'const reports = await prisma.dailyReport.findMany({\n      where: {\n        companyId,\n        employee: {\n          deletedAt: null,\n        }\n      }\n    });');

fs.writeFileSync(filePath, content, 'utf8');
console.log('Successfully updated analytics.repository.ts');
