import {
  DeleteCommand,
  DynamoDBDocumentClient,
  PutCommand,
  QueryCommand,
  TransactWriteCommand,
} from '@aws-sdk/lib-dynamodb';
import {
  buildTaskKeys,
  docClient,
  extractDateKey,
  KEY_PREFIX,
  TABLE_NAME,
} from '../db/dynamodb';
import { Task } from '../types/domain';

export interface StoredTask {
  task: Task;
  PK: string;
  SK: string;
}

export interface ITaskRepository {
  createTask(task: Task): Promise<Task>;
  findById(taskId: string): Promise<StoredTask | null>;
  queryByCalendarOwner(ownerId: string, fromDate: string, toDate: string): Promise<Task[]>;
  queryAssignedByLead(leadId: string, fromDate: string, toDate: string, memberId?: string): Promise<Task[]>;
  updateTask(existing: StoredTask, updated: Task): Promise<Task>;
  deleteTask(existing: StoredTask): Promise<void>;
}

function getCalendarOwnerId(task: Task): string {
  return task.type === 'ASSIGNED' && task.assigneeId ? task.assigneeId : task.ownerId;
}

function stripTaskKeys(item: Record<string, unknown>): Task {
  return {
    taskId: item.taskId as string,
    title: item.title as string,
    description: (item.description as string) ?? '',
    startAt: item.startAt as string,
    endAt: item.endAt as string,
    type: item.type as Task['type'],
    status: item.status as Task['status'],
    priority: (item.priority as Task['priority']) ?? 'MEDIUM',
    alertBeforeMinutes: (item.alertBeforeMinutes as number | null) ?? null,
    ownerId: item.ownerId as string,
    creatorId: item.creatorId as string,
    assigneeId: (item.assigneeId as string | null) ?? null,
    meetingUrl: (item.meetingUrl as string | null) ?? null,
    platformName: (item.platformName as string | null) ?? null,
    audienceType: (item.audienceType as Task['audienceType']) ?? null,
    attendeeIds: Array.isArray(item.attendeeIds) ? (item.attendeeIds as string[]) : undefined,
    createdAt: item.createdAt as string,
    updatedAt: item.updatedAt as string,
  };
}

export class DynamoTaskRepository implements ITaskRepository {
  constructor(
    private readonly client: DynamoDBDocumentClient = docClient,
    private readonly tableName: string = TABLE_NAME
  ) {}

  async createTask(task: Task): Promise<Task> {
    const calendarOwnerId = getCalendarOwnerId(task);
    const dateKey = extractDateKey(task.startAt);
    const keys = buildTaskKeys({
      calendarOwnerId,
      dateKey,
      taskId: task.taskId,
      type: task.type,
      creatorId: task.creatorId,
    });

    const item = {
      ...keys,
      entityType: 'TASK',
      ...task,
    };

    await this.client.send(
      new PutCommand({
        TableName: this.tableName,
        Item: item,
        ConditionExpression: 'attribute_not_exists(PK)',
      })
    );

    return stripTaskKeys(item as unknown as Record<string, unknown>);
  }

  async findById(taskId: string): Promise<StoredTask | null> {
    const res = await this.client.send(
      new QueryCommand({
        TableName: this.tableName,
        IndexName: 'GSI2',
        KeyConditionExpression: 'GSI2PK = :pk AND GSI2SK = :sk',
        ExpressionAttributeValues: {
          ':pk': `${KEY_PREFIX.TASK}${taskId}`,
          ':sk': `${KEY_PREFIX.TASK}${taskId}`,
        },
        Limit: 1,
      })
    );

    if (!res.Items || res.Items.length === 0) return null;
    const raw = res.Items[0];
    return {
      PK: raw.PK as string,
      SK: raw.SK as string,
      task: stripTaskKeys(raw),
    };
  }

  async queryByCalendarOwner(ownerId: string, fromDate: string, toDate: string): Promise<Task[]> {
    const tasks: Task[] = [];
    let lastEvaluatedKey: Record<string, unknown> | undefined;

    do {
      const res = await this.client.send(
        new QueryCommand({
          TableName: this.tableName,
          KeyConditionExpression: 'PK = :pk AND SK BETWEEN :fromSk AND :toSk',
          ExpressionAttributeValues: {
            ':pk': `${KEY_PREFIX.USER}${ownerId}`,
            ':fromSk': `${KEY_PREFIX.TASK}${fromDate}#`,
            ':toSk': `${KEY_PREFIX.TASK}${toDate}#\uffff`,
          },
          ExclusiveStartKey: lastEvaluatedKey,
        })
      );

      for (const item of res.Items ?? []) {
        tasks.push(stripTaskKeys(item));
      }
      lastEvaluatedKey = res.LastEvaluatedKey;
    } while (lastEvaluatedKey);

    return tasks;
  }

  async queryAssignedByLead(
    leadId: string,
    fromDate: string,
    toDate: string,
    memberId?: string
  ): Promise<Task[]> {
    const tasks: Task[] = [];
    let lastEvaluatedKey: Record<string, unknown> | undefined;

    do {
      const res = await this.client.send(
        new QueryCommand({
          TableName: this.tableName,
          IndexName: 'GSI1',
          KeyConditionExpression: 'GSI1PK = :pk AND GSI1SK BETWEEN :fromSk AND :toSk',
          ...(memberId
            ? {
                FilterExpression: 'assigneeId = :memberId OR contains(attendeeIds, :memberId)',
              }
            : {}),
          ExpressionAttributeValues: {
            ':pk': `${KEY_PREFIX.ASSIGNED_BY}${leadId}`,
            ':fromSk': `${KEY_PREFIX.TASK}${fromDate}#`,
            ':toSk': `${KEY_PREFIX.TASK}${toDate}#\uffff`,
            ...(memberId ? { ':memberId': memberId } : {}),
          },
          ExclusiveStartKey: lastEvaluatedKey,
        })
      );

      for (const item of res.Items ?? []) {
        tasks.push(stripTaskKeys(item));
      }
      lastEvaluatedKey = res.LastEvaluatedKey;
    } while (lastEvaluatedKey);

    return tasks;
  }

  async updateTask(existing: StoredTask, updated: Task): Promise<Task> {
    const newCalendarOwnerId = getCalendarOwnerId(updated);
    const newDateKey = extractDateKey(updated.startAt);
    const newKeys = buildTaskKeys({
      calendarOwnerId: newCalendarOwnerId,
      dateKey: newDateKey,
      taskId: updated.taskId,
      type: updated.type,
      creatorId: updated.creatorId,
    });

    const newItem = {
      ...newKeys,
      entityType: 'TASK',
      ...updated,
    };

    if (existing.PK === newKeys.PK && existing.SK === newKeys.SK) {
      await this.client.send(
        new PutCommand({
          TableName: this.tableName,
          Item: newItem,
        })
      );
    } else {
      await this.client.send(
        new TransactWriteCommand({
          TransactItems: [
            {
              Delete: {
                TableName: this.tableName,
                Key: { PK: existing.PK, SK: existing.SK },
              },
            },
            {
              Put: {
                TableName: this.tableName,
                Item: newItem,
              },
            },
          ],
        })
      );
    }

    return stripTaskKeys(newItem as unknown as Record<string, unknown>);
  }

  async deleteTask(existing: StoredTask): Promise<void> {
    await this.client.send(
      new DeleteCommand({
        TableName: this.tableName,
        Key: {
          PK: existing.PK,
          SK: existing.SK,
        },
      })
    );
  }
}
