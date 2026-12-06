import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import swaggerUi from 'swagger-ui-express';
import path from 'path';
import { swaggerSpec } from './swagger/swagger';
import apiRouter from './routes';
import { errorHandler } from './middleware/error.middleware';
import { sendResponse } from './utils/response';

const app = express();

// Security Middlewares
app.use(helmet());
app.use(cors());

// Request Parsing Middlewares
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// HTTP Request Logger
app.use(morgan('dev'));

// Static serving for local uploads
app.use('/uploads', express.static(path.join(process.cwd(), 'uploads')));

// Swagger documentation route
app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(swaggerSpec));

// API Main Entry
app.use('/api/v1', apiRouter);

// Health Check
app.get('/health', (_req, res) => {
  return sendResponse(res, 200, true, 'Server is healthy');
});

// Fallback 404 Route
app.use('*', (_req, res) => {
  return sendResponse(res, 404, false, 'Requested resource not found');
});

// Error handling middleware (must be defined last)
app.use(errorHandler);

export default app;
