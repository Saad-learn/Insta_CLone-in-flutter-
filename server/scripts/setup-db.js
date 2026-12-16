const fs = require('fs');
const path = require('path');
const { Client } = require('pg');
const config = require('../src/config');

function targetDatabase() {
  if (config.databaseUrl) {
    return decodeURIComponent(new URL(config.databaseUrl).pathname.replace(/^\//, ''));
  }
  return config.pg.database;
}

function adminClientConfig() {
  if (config.databaseUrl) {
    const url = new URL(config.databaseUrl);
    url.pathname = '/postgres';
    return { connectionString: url.toString() };
  }
  return { ...config.pg, database: 'postgres' };
}

function targetClientConfig() {
  return config.databaseUrl ? { connectionString: config.databaseUrl } : config.pg;
}

function quoteIdent(name) {
  // Safe identifier quoting for CREATE DATABASE / schema use.
  return `"${String(name).replace(/"/g, '""')}"`;
}

async function main() {
  const database = String(targetDatabase() || '').trim();
  // Allow letters, numbers, underscores, and hyphens. The name is always
  // quoted before use, so this blocks SQL injection while supporting common
  // local names like "insta-clone".
  if (!/^[A-Za-z0-9_-]+$/.test(database)) {
    throw new Error(
      `Unsafe or empty database name "${database}". Use letters, numbers, underscores, or hyphens only.`,
    );
  }

  if (database !== 'postgres') {
    const admin = new Client(adminClientConfig());
    try {
      await admin.connect();
    } catch (err) {
      const hint = err.code === '28P01'
        ? ' Check PGPASSWORD in server/.env (use your PostgreSQL/pgAdmin server password).'
        : err.code === 'ECONNREFUSED'
          ? ' Make sure PostgreSQL is running and PGHOST/PGPORT are correct.'
          : '';
      throw new Error(`Could not connect to PostgreSQL: ${err.message}.${hint}`);
    }

    const exists = await admin.query('SELECT 1 FROM pg_database WHERE datname = $1', [database]);
    if (!exists.rowCount) {
      await admin.query(`CREATE DATABASE ${quoteIdent(database)}`);
      console.log(`Created database "${database}".`);
    } else {
      console.log(`Database "${database}" already exists.`);
    }
    await admin.end();
  }

  const client = new Client(targetClientConfig());
  try {
    await client.connect();
  } catch (err) {
    const hint = err.code === '3D000'
      ? ` The database "${database}" does not exist. Run this script again after fixing the name.`
      : '';
    throw new Error(`Could not connect to target database "${database}": ${err.message}.${hint}`);
  }
  const schema = fs.readFileSync(path.join(__dirname, '..', 'sql', 'schema.sql'), 'utf8');
  await client.query(schema);
  await client.end();

  console.log('Schema applied. The database is ready.');
}

main().catch((err) => {
  console.error('Database setup failed:', err.message);
  process.exit(1);
});
