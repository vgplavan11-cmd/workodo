import dotenv from 'dotenv';
import { z } from 'zod';

dotenv.config();

const envSchema = z.object({
  PORT: z.coerce.number().int().positive().default(3000),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  JWT_SECRET: z.string().min(16).default('dev-only-secret-change-in-production-32chars'),
  JWT_EXPIRES_IN: z.string().default('1d'),
  DB_PROVIDER: z.enum(['mongodb', 'dynamodb']).default('mongodb'),
  MONGODB_URI: z.string().optional(),
  MONGODB_DB_NAME: z.string().default('workodo'),
  AWS_REGION: z.string().default('us-east-1'),
  AWS_ACCESS_KEY_ID: z.string().optional(),
  AWS_SECRET_ACCESS_KEY: z.string().optional(),
  DYNAMODB_TABLE_NAME: z.string().default('TaskManager'),
  DYNAMODB_ENDPOINT: z.string().optional(),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  console.error('Invalid environment configuration:', parsed.error.flatten().fieldErrors);
  process.exit(1);
}

export const env = parsed.data;
