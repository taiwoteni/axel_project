// Tiny WebSocket smoke test for the chat gateway.
//
// Usage:
//   npm run ws-test -- <idToken> <friendUid> [text] [port]
//
// Connects, joins the conversation with <friendUid>, sends [text], and prints every
// frame the server pushes back — so you can see the echo (and, with a second
// connection, live delivery to the peer).
import WebSocket from 'ws';

const [, , token, friendUid, text = 'hello from ws-test', port = '4000'] = process.argv;

if (!token || !friendUid) {
  console.error('usage: npm run ws-test -- <idToken> <friendUid> [text] [port]');
  process.exit(1);
}

const ws = new WebSocket(`ws://localhost:${port}/ws?token=${encodeURIComponent(token)}`);

ws.on('open', () => {
  console.log('[open] connected');
  ws.send(JSON.stringify({ type: 'join', friendUid }));
  setTimeout(() => ws.send(JSON.stringify({ type: 'message', to: friendUid, text })), 300);
});

ws.on('message', (data) => console.log('[recv]', data.toString()));
ws.on('close', () => console.log('[close]'));
ws.on('error', (err: Error) => console.error('[error]', err.message));
