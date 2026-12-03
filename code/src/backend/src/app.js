import express from 'express';
import cors from 'cors';
import apiRouter from './routes/api.js';
import { config } from './config/env.js';
import { errorHandler } from './middleware/errorHandler.js';
import { sanitizeInput } from './middleware/sanitize.js';
import { apiRateLimiter } from './middleware/rateLimiter.js';

export const app = express();
app.set('trust proxy', 1);

app.use(cors({ origin: config.corsOrigins }));
app.use(
  express.json({
    limit: '1mb',
    verify: (req, _res, buf) => {
      req.rawBody = buf;
    },
  })
);
app.use(sanitizeInput);
app.use(apiRateLimiter);

// Main API routes
app.use('/api', apiRouter);

// 404 Handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Cannot ${req.method} ${req.url}`,
  });
});

// Central Error Handler
app.use(errorHandler);
