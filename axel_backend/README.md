# axel_backend

Express.js API for Axel. Exposes a **REST** API and a **WebSocket** gateway, and wraps the
existing Firebase project (`axel-2023`) via the Firebase Admin SDK — Realtime Database for
data, Firebase Auth for identity. The Flutter app calls this instead of Firebase directly.

## Setup

1. `npm install`
2. `cp .env.example .env` and review it.
3. Download a service account key: Firebase console → Project settings → Service accounts →
   **Generate new private key**. Save it as `axel_backend/serviceAccount.json` (gitignored).
4. `npm run dev` (nodemon) or `npm start`.

Server logs `REST + WS listening on http://localhost:4000` when ready.

## REST API

All chat routes require `Authorization: Bearer <idToken>` (obtained from `/api/auth/login`).

| Method | Path | Body | Notes |
|--------|------|------|-------|
| GET  | `/health` | — | liveness check |
| POST | `/api/auth/login` | `{ email, password }` | → `{ idToken, refreshToken, uid, user }` |
| POST | `/api/auth/signup` | `{ email, password, profile? }` | creates auth user + `users/{uid}` record |
| GET  | `/api/auth/session` | — (Bearer) | → `{ uid, user }` |
| GET  | `/api/chats` | — (Bearer) | conversation list |
| GET  | `/api/chats/:friendUid/messages` | — (Bearer) | full history |
| POST | `/api/chats/:friendUid/messages` | `{ text }` | send; dual-writes + WS fan-out |
| POST | `/api/chats/:friendUid/read` | `{ key }` | mark read on both ends |

## WebSocket

Connect: `ws://localhost:4000/ws?token=<idToken>` (token verified on upgrade).

Client → server frames:
- `{ "type": "join", "friendUid": "<uid>" }` — enter a conversation room
- `{ "type": "message", "to": "<uid>", "text": "..." }` — send (persisted + broadcast)
- `{ "type": "read", "to": "<uid>", "key": "<messageKey>" }` — mark read

Server → client frames:
- `{ "type": "connected", "uid }` on connect
- `{ "type": "joined", "friendUid" }` after join
- `{ "type": "message", "message": { name, time, uid, type, message, key, ... } }` on delivery
- `{ "type": "error", "error" }` on bad input

## Quick test

```bash
# 1. get a token
TOKEN=$(curl -s -X POST localhost:4000/api/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"you@example.com","password":"secret"}' | python3 -c 'import sys,json;print(json.load(sys.stdin)["idToken"])')

# 2. read + send over REST
curl -s localhost:4000/api/chats/<friendUid>/messages -H "Authorization: Bearer $TOKEN"
curl -s -X POST localhost:4000/api/chats/<friendUid>/messages \
  -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' -d '{"text":"hi via REST"}'

# 3. live over WS
npm run ws-test -- "$TOKEN" <friendUid> "hi via WS"
```

## Stack & architecture

TypeScript (strict) on Node >=18. `npm run dev` uses `tsx watch` (no build step); `npm run
build` emits to `dist/` via `tsc`; `npm run typecheck` type-checks without emitting.

```
src/
  index.ts              express app + http server + WS gateway wiring
  config/firebase.ts    Admin SDK init (service account + databaseURL)
  middleware/auth.ts    verifyIdToken -> req.uid  (+ verifyToken for WS)
  types/                models.ts (domain types), express.d.ts (Request augmentation)
  services/
    auth.service.ts     Identity Toolkit sign-in/up + users/{uid} lookups
    chat.service.ts     chats/{a}/{b} reads + dual-write sends (original RTDB shape)
  routes/               auth.routes.ts, chat.routes.ts
  ws/gateway.ts         token handshake, conversation rooms, message fan-out
```
