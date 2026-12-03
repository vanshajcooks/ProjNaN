import http from 'http';
import { app } from './app.js';
import { config } from './config/env.js';
import { runMigrations } from './db/migrate.js';
import { realtimeService } from './services/realtimeService.js';
import { notificationService } from './services/notificationService.js';

// Ensure migrations are run on startup
runMigrations();

const server = http.createServer(app);

// Initialize WebSocket server on /ws/chat
realtimeService.initWebSocketServer(server);

server.listen(config.port, () => {
  console.log(`ProjNaN Backend server running on http://localhost:${config.port} (env: ${config.nodeEnv})`);
  console.log(`WebSocket server active on ws://localhost:${config.port}/ws/chat`);

  // Run automated overdue/milestone/inactivity checks periodically
  const initialTimer = setTimeout(() => {
    try {
      notificationService.runScheduledChecks();
    } catch (err) {
      console.error('[Notifications] Initial scheduled check failed:', err.message);
    }
  }, 5000);
  initialTimer.unref();

  const intervalTimer = setInterval(() => {
    try {
      notificationService.runScheduledChecks();
    } catch (err) {
      console.error('[Notifications] Periodic scheduled check failed:', err.message);
    }
  }, 60 * 60 * 1000);
  intervalTimer.unref();
});

export default server;
