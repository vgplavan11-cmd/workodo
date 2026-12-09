import { v4 as uuidv4 } from 'uuid';
import { ITaskRepository } from '../repositories/taskRepository';
import { IUserRepository } from '../repositories/userRepository';
import { CreateMeetingInput, CreateTaskInput, UpdateTaskInput } from '../schemas/taskSchemas';
import { AuthenticatedUser, Task } from '../types/domain';
import { BadRequestError, ForbiddenError, NotFoundError } from '../utils/errors';
import { parseMeetingUrl } from '../utils/meetingUrl';

export class TaskService {
  constructor(
    private readonly taskRepo: ITaskRepository,
    private readonly userRepo: IUserRepository
  ) {}

  private async enrichTasks(tasks: Task[]): Promise<Task[]> {
    if (tasks.length === 0) return [];
    const users = await this.userRepo.listAll();
    const userMap = new Map(users.map((u) => [u.userId, u.name]));

    return tasks
      .map((t) => ({
        ...t,
        assigneeName: t.assigneeId ? userMap.get(t.assigneeId) ?? null : null,
        creatorName: userMap.get(t.creatorId) ?? null,
        attendeeNames: t.attendeeIds
          ? t.attendeeIds
              .map((id) => userMap.get(id))
              .filter((name): name is string => Boolean(name))
          : undefined,
      }))
      .sort((a, b) => Date.parse(a.startAt) - Date.parse(b.startAt));
  }

  async getCalendarTasks(actor: AuthenticatedUser, from: string, to: string): Promise<Task[]> {
    if (from > to) {
      throw new BadRequestError('"from" date must be before or equal to "to" date', 'INVALID_DATE_RANGE');
    }

    const ownTasks = await this.taskRepo.queryByCalendarOwner(actor.userId, from, to);

    if (actor.role !== 'TEAM_LEAD') {
      const merged = new Map<string, Task>();
      for (const t of ownTasks) {
        merged.set(t.taskId, t);
      }
      const user = await this.userRepo.findById(actor.userId);
      if (user?.teamLeadId) {
        const teamMeetings = await this.taskRepo.queryAssignedByLead(
          user.teamLeadId,
          from,
          to,
          actor.userId
        );
        for (const t of teamMeetings) {
          if (t.type === 'MEETING' && (t.attendeeIds?.includes(actor.userId) || t.audienceType === 'ALL')) {
            merged.set(t.taskId, t);
          }
        }
      }
      return this.enrichTasks(Array.from(merged.values()));
    }

    const assignedByLead = await this.taskRepo.queryAssignedByLead(actor.userId, from, to);
    const merged = new Map<string, Task>();
    for (const t of ownTasks) {
      merged.set(t.taskId, t);
    }
    for (const t of assignedByLead) {
      merged.set(t.taskId, t);
    }

    return this.enrichTasks(Array.from(merged.values()));
  }

  async getTeamAssignedTasks(
    actor: AuthenticatedUser,
    from: string,
    to: string,
    memberId?: string
  ): Promise<Task[]> {
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can view team assigned tasks');
    }

    if (from > to) {
      throw new BadRequestError('"from" date must be before or equal to "to" date', 'INVALID_DATE_RANGE');
    }

    const tasks = await this.taskRepo.queryAssignedByLead(actor.userId, from, to, memberId);
    return this.enrichTasks(tasks);
  }

  async getTaskById(actor: AuthenticatedUser, taskId: string): Promise<Task> {
    const stored = await this.taskRepo.findById(taskId);
    if (!stored) {
      throw new NotFoundError('Task not found', 'TASK_NOT_FOUND');
    }

    const task = stored.task;
    if (task.type === 'PERSONAL') {
      if (task.ownerId !== actor.userId) {
        throw new ForbiddenError('You cannot access another user\'s personal task');
      }
    } else if (task.type === 'MEETING') {
      const isAttendee = task.attendeeIds?.includes(actor.userId) ?? false;
      const isCreatorLead = actor.role === 'TEAM_LEAD' && task.creatorId === actor.userId;
      if (!isAttendee && !isCreatorLead) {
        throw new ForbiddenError('You do not have permission to view this meeting');
      }
    } else {
      const isAssignee = task.assigneeId === actor.userId;
      const isCreatorLead = actor.role === 'TEAM_LEAD' && task.creatorId === actor.userId;
      if (!isAssignee && !isCreatorLead) {
        throw new ForbiddenError('You do not have permission to view this task');
      }
    }

    const [enriched] = await this.enrichTasks([task]);
    return enriched;
  }

  async createTask(actor: AuthenticatedUser, input: CreateTaskInput): Promise<Task> {
    const now = new Date().toISOString();

    if (input.type === 'PERSONAL') {
      const task: Task = {
        taskId: uuidv4(),
        title: input.title,
        description: input.description ?? '',
        startAt: input.startAt,
        endAt: input.endAt,
        type: 'PERSONAL',
        status: input.status ?? 'PENDING',
        priority: input.priority ?? 'MEDIUM',
        alertBeforeMinutes: input.alertBeforeMinutes ?? null,
        ownerId: actor.userId,
        creatorId: actor.userId,
        assigneeId: null,
        createdAt: now,
        updatedAt: now,
      };
      const created = await this.taskRepo.createTask(task);
      const [enriched] = await this.enrichTasks([created]);
      return enriched;
    }

    if (input.type === 'MEETING') {
      if (actor.role !== 'TEAM_LEAD') {
        throw new ForbiddenError('Only Team Lead can schedule team meetings');
      }

      let meetingUrl: string | null = null;
      let platformName: string | null = 'Offline';
      if (input.meetingUrl && input.meetingUrl.trim().length > 0) {
        try {
          const parsedUrl = parseMeetingUrl(input.meetingUrl);
          meetingUrl = parsedUrl.normalizedUrl;
          platformName = parsedUrl.platformName;
        } catch (err) {
          throw new BadRequestError(
            err instanceof Error ? err.message : 'Invalid meeting link',
            'INVALID_MEETING_URL'
          );
        }
      }

      const audienceType = input.audienceType ?? 'ALL';
      const allUsers = await this.userRepo.listAll();
      const teamMembers = allUsers.filter((u) => u.teamLeadId === actor.userId);
      const teamMemberIds = new Set(teamMembers.map((u) => u.userId));

      let resolvedAttendees: string[];
      if (audienceType === 'ALL') {
        resolvedAttendees = Array.from(new Set([actor.userId, ...teamMembers.map((m) => m.userId)]));
      } else {
        const requested = input.attendeeIds ?? [];
        if (requested.length === 0) {
          throw new BadRequestError('Select at least one team member', 'ATTENDEES_REQUIRED');
        }
        for (const id of requested) {
          if (id !== actor.userId && !teamMemberIds.has(id)) {
            throw new ForbiddenError('You can only invite members of your own team');
          }
        }
        resolvedAttendees = Array.from(new Set([actor.userId, ...requested]));
      }

      const task: Task = {
        taskId: uuidv4(),
        title: input.title,
        description: input.description ?? '',
        startAt: input.startAt,
        endAt: input.endAt,
        type: 'MEETING',
        status: 'PENDING',
        priority: input.priority ?? 'MEDIUM',
        alertBeforeMinutes: input.alertBeforeMinutes ?? 15,
        ownerId: actor.userId,
        creatorId: actor.userId,
        assigneeId: null,
        meetingUrl,
        platformName,
        audienceType,
        attendeeIds: resolvedAttendees,
        createdAt: now,
        updatedAt: now,
      };

      const created = await this.taskRepo.createTask(task);
      const [enriched] = await this.enrichTasks([created]);
      return enriched;
    }

    // ASSIGNED task
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can assign tasks to team members');
    }

    const assigneeId = input.assigneeId!;
    const assignee = await this.userRepo.findById(assigneeId);
    if (!assignee) {
      throw new NotFoundError('Assigned team member not found', 'ASSIGNEE_NOT_FOUND');
    }
    if (assignee.teamLeadId !== actor.userId && assignee.userId !== actor.userId) {
      throw new ForbiddenError('You can only assign tasks to members of your own team');
    }

    const task: Task = {
      taskId: uuidv4(),
      title: input.title,
      description: input.description ?? '',
      startAt: input.startAt,
      endAt: input.endAt,
      type: 'ASSIGNED',
      status: input.status ?? 'PENDING',
      priority: input.priority ?? 'MEDIUM',
      alertBeforeMinutes: input.alertBeforeMinutes ?? null,
      ownerId: assignee.userId,
      creatorId: actor.userId,
      assigneeId: assignee.userId,
      createdAt: now,
      updatedAt: now,
    };

    const created = await this.taskRepo.createTask(task);
    const [enriched] = await this.enrichTasks([created]);
    return enriched;
  }

  async createMeeting(actor: AuthenticatedUser, input: CreateMeetingInput): Promise<Task> {
    return this.createTask(actor, {
      title: input.title,
      description: input.description,
      startAt: input.startAt,
      endAt: input.endAt,
      type: 'MEETING',
      status: 'PENDING',
      priority: 'MEDIUM',
      alertBeforeMinutes: input.alertBeforeMinutes ?? 15,
      meetingUrl: input.meetingUrl,
      audienceType: input.audienceType,
      attendeeIds: input.attendeeIds,
    });
  }

  async updateTask(actor: AuthenticatedUser, taskId: string, input: UpdateTaskInput): Promise<Task> {
    const stored = await this.taskRepo.findById(taskId);
    if (!stored) {
      throw new NotFoundError('Task not found', 'TASK_NOT_FOUND');
    }

    const existing = stored.task;

    if (existing.type === 'PERSONAL') {
      if (existing.ownerId !== actor.userId) {
        throw new ForbiddenError('You cannot modify another user\'s personal task');
      }
      if (input.assigneeId !== undefined) {
        throw new BadRequestError('Personal tasks cannot be assigned to another user', 'INVALID_UPDATE');
      }
    } else if (existing.type === 'MEETING') {
      if (actor.role !== 'TEAM_LEAD' || existing.creatorId !== actor.userId) {
        throw new ForbiddenError('Only the scheduling Team Lead can modify this meeting');
      }
    } else {
      const isCreatorLead = actor.role === 'TEAM_LEAD' && existing.creatorId === actor.userId;
      const isAssignee = existing.assigneeId === actor.userId;
      if (!isCreatorLead && !isAssignee) {
        throw new ForbiddenError('You do not have permission to modify this assigned task');
      }
      if (!isCreatorLead && isAssignee) {
        const hasRestrictedFields =
          input.title !== undefined ||
          input.description !== undefined ||
          input.startAt !== undefined ||
          input.endAt !== undefined ||
          input.priority !== undefined ||
          input.alertBeforeMinutes !== undefined ||
          input.assigneeId !== undefined;
        if (hasRestrictedFields) {
          throw new ForbiddenError('Assigned members can only update task status');
        }
      }
      if (isCreatorLead && !isAssignee && input.status !== undefined) {
        throw new ForbiddenError('Only the assigned member can update task completion status');
      }
    }

    let nextAssigneeId = existing.assigneeId;
    let nextOwnerId = existing.ownerId;

    if (existing.type === 'ASSIGNED' && input.assigneeId && input.assigneeId !== existing.assigneeId) {
      const newAssignee = await this.userRepo.findById(input.assigneeId);
      if (!newAssignee) {
        throw new NotFoundError('New assignee not found', 'ASSIGNEE_NOT_FOUND');
      }
      if (newAssignee.teamLeadId !== actor.userId && newAssignee.userId !== actor.userId) {
        throw new ForbiddenError('You can only assign tasks to members of your own team');
      }
      nextAssigneeId = newAssignee.userId;
      nextOwnerId = newAssignee.userId;
    }

    const nextStartAt = input.startAt ?? existing.startAt;
    const nextEndAt = input.endAt ?? existing.endAt;
    if (Date.parse(nextEndAt) < Date.parse(nextStartAt)) {
      throw new BadRequestError('End time must be after or equal to start time', 'INVALID_TIME_RANGE');
    }

    const updated: Task = {
      ...existing,
      title: input.title ?? existing.title,
      description: input.description ?? existing.description,
      startAt: nextStartAt,
      endAt: nextEndAt,
      status: input.status ?? existing.status,
      priority: input.priority ?? existing.priority ?? 'MEDIUM',
      alertBeforeMinutes:
        input.alertBeforeMinutes !== undefined
          ? input.alertBeforeMinutes
          : (existing.alertBeforeMinutes ?? null),
      ownerId: nextOwnerId,
      assigneeId: nextAssigneeId,
      updatedAt: new Date().toISOString(),
    };

    const saved = await this.taskRepo.updateTask(stored, updated);
    const [enriched] = await this.enrichTasks([saved]);
    return enriched;
  }

  async deleteTask(actor: AuthenticatedUser, taskId: string): Promise<void> {
    const stored = await this.taskRepo.findById(taskId);
    if (!stored) {
      throw new NotFoundError('Task not found', 'TASK_NOT_FOUND');
    }

    const existing = stored.task;
    if (existing.type === 'PERSONAL') {
      if (existing.ownerId !== actor.userId) {
        throw new ForbiddenError('You cannot delete another user\'s personal task');
      }
    } else {
      if (actor.role !== 'TEAM_LEAD' || existing.creatorId !== actor.userId) {
        throw new ForbiddenError('Only the assigning Team Lead can delete an assigned task');
      }
    }

    await this.taskRepo.deleteTask(stored);
  }
}
