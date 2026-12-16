/**
 * Rewrites stored relative media paths (`/uploads/...`) into absolute URLs
 * based on the incoming request, unless PUBLIC_BASE_URL is configured.
 */
function absolutize(value, req) {
  const base = require('./config').publicBaseUrl || `${req.protocol}://${req.get('host')}`;

  if (typeof value === 'string') {
    if (value.startsWith('/uploads/')) {
      return `${base.replace(/\/$/, '')}${value}`;
    }
    return value;
  }

  if (Array.isArray(value)) {
    return value.map((item) => absolutize(item, req));
  }

  if (value && typeof value === 'object' && !(value instanceof Date)) {
    const out = Array.isArray(value) ? [] : {};
    for (const [key, item] of Object.entries(value)) {
      // storagePath is kept relative on purpose: clients store this value in the
      // database and the API resolves it to an absolute URL again on read.
      out[key] = key === 'storagePath' ? item : absolutize(item, req);
    }
    return out;
  }

  return value;
}

const UPLOAD_URL_RE = /^https?:\/\/[^/]+(\/uploads\/.+)$/i;

/**
 * Stores media as a relative `/uploads/...` path even when a client sends a
 * full URL (for example an avatar that was read back from the API). This keeps
 * the database independent of the host/port the app happens to use.
 */
function normalizeMediaPath(value) {
  if (typeof value !== 'string') return value;
  const match = value.match(UPLOAD_URL_RE);
  return match ? match[1] : value;
}

function asyncHandler(fn) {
  return (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function isUuid(value) {
  return typeof value === 'string' && UUID_RE.test(value);
}

function badRequest(res, message) {
  return res.status(400).json({ error: 'bad-request', message });
}

module.exports = {
  absolutize,
  normalizeMediaPath,
  asyncHandler,
  isUuid,
  badRequest,
};
