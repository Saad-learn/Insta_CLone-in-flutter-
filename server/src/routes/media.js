const express = require('express');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const multer = require('multer');
const db = require('../db');
const config = require('../config');
const { requireUser } = require('../auth');
const { asyncHandler } = require('../helpers');

const router = express.Router();

fs.mkdirSync(config.uploadDir, { recursive: true });

function sanitizeFolder(value) {
  const folder = String(value || 'misc')
    .toLowerCase()
    .replace(/[^a-z0-9_-]/g, '');
  return folder || 'misc';
}

function extensionFor(file) {
  const fromName = path.extname(file.originalname || '').toLowerCase();
  if (fromName && fromName.length <= 8) return fromName;
  if (file.mimetype === 'image/png') return '.png';
  if (file.mimetype === 'image/webp') return '.webp';
  if (file.mimetype === 'image/gif') return '.gif';
  if (file.mimetype === 'video/webm') return '.webm';
  if (file.mimetype === 'video/quicktime') return '.mov';
  if (file.mimetype.startsWith('video/')) return '.mp4';
  return '.jpg';
}

const storage = multer.diskStorage({
  destination(req, _file, cb) {
    const folder = sanitizeFolder(req.query.folder || (req.body && req.body.folder));
    const dir = path.join(config.uploadDir, folder);
    fs.mkdirSync(dir, { recursive: true });
    cb(null, dir);
  },
  filename(_req, file, cb) {
    cb(null, `${crypto.randomUUID()}${extensionFor(file)}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: config.maxUploadMb * 1024 * 1024 },
  fileFilter(_req, file, cb) {
    if (/^(image|video)\//.test(file.mimetype)) return cb(null, true);
    return cb(new Error('Only image and video files are allowed.'));
  },
});

router.post(
  '/media',
  requireUser,
  upload.single('file'),
  asyncHandler(async (req, res) => {
    if (!req.file) {
      return res.status(400).json({ error: 'file-required', message: 'No file was uploaded.' });
    }

    const folder = sanitizeFolder(req.query.folder || (req.body && req.body.folder));
    const relative = `/uploads/${folder}/${path.basename(req.file.path)}`;

    await db.query(
      `INSERT INTO media (owner_id, folder, path, url, mime, size)
       VALUES ($1, $2, $3, $4, $5, $6)`,
      [req.userId, folder, relative, relative, req.file.mimetype, req.file.size],
    );

    return res.status(201).json({
      // `storagePath` is stored in the database; `url` is absolute for previewing.
      storagePath: relative,
      url: `${req.protocol}://${req.get('host')}${relative}`,
      mime: req.file.mimetype,
      size: req.file.size,
      folder,
    });
  }),
);

module.exports = router;
