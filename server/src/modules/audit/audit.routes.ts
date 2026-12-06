import { Router } from 'express';
import { AuditController } from './audit.controller';
import { authenticate } from '../../middleware/auth.middleware';
import { authorize } from '../../middleware/role.middleware';
import { validateRequest } from '../../middleware/validate.middleware';
import { getAuditLogsSchema } from './audit.validator';
import { RoleName } from '@prisma/client';

const router = Router();
const controller = new AuditController();

router.get(
  '/',
  authenticate,
  authorize([RoleName.ADMIN]),
  validateRequest(getAuditLogsSchema),
  controller.getLogs
);

export default router;
