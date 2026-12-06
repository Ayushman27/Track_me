-- AlterTable
ALTER TABLE "users" ADD COLUMN     "deleted_at" TIMESTAMP(3);

-- CreateTable
CREATE TABLE "organization_settings" (
    "id" TEXT NOT NULL,
    "working_hours" TEXT NOT NULL DEFAULT '09:00-18:00',
    "office_locations" JSONB NOT NULL DEFAULT '[]',
    "holiday_calendar" JSONB NOT NULL DEFAULT '[]',
    "notification_preferences" JSONB NOT NULL DEFAULT '{}',
    "organization_profile" JSONB NOT NULL DEFAULT '{}',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "organization_settings_pkey" PRIMARY KEY ("id")
);
