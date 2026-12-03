import { Db, MongoClient } from 'mongodb';
import { env } from '../config/env';

let client: MongoClient | null = null;
let db: Db | null = null;

export async function connectMongo(): Promise<Db> {
  if (db) {
    return db;
  }

  if (!env.MONGODB_URI || env.MONGODB_URI.trim().length === 0) {
    throw new Error('MONGODB_URI is required when DB_PROVIDER=mongodb');
  }

  client = new MongoClient(env.MONGODB_URI);
  await client.connect();
  db = client.db(env.MONGODB_DB_NAME);

  await ensureMongoIndexes(db);
  return db;
}

export function getMongoDb(): Db {
  if (!db) {
    throw new Error('MongoDB is not connected. Call connectMongo() first.');
  }
  return db;
}

async function ensureMongoIndexes(database: Db): Promise<void> {
  const users = database.collection('users');
  await users.createIndex({ userId: 1 }, { unique: true });
  await users.createIndex({ email: 1 }, { unique: true });

  const tasks = database.collection('tasks');
  await tasks.createIndex({ taskId: 1 }, { unique: true });
  await tasks.createIndex({ ownerId: 1, startAt: 1 });
  await tasks.createIndex({ assigneeId: 1, startAt: 1 });
  await tasks.createIndex({ creatorId: 1, type: 1, startAt: 1 });
}

export async function closeMongo(): Promise<void> {
  if (client) {
    await client.close();
    client = null;
    db = null;
  }
}
