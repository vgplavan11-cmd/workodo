import { createApp } from './app';
import { env } from './config/env';
import { dynamoClient } from './db/dynamodb';
import { connectMongo } from './db/mongodb';
import { ensureTableExists } from './db/tableSchema';

async function start() {
  if (env.DB_PROVIDER === 'mongodb') {
    await connectMongo();
    console.log(`Connected to MongoDB database "${env.MONGODB_DB_NAME}"`);
  } else {
    try {
      const created = await ensureTableExists(dynamoClient, env.DYNAMODB_TABLE_NAME);
      if (created) {
        console.log(`Created DynamoDB table "${env.DYNAMODB_TABLE_NAME}"`);
      }
    } catch (err) {
      console.warn(
        `Warning: Could not verify DynamoDB table "${env.DYNAMODB_TABLE_NAME}" on startup:`,
        (err as Error).message
      );
    }
  }

  const app = createApp();
  app.listen(env.PORT, '0.0.0.0', () => {
    console.log(`Task Manager API listening on http://0.0.0.0:${env.PORT} (${env.DB_PROVIDER})`);
  });
}

start().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
