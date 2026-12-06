import prisma from '../../config/db';

export class SettingsRepository {
  async getSettings(_businessId?: string) {
    let settings = await prisma.organizationSetting.findFirst();

    if (!settings) {
      settings = await prisma.organizationSetting.create({
        data: {
          workingHours: '09:00-18:00',
          officeLocations: [],
          holidayCalendar: [],
          notificationPreferences: {},
          organizationProfile: {},
        },
      });
    }
    return settings;
  }

  async updateSettings(
    businessId: string,
    data: {
      workingHours?: string;
      officeLocations?: any;
      holidayCalendar?: any;
      notificationPreferences?: any;
      organizationProfile?: any;
    }
  ) {
    const settings = await this.getSettings(businessId);
    return prisma.organizationSetting.update({
      where: { id: settings.id },
      data,
    });
  }
}
