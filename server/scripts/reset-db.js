const fs = require('fs');
const path = require('path');
const { Client } = require('pg');
const config = require('../src/config');

async function main() {
  if (!process.argv.includes('--yes')) {
    console.error('This deletes ALL data. Re-run with: npm run db:reset -- --yes');
    process.exit(1);
  }

  const clientConfig = config.databaseUrl ? { connectionString: config.databaseUrl } : config.pg;
  const client = new Client(clientConfig);
  await client.connect();
  await client.query('DROP SCHEMA public CASCADE');
  await client.query('CREATE SCHEMA public');

  const schema = fs.readFileSync(path.join(__dirname, '..', 'sql', 'schema.sql'), 'utf8');
  await client.query(schema);
  await client.end();

  console.log('Database reset complete.');
}

main().catch((err) => {
  console.error('Database reset failed:', err.message);
  process.exit(1);
});
