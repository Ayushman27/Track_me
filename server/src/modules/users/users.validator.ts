import { z } from 'zod';
import { RoleName } from '@prisma/client';

export const createUserSchema = z.object({
  body: z.object({
    phoneNumber: z.string().min(10).max(15).regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format'),
    firstName: z.string().min(1, 'First name is required'),
    lastName: z.string().min(1, 'Last name is required'),
    email: z.string().email('Invalid email address').optional(),
    password: z.string().min(6, 'Password must be at least 6 characters'),
    roleName: z.nativeEnum(RoleName),
    managerId: z.string().uuid('Manager ID must be a valid UUID').optional(),
    department: z.string().optional(),
    designation: z.string().optional(),
    primaryLocation: z.string().optional(),
  }),
});

export const updateUserSchema = z.object({
  params: z.object({
    id: z.string().uuid('User ID must be a valid UUID'),
  }),
  body: z.object({
    phoneNumber: z.string().min(10).max(15).regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format').optional(),
    firstName: z.string().min(1).optional(),
    lastName: z.string().min(1).optional(),
    email: z.string().email().optional(),
    roleName: z.nativeEnum(RoleName).optional(),
    managerId: z.string().uuid().nullable().optional(),
    department: z.string().optional(),
    designation: z.string().optional(),
    primaryLocation: z.string().optional(),
    isActive: z.boolean().optional(),
  }),
});

export const getUserByIdSchema = z.object({
  params: z.object({
    id: z.string().uuid('User ID must be a valid UUID'),
  }),
});

export const getUsersQuerySchema = z.object({
  query: z.object({
    roleName: z.nativeEnum(RoleName).optional(),
    managerId: z.string().uuid().optional(),
    department: z.string().optional(),
    search: z.string().optional(),
    page: z.string().optional(),
    limit: z.string().optional(),
  }),
});

export const updateProfileSchema = z.object({
  body: z.object({
    firstName: z.string().min(1).optional(),
    lastName: z.string().min(1).optional(),
    email: z.string().email('Invalid email address').optional(),
    phoneNumber: z.string().min(10).max(15).regex(/^\+?[1-9]\d{1,14}$/, 'Invalid phone number format').optional(),
    password: z.string().min(6, 'Password must be at least 6 characters long').optional(),
  }),
});
