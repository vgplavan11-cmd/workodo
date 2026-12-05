import {
  DeleteCommand,
  DynamoDBDocumentClient,
  GetCommand,
  PutCommand,
  QueryCommand,
} from '@aws-sdk/lib-dynamodb';
import { buildUserKeys, docClient, KEY_PREFIX, TABLE_NAME } from '../db/dynamodb';
import { User } from '../types/domain';

export interface IUserRepository {
  createUser(user: User): Promise<User>;
  findById(userId: string): Promise<User | null>;
  findByEmail(email: string): Promise<User | null>;
  listAll(): Promise<User[]>;
  updateUser(user: User): Promise<User>;
  deleteUser(userId: string): Promise<void>;
}

interface UserDynamoItem extends User {
  PK: string;
  SK: string;
  GSI1PK: string;
  GSI1SK: string;
  GSI2PK: string;
  GSI2SK: string;
  entityType: 'USER';
}

function stripKeys(item: Record<string, unknown>): User {
  return {
    userId: item.userId as string,
    name: item.name as string,
    email: item.email as string,
    passwordHash: item.passwordHash as string,
    role: item.role as User['role'],
    teamLeadId: (item.teamLeadId as string | null) ?? null,
    createdAt: item.createdAt as string,
    updatedAt: item.updatedAt as string,
  };
}

export class DynamoUserRepository implements IUserRepository {
  constructor(
    private readonly client: DynamoDBDocumentClient = docClient,
    private readonly tableName: string = TABLE_NAME
  ) {}

  async createUser(user: User): Promise<User> {
    const keys = buildUserKeys(user.userId, user.email);
    const item: UserDynamoItem = {
      ...keys,
      entityType: 'USER',
      ...user,
      email: user.email.trim().toLowerCase(),
    };

    await this.client.send(
      new PutCommand({
        TableName: this.tableName,
        Item: item,
        ConditionExpression: 'attribute_not_exists(PK)',
      })
    );

    return stripKeys(item as unknown as Record<string, unknown>);
  }

  async findById(userId: string): Promise<User | null> {
    const res = await this.client.send(
      new GetCommand({
        TableName: this.tableName,
        Key: {
          PK: `${KEY_PREFIX.USER}${userId}`,
          SK: KEY_PREFIX.PROFILE,
        },
      })
    );

    if (!res.Item) return null;
    return stripKeys(res.Item);
  }

  async findByEmail(email: string): Promise<User | null> {
    const normalized = email.trim().toLowerCase();
    const res = await this.client.send(
      new QueryCommand({
        TableName: this.tableName,
        IndexName: 'GSI2',
        KeyConditionExpression: 'GSI2PK = :pk AND GSI2SK = :sk',
        ExpressionAttributeValues: {
          ':pk': `${KEY_PREFIX.EMAIL}${normalized}`,
          ':sk': KEY_PREFIX.PROFILE,
        },
        Limit: 1,
      })
    );

    if (!res.Items || res.Items.length === 0) return null;
    return stripKeys(res.Items[0]);
  }

  async listAll(): Promise<User[]> {
    const users: User[] = [];
    let lastEvaluatedKey: Record<string, unknown> | undefined;

    do {
      const res = await this.client.send(
        new QueryCommand({
          TableName: this.tableName,
          IndexName: 'GSI1',
          KeyConditionExpression: 'GSI1PK = :pk',
          ExpressionAttributeValues: {
            ':pk': KEY_PREFIX.USERS_PARTITION,
          },
          ExclusiveStartKey: lastEvaluatedKey,
        })
      );

      for (const item of res.Items ?? []) {
        users.push(stripKeys(item));
      }
      lastEvaluatedKey = res.LastEvaluatedKey;
    } while (lastEvaluatedKey);

    users.sort((a, b) => a.name.localeCompare(b.name));
    return users;
  }

  async updateUser(user: User): Promise<User> {
    const keys = buildUserKeys(user.userId, user.email);
    const item: UserDynamoItem = {
      ...keys,
      entityType: 'USER',
      ...user,
      email: user.email.trim().toLowerCase(),
    };

    await this.client.send(
      new PutCommand({
        TableName: this.tableName,
        Item: item,
      })
    );

    return stripKeys(item as unknown as Record<string, unknown>);
  }

  async deleteUser(userId: string): Promise<void> {
    await this.client.send(
      new DeleteCommand({
        TableName: this.tableName,
        Key: {
          PK: `${KEY_PREFIX.USER}${userId}`,
          SK: KEY_PREFIX.PROFILE,
        },
      })
    );
  }
}
