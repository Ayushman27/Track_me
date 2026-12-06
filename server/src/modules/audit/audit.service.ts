import { AuditRepository } from './audit.repository';

const auditRepository = new AuditRepository();

export class AuditService {
  static async logEvent(data: {
    userId?: string;
    businessId?: string;
    action: string;
    details?: string;
    ipAddress?: string;
    userAgent?: string;
  }) {
    try {
      await auditRepository.createLog(data);
    } catch (err) {
      console.error('Audit Logging Failed:', err);
    }
  }

  async getLogs(filters: { businessId: string; userId?: string; action?: string; limit?: number; offset?: number }) {
    return auditRepository.getLogs(filters);
  }
}
