import type { DecodedIdToken } from 'firebase-admin/auth';

// Augment Express's Request so `requireAuth` can attach the authenticated identity.
// These are always set on protected routes (the middleware runs first).
declare global {
  namespace Express {
    interface Request {
      uid: string;
      token: DecodedIdToken;
    }
  }
}

export {};
