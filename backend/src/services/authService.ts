import bcrypt from 'bcryptjs';
import jwt, { SignOptions } from 'jsonwebtoken';
import { v4 as uuidv4 } from 'uuid';
import { env } from '../config/env';
import { IUserRepository } from '../repositories/userRepository';
import { LoginInput, RegisterLeadInput } from '../schemas/authSchemas';
import { PublicUser, toPublicUser, User } from '../types/domain';
import { ConflictError, NotFoundError, UnauthorizedError } from '../utils/errors';

const BCRYPT_ROUNDS = 10;

export interface LoginResult {
  token: string;
  user: PublicUser;
}

export class AuthService {
  constructor(private readonly userRepo: IUserRepository) {}

  async login(input: LoginInput): Promise<LoginResult> {
    const user = await this.userRepo.findByEmail(input.email);
    if (!user) {
      throw new UnauthorizedError('Invalid email or password', 'INVALID_CREDENTIALS');
    }

    const valid = await bcrypt.compare(input.password, user.passwordHash);
    if (!valid) {
      throw new UnauthorizedError('Invalid email or password', 'INVALID_CREDENTIALS');
    }

    const token = jwt.sign(
      {
        userId: user.userId,
        email: user.email,
        role: user.role,
        name: user.name,
      },
      env.JWT_SECRET,
      { expiresIn: env.JWT_EXPIRES_IN } as SignOptions
    );

    return {
      token,
      user: toPublicUser(user),
    };
  }

  async registerLead(input: RegisterLeadInput): Promise<LoginResult> {
    const normalizedEmail = input.email.trim().toLowerCase();
    const existing = await this.userRepo.findByEmail(normalizedEmail);
    if (existing) {
      throw new ConflictError('An account with this email already exists', 'EMAIL_EXISTS');
    }

    const now = new Date().toISOString();
    const passwordHash = await bcrypt.hash(input.password, BCRYPT_ROUNDS);
    const userId = uuidv4();

    const user: User = {
      userId,
      name: input.name.trim(),
      email: normalizedEmail,
      passwordHash,
      role: 'TEAM_LEAD',
      teamLeadId: userId,
      createdAt: now,
      updatedAt: now,
    };

    const created = await this.userRepo.createUser(user);
    const token = jwt.sign(
      {
        userId: created.userId,
        email: created.email,
        role: created.role,
        name: created.name,
      },
      env.JWT_SECRET,
      { expiresIn: env.JWT_EXPIRES_IN } as SignOptions
    );

    return {
      token,
      user: toPublicUser(created),
    };
  }

  async getMe(userId: string): Promise<PublicUser> {
    const user = await this.userRepo.findById(userId);
    if (!user) {
      throw new NotFoundError('User not found', 'USER_NOT_FOUND');
    }
    return toPublicUser(user);
  }
}
