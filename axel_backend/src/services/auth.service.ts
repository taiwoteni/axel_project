import admin, { db } from '../config/firebase.js';
import type { Session, UserRecord } from '../types/models.js';

const IDENTITY_BASE = 'https://identitytoolkit.googleapis.com/v1/accounts';
const API_KEY = process.env.FIREBASE_WEB_API_KEY;

interface SignInResponse {
  idToken: string;
  refreshToken: string;
  expiresIn: string;
  localId: string;
  error?: { message: string };
}

// Sign in with email/password against Firebase Identity Toolkit (Firebase stays the
// identity provider) and return the ID token the app uses as its bearer credential.
export async function login(email: string, password: string): Promise<Session> {
  const res = await fetch(`${IDENTITY_BASE}:signInWithPassword?key=${API_KEY}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  const data = (await res.json()) as SignInResponse;
  if (!res.ok) {
    const err = new Error(data?.error?.message || 'LOGIN_FAILED') as Error & { status?: number };
    err.status = 401;
    throw err;
  }
  return {
    idToken: data.idToken,
    refreshToken: data.refreshToken,
    expiresIn: data.expiresIn,
    uid: data.localId,
    user: await getUserRecord(data.localId),
  };
}

// Create the auth user + write the users/{uid} profile record (mirrors the app's
// create_account flow, minus email verification), then sign in to return a session.
export async function signup(input: {
  email: string;
  password: string;
  profile?: Partial<UserRecord>;
}): Promise<Session> {
  const { email, password, profile = {} } = input;
  const created = await admin.auth().createUser({ email, password });
  const uid = created.uid;
  const record: UserRecord = {
    uid,
    email,
    name: profile.name || '',
    nickname: profile.nickname || profile.name || '',
    profile: profile.profile || '',
    bio: profile.bio || '',
    online: true,
    verified: false,
    ...profile,
  };
  await db.ref(`users/${uid}`).set(record);
  return login(email, password);
}

// Read the users/{uid} record from Realtime Database.
export async function getUserRecord(uid: string): Promise<UserRecord | null> {
  const snap = await db.ref(`users/${uid}`).get();
  return snap.exists() ? (snap.val() as UserRecord) : null;
}
