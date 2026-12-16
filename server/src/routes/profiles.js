const express = require('express');
const db = require('../db');
const { requireUser } = require('../auth');
const { asyncHandler, badRequest, normalizeMediaPath } = require('../helpers');

const router = express.Router();
router.use(requireUser);

const PROFILE_SELECT = `
  SELECT
    u.id,
    u.username,
    u.name,
    u.bio,
    u.website,
    u.avatar,
    COALESCE(
      (SELECT array_agg(f.follower_id) FROM follows f WHERE f.following_id = u.id),
      '{}'
    ) AS followers,
    COALESCE(
      (SELECT array_agg(f.following_id) FROM follows f WHERE f.follower_id = u.id),
      '{}'
    ) AS following,
    COALESCE(
      (SELECT array_agg(sp.post_id::text) FROM saved_posts sp WHERE sp.user_id = u.id),
      '{}'
    ) AS "savedPosts"
  FROM users u
`;

async function loadProfile(id) {
  const { rows } = await db.query(`${PROFILE_SELECT} WHERE u.id = $1`, [id]);
  return rows[0] || null;
}

// All profiles except the signed-in user.
router.get(
  '/profiles',
  asyncHandler(async (req, res) => {
    const exclude = req.query.exclude || req.userId;
    const { rows } = await db.query(
      `${PROFILE_SELECT} WHERE u.id <> $1 ORDER BY u.username ASC`,
      [exclude],
    );
    res.json(rows);
  }),
);

router.get(
  '/profile/:id',
  asyncHandler(async (req, res) => {
    const profile = await loadProfile(req.params.id);
    if (!profile) {
      return res.status(404).json({ error: 'not-found', message: 'Profile not found.' });
    }
    return res.json(profile);
  }),
);

// Create or update the signed-in user's profile after registration.
router.post(
  '/profile',
  asyncHandler(async (req, res) => {
    const body = req.body || {};
    const id = req.userId;
    const username = String(body.username || '').trim() || `user_${id.slice(0, 8)}`;
    const name = String(body.name || '').trim() || username;
    const avatar = normalizeMediaPath(String(body.avatar || ''));
    const bio = String(body.bio || '');
    const website = String(body.website || '');

    try {
      await db.query(
        `INSERT INTO users (id, username, name, avatar, bio, website)
         VALUES ($1, $2, $3, $4, $5, $6)
         ON CONFLICT (id) DO UPDATE SET
           username = EXCLUDED.username,
           name = EXCLUDED.name,
           avatar = CASE WHEN EXCLUDED.avatar = '' THEN users.avatar ELSE EXCLUDED.avatar END,
           bio = CASE WHEN EXCLUDED.bio = '' THEN users.bio ELSE EXCLUDED.bio END,
           website = CASE WHEN EXCLUDED.website = '' THEN users.website ELSE EXCLUDED.website END,
           updated_at = now()`,
        [id, username, name, avatar, bio, website],
      );
    } catch (err) {
      if (err.code === '23505') {
        return res.status(409).json({
          error: 'username-taken',
          message: 'That username is already taken.',
        });
      }
      throw err;
    }

    return res.status(201).json(await loadProfile(id));
  }),
);

router.patch(
  '/profile/:id',
  asyncHandler(async (req, res) => {
    if (req.params.id !== req.userId) {
      return res.status(403).json({ error: 'forbidden', message: 'You can only edit your own profile.' });
    }

    const body = req.body || {};
    const allowed = ['username', 'name', 'bio', 'website', 'avatar'];
    const fields = [];
    const values = [];
    let index = 1;

    for (const key of allowed) {
      if (Object.prototype.hasOwnProperty.call(body, key)) {
        fields.push(`${key} = $${index}`);
        const value = body[key] == null ? '' : String(body[key]);
        values.push(key === 'avatar' ? normalizeMediaPath(value) : value);
        index += 1;
      }
    }

    if (!fields.length) return badRequest(res, 'No profile fields supplied.');

    fields.push('updated_at = now()');
    values.push(req.userId);

    try {
      await db.query(`UPDATE users SET ${fields.join(', ')} WHERE id = $${index}`, values);
    } catch (err) {
      if (err.code === '23505') {
        return res.status(409).json({
          error: 'username-taken',
          message: 'That username is already taken.',
        });
      }
      throw err;
    }

    return res.json(await loadProfile(req.userId));
  }),
);

router.post(
  '/profile/:id/follow',
  asyncHandler(async (req, res) => {
    const target = req.params.id;
    if (target === req.userId) return badRequest(res, 'You cannot follow yourself.');

    const exists = await db.query('SELECT 1 FROM users WHERE id = $1', [target]);
    if (!exists.rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Profile not found.' });
    }

    await db.query(
      `INSERT INTO follows (follower_id, following_id)
       VALUES ($1, $2)
       ON CONFLICT DO NOTHING`,
      [req.userId, target],
    );

    return res.json(await loadProfile(target));
  }),
);

router.delete(
  '/profile/:id/follow',
  asyncHandler(async (req, res) => {
    const target = req.params.id;
    await db.query(
      'DELETE FROM follows WHERE follower_id = $1 AND following_id = $2',
      [req.userId, target],
    );
    return res.json(await loadProfile(target));
  }),
);

module.exports = { router, loadProfile };
