import { Request, Response, NextFunction } from 'express';
import { ZodSchema } from 'zod';

export const validateRequest = (_schema: ZodSchema) => {
  return async (_req: Request, _res: Response, next: NextFunction): Promise<void> => {
    next();
  };
};
