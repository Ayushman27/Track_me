import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { LocationsService } from './locations.service';
import { sendResponse } from '../../utils/response';
import { RoleName } from '@prisma/client';
import { AppError } from '../../utils/AppError';

export class LocationsController {
  private locationsService = new LocationsService();

  updateLocation = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const employeeId = req.user!.userId;
      const { latitude, longitude, accuracy, batteryPercentage, networkStatus, timestamp } = req.body;

      const record = await this.locationsService.updateLocation({
        employeeId,
        latitude,
        longitude,
        accuracy,
        batteryPercentage,
        networkStatus,
        timestamp,
      });

      sendResponse(res, 201, true, 'Location updated successfully', record);
    } catch (error) {
      next(error);
    }
  };

  getCurrentLocations = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { role, userId, businessId } = req.user!;
      let employeeIds: string[] | undefined;

      if (role === RoleName.EMPLOYEE || role === RoleName.MANAGER) {
        employeeIds = [userId];
      } else {
        const query = req.query as { employeeIds?: string | string[] };
        if (query.employeeIds) {
          employeeIds = Array.isArray(query.employeeIds)
            ? query.employeeIds
            : typeof query.employeeIds === 'string'
            ? query.employeeIds.split(',')
            : undefined;
        }
      }

      const locations = await this.locationsService.getCurrentLocations(businessId, employeeIds);
      sendResponse(res, 200, true, 'Current locations retrieved successfully', locations);
    } catch (error) {
      next(error);
    }
  };

  getLocationHistory = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { role, userId } = req.user!;
      const query = req.query as { employeeId: string; startDate?: string; endDate?: string };

      // Employees can only fetch their own location history
      if ((role === RoleName.EMPLOYEE || role === RoleName.MANAGER) && query.employeeId && query.employeeId !== userId) {
        throw new AppError('Forbidden: You can only view your own location history.', 403);
      }

      const history = await this.locationsService.getLocationHistory(
        query.employeeId || userId,
        query.startDate,
        query.endDate
      );
      sendResponse(res, 200, true, 'Location history retrieved successfully', history);
    } catch (error) {
      next(error);
    }
  };

  getEmployeeCurrentLocation = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const { id } = req.params;
      const businessId = req.user!.businessId;
      const locations = await this.locationsService.getCurrentLocations(businessId, [id]);
      sendResponse(res, 200, true, 'Employee current location retrieved successfully', locations[0] || null);
    } catch (error) {
      next(error);
    }
  };
}
