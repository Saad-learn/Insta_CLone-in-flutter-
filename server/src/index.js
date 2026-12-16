const express = require('express');
const cors = require('cors');
const fs = require('fs');
const config = require('./config');
const { absolutize } = require('./helpers');
const { pool } = require('./db');

const profiles = require('./routes/profiles');
const posts = require('./routes/posts');
const comments = require('./routes/comments');
const reels = require('./routes/reels');
const media = require('./routes/media');

const app = express();

app.set('trust proxy', 1);

app.use(
  cors({
    origin:
      config.corsOrigin === '*'
        ? true
        : config.corsOrigin.split(',').map((value) => value.trim()),
  }),
);
app.use(express.json({ limit: '2mb' }));

// Turn stored relative media paths into absolute URLs in every JSON response.
app.use((req, res, next) => {
  const originalJson = res.json.bind(res);
  res.json = (body) => originalJson(absolutize(body, req));
  next();
});

app.get('/api/health', (_req, res) => {
  res.json({ ok: true, service: 'insta-clone-api', time: new Date().toISOString() });
});

fs.mkdirSync(config.uploadDir, { recursive: true });
app.use(
  '/uploads',
  express.static(config.uploadDir, {
    maxAge: '7d',
    acceptRanges: true,
    fallthrough: true,
  }),
);

app.use('/api', profiles.router);
app.use('/api', posts.router);
app.use('/api', comments);
app.use('/api', reels);
app.use('/api', media);

app.get('/', (_req, res) => {
  res.json({
    name: 'Insta-Clone API',
    health: '/api/health',
    resources: ['profiles', 'posts', 'comments', 'reels', 'media'],
  });
});

app.use((_req, res) => {
  res.status(404).json({ error: 'not-found', message: 'Route not found.' });
});

// eslint-disable-next-line no-unused-vars
app.use((err, _req, res, _next) => {
  if (err && (err.name === 'MulterError' || /Only image and video/.test(err.message || ''))) {
    return res.status(400).json({ error: 'upload-rejected', message: err.message });
  }
  console.error(err);
  return res.status(500).json({ error: 'server-error', message: 'Something went wrong.' });
});

async function start() {
  try {
    await pool.query('SELECT 1');
    console.log('Connected to PostgreSQL.');
  } catch (err) {
    console.error(
      'Could not reach PostgreSQL. Check your .env settings and run `npm run db:setup`.\n',
      err.message,
    );
  }

  app.listen(config.port, () => {
    console.log(`Insta-Clone API listening on http://localhost:${config.port}`);
    console.log(`Uploads directory: ${config.uploadDir}`);
  });
}

start();

process.on('SIGINT', async () => {
  await pool.end().catch(() => {});
  process.exit(0);
});
