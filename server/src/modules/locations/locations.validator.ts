import { z } from 'zod';

export const updateLocationSchema = z.object({
  body: z.object({
    latitude: z.number().min(-90).max(90),
    longitude: z.number().min(-180).max(180),
    accuracy: z.number().min(0),
    batteryPercentage: z.number().min(0).max(100),
    networkStatus: z.string().min(1),
    timestamp: z.string().datetime().optional(),
  }),
});

export const getCurrentLocationsSchema = z.object({
  query: z.object({
    employeeIds: z.preprocess(
      (val) => (typeof val === 'string' ? val.split(',') : val),
      z.array(z.string().uuid()).optional()
    ),
  }).optional(),
});

export const getLocationHistorySchema = z.object({
  query: z.object({
    employeeId: z.string().uuid('Employee ID must be a valid UUID').optional(), // Optional for employee self check
    startDate: z.string().datetime().optional(),
    endDate: z.string().datetime().optional(),
  }),
});

export const getEmployeeLocationParamsSchema = z.object({
  params: z.object({
    id: z.string().uuid('Employee ID must be a valid UUID'),
  }),
});
