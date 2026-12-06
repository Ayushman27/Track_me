import { SettingsRepository } from './settings.repository';
import { AuditService } from '../audit/audit.service';

export class SettingsService {
  private settingsRepository = new SettingsRepository();

  async getSettings(businessId: string) {
    return this.settingsRepository.getSettings(businessId);
  }

  async updateSettings(
    businessId: string,
    data: {
      workingHours?: string;
      officeLocations?: any;
      holidayCalendar?: any;
      notificationPreferences?: any;
      organizationProfile?: any;
    },
    updaterId: string
  ) {
    const updated = await this.settingsRepository.updateSettings(businessId, data);

    await AuditService.logEvent({
      userId: updaterId,
      action: 'UPDATE_SETTINGS',
      details: `Updated organization settings for business ${businessId}`,
    });

    return updated;
  }
}
