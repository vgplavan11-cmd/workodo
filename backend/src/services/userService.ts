import bcrypt from 'bcryptjs';
import { v4 as uuidv4 } from 'uuid';
import { IUserRepository } from '../repositories/userRepository';
import { CreateUserInput, UpdateUserInput } from '../schemas/userSchemas';
import { AuthenticatedUser, PublicUser, toPublicUser, User } from '../types/domain';
import { BadRequestError, ConflictError, ForbiddenError, NotFoundError } from '../utils/errors';

const BCRYPT_ROUNDS = 10;

export class UserService {
  constructor(private readonly userRepo: IUserRepository) {}

  async listUsers(actor: AuthenticatedUser): Promise<PublicUser[]> {
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can view team members');
    }

    const users = await this.userRepo.listAll();
    // Private workspace isolation: each Team Lead only sees themselves and members they created
    return users
      .filter((u) => u.userId === actor.userId || u.teamLeadId === actor.userId)
      .map(toPublicUser);
  }

  async createUser(actor: AuthenticatedUser, input: CreateUserInput): Promise<PublicUser> {
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can create member accounts');
    }

    const normalizedEmail = input.email.trim().toLowerCase();
    const existing = await this.userRepo.findByEmail(normalizedEmail);
    if (existing) {
      throw new ConflictError('An account with this email already exists', 'EMAIL_EXISTS');
    }

    const now = new Date().toISOString();
    const passwordHash = await bcrypt.hash(input.password, BCRYPT_ROUNDS);

    const user: User = {
      userId: uuidv4(),
      name: input.name.trim(),
      email: normalizedEmail,
      passwordHash,
      role: input.role ?? 'TEAM_MEMBER',
      teamLeadId: actor.userId,
      createdAt: now,
      updatedAt: now,
    };

    const created = await this.userRepo.createUser(user);
    return toPublicUser(created);
  }

  async updateUser(
    actor: AuthenticatedUser,
    userId: string,
    input: UpdateUserInput
  ): Promise<PublicUser> {
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can update member accounts');
    }

    const existing = await this.userRepo.findById(userId);
    if (!existing) {
      throw new NotFoundError('User not found', 'USER_NOT_FOUND');
    }

    if (existing.userId !== actor.userId && existing.teamLeadId !== actor.userId) {
      throw new ForbiddenError('You can only update members in your own team');
    }

    let nextEmail = existing.email;
    if (input.email !== undefined) {
      const normalizedEmail = input.email.trim().toLowerCase();
      if (normalizedEmail !== existing.email) {
        const collision = await this.userRepo.findByEmail(normalizedEmail);
        if (collision && collision.userId !== userId) {
          throw new ConflictError('An account with this email already exists', 'EMAIL_EXISTS');
        }
        nextEmail = normalizedEmail;
      }
    }

    const nextPasswordHash = input.password
      ? await bcrypt.hash(input.password, BCRYPT_ROUNDS)
      : existing.passwordHash;

    const updated: User = {
      ...existing,
      name: input.name !== undefined ? input.name.trim() : existing.name,
      email: nextEmail,
      passwordHash: nextPasswordHash,
      updatedAt: new Date().toISOString(),
    };

    const saved = await this.userRepo.updateUser(updated);
    return toPublicUser(saved);
  }

  async deleteUser(actor: AuthenticatedUser, userId: string): Promise<void> {
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can remove member accounts');
    }

    if (actor.userId === userId) {
      throw new BadRequestError('You cannot delete your own account', 'CANNOT_DELETE_SELF');
    }

    const existing = await this.userRepo.findById(userId);
    if (!existing) {
      throw new NotFoundError('User not found', 'USER_NOT_FOUND');
    }

    if (existing.teamLeadId !== actor.userId) {
      throw new ForbiddenError('You can only remove members in your own team');
    }

    await this.userRepo.deleteUser(userId);
  }
}
