import { Router, type Request, type Response, type NextFunction } from 'express';
import * as authService from '../services/auth.service.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();

// POST /api/auth/login { email, password } -> { idToken, refreshToken, uid, user }
router.post('/login', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ error: 'email and password required' });
    }
    res.json(await authService.login(email, password));
  } catch (err) { next(err); }
});

// POST /api/auth/signup { email, password, profile? } -> session
router.post('/signup', async (req: Request, res: Response, next: NextFunction) => {
  try {
    const { email, password, profile } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ error: 'email and password required' });
    }
    res.status(201).json(await authService.signup({ email, password, profile }));
  } catch (err) { next(err); }
});

// GET /api/auth/session (Bearer) -> { uid, user }
router.get('/session', requireAuth, async (req: Request, res: Response, next: NextFunction) => {
  try {
    res.json({ uid: req.uid, user: await authService.getUserRecord(req.uid) });
  } catch (err) { next(err); }
});

export default router;
