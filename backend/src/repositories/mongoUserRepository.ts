import { Collection, Db, WithId } from 'mongodb';
import { getMongoDb } from '../db/mongodb';
import { User } from '../types/domain';
import { IUserRepository } from './userRepository';

function stripMongoId(doc: WithId<User>): User {
  return {
    userId: doc.userId,
    name: doc.name,
    email: doc.email,
    passwordHash: doc.passwordHash,
    role: doc.role,
    teamLeadId: doc.teamLeadId ?? null,
    createdAt: doc.createdAt,
    updatedAt: doc.updatedAt,
  };
}

export class MongoUserRepository implements IUserRepository {
  private readonly db?: Db;

  constructor(db?: Db) {
    this.db = db;
  }

  private get collection(): Collection<User> {
    const database = this.db ?? getMongoDb();
    return database.collection<User>('users');
  }

  async createUser(user: User): Promise<User> {
    const normalizedUser: User = {
      ...user,
      email: user.email.trim().toLowerCase(),
    };

    await this.collection.insertOne({ ...normalizedUser });
    return normalizedUser;
  }

  async findById(userId: string): Promise<User | null> {
    const doc = await this.collection.findOne({ userId });
    return doc ? stripMongoId(doc) : null;
  }

  async findByEmail(email: string): Promise<User | null> {
    const normalized = email.trim().toLowerCase();
    const doc = await this.collection.findOne({ email: normalized });
    return doc ? stripMongoId(doc) : null;
  }

  async listAll(): Promise<User[]> {
    const docs = await this.collection.find({}).sort({ name: 1 }).toArray();
    return docs.map(stripMongoId);
  }

  async updateUser(user: User): Promise<User> {
    const normalizedUser: User = {
      ...user,
      email: user.email.trim().toLowerCase(),
    };
    await this.collection.replaceOne({ userId: normalizedUser.userId }, { ...normalizedUser });
    return normalizedUser;
  }

  async deleteUser(userId: string): Promise<void> {
    await this.collection.deleteOne({ userId });
  }
}
