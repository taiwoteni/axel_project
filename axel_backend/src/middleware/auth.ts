import type { Request, Response, NextFunction } from 'express';
import { auth } from '../config/firebase.js';

// Express middleware: verify the Firebase ID token in `Authorization: Bearer <token>`
// and attach { uid, token } to the request. Used by all protected REST routes.
export async function requireAuth(req: Request, res: Response, next: NextFunction) {
  const header = req.headers.authorization || '';
  const match = header.match(/^Bearer (.+)$/i);
  if (!match) {
    return res.status(401).json({ error: 'Missing Bearer token' });
  }
  try {
    const decoded = await auth.verifyIdToken(match[1]);
    req.uid = decoded.uid;
    req.token = decoded;
    next();
  } catch {
    return res.status(401).json({ error: 'Invalid or expired token' });
  }
}

// Verify a raw token string and return its uid — used by the WebSocket handshake.
export async function verifyToken(idToken?: string | null): Promise<string> {
  if (!idToken) throw new Error('Missing token');
  const decoded = await auth.verifyIdToken(idToken);
  return decoded.uid;
}
