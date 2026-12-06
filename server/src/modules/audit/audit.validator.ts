import { z } from 'zod';

export const getAuditLogsSchema = z.object({
  query: z.object({
    userId: z.string().uuid().optional(),
    action: z.string().optional(),
    limit: z.preprocess((val) => Number(val || 50), z.number().min(1).max(100)).optional(),
    offset: z.preprocess((val) => Number(val || 0), z.number().min(0)).optional(),
  }),
});
