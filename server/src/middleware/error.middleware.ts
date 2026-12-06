import { Request, Response, NextFunction } from 'express';
import { AppError } from '../utils/AppError';
import { sendResponse } from '../utils/response';
import { logger } from '../utils/logger';

export const errorHandler = (
  err: Error,
  req: Request,
  res: Response,
  _next: NextFunction
) => {
  logger.error(`${err.name}: ${err.message}`, {
    stack: err.stack,
    path: req.path,
    method: req.method,
  });
  console.error('EXPRESS ERROR HANDLER:', err);

  if (err instanceof AppError) {
    return sendResponse(res, err.statusCode, false, err.message);
  }

  // Handle Prisma errors cleanly
  if (err.name === 'PrismaClientKnownRequestError') {
    const prismaErr = err as any;
    if (prismaErr.code === 'P2002') {
      const targets = Array.isArray(prismaErr.meta?.target)
        ? prismaErr.meta.target.join(', ')
        : 'field';
      const cleanField = targets.includes('phone')
        ? 'Phone number'
        : targets.includes('email')
        ? 'Email address'
        : targets;
      return sendResponse(
        res,
        400,
        false,
        `${cleanField} is already registered.`
      );
    }
    const causeMsg = prismaErr.meta?.cause || prismaErr.message || 'Constraint violation.';
    return sendResponse(
      res,
      400,
      false,
      `Database operation failed: ${causeMsg}`
    );
  }

  // Generic internal server error
  return sendResponse(
    res,
    500,
    false,
    process.env.NODE_ENV === 'production'
      ? 'An internal server error occurred.'
      : err.message
  );
};
