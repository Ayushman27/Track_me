import { z } from 'zod';

export const createReportSchema = z.object({
  body: z.object({
    title: z.string().min(3, 'Title must be at least 3 characters'),
    description: z.string().optional(),
    workSummary: z.string().min(5, 'Work summary must be at least 5 characters'),
    hoursWorked: z.number().min(0, 'Hours worked cannot be negative').max(24, 'Hours worked cannot exceed 24'),
    reportDate: z.string().datetime().or(z.string().date()).optional(),
    isDraft: z.boolean().optional(),
    content: z.string().optional(), // For backward compatibility
    attachments: z.array(
      z.object({
        fileUrl: z.string().min(1),
        fileName: z.string().min(1),
        fileType: z.string().optional(),
      })
    ).optional(),
  }),
});

export const updateReportSchema = z.object({
  params: z.object({
    id: z.string().uuid('Report ID must be a valid UUID'),
  }),
  body: z.object({
    title: z.string().min(3, 'Title must be at least 3 characters').optional(),
    description: z.string().optional(),
    workSummary: z.string().min(5, 'Work summary must be at least 5 characters').optional(),
    hoursWorked: z.number().min(0).max(24).optional(),
    reportDate: z.string().datetime().or(z.string().date()).optional(),
    isDraft: z.boolean().optional(),
    content: z.string().optional(), // For backward compatibility
    attachments: z.array(
      z.object({
        fileUrl: z.string().min(1),
        fileName: z.string().min(1),
        fileType: z.string().optional(),
      })
    ).optional(),
  }),
});

export const getReportByIdSchema = z.object({
  params: z.object({
    id: z.string().uuid('Report ID must be a valid UUID'),
  }),
});

export const getReportsQuerySchema = z.object({
  query: z.object({
    employeeId: z.string().uuid().optional(),
    startDate: z.string().datetime().or(z.string().date()).optional(),
    endDate: z.string().datetime().or(z.string().date()).optional(),
    status: z.string().optional(),
    page: z.string().optional(),
    limit: z.string().optional(),
  }),
});

export const approveRejectReportSchema = z.object({
  params: z.object({
    id: z.string().uuid('Report ID must be a valid UUID'),
  }),
});
