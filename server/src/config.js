const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '..', '.env') });

const config = {
  port: parseInt(process.env.PORT || '4000', 10),
  publicBaseUrl: process.env.PUBLIC_BASE_URL || '',
  corsOrigin: process.env.CORS_ORIGIN || '*',
  uploadDir: process.env.UPLOAD_DIR
    ? path.resolve(__dirname, '..', process.env.UPLOAD_DIR)
    : path.join(__dirname, '..', 'uploads'),
  maxUploadMb: parseInt(process.env.MAX_UPLOAD_MB || '100', 10),
  allowDevAuth: String(process.env.ALLOW_DEV_AUTH || 'true').toLowerCase() === 'true',
  firebaseServiceAccount:
    process.env.FIREBASE_SERVICE_ACCOUNT ||
    process.env.GOOGLE_APPLICATION_CREDENTIALS ||
    '',
  databaseUrl: process.env.DATABASE_URL || '',
  databaseSsl: String(process.env.DATABASE_SSL || 'false').toLowerCase() === 'true',
  pg: {
    host: process.env.PGHOST || 'localhost',
    port: parseInt(process.env.PGPORT || '5432', 10),
    user: process.env.PGUSER || 'postgres',
    password: process.env.PGPASSWORD || 'postgres',
    database: process.env.PGDATABASE || 'instaclone',
  },
};

module.exports = config;
