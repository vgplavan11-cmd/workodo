import { z } from 'zod';

export const createUserSchema = z.object({
  name: z.string().trim().min(2, 'Name must be at least 2 characters').max(80),
  email: z.string().trim().email('Valid email is required').max(120),
  password: z.string().min(8, 'Password must be at least 8 characters').max(100),
  role: z.enum(['TEAM_MEMBER', 'TEAM_LEAD']).optional().default('TEAM_MEMBER'),
});

export type CreateUserInput = z.infer<typeof createUserSchema>;
