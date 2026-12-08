import { Collection, Db, WithId } from 'mongodb';
import { getMongoDb } from '../db/mongodb';
import { Task } from '../types/domain';
import { ITaskRepository, StoredTask } from './taskRepository';

function stripMongoId(doc: WithId<Task>): Task {
  return {
    taskId: doc.taskId,
    title: doc.title,
    description: doc.description ?? '',
    startAt: doc.startAt,
    endAt: doc.endAt,
    type: doc.type,
    status: doc.status,
    priority: doc.priority ?? 'MEDIUM',
    alertBeforeMinutes: doc.alertBeforeMinutes ?? null,
    ownerId: doc.ownerId,
    creatorId: doc.creatorId,
    assigneeId: doc.assigneeId ?? null,
    meetingUrl: doc.meetingUrl ?? null,
    platformName: doc.platformName ?? null,
    audienceType: doc.audienceType ?? null,
    attendeeIds: doc.attendeeIds ?? undefined,
    createdAt: doc.createdAt,
    updatedAt: doc.updatedAt,
  };
}

export class MongoTaskRepository implements ITaskRepository {
  private readonly db?: Db;

  constructor(db?: Db) {
    this.db = db;
  }

  private get collection(): Collection<Task> {
    const database = this.db ?? getMongoDb();
    return database.collection<Task>('tasks');
  }

  async createTask(task: Task): Promise<Task> {
    await this.collection.insertOne({ ...task });
    return { ...task };
  }

  async findById(taskId: string): Promise<StoredTask | null> {
    const doc = await this.collection.findOne({ taskId });
    if (!doc) return null;

    const task = stripMongoId(doc);
    return {
      PK: task.taskId,
      SK: task.taskId,
      task,
    };
  }

  async queryByCalendarOwner(ownerId: string, fromDate: string, toDate: string): Promise<Task[]> {
    const docs = await this.collection
      .find({
        $or: [
          { type: 'PERSONAL', ownerId },
          { type: 'ASSIGNED', assigneeId: ownerId },
          { type: 'MEETING', attendeeIds: ownerId },
        ],
        startAt: {
          $gte: fromDate,
          $lte: `${toDate}\uffff`,
        },
      })
      .sort({ startAt: 1 })
      .toArray();

    return docs.map(stripMongoId);
  }

  async queryAssignedByLead(
    leadId: string,
    fromDate: string,
    toDate: string,
    memberId?: string
  ): Promise<Task[]> {
    const docs = await this.collection
      .find({
        type: { $in: ['ASSIGNED', 'MEETING'] },
        creatorId: leadId,
        ...(memberId
          ? {
              $or: [
                { assigneeId: memberId },
                { attendeeIds: memberId },
              ],
            }
          : {}),
        startAt: {
          $gte: fromDate,
          $lte: `${toDate}\uffff`,
        },
      })
      .sort({ startAt: 1 })
      .toArray();

    return docs.map(stripMongoId);
  }

  async updateTask(existing: StoredTask, updated: Task): Promise<Task> {
    await this.collection.replaceOne({ taskId: existing.task.taskId }, { ...updated });
    return { ...updated };
  }

  async deleteTask(existing: StoredTask): Promise<void> {
    await this.collection.deleteOne({ taskId: existing.task.taskId });
  }
}
