import { buildTaskKeys, extractDateKey } from '../src/db/dynamodb';
import { ITaskRepository, StoredTask } from '../src/repositories/taskRepository';
import { IUserRepository } from '../src/repositories/userRepository';
import { Task, User } from '../src/types/domain';

export class InMemoryUserRepository implements IUserRepository {
  private users = new Map<string, User>();

  async createUser(user: User): Promise<User> {
    const normalized = { ...user, email: user.email.trim().toLowerCase() };
    this.users.set(normalized.userId, normalized);
    return normalized;
  }

  async findById(userId: string): Promise<User | null> {
    return this.users.get(userId) ?? null;
  }

  async findByEmail(email: string): Promise<User | null> {
    const target = email.trim().toLowerCase();
    for (const user of this.users.values()) {
      if (user.email === target) return user;
    }
    return null;
  }

  async listAll(): Promise<User[]> {
    return Array.from(this.users.values()).sort((a, b) => a.name.localeCompare(b.name));
  }

  async updateUser(user: User): Promise<User> {
    const normalized = { ...user, email: user.email.trim().toLowerCase() };
    this.users.set(normalized.userId, normalized);
    return normalized;
  }

  async deleteUser(userId: string): Promise<void> {
    this.users.delete(userId);
  }
}

export class InMemoryTaskRepository implements ITaskRepository {
  private items = new Map<string, StoredTask>();

  private makeKey(pk: string, sk: string): string {
    return `${pk}||${sk}`;
  }

  async createTask(task: Task): Promise<Task> {
    const calendarOwnerId = task.type === 'ASSIGNED' && task.assigneeId ? task.assigneeId : task.ownerId;
    const keys = buildTaskKeys({
      calendarOwnerId,
      dateKey: extractDateKey(task.startAt),
      taskId: task.taskId,
      type: task.type,
      creatorId: task.creatorId,
    });
    this.items.set(this.makeKey(keys.PK, keys.SK), {
      PK: keys.PK,
      SK: keys.SK,
      task: { ...task },
    });
    return { ...task };
  }

  async findById(taskId: string): Promise<StoredTask | null> {
    for (const stored of this.items.values()) {
      if (stored.task.taskId === taskId) {
        return {
          PK: stored.PK,
          SK: stored.SK,
          task: { ...stored.task },
        };
      }
    }
    return null;
  }

  async queryByCalendarOwner(ownerId: string, fromDate: string, toDate: string): Promise<Task[]> {
    const targetPk = `USER#${ownerId}`;
    const results: Task[] = [];
    for (const stored of this.items.values()) {
      if (stored.PK !== targetPk) continue;
      const dateKey = extractDateKey(stored.task.startAt);
      if (dateKey >= fromDate && dateKey <= toDate) {
        results.push({ ...stored.task });
      }
    }
    return results;
  }

  async queryAssignedByLead(
    leadId: string,
    fromDate: string,
    toDate: string,
    memberId?: string
  ): Promise<Task[]> {
    const results: Task[] = [];
    for (const stored of this.items.values()) {
      const t = stored.task;
      if ((t.type !== 'ASSIGNED' && t.type !== 'MEETING') || t.creatorId !== leadId) continue;
      if (memberId && t.assigneeId !== memberId && !t.attendeeIds?.includes(memberId)) continue;
      const dateKey = extractDateKey(t.startAt);
      if (dateKey >= fromDate && dateKey <= toDate) {
        results.push({ ...t });
      }
    }
    return results;
  }

  async updateTask(existing: StoredTask, updated: Task): Promise<Task> {
    this.items.delete(this.makeKey(existing.PK, existing.SK));
    const calendarOwnerId =
      updated.type === 'ASSIGNED' && updated.assigneeId ? updated.assigneeId : updated.ownerId;
    const keys = buildTaskKeys({
      calendarOwnerId,
      dateKey: extractDateKey(updated.startAt),
      taskId: updated.taskId,
      type: updated.type,
      creatorId: updated.creatorId,
    });
    this.items.set(this.makeKey(keys.PK, keys.SK), {
      PK: keys.PK,
      SK: keys.SK,
      task: { ...updated },
    });
    return { ...updated };
  }

  async deleteTask(existing: StoredTask): Promise<void> {
    this.items.delete(this.makeKey(existing.PK, existing.SK));
  }
}
