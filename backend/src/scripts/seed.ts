import bcrypt from 'bcryptjs';
import { v4 as uuidv4 } from 'uuid';
import { env } from '../config/env';
import { dynamoClient } from '../db/dynamodb';
import { closeMongo, connectMongo } from '../db/mongodb';
import { ensureTableExists } from '../db/tableSchema';
import { MongoUserRepository } from '../repositories/mongoUserRepository';
import { DynamoUserRepository, IUserRepository } from '../repositories/userRepository';

async function main() {
  let userRepo: IUserRepository;

  if (env.DB_PROVIDER === 'mongodb') {
    await connectMongo();
    userRepo = new MongoUserRepository();
  } else {
    await ensureTableExists(dynamoClient, env.DYNAMODB_TABLE_NAME);
    userRepo = new DynamoUserRepository();
  }

  const leadEmail = (process.env.SEED_LEAD_EMAIL || 'lead@workodo.local').trim().toLowerCase();
  const leadName = process.env.SEED_LEAD_NAME || 'Alex Morgan';
  const leadPassword = process.env.SEED_LEAD_PASSWORD || 'LeadPassword123!';

  const existing = await userRepo.findByEmail(leadEmail);
  if (existing) {
    console.log(`Team Lead account already exists: ${leadEmail}`);
    return;
  }

  const now = new Date().toISOString();
  const passwordHash = await bcrypt.hash(leadPassword, 10);
  const leadId = uuidv4();

  await userRepo.createUser({
    userId: leadId,
    name: leadName,
    email: leadEmail,
    passwordHash,
    role: 'TEAM_LEAD',
    teamLeadId: leadId,
    createdAt: now,
    updatedAt: now,
  });

  console.log(`Seeded Team Lead account: ${leadEmail} (${env.DB_PROVIDER})`);
}

main()
  .catch((err) => {
    console.error('Seed failed:', err);
    process.exit(1);
  })
  .finally(async () => {
    await closeMongo();
  });
