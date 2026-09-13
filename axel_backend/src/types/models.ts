// Shared domain types for the Axel backend. These mirror the shapes stored in the
// existing Firebase Realtime Database (unchanged, so no data migration is needed).

export interface UserRecord {
  uid: string;
  email?: string;
  name?: string;
  nickname?: string;
  profile?: string;
  bio?: string;
  online?: boolean;
  verified?: boolean | string;
  [key: string]: unknown;
}

// A chat message as stored under chats/{uid}/{friendUid}/{key} on both ends.
export interface ChatMessage {
  key: string;
  uid: string;
  name: string;
  message: string;
  type: string;
  time: string;
  profile?: string;
  verified?: string;
  seen?: string;
}

export interface Conversation {
  friendUid: string;
  lastMessage: ChatMessage | null;
  count: number;
}

export interface Session {
  idToken: string;
  refreshToken: string;
  expiresIn: string;
  uid: string;
  user: UserRecord | null;
}
