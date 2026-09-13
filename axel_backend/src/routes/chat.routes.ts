import { Router, type Request, type Response, type NextFunction } from 'express';
import * as chatService from '../services/chat.service.js';
import { requireAuth } from '../middleware/auth.js';
import type { WsGateway } from '../ws/gateway.js';

const router = Router();
router.use(requireAuth); // every chat route requires a valid bearer token

// GET /api/chats -> conversation list for the caller
router.get('/', async (req: Request, res: Response, next: NextFunction) => {
  try {
    res.json({ conversations: await chatService.listConversations(req.uid) });
  } catch (err) { next(err); }
});

// GET /api/chats/:friendUid/messages -> full history
router.get('/:friendUid/messages', async (req: Request, res: Response, next: NextFunction) => {
  try {
    res.json({ messages: await chatService.getMessages(req.uid, req.params.friendUid) });
  } catch (err) { next(err); }
});

// POST /api/chats/:friendUid/messages { text } -> stored message (also fan-out over WS)
router.post('/:friendUid/messages', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const text = (req.body?.text || '').trim();
    if (!text) return res.status(400).json({ error: 'text required' });
    const message = await chatService.sendMessage({
      uid: req.uid, friendUid: req.params.friendUid, text,
    });
    (req.app.get('wsGateway') as WsGateway | undefined)
      ?.broadcastMessage(req.uid, req.params.friendUid, message);
    res.status(201).json({ message });
  } catch (err) { next(err); }
});

// POST /api/chats/:friendUid/read { key } -> mark a message read on both ends
router.post('/:friendUid/read', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { key } = req.body || {};
    if (!key) return res.status(400).json({ error: 'key required' });
    res.json(await chatService.markRead(req.uid, req.params.friendUid, key));
  } catch (err) { next(err); }
});

export default router;
