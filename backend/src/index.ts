/**
 * src/index.ts
 * ─────────────────────────────────────────────────────────────────────────────
 * Point d'entrée principal du backend Node.js.
 * Démarre Express, Socket.IO, PostgreSQL, le listener blockchain et la boucle de jeu.
 * ─────────────────────────────────────────────────────────────────────────────
 */

import express from 'express';
import http from 'http';
import cors from 'cors';
import helmet from 'helmet';
import { Server } from 'socket.io';
import { env } from './config/env';
import { logger } from './config/logger';
import { dbPool } from './config/db';

import { initGameSocket } from './socket/gameSocket';
import { startBlockchainListener } from './blockchain/listener';
import { gameEngineService } from './services/gameEngineService';
import { apiRouter } from './routes';
import { errorHandler } from './middleware/errorHandler';
import { globalLimiter } from './middleware/rateLimiter';
import { requestLogger } from './middleware/requestLogger';

const app = express();
const server = http.createServer(app);

const allowedOrigins = env.CORS_ORIGIN.split(',').map((s) => s.trim());

export const io = new Server(server, {
  cors: {
    origin: allowedOrigins,
    methods: ['GET', 'POST'],
    credentials: true,
  },
  pingTimeout: 60000,
});

initGameSocket(io);

app.use(helmet());
app.use(cors({ origin: allowedOrigins, credentials: true }));
app.use(express.json());
app.use(requestLogger);
app.use(globalLimiter);

app.get('/api/health', (_req, res) => {
  res.json({
    success: true,
    data: {
      status: 'ok',
      timestamp: new Date().toISOString(),
      env: env.NODE_ENV,
      gameEngine: gameEngineService.getState(),
    },
  });
});

app.use('/api', apiRouter);
app.use(errorHandler);

async function startServer() {
  try {
    logger.info('Connexion à PostgreSQL...');
    const client = await dbPool.connect();
    client.release();
    logger.info('✓ Connecté à PostgreSQL');

    server.listen(env.PORT, () => {
      logger.info(`✓ Serveur CrashGame FBU démarré sur le port ${env.PORT}`);
      logger.info(`✓ API URL: http://localhost:${env.PORT}/api`);
    });

    startBlockchainListener();

    if (env.AUTO_START_GAME_LOOP === 'true' && env.ADMIN_PRIVATE_KEY) {
      gameEngineService.start();
    }
  } catch (error) {
    logger.error('❌ Erreur fatale au démarrage du serveur', error);
    process.exit(1);
  }
}

process.on('SIGTERM', shutDown);
process.on('SIGINT', shutDown);

async function shutDown() {
  logger.info('Signal de fermeture reçu, arrêt en cours...');
  gameEngineService.stop();
  io.close();
  server.close(async () => {
    logger.info('Serveur HTTP arrêté');
    await dbPool.end();
    logger.info('Pool PostgreSQL fermé');
    process.exit(0);
  });
}

startServer();
