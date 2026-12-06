import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { AuditService } from './audit.service';
import { sendResponse } from '../../utils/response';

export class AuditController {
  private auditService = new AuditService();

  getLogs = async (req: AuthenticatedRequest, res: Response, next: NextFunction): Promise<void> => {
    try {
      const businessId = req.user!.businessId;
      const filters = req.query as { userId?: string; action?: string; limit?: number; offset?: number };
      const logs = await this.auditService.getLogs({ ...filters, businessId });
      sendResponse(res, 200, true, 'Audit logs retrieved successfully', logs);
    } catch (error) {
      next(error);
    }
  };
}
