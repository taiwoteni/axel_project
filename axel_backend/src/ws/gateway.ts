import { WebSocketServer, WebSocket } from 'ws';
import type { Server } from 'http';
import { verifyToken } from '../middleware/auth.js';
import * as chatService from '../services/chat.service.js';
import type { ChatMessage } from '../types/models.js';

// A socket carries the authenticated uid and the set of conversation rooms it joined.
interface ChatSocket extends WebSocket {
  uid: string;
  rooms: Set<string>;
}

export interface WsGateway {
  wss: WebSocketServer;
  broadcastMessage: (uid: string, friendUid: string, message: ChatMessage) => void;
}

// A conversation is a room shared by exactly two users. The id is order-independent
// so both participants land in the same room regardless of who opened it.
const roomId = (a: string, b: string) => [a, b].sort().join('__');

// Attach a WebSocket gateway to an existing http.Server. Handles the token handshake
// on `/ws`, conversation rooms, and message fan-out.
export function createWsGateway(server: Server): WsGateway {
  const wss = new WebSocketServer({ noServer: true });
  const rooms = new Map<string, Set<ChatSocket>>();

  function join(ws: ChatSocket, friendUid: string) {
    const id = roomId(ws.uid, friendUid);
    ws.rooms.add(id);
    if (!rooms.has(id)) rooms.set(id, new Set());
    rooms.get(id)!.add(ws);
  }

  function leaveAll(ws: ChatSocket) {
    for (const id of ws.rooms) {
      const set = rooms.get(id);
      if (!set) continue;
      set.delete(ws);
      if (set.size === 0) rooms.delete(id);
    }
    ws.rooms.clear();
  }

  function broadcastMessage(uid: string, friendUid: string, message: ChatMessage) {
    const payload = JSON.stringify({ type: 'message', message });
    for (const ws of rooms.get(roomId(uid, friendUid)) ?? []) {
      if (ws.readyState === ws.OPEN) ws.send(payload);
    }
  }

  // Authenticate the upgrade request before accepting the socket.
  server.on('upgrade', async (req, socket, head) => {
    let url: URL;
    try {
      url = new URL(req.url ?? '', `http://${req.headers.host}`);
    } catch {
      return socket.destroy();
    }
    if (url.pathname !== '/ws') return; // not ours

    try {
      const uid = await verifyToken(url.searchParams.get('token'));
      wss.handleUpgrade(req, socket, head, (raw) => {
        const ws = raw as ChatSocket;
        ws.uid = uid;
        ws.rooms = new Set();
        wss.emit('connection', ws, req);
      });
    } catch {
      socket.write('HTTP/1.1 401 Unauthorized\r\n\r\n');
      socket.destroy();
    }
  });

  wss.on('connection', (raw: WebSocket) => {
    const ws = raw as ChatSocket;
    ws.send(JSON.stringify({ type: 'connected', uid: ws.uid }));

    ws.on('message', async (data) => {
      let msg: { type?: string; friendUid?: string; to?: string; text?: string; key?: string };
      try {
        msg = JSON.parse(data.toString());
      } catch {
        return ws.send(JSON.stringify({ type: 'error', error: 'invalid JSON' }));
      }

      try {
        if (msg.type === 'join' && msg.friendUid) {
          join(ws, msg.friendUid);
          ws.send(JSON.stringify({ type: 'joined', friendUid: msg.friendUid }));
        } else if (msg.type === 'message' && msg.to && msg.text) {
          const stored = await chatService.sendMessage({
            uid: ws.uid, friendUid: msg.to, text: String(msg.text).trim(),
          });
          broadcastMessage(ws.uid, msg.to, stored); // echoes to sender + delivers to peer
        } else if (msg.type === 'read' && msg.to && msg.key) {
          await chatService.markRead(ws.uid, msg.to, msg.key);
        } else {
          ws.send(JSON.stringify({ type: 'error', error: 'unknown message type' }));
        }
      } catch (err) {
        ws.send(JSON.stringify({ type: 'error', error: (err as Error).message }));
      }
    });

    ws.on('close', () => leaveAll(ws));
  });

  return { wss, broadcastMessage };
}
