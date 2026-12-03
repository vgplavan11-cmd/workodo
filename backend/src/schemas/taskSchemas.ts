import { z } from 'zod';

const isoDateRegex = /^\d{4}-\d{2}-\d{2}$/;

const isoDateTimeSchema = z.string().refine((val) => !Number.isNaN(Date.parse(val)), {
  message: 'Must be a valid ISO 8601 date-time string',
});

export const calendarQuerySchema = z.object({
  from: z.string().regex(isoDateRegex, 'from must be YYYY-MM-DD'),
  to: z.string().regex(isoDateRegex, 'to must be YYYY-MM-DD'),
});

export const teamAssignedQuerySchema = z.object({
  from: z.string().regex(isoDateRegex, 'from must be YYYY-MM-DD'),
  to: z.string().regex(isoDateRegex, 'to must be YYYY-MM-DD'),
  memberId: z.string().trim().min(1).optional(),
});

export const createTaskSchema = z
  .object({
    title: z.string().trim().min(1, 'Title is required').max(120),
    description: z.string().trim().max(1000).optional().default(''),
    startAt: isoDateTimeSchema,
    endAt: isoDateTimeSchema,
    type: z.enum(['PERSONAL', 'ASSIGNED']).default('PERSONAL'),
    status: z.enum(['PENDING', 'IN_PROGRESS', 'COMPLETED']).optional().default('PENDING'),
    priority: z.enum(['LOW', 'MEDIUM', 'HIGH', 'URGENT']).optional().default('MEDIUM'),
    alertBeforeMinutes: z.number().int().min(0).max(10080).nullable().optional(),
    assigneeId: z.string().trim().min(1).nullable().optional(),
  })
  .refine((data) => Date.parse(data.endAt) >= Date.parse(data.startAt), {
    message: 'End time must be after or equal to start time',
    path: ['endAt'],
  })
  .refine((data) => data.type !== 'ASSIGNED' || Boolean(data.assigneeId), {
    message: 'Assignee is required for assigned tasks',
    path: ['assigneeId'],
  });

export const updateTaskSchema = z
  .object({
    title: z.string().trim().min(1, 'Title is required').max(120).optional(),
    description: z.string().trim().max(1000).optional(),
    startAt: isoDateTimeSchema.optional(),
    endAt: isoDateTimeSchema.optional(),
    status: z.enum(['PENDING', 'IN_PROGRESS', 'COMPLETED']).optional(),
    priority: z.enum(['LOW', 'MEDIUM', 'HIGH', 'URGENT']).optional(),
    alertBeforeMinutes: z.number().int().min(0).max(10080).nullable().optional(),
    assigneeId: z.string().trim().min(1).optional(),
  })
  .refine(
    (data) => {
      if (data.startAt && data.endAt) {
        return Date.parse(data.endAt) >= Date.parse(data.startAt);
      }
      return true;
    },
    {
      message: 'End time must be after or equal to start time',
      path: ['endAt'],
    }
  );

export type CalendarQuery = z.infer<typeof calendarQuerySchema>;
export type TeamAssignedQuery = z.infer<typeof teamAssignedQuerySchema>;
export type CreateTaskInput = z.infer<typeof createTaskSchema>;
export type UpdateTaskInput = z.infer<typeof updateTaskSchema>;
