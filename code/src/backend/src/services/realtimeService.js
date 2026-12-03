import { WebSocketServer, WebSocket } from 'ws';
import jwt from 'jsonwebtoken';
import { config } from '../config/env.js';
import { queryOne } from '../config/database.js';
import { hasProjectAccess } from '../utils/accessControl.js';

// SSE clients storage: Map<channelId, Set<Response>>
const sseClientsByChannel = new Map();

// WebSocket clients storage: Map<channelId, Set<WebSocket>>
const wsClientsByChannel = new Map();

// Socket metadata: WeakMap<WebSocket, { user: Object, currentChannelId: number|null, isAlive: boolean }>
const socketMetadata = new WeakMap();

let wssInstance = null;
let heartbeatInterval = null;

function authenticateToken(token) {
  if (!token) return null;
  try {
    const decoded = jwt.verify(token, config.jwtSecret);
    return queryOne(
      'SELECT id, name, username, email, role, avatar FROM users WHERE id = ?;',
      [decoded.userId]
    );
  } catch {
    return null;
  }
}

export const realtimeService = {
  /**
   * Register an SSE client connection for a specific channel
   */
  addSseClient(channelId, res, user) {
    const cid = Number(channelId);
    if (!sseClientsByChannel.has(cid)) {
      sseClientsByChannel.set(cid, new Set());
    }
    sseClientsByChannel.get(cid).add(res);

    // Send welcome/connected packet
    const welcome = `event: connected\ndata: ${JSON.stringify({
      message: `Connected to live stream for channel ${cid}`,
      channelId: cid,
      user: { id: user.id, name: user.name },
      timestamp: new Date().toISOString(),
    })}\n\n`;
    res.write(welcome);

    // Keep connection alive with SSE comments every 25s
    const keepAliveTimer = setInterval(() => {
      try {
        res.write(': keep-alive\n\n');
      } catch {
        clearInterval(keepAliveTimer);
      }
    }, 25000);

    res.on('close', () => {
      clearInterval(keepAliveTimer);
      this.removeSseClient(cid, res);
    });
  },

  /**
   * Remove an SSE client connection
   */
  removeSseClient(channelId, res) {
    const cid = Number(channelId);
    const clients = sseClientsByChannel.get(cid);
    if (clients) {
      clients.delete(res);
      if (clients.size === 0) {
        sseClientsByChannel.delete(cid);
      }
    }
  },

  /**
   * Broadcast an event to all SSE and WebSocket listeners on a channel
   */
  broadcastToChannel(channelId, event, data) {
    const cid = Number(channelId);
    const payload = {
      event,
      channelId: cid,
      data,
      timestamp: new Date().toISOString(),
    };

    // 1. Broadcast to SSE connections
    const sseSet = sseClientsByChannel.get(cid);
    if (sseSet && sseSet.size > 0) {
      const sseMessage = `event: ${event}\ndata: ${JSON.stringify(payload)}\n\n`;
      for (const clientRes of sseSet) {
        try {
          clientRes.write(sseMessage);
        } catch (err) {
          console.warn('[Realtime] Failed to write SSE chunk, removing client:', err.message);
          sseSet.delete(clientRes);
        }
      }
    }

    // 2. Broadcast to WebSocket connections
    const wsSet = wsClientsByChannel.get(cid);
    if (wsSet && wsSet.size > 0) {
      const wsMessage = JSON.stringify(payload);
      for (const clientWs of wsSet) {
        if (clientWs.readyState === WebSocket.OPEN) {
          try {
            clientWs.send(wsMessage);
          } catch (err) {
            console.warn('[Realtime] Failed to send WS packet, removing socket:', err.message);
            wsSet.delete(clientWs);
          }
        }
      }
    }
  },

  /**
   * Initialize WebSocket server attached to HTTP server
   */
  initWebSocketServer(httpServer) {
    if (wssInstance) {
      return wssInstance;
    }

    wssInstance = new WebSocketServer({
      server: httpServer,
      path: '/ws/chat',
    });

    wssInstance.on('connection', (ws, req) => {
      // Parse query string for token
      const reqUrl = new URL(req.url, 'http://localhost');
      let token = reqUrl.searchParams.get('token');

      // Also check Sec-WebSocket-Protocol if provided
      if (!token && req.headers['sec-websocket-protocol']) {
        const protocols = req.headers['sec-websocket-protocol'].split(',').map((p) => p.trim());
        token = protocols[0];
      }

      const user = authenticateToken(token);
      if (!user) {
        ws.close(4001, 'Unauthorized: Valid authentication token required');
        return;
      }

      socketMetadata.set(ws, {
        user,
        currentChannelId: null,
        isAlive: true,
      });

      // Handle ping-pong
      ws.on('pong', () => {
        const meta = socketMetadata.get(ws);
        if (meta) meta.isAlive = true;
      });

      // Send connection acknowledgement
      ws.send(
        JSON.stringify({
          event: 'connected',
          data: {
            message: 'Connected to ProjNaN Real-Time Chat WebSocket',
            user: { id: user.id, name: user.name, role: user.role },
          },
        })
      );

      // Handle client messages
      ws.on('message', async (raw) => {
        try {
          const messageStr = raw.toString();
          const parsed = JSON.parse(messageStr);
          const meta = socketMetadata.get(ws);

          switch (parsed.type) {
            case 'join_channel': {
              const cid = Number(parsed.channelId);
              const channel = queryOne('SELECT id, project_id FROM chat_channels WHERE id = ?;', [cid]);
              if (!channel || !hasProjectAccess(channel.project_id, meta.user.id)) {
                ws.send(
                  JSON.stringify({
                    event: 'error',
                    message: 'Forbidden: you do not have access to this channel.',
                  })
                );
                break;
              }
              if (meta.currentChannelId && meta.currentChannelId !== cid) {
                // Leave previous channel
                const oldSet = wsClientsByChannel.get(meta.currentChannelId);
                if (oldSet) oldSet.delete(ws);
              }

              meta.currentChannelId = cid;
              if (!wsClientsByChannel.has(cid)) {
                wsClientsByChannel.set(cid, new Set());
              }
              wsClientsByChannel.get(cid).add(ws);

              ws.send(
                JSON.stringify({
                  event: 'joined_channel',
                  channelId: cid,
                  data: { message: `Joined channel ${cid}` },
                })
              );
              break;
            }

            case 'leave_channel': {
              const cid = Number(parsed.channelId || meta.currentChannelId);
              const set = wsClientsByChannel.get(cid);
              if (set) set.delete(ws);
              if (meta.currentChannelId === cid) {
                meta.currentChannelId = null;
              }
              ws.send(
                JSON.stringify({
                  event: 'left_channel',
                  channelId: cid,
                })
              );
              break;
            }

            case 'typing': {
              const cid = Number(parsed.channelId || meta.currentChannelId);
              if (cid) {
                this.broadcastToChannel(cid, 'user_typing', {
                  channelId: cid,
                  user: { id: meta.user.id, name: meta.user.name },
                  isTyping: Boolean(parsed.isTyping),
                });
              }
              break;
            }

            case 'ping': {
              ws.send(JSON.stringify({ event: 'pong' }));
              break;
            }

            default:
              break;
          }
        } catch (err) {
          ws.send(
            JSON.stringify({
              event: 'error',
              message: 'Invalid message payload format',
              detail: err.message,
            })
          );
        }
      });

      // Cleanup on socket close
      ws.on('close', () => {
        const meta = socketMetadata.get(ws);
        if (meta && meta.currentChannelId) {
          const set = wsClientsByChannel.get(meta.currentChannelId);
          if (set) {
            set.delete(ws);
            if (set.size === 0) wsClientsByChannel.delete(meta.currentChannelId);
          }
        }
      });
    });

    // Setup heartbeat checking every 30s
    if (!heartbeatInterval) {
      heartbeatInterval = setInterval(() => {
        if (!wssInstance) return;
        for (const ws of wssInstance.clients) {
          const meta = socketMetadata.get(ws);
          if (!meta || meta.isAlive === false) {
            ws.terminate();
            continue;
          }
          meta.isAlive = false;
          ws.ping();
        }
      }, 30000);
    }

    return wssInstance;
  },

  /**
   * Cleanly shutdown WebSocket server
   */
  close() {
    if (heartbeatInterval) {
      clearInterval(heartbeatInterval);
      heartbeatInterval = null;
    }
    if (wssInstance) {
      wssInstance.close();
      wssInstance = null;
    }
    sseClientsByChannel.clear();
    wsClientsByChannel.clear();
  },

  /**
   * Diagnostic statistics
   */
  getStats() {
    let sseTotal = 0;
    for (const set of sseClientsByChannel.values()) {
      sseTotal += set.size;
    }
    let wsTotal = 0;
    for (const set of wsClientsByChannel.values()) {
      wsTotal += set.size;
    }
    return {
      sseChannels: sseClientsByChannel.size,
      sseTotalClients: sseTotal,
      wsChannels: wsClientsByChannel.size,
      wsTotalClients: wsTotal,
    };
  },
};
