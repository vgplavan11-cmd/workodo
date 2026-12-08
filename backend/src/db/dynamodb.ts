import { DynamoDBClient, DynamoDBClientConfig } from '@aws-sdk/client-dynamodb';
import { DynamoDBDocumentClient } from '@aws-sdk/lib-dynamodb';
import { env } from '../config/env';

export function createDynamoClient(): DynamoDBClient {
  const config: DynamoDBClientConfig = {
    region: env.AWS_REGION,
  };

  if (env.DYNAMODB_ENDPOINT && env.DYNAMODB_ENDPOINT.trim().length > 0) {
    config.endpoint = env.DYNAMODB_ENDPOINT.trim();
  }

  if (env.AWS_ACCESS_KEY_ID && env.AWS_SECRET_ACCESS_KEY) {
    config.credentials = {
      accessKeyId: env.AWS_ACCESS_KEY_ID,
      secretAccessKey: env.AWS_SECRET_ACCESS_KEY,
    };
  }

  return new DynamoDBClient(config);
}

export const dynamoClient = createDynamoClient();

export const docClient = DynamoDBDocumentClient.from(dynamoClient, {
  marshallOptions: {
    removeUndefinedValues: true,
    convertEmptyValues: false,
  },
});

export const TABLE_NAME = env.DYNAMODB_TABLE_NAME;

export const KEY_PREFIX = {
  USER: 'USER#',
  PROFILE: 'PROFILE',
  USERS_PARTITION: 'USERS',
  EMAIL: 'EMAIL#',
  TASK: 'TASK#',
  ASSIGNED_BY: 'ASSIGNED_BY#',
} as const;

/**
 * Extracts YYYY-MM-DD from an ISO 8601 datetime or date string.
 */
export function extractDateKey(isoString: string): string {
  return isoString.slice(0, 10);
}

export function buildUserKeys(userId: string, email: string) {
  return {
    PK: `${KEY_PREFIX.USER}${userId}`,
    SK: KEY_PREFIX.PROFILE,
    GSI1PK: KEY_PREFIX.USERS_PARTITION,
    GSI1SK: `${KEY_PREFIX.USER}${userId}`,
    GSI2PK: `${KEY_PREFIX.EMAIL}${email.trim().toLowerCase()}`,
    GSI2SK: KEY_PREFIX.PROFILE,
  };
}

export function buildTaskKeys(params: {
  calendarOwnerId: string;
  dateKey: string;
  taskId: string;
  type: 'PERSONAL' | 'ASSIGNED' | 'MEETING';
  creatorId: string;
}) {
  const sk = `${KEY_PREFIX.TASK}${params.dateKey}#${params.taskId}`;
  return {
    PK: `${KEY_PREFIX.USER}${params.calendarOwnerId}`,
    SK: sk,
    ...(params.type === 'ASSIGNED' || params.type === 'MEETING'
      ? {
          GSI1PK: `${KEY_PREFIX.ASSIGNED_BY}${params.creatorId}`,
          GSI1SK: sk,
        }
      : {}),
    GSI2PK: `${KEY_PREFIX.TASK}${params.taskId}`,
    GSI2SK: `${KEY_PREFIX.TASK}${params.taskId}`,
  };
}
