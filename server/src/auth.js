const path = require('path');
const admin = require('firebase-admin');
const config = require('./config');

let firebaseApp = null;

if (config.firebaseServiceAccount) {
  try {
    // eslint-disable-next-line import/no-dynamic-require, global-require
    const serviceAccount = require(path.resolve(config.firebaseServiceAccount));
    firebaseApp = admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
    });
    console.log('Firebase Admin initialized: ID tokens will be verified.');
  } catch (err) {
    console.warn(
      'Could not initialize Firebase Admin. Falling back to unverified token decoding.',
      err.message,
    );
  }
} else {
  console.warn(
    'FIREBASE_SERVICE_ACCOUNT is not set. Firebase ID tokens are decoded but NOT verified.\n' +
      'Set it before deploying to production.',
  );
}

function decodeUid(token) {
  try {
    const parts = token.split('.');
    if (parts.length < 2) return null;
    const payload = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
    return payload.user_id || payload.sub || payload.uid || null;
  } catch (_) {
    return null;
  }
}

/**
 * Authenticates a request. Accepts a Firebase ID token in the
 * `Authorization: Bearer <token>` header. In development you may also send
 * `x-user-id: <uid>` when ALLOW_DEV_AUTH=true.
 */
async function requireUser(req, res, next) {
  try {
    const authHeader = req.headers.authorization || '';
    const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';

    let uid = null;

    if (token) {
      if (firebaseApp) {
        const decoded = await admin.auth().verifyIdToken(token);
        uid = decoded.uid;
      } else {
        uid = decodeUid(token);
      }
    }

    if (!uid && config.allowDevAuth && req.headers['x-user-id']) {
      uid = String(req.headers['x-user-id']);
    }

    if (!uid) {
      return res.status(401).json({ error: 'unauthenticated', message: 'A valid user id is required.' });
    }

    req.userId = uid;
    return next();
  } catch (err) {
    return res.status(401).json({ error: 'unauthenticated', message: err.message });
  }
}

module.exports = { requireUser, firebaseApp };
