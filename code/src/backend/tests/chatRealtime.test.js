import { test, describe, before, after } from 'node:test';
import assert from 'node:assert';
import http from 'http';
import request from 'supertest';
import { WebSocket } from 'ws';
import { app } from '../src/app.js';
import { runMigrations } from '../src/db/migrate.js';
import { realtimeService } from '../src/services/realtimeService.js';

describe('Real-Time Team Chat: Channels, WebSockets & SSE Streaming', () => {
  let server;
  let serverPort;
  let userToken = '';
  let userId = 0;
  let projectId = 1;
  let testChannelId = 0;
  let customChannelId = 0;
  let createdMessageId = 0;

  before(async () => {
    runMigrations();

    // Start ephemeral server for testing WebSockets and HTTP/SSE on actual network port
    server = http.createServer(app);
    realtimeService.initWebSocketServer(server);

    await new Promise((resolve) => {
      server.listen(0, () => {
        serverPort = server.address().port;
        resolve();
      });
    });

    // Login as seeded user
    const loginRes = await request(app)
      .post('/api/auth/login')
      .send({ email: 'aryan@example.com', password: 'Password123!' });

    assert.strictEqual(loginRes.status, 200);
    userToken = loginRes.body.data.token;
    userId = loginRes.body.data.user.id;
  });

  after(() => {
    realtimeService.close();
    if (server) {
      server.close();
    }
  });

  // 1. Channel Discovery and Auto-Seeding
  test('GET /api/chat/projects/:projectId/channels should return channels and auto-seed if empty', async () => {
    const res = await request(app)
      .get(`/api/chat/projects/${projectId}/channels`)
      .set('Authorization', `Bearer ${userToken}`);

    assert.strictEqual(res.status, 200);
    assert.ok(Array.isArray(res.body.data));
    assert.ok(res.body.data.length >= 3);

    // Save first channel for tests
    testChannelId = res.body.data[0].id;
    assert.ok(testChannelId > 0);
  });

  // 2. Custom Channel Creation
  const uniqueSlug = `design-${Date.now()}`;

  test('POST /api/chat/projects/:projectId/channels should create custom channel', async () => {
    const res = await request(app)
      .post(`/api/chat/projects/${projectId}/channels`)
      .set('Authorization', `Bearer ${userToken}`)
      .send({
        name: 'Design Reviews',
        slug: uniqueSlug,
        icon: '🎨',
      });

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.body.data.name, 'Design Reviews');
    assert.strictEqual(res.body.data.slug, uniqueSlug);
    assert.strictEqual(res.body.data.icon, '🎨');
    customChannelId = res.body.data.id;
  });

  test('POST /api/chat/projects/:projectId/channels should reject duplicate slug', async () => {
    const res = await request(app)
      .post(`/api/chat/projects/${projectId}/channels`)
      .set('Authorization', `Bearer ${userToken}`)
      .send({
        name: 'Design Reviews Again',
        slug: uniqueSlug,
      });

    assert.strictEqual(res.status, 409);
  });

  // 3. Message Posting and History
  test('POST /api/chat/channels/:channelId/messages should persist message', async () => {
    const res = await request(app)
      .post(`/api/chat/channels/${testChannelId}/messages`)
      .set('Authorization', `Bearer ${userToken}`)
      .send({
        message: 'Hello team, frontend and backend sync is ready!',
      });

    assert.strictEqual(res.status, 201);
    assert.ok(res.body.data.id);
    assert.strictEqual(res.body.data.message, 'Hello team, frontend and backend sync is ready!');
    assert.strictEqual(res.body.data.senderId, userId);
    createdMessageId = res.body.data.id;
  });

  test('GET /api/chat/channels/:channelId/messages should return message list', async () => {
    const res = await request(app)
      .get(`/api/chat/channels/${testChannelId}/messages`)
      .set('Authorization', `Bearer ${userToken}`);

    assert.strictEqual(res.status, 200);
    assert.ok(Array.isArray(res.body.data));
    const found = res.body.data.find((m) => m.id === createdMessageId);
    assert.ok(found);
    assert.strictEqual(found.message, 'Hello team, frontend and backend sync is ready!');
  });

  // 4. Server-Sent Events (SSE) Streaming
  test('GET /api/chat/channels/:channelId/stream should establish SSE stream and broadcast live messages', async () => {
    let sseConnected = false;
    let receivedBroadcast = null;

    const ssePromise = new Promise((resolve, reject) => {
      const options = {
        hostname: '127.0.0.1',
        port: serverPort,
        path: `/api/chat/channels/${customChannelId}/stream?token=${userToken}`,
        method: 'GET',
        headers: {
          Accept: 'text/event-stream',
        },
      };

      const req = http.request(options, (res) => {
        assert.strictEqual(res.statusCode, 200);
        assert.ok(res.headers['content-type'].includes('text/event-stream'));

        let buffer = '';
        res.on('data', (chunk) => {
          buffer += chunk.toString();
          if (buffer.includes('event: connected') && !sseConnected) {
            sseConnected = true;

            // Once SSE client is connected, post a message over REST to trigger broadcast
            request(app)
              .post(`/api/chat/channels/${customChannelId}/messages`)
              .set('Authorization', `Bearer ${userToken}`)
              .send({ message: 'Live broadcast test via SSE!' })
              .then((postRes) => {
                assert.strictEqual(postRes.status, 201);
              })
              .catch(reject);
          }

          if (buffer.includes('event: chat_message')) {
            receivedBroadcast = buffer;
            req.destroy();
            resolve();
          }
        });

        res.on('error', reject);
      });

      req.on('error', reject);
      req.end();
    });

    await ssePromise;
    assert.ok(sseConnected);
    assert.ok(receivedBroadcast);
    assert.ok(receivedBroadcast.includes('Live broadcast test via SSE!'));
  });

  // 5. WebSocket Integration
  test('WebSocket connection, authentication, room join, and live message dispatch', async () => {
    const wsUrl = `ws://127.0.0.1:${serverPort}/ws/chat?token=${userToken}`;
    const ws = new WebSocket(wsUrl);

    let connectedAck = false;
    let joinedAck = false;
    let receivedLiveMessage = null;

    await new Promise((resolve, reject) => {
      ws.on('open', () => {
        // Connection opened
      });

      ws.on('message', (data) => {
        try {
          const parsed = JSON.parse(data.toString());

          if (parsed.event === 'connected') {
            connectedAck = true;
            // Join custom channel
            ws.send(JSON.stringify({ type: 'join_channel', channelId: customChannelId }));
          }

          if (parsed.event === 'joined_channel') {
            joinedAck = true;

            // Trigger message from REST to test live WebSocket broadcast
            request(app)
              .post(`/api/chat/channels/${customChannelId}/messages`)
              .set('Authorization', `Bearer ${userToken}`)
              .send({ message: 'Live broadcast to WebSocket room!' })
              .catch(reject);
          }

          if (parsed.event === 'chat_message') {
            receivedLiveMessage = parsed.data;
            ws.close();
            resolve();
          }
        } catch (err) {
          reject(err);
        }
      });

      ws.on('error', reject);
    });

    assert.ok(connectedAck, 'WebSocket should receive connected event');
    assert.ok(joinedAck, 'WebSocket should receive joined_channel confirmation');
    assert.ok(receivedLiveMessage, 'WebSocket should receive live broadcast chat_message');
    assert.strictEqual(receivedLiveMessage.message, 'Live broadcast to WebSocket room!');
  });

  // 6. Delete Message Endpoint
  test('DELETE /api/chat/messages/:messageId should delete message and broadcast deletion', async () => {
    const res = await request(app)
      .delete(`/api/chat/messages/${createdMessageId}`)
      .set('Authorization', `Bearer ${userToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.data.success, true);

    // Verify it is gone
    const checkRes = await request(app)
      .get(`/api/chat/channels/${testChannelId}/messages`)
      .set('Authorization', `Bearer ${userToken}`);

    const found = checkRes.body.data.find((m) => m.id === createdMessageId);
    assert.strictEqual(found, undefined);
  });
});
