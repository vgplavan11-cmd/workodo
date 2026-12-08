export type UserRole = 'TEAM_LEAD' | 'TEAM_MEMBER';

export type TaskType = 'PERSONAL' | 'ASSIGNED' | 'MEETING';

export type TaskStatus = 'PENDING' | 'IN_PROGRESS' | 'COMPLETED';

export type TaskPriority = 'LOW' | 'MEDIUM' | 'HIGH' | 'URGENT';

export type AudienceType = 'ALL' | 'SELECTED';

export interface User {
  userId: string;
  name: string;
  email: string;
  passwordHash: string;
  role: UserRole;
  teamLeadId?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface PublicUser {
  userId: string;
  name: string;
  email: string;
  role: UserRole;
  teamLeadId?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface Task {
  taskId: string;
  title: string;
  description: string;
  startAt: string;
  endAt: string;
  type: TaskType;
  status: TaskStatus;
  priority: TaskPriority;
  alertBeforeMinutes?: number | null;
  ownerId: string;
  creatorId: string;
  assigneeId: string | null;
  assigneeName?: string | null;
  creatorName?: string | null;
  meetingUrl?: string | null;
  platformName?: string | null;
  audienceType?: AudienceType | null;
  attendeeIds?: string[];
  attendeeNames?: string[];
  createdAt: string;
  updatedAt: string;
}

export interface AuthenticatedUser {
  userId: string;
  email: string;
  role: UserRole;
  name: string;
}

export function toPublicUser(user: User): PublicUser {
  return {
    userId: user.userId,
    name: user.name,
    email: user.email,
    role: user.role,
    teamLeadId: user.teamLeadId ?? null,
    createdAt: user.createdAt,
    updatedAt: user.updatedAt,
  };
}
