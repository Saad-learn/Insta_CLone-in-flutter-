const express = require('express');
const db = require('../db');
const { requireUser } = require('../auth');
const {
  asyncHandler,
  isUuid,
  badRequest,
  normalizeMediaPath,
} = require('../helpers');

const router = express.Router();
router.use(requireUser);

const REEL_SELECT = `
  SELECT
    r.id,
    r.video_url AS "videoUrl",
    r.thumbnail_url AS "thumbnailUrl",
    r.caption,
    r.shares,
    r.repost_of AS "repostOf",
    r.created_at AS "createdAt",
    r.user_id AS "userId",
    json_build_object('username', u.username, 'avatar', u.avatar) AS "user",
    CASE WHEN orig.id IS NULL THEN NULL ELSE
      json_build_object('username', origu.username, 'avatar', origu.avatar)
    END AS "originalUser",
    COALESCE(array_agg(rl.user_id) FILTER (WHERE rl.user_id IS NOT NULL), '{}') AS likes
  FROM reels r
  JOIN users u ON u.id = r.user_id
  LEFT JOIN reels orig ON orig.id = r.repost_of
  LEFT JOIN users origu ON origu.id = orig.user_id
  LEFT JOIN reel_likes rl ON rl.reel_id = r.id
`;
const REEL_GROUP = 'GROUP BY r.id, u.username, u.avatar, orig.id, origu.username, origu.avatar';

async function loadReel(id) {
  const { rows } = await db.query(`${REEL_SELECT} WHERE r.id = $1 ${REEL_GROUP}`, [id]);
  return rows[0] || null;
}

router.get(
  '/reels',
  asyncHandler(async (req, res) => {
    const userId = req.query.userId;
    if (userId) {
      const { rows } = await db.query(
        `${REEL_SELECT} WHERE r.user_id = $1 ${REEL_GROUP} ORDER BY r.created_at DESC`,
        [userId],
      );
      return res.json(rows);
    }
    const { rows } = await db.query(
      `${REEL_SELECT} ${REEL_GROUP} ORDER BY r.created_at DESC`,
    );
    return res.json(rows);
  }),
);

router.get(
  '/reels/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');
    const reel = await loadReel(req.params.id);
    if (!reel) return res.status(404).json({ error: 'not-found', message: 'Reel not found.' });
    return res.json(reel);
  }),
);

router.post(
  '/reels',
  asyncHandler(async (req, res) => {
    const { videoUrl, thumbnailUrl, caption } = req.body || {};
    if (!videoUrl) return badRequest(res, 'videoUrl is required.');

    const { rows } = await db.query(
      `INSERT INTO reels (user_id, video_url, thumbnail_url, caption)
       VALUES ($1, $2, $3, $4)
       RETURNING id`,
      [
        req.userId,
        normalizeMediaPath(String(videoUrl)),
        normalizeMediaPath(String(thumbnailUrl || '')),
        String(caption || ''),
      ],
    );

    return res.status(201).json(await loadReel(rows[0].id));
  }),
);

router.patch(
  '/reels/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');
    const caption = String((req.body || {}).caption || '');
    const { rowCount } = await db.query(
      'UPDATE reels SET caption = $1 WHERE id = $2 AND user_id = $3',
      [caption, req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Reel not found or not yours.' });
    }
    return res.json(await loadReel(req.params.id));
  }),
);

router.delete(
  '/reels/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');
    const { rowCount } = await db.query(
      'DELETE FROM reels WHERE id = $1 AND user_id = $2',
      [req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Reel not found or not yours.' });
    }
    return res.json({ ok: true });
  }),
);

router.post(
  '/reels/:id/like',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');
    const reelId = req.params.id;

    const deleted = await db.query(
      'DELETE FROM reel_likes WHERE reel_id = $1 AND user_id = $2',
      [reelId, req.userId],
    );

    let liked = false;
    if (deleted.rowCount === 0) {
      const inserted = await db.query(
        `INSERT INTO reel_likes (reel_id, user_id) VALUES ($1, $2)
         ON CONFLICT DO NOTHING RETURNING 1`,
        [reelId, req.userId],
      );
      liked = inserted.rowCount > 0;
    }

    return res.json({ liked });
  }),
);

router.post(
  '/reels/:id/share',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');

    const exists = await db.query('SELECT 1 FROM reels WHERE id = $1', [req.params.id]);
    if (!exists.rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Reel not found.' });
    }

    await db.query(
      'INSERT INTO reel_shares (reel_id, user_id) VALUES ($1, $2)',
      [req.params.id, req.userId],
    );
    const { rows } = await db.query(
      'UPDATE reels SET shares = shares + 1 WHERE id = $1 RETURNING shares',
      [req.params.id],
    );

    return res.json({ shares: rows[0].shares });
  }),
);

router.post(
  '/reels/:id/repost',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');

    const original = await db.query('SELECT * FROM reels WHERE id = $1', [req.params.id]);
    if (!original.rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Reel not found.' });
    }

    const source = original.rows[0];
    const rootId = source.repost_of || source.id;

    const already = await db.query(
      'SELECT 1 FROM reels WHERE user_id = $1 AND repost_of = $2',
      [req.userId, rootId],
    );
    if (already.rowCount) {
      return res.status(409).json({ error: 'already-reposted', message: 'You already reposted this reel.' });
    }

    const inserted = await db.query(
      `INSERT INTO reels (user_id, video_url, thumbnail_url, caption, repost_of)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id`,
      [
        req.userId,
        normalizeMediaPath(source.video_url),
        normalizeMediaPath(source.thumbnail_url),
        source.caption,
        rootId,
      ],
    );

    return res.status(201).json(await loadReel(inserted.rows[0].id));
  }),
);

const REEL_COMMENT_SELECT = `
  SELECT
    c.id,
    c.text,
    c.reel_id AS "reelId",
    c.user_id AS "userId",
    c.created_at AS "createdAt",
    c.edited_at AS "editedAt",
    json_build_object('username', u.username, 'avatar', u.avatar) AS "user"
  FROM reel_comments c
  JOIN users u ON u.id = c.user_id
`;

router.get(
  '/reels/:id/comments',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');
    const { rows } = await db.query(
      `${REEL_COMMENT_SELECT} WHERE c.reel_id = $1 ORDER BY c.created_at DESC`,
      [req.params.id],
    );
    return res.json(rows);
  }),
);

router.post(
  '/reels/:id/comments',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid reel id.');
    const text = String((req.body || {}).text || '').trim();
    if (!text) return badRequest(res, 'Comment text is required.');

    const { rows } = await db.query(
      `INSERT INTO reel_comments (reel_id, user_id, text)
       VALUES ($1, $2, $3)
       RETURNING id`,
      [req.params.id, req.userId, text],
    );
    const created = await db.query(`${REEL_COMMENT_SELECT} WHERE c.id = $1`, [rows[0].id]);
    return res.status(201).json(created.rows[0]);
  }),
);

router.patch(
  '/reel-comments/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid comment id.');
    const text = String((req.body || {}).text || '').trim();
    if (!text) return badRequest(res, 'Comment text is required.');

    const { rowCount } = await db.query(
      `UPDATE reel_comments SET text = $1, edited_at = now()
       WHERE id = $2 AND user_id = $3`,
      [text, req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Comment not found or not yours.' });
    }
    const updated = await db.query(`${REEL_COMMENT_SELECT} WHERE c.id = $1`, [req.params.id]);
    return res.json(updated.rows[0]);
  }),
);

router.delete(
  '/reel-comments/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid comment id.');
    const { rowCount } = await db.query(
      'DELETE FROM reel_comments WHERE id = $1 AND user_id = $2',
      [req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Comment not found or not yours.' });
    }
    return res.json({ ok: true });
  }),
);

module.exports = router;
