# Insta-Clone backend (Node.js + PostgreSQL)

This service replaces Firebase Storage (which now requires the paid Blaze plan)
and Firestore. **All app data lives in your own PostgreSQL database**, and
uploaded images/videos are stored on the server's disk (the normal, efficient
way to store media next to a database — large binary blobs do not belong inside
Postgres rows).

It is a small REST API used by the Flutter app.

## Run it locally

1. Make sure PostgreSQL is installed and running.

2. Install dependencies:

   ```bash
   cd server
   npm install
   ```

3. Create your environment file and edit the database credentials:

   ```bash
   copy .env.example .env      # Windows
   # cp .env.example .env      # macOS / Linux
   ```

4. Create the database and tables:

   ```bash
   npm run db:setup
   ```

5. Start the API:

   ```bash
   npm start        # or: npm run dev  (auto-restart on file changes)
   ```

   Check it: <http://localhost:4000/api/health>

Uploaded files are written to `server/uploads/` and served from
`http://localhost:4000/uploads/...`.

## Run everything with Docker

```bash
cd server
copy .env.example .env
docker compose up --build
```

The API is on <http://localhost:4000> and PostgreSQL on port 5432.

## Connect the Flutter app

By default the app talks to `http://localhost:4000` on web/desktop,
`http://10.0.2.2:4000` on the Android emulator, and `http://localhost:4000` on
the iOS simulator. For a physical phone or a deployed server, pass the URL:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.50:4000
```

## Authentication

The app still logs users in with **Firebase Authentication** (free), because
that part does not require billing. The API accepts the Firebase ID token in
`Authorization: Bearer <token>` and uses its uid as the user id.

- **Development:** if `FIREBASE_SERVICE_ACCOUNT` is empty, tokens are decoded but
  not verified, and `x-user-id` is also accepted.
- **Production:** download a service-account JSON from Firebase Console →
  Project settings → Service accounts, point `FIREBASE_SERVICE_ACCOUNT` at it,
  and set `ALLOW_DEV_AUTH=false`. Tokens are then fully verified.

## API overview

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/api/health` | Health check |
| GET | `/api/profiles` | All users except me |
| GET | `/api/profile/:id` | One profile + followers/following/saved |
| POST | `/api/profile` | Create/update my profile |
| PATCH | `/api/profile/:id` | Update my profile |
| POST | `/api/profile/:id/follow` | Follow |
| DELETE | `/api/profile/:id/follow` | Unfollow |
| GET | `/api/feed` | Posts from me + people I follow |
| GET | `/api/posts?userId=` | A user's posts |
| GET | `/api/posts/count?userId=` | Post count |
| GET | `/api/posts/:id` | Single post |
| POST | `/api/posts` | New post |
| PATCH | `/api/posts/:id` | Edit post |
| DELETE | `/api/posts/:id` | Delete post |
| POST | `/api/posts/:id/like` | Toggle like |
| POST | `/api/posts/:id/bookmark` | Toggle saved |
| GET | `/api/posts/:id/comments` | Post comments |
| POST | `/api/posts/:id/comments` | Add comment |
| PATCH | `/api/comments/:id` | Edit comment |
| DELETE | `/api/comments/:id` | Delete comment |
| GET | `/api/reels` | Reels feed |
| GET | `/api/reels?userId=` | A user's reels |
| POST | `/api/reels` | Publish reel |
| PATCH | `/api/reels/:id` | Edit caption |
| DELETE | `/api/reels/:id` | Delete reel |
| POST | `/api/reels/:id/like` | Toggle like |
| POST | `/api/reels/:id/share` | Count a share |
| POST | `/api/reels/:id/repost` | Repost |
| GET | `/api/reels/:id/comments` | Reel comments |
| POST | `/api/reels/:id/comments` | Add reel comment |
| PATCH | `/api/reel-comments/:id` | Edit reel comment |
| DELETE | `/api/reel-comments/:id` | Delete reel comment |
| POST | `/api/media?folder=posts` | Upload image/video (multipart `file`) |

## Hosting notes

- Use any free Node host (Render, Railway, Fly.io) plus a free managed Postgres
  (Neon, Supabase, Railway) — or your own VPS.
- Attach a **persistent disk** for `server/uploads/` or point `UPLOAD_DIR` at one.
  Some free hosts have ephemeral disks; uploaded files would disappear on deploy.
- Set `PUBLIC_BASE_URL` to your public API URL so media links are absolute.
- Delete `ALLOW_DEV_AUTH` or set it to `false`, and configure
  `FIREBASE_SERVICE_ACCOUNT`, before exposing the API publicly.
