import http from 'http';
import express, { type Request, type Response, type NextFunction } from 'express';
import cors from 'cors';
import morgan from 'morgan';
import dotenv from 'dotenv';

dotenv.config();

import './config/firebase.js'; // initializes the Admin SDK on import
import authRoutes from './routes/auth.routes.js';
import chatRoutes from './routes/chat.routes.js';
import { createWsGateway } from './ws/gateway.js';

const app = express();

const corsOrigin =
  !process.env.CORS_ORIGIN || process.env.CORS_ORIGIN === '*'
    ? '*'
    : process.env.CORS_ORIGIN.split(',');

app.use(cors({ origin: corsOrigin }));
app.use(express.json());
app.use(morgan('dev'));

app.get('/health', (_req: Request, res: Response) =>
  res.json({ ok: true, service: 'axel_backend' }));
app.use('/api/auth', authRoutes);
app.use('/api/chats', chatRoutes);

// Central error handler — services throw with an optional `status`.
app.use((err: Error & { status?: number }, _req: Request, res: Response, _next: NextFunction) => {
  const status = err.status || 500;
  if (status >= 500) console.error(err);
  res.status(status).json({ error: err.message || 'Internal error' });
});

const server = http.createServer(app);
const gateway = createWsGateway(server);
app.set('wsGateway', gateway); // let REST routes fan out over WS

const PORT = process.env.PORT || 4000;
server.listen(PORT, () => {
  console.log(`[axel_backend] REST + WS listening on http://localhost:${PORT}`);
  console.log(`[axel_backend] WebSocket: ws://localhost:${PORT}/ws?token=<idToken>`);
});
