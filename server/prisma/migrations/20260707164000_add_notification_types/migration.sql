-- CreateEnum
CREATE TYPE "NotificationType" AS ENUM ('ATTENDANCE', 'TASK', 'REPORT', 'SYSTEM', 'EMPLOYEE', 'ADMIN');

-- AlterTable
ALTER TABLE "notifications" ADD COLUMN     "type" "NotificationType" NOT NULL DEFAULT 'SYSTEM';
