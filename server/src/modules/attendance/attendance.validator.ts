import { z } from 'zod';

export const checkInSchema = z.object({
  body: z.object({
    checkInLatitude: z.number().or(z.string().transform((val) => parseFloat(val) || 0)).optional().default(0),
    checkInLongitude: z.number().or(z.string().transform((val) => parseFloat(val) || 0)).optional().default(0),
    checkInSelfieUrl: z.string().optional().nullable().default(''),
    remarks: z.string().optional().nullable(),
  }),
});

export const checkOutSchema = z.object({
  body: z.object({
    checkOutLatitude: z.number().or(z.string().transform((val) => parseFloat(val) || 0)).optional().default(0),
    checkOutLongitude: z.number().or(z.string().transform((val) => parseFloat(val) || 0)).optional().default(0),
    checkOutSelfieUrl: z.string().optional().nullable().default(''),
    remarks: z.string().optional().nullable(),
  }),
});

export const attendanceHistorySchema = z.object({
  query: z.object({
    employeeId: z.string().uuid().optional(),
    startDate: z.string().datetime({ precision: 3 }).or(z.string().date()).optional(),
    endDate: z.string().datetime({ precision: 3 }).or(z.string().date()).optional(),
  }),
});
