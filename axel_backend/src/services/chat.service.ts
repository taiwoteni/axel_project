import { db } from '../config/firebase.js';
import { getUserRecord } from './auth.service.js';
import type { ChatMessage, Conversation } from '../types/models.js';

// Realtime Database keeps the original app's chat layout: a message is stored under
// BOTH participants' nodes so each side can read its own inbox. We preserve that shape
// exactly so no data migration is needed.
const convoRef = (a: string, b: string) => db.ref(`chats/${a}/${b}`);

const byTime = (m1: ChatMessage, m2: ChatMessage) =>
  String(m1.time).localeCompare(String(m2.time));

// Full message history between `uid` and `friendUid`, oldest first.
export async function getMessages(uid: string, friendUid: string): Promise<ChatMessage[]> {
  const snap = await convoRef(uid, friendUid).get();
  if (!snap.exists()) return [];
  return (Object.values(snap.val()) as ChatMessage[]).sort(byTime);
}

// The set of conversations for `uid`, each with its last message.
export async function listConversations(uid: string): Promise<Conversation[]> {
  const snap = await db.ref(`chats/${uid}`).get();
  if (!snap.exists()) return [];
  const entries = Object.entries(snap.val() as Record<string, Record<string, ChatMessage>>);
  return entries.map(([friendUid, messages]) => {
    const list = (Object.values(messages) as ChatMessage[]).sort(byTime);
    return { friendUid, lastMessage: list[list.length - 1] ?? null, count: list.length };
  });
}

// Build a message from the authenticated sender's identity, then dual-write it to both
// ends (mirrors the original chats.dart send()). Returns the stored message.
export async function sendMessage(input: {
  uid: string;
  friendUid: string;
  text: string;
}): Promise<ChatMessage> {
  const { uid, friendUid, text } = input;
  const sender = (await getUserRecord(uid)) || ({} as Record<string, unknown>);
  const key = db.ref('chats').push().key as string;
  const message: ChatMessage = {
    name: String(sender.name ?? sender.nickname ?? ''),
    time: new Date().toISOString(),
    uid,
    type: 'text',
    message: text,
    key,
  };
  if (sender.profile) message.profile = String(sender.profile);
  if (sender.verified !== undefined) message.verified = String(sender.verified);

  await Promise.all([
    convoRef(uid, friendUid).child(key).set(message),
    convoRef(friendUid, uid).child(key).set(message),
  ]);
  return message;
}

// Mark a message read on both ends.
export async function markRead(uid: string, friendUid: string, key: string) {
  const seen = new Date().toISOString();
  await Promise.all([
    convoRef(uid, friendUid).child(key).update({ seen }),
    convoRef(friendUid, uid).child(key).update({ seen }),
  ]);
  return { key, seen };
}
