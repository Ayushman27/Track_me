import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { SettingsService } from './settings.service';
import { sendResponse } from '../../utils/response';

export class SettingsController {
  private settingsService = new SettingsService();

  getSettings = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const settings = await this.settingsService.getSettings(businessId);
      sendResponse(res, 200, true, 'Settings retrieved successfully', settings);
    } catch (error) {
      next(error);
    }
  };

  updateSettings = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const updaterId = req.user!.userId;
      const businessId = req.user!.businessId;
      const settings = await this.settingsService.updateSettings(businessId, req.body, updaterId);
      sendResponse(res, 200, true, 'Settings updated successfully', settings);
    } catch (error) {
      next(error);
    }
  };
}
