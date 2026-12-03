import { env } from '../config/env';
import { dynamoClient } from '../db/dynamodb';
import { ensureTableExists } from '../db/tableSchema';

async function main() {
  const created = await ensureTableExists(dynamoClient, env.DYNAMODB_TABLE_NAME);
  if (created) {
    console.log(`DynamoDB table "${env.DYNAMODB_TABLE_NAME}" created successfully.`);
  } else {
    console.log(`DynamoDB table "${env.DYNAMODB_TABLE_NAME}" already exists.`);
  }
}

main().catch((err) => {
  console.error('Failed to create table:', err);
  process.exit(1);
});
