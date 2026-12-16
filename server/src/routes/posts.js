const express = require('express');
const db = require('../db');
const { requireUser } = require('../auth');
const { asyncHandler, isUuid, badRequest, normalizeMediaPath } = require('../helpers');

const router = express.Router();
router.use(requireUser);

const POST_SELECT = `
  SELECT
    p.id,
    p.image_url AS "imageUrl",
    p.caption,
    p.location,
    p.created_at AS "createdAt",
    p.user_id AS "userId",
    json_build_object('username', u.username, 'avatar', u.avatar) AS "user",
    COALESCE(array_agg(pl.user_id) FILTER (WHERE pl.user_id IS NOT NULL), '{}') AS likes
  FROM posts p
  JOIN users u ON u.id = p.user_id
  LEFT JOIN post_likes pl ON pl.post_id = p.id
`;
const POST_GROUP = 'GROUP BY p.id, u.username, u.avatar';

async function loadPost(id) {
  const { rows } = await db.query(
    `${POST_SELECT} WHERE p.id = $1 ${POST_GROUP}`,
    [id],
  );
  return rows[0] || null;
}

// Count before the /posts/:id route so "count" is not parsed as an id.
router.get(
  '/posts/count',
  asyncHandler(async (req, res) => {
    const userId = req.query.userId;
    if (!userId) return badRequest(res, 'userId is required.');
    const { rows } = await db.query('SELECT COUNT(*)::int AS count FROM posts WHERE user_id = $1', [userId]);
    return res.json({ count: rows[0].count });
  }),
);

// Feed: the signed-in user's posts plus everyone they follow.
router.get(
  '/feed',
  asyncHandler(async (req, res) => {
    const { rows } = await db.query(
      `${POST_SELECT}
       WHERE p.user_id = $1
          OR p.user_id IN (SELECT following_id FROM follows WHERE follower_id = $1)
       ${POST_GROUP}
       ORDER BY p.created_at DESC`,
      [req.userId],
    );
    res.json(rows);
  }),
);

router.get(
  '/posts',
  asyncHandler(async (req, res) => {
    const userId = req.query.userId;
    if (!userId) {
      const { rows } = await db.query(`${POST_SELECT} ${POST_GROUP} ORDER BY p.created_at DESC`);
      return res.json(rows);
    }
    const { rows } = await db.query(
      `${POST_SELECT} WHERE p.user_id = $1 ${POST_GROUP} ORDER BY p.created_at DESC`,
      [userId],
    );
    return res.json(rows);
  }),
);

router.get(
  '/posts/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const post = await loadPost(req.params.id);
    if (!post) return res.status(404).json({ error: 'not-found', message: 'Post not found.' });
    return res.json(post);
  }),
);

router.post(
  '/posts',
  asyncHandler(async (req, res) => {
    const { imageUrl, caption, location } = req.body || {};
    if (!imageUrl) return badRequest(res, 'imageUrl is required.');

    const { rows } = await db.query(
      `INSERT INTO posts (user_id, image_url, caption, location)
       VALUES ($1, $2, $3, $4)
       RETURNING id`,
      [
        req.userId,
        normalizeMediaPath(String(imageUrl)),
        String(caption || ''),
        String(location || ''),
      ],
    );

    return res.status(201).json(await loadPost(rows[0].id));
  }),
);

router.patch(
  '/posts/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const body = req.body || {};
    const allowed = ['imageUrl', 'caption', 'location'];
    const columns = { imageUrl: 'image_url', caption: 'caption', location: 'location' };
    const fields = [];
    const values = [];
    let index = 1;

    for (const key of allowed) {
      if (Object.prototype.hasOwnProperty.call(body, key)) {
        fields.push(`${columns[key]} = $${index}`);
        const value = body[key] == null ? '' : String(body[key]);
        values.push(key === 'imageUrl' ? normalizeMediaPath(value) : value);
        index += 1;
      }
    }

    if (!fields.length) return badRequest(res, 'No post fields supplied.');

    values.push(req.params.id, req.userId);
    const { rowCount } = await db.query(
      `UPDATE posts SET ${fields.join(', ')} WHERE id = $${index} AND user_id = $${index + 1}`,
      values,
    );

    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Post not found or not yours.' });
    }

    return res.json(await loadPost(req.params.id));
  }),
);

router.delete(
  '/posts/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const { rowCount } = await db.query(
      'DELETE FROM posts WHERE id = $1 AND user_id = $2',
      [req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Post not found or not yours.' });
    }
    return res.json({ ok: true });
  }),
);

router.post(
  '/posts/:id/like',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const postId = req.params.id;

    const deleted = await db.query(
      'DELETE FROM post_likes WHERE post_id = $1 AND user_id = $2',
      [postId, req.userId],
    );

    let liked = false;
    if (deleted.rowCount === 0) {
      const inserted = await db.query(
        `INSERT INTO post_likes (post_id, user_id) VALUES ($1, $2)
         ON CONFLICT DO NOTHING RETURNING 1`,
        [postId, req.userId],
      );
      liked = inserted.rowCount > 0;
    }

    return res.json({ liked });
  }),
);

router.post(
  '/posts/:id/bookmark',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const postId = req.params.id;

    const deleted = await db.query(
      'DELETE FROM saved_posts WHERE post_id = $1 AND user_id = $2',
      [postId, req.userId],
    );

    let saved = false;
    if (deleted.rowCount === 0) {
      const inserted = await db.query(
        `INSERT INTO saved_posts (user_id, post_id) VALUES ($1, $2)
         ON CONFLICT DO NOTHING RETURNING 1`,
        [req.userId, postId],
      );
      saved = inserted.rowCount > 0;
    }

    return res.json({ saved });
  }),
);

module.exports = { router, POST_SELECT, POST_GROUP, loadPost };
