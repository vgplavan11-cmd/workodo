import { z } from 'zod';

export const loginSchema = z.object({
  email: z.string().trim().email('Valid email is required'),
  password: z.string().min(1, 'Password is required'),
});

export const registerLeadSchema = z.object({
  name: z.string().trim().min(2, 'Name must be at least 2 characters').max(80),
  email: z.string().trim().email('Valid email is required').max(120),
  password: z.string().min(8, 'Password must be at least 8 characters').max(100),
});

export type LoginInput = z.infer<typeof loginSchema>;
export type RegisterLeadInput = z.infer<typeof registerLeadSchema>;
