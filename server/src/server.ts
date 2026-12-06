import app from './app';
import { env } from './config/env';
import { logger } from './utils/logger';
import prisma from './config/db';

const server = app.listen(parseInt(env.PORT, 10), '0.0.0.0', () => {
  logger.info(`Server is running on port ${env.PORT} in ${env.NODE_ENV} mode (listening on 0.0.0.0).`);
  logger.info(`Swagger docs available at http://localhost:${env.PORT}/api-docs`);
});

const gracefulShutdown = async (signal?: string) => {
  logger.info(`Shutting down server gracefully (${signal})...`);
  server.close(async () => {
    logger.info('HTTP server closed.');
    await prisma.$disconnect();
    logger.info('Database connections closed.');
    if (signal === 'SIGUSR2') {
      process.kill(process.pid, 'SIGUSR2');
    } else {
      process.exit(0);
    }
  });
};

process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));
process.once('SIGUSR2', () => gracefulShutdown('SIGUSR2'));
