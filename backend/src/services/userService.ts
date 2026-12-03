import bcrypt from 'bcryptjs';
import { v4 as uuidv4 } from 'uuid';
import { IUserRepository } from '../repositories/userRepository';
import { CreateUserInput } from '../schemas/userSchemas';
import { AuthenticatedUser, PublicUser, toPublicUser, User } from '../types/domain';
import { ConflictError, ForbiddenError } from '../utils/errors';

const BCRYPT_ROUNDS = 10;

export class UserService {
  constructor(private readonly userRepo: IUserRepository) {}

  async listUsers(actor: AuthenticatedUser): Promise<PublicUser[]> {
    if (actor.role !== 'TEAM_LEAD') {
      throw new ForbiddenError('Only Team Lead can view team members');
    }

    const users = await this.userRepo.listAll();
    return users.map(toPublicUser);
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
      createdAt: now,
      updatedAt: now,
    };

    const created = await this.userRepo.createUser(user);
    return toPublicUser(created);
  }
}
