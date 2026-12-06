import { Response, NextFunction } from 'express';
import { AuthenticatedRequest } from './auth.middleware';
import { AppError } from '../utils/AppError';
import { RoleName } from '@prisma/client';

export const authorize = (allowedRoles: RoleName[]) => {
  return (req: AuthenticatedRequest, _res: Response, next: NextFunction) => {
    if (!req.user) {
      return next(new AppError('Unauthorized: Access denied.', 401));
    }

    const hasRole = allowedRoles.includes(req.user.role as RoleName);
    if (!hasRole) {
      return next(
        new AppError('Forbidden: You do not have permission to access this resource.', 403)
      );
    }

    next();
  };
};
