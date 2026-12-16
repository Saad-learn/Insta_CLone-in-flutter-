const express = require('express');
const db = require('../db');
const { requireUser } = require('../auth');
const { asyncHandler, isUuid, badRequest } = require('../helpers');

const router = express.Router();
router.use(requireUser);

const COMMENT_SELECT = `
  SELECT
    c.id,
    c.text,
    c.post_id AS "postId",
    c.user_id AS "userId",
    c.created_at AS "createdAt",
    c.edited_at AS "editedAt",
    json_build_object('username', u.username, 'avatar', u.avatar) AS "user"
  FROM comments c
  JOIN users u ON u.id = c.user_id
`;

router.get(
  '/posts/:id/comments',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const { rows } = await db.query(
      `${COMMENT_SELECT} WHERE c.post_id = $1 ORDER BY c.created_at DESC`,
      [req.params.id],
    );
    return res.json(rows);
  }),
);

router.post(
  '/posts/:id/comments',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid post id.');
    const text = String((req.body || {}).text || '').trim();
    if (!text) return badRequest(res, 'Comment text is required.');

    const { rows } = await db.query(
      `INSERT INTO comments (post_id, user_id, text)
       VALUES ($1, $2, $3)
       RETURNING id`,
      [req.params.id, req.userId, text],
    );

    const created = await db.query(`${COMMENT_SELECT} WHERE c.id = $1`, [rows[0].id]);
    return res.status(201).json(created.rows[0]);
  }),
);

router.patch(
  '/comments/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid comment id.');
    const text = String((req.body || {}).text || '').trim();
    if (!text) return badRequest(res, 'Comment text is required.');

    const { rowCount } = await db.query(
      `UPDATE comments SET text = $1, edited_at = now()
       WHERE id = $2 AND user_id = $3`,
      [text, req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Comment not found or not yours.' });
    }

    const updated = await db.query(`${COMMENT_SELECT} WHERE c.id = $1`, [req.params.id]);
    return res.json(updated.rows[0]);
  }),
);

router.delete(
  '/comments/:id',
  asyncHandler(async (req, res) => {
    if (!isUuid(req.params.id)) return badRequest(res, 'Invalid comment id.');
    const { rowCount } = await db.query(
      'DELETE FROM comments WHERE id = $1 AND user_id = $2',
      [req.params.id, req.userId],
    );
    if (!rowCount) {
      return res.status(404).json({ error: 'not-found', message: 'Comment not found or not yours.' });
    }
    return res.json({ ok: true });
  }),
);

module.exports = router;
