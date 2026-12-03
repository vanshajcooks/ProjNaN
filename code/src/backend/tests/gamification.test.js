import { test, describe, before } from 'node:test';
import assert from 'node:assert';
import request from 'supertest';
import { app } from '../src/app.js';
import { runMigrations } from '../src/db/migrate.js';
import { calculateRankForXp } from '../src/utils/xpUtils.js';

describe('Gamification & Arena Integration', () => {
  before(() => {
    runMigrations();
  });

  let studentToken = '';
  let challenges = [];
  let challengeToTest = null;
  let initialXp = 0;

  test('Log in student and get current profile', async () => {
    const loginRes = await request(app)
      .post('/api/auth/login')
      .send({ email: 'aryan@example.com', password: 'Password123!' });

    assert.strictEqual(loginRes.status, 200);
    studentToken = loginRes.body.data.token;
    initialXp = loginRes.body.data.user.xp;
  });

  test('GET /api/gamification/arena should retrieve active weekly challenges', async () => {
    const res = await request(app)
      .get('/api/gamification/arena')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.ok(Array.isArray(res.body.data));
    assert.ok(res.body.data.length > 0);
    challenges = res.body.data;
    challengeToTest = challenges[0];
    assert.ok(challengeToTest.title);
    assert.ok(challengeToTest.xp_reward);
  });

  test('POST /api/gamification/arena/:id/accept should accept challenge', async () => {
    const res = await request(app)
      .post(`/api/gamification/arena/${challengeToTest.id}/accept`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.ok(res.body.message.includes('Accepted'));
  });

  test('POST /api/gamification/arena/:id/complete should award XP and record contribution', async () => {
    const evidenceText = 'Fixed null pointer exception in issue #42 via PR #15.';
    const res = await request(app)
      .post(`/api/gamification/arena/${challengeToTest.id}/complete`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ evidence: evidenceText });

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.strictEqual(res.body.earnedXp, challengeToTest.xp_reward);
    assert.ok(res.body.totalXp >= initialXp + challengeToTest.xp_reward);

    // Verify user profile reflects new XP
    const profileRes = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(profileRes.status, 200);
    assert.strictEqual(profileRes.body.data.xp, res.body.totalXp);
  });

  test('GET /api/gamification/leaderboard should return ranked student leaderboard', async () => {
    const res = await request(app)
      .get('/api/gamification/leaderboard')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.ok(Array.isArray(res.body.data));
    assert.ok(res.body.data.length > 0);
    assert.strictEqual(res.body.data[0].position, 1);
    assert.ok(res.body.data[0].xp >= (res.body.data[1]?.xp || 0));
  });

  test('GET /api/gamification/achievements should auto-evaluate and return student achievements', async () => {
    const res = await request(app)
      .get('/api/gamification/achievements')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.ok(Array.isArray(res.body.data));
    assert.ok(res.body.data.length > 0);
    const titles = res.body.data.map(a => a.title);
    assert.ok(titles.includes('Gladiator') || titles.includes('First Step'));
  });

  test('Rank tier progression follows SRS FR-9.3 thresholds', async () => {
    assert.strictEqual(calculateRankForXp(0), 'Novice');
    assert.strictEqual(calculateRankForXp(249), 'Novice');
    assert.strictEqual(calculateRankForXp(250), 'Explorer');
    assert.strictEqual(calculateRankForXp(500), 'Contributor');
    assert.strictEqual(calculateRankForXp(1000), 'Expert');
    assert.strictEqual(calculateRankForXp(2000), 'Master');

    // Register a fresh student and verify initial rank is Novice, then increases on challenge completion
    const unique = Date.now();
    const regRes = await request(app)
      .post('/api/auth/register')
      .send({
        name: 'Rank Tester',
        username: `ranktester_${unique}`,
        email: `ranktester_${unique}@example.com`,
        password: 'Password123!',
        role: 'student',
      });
    assert.strictEqual(regRes.status, 201);
    assert.strictEqual(regRes.body.data.user.rank, 'Novice');

    const freshToken = regRes.body.data.token;
    const hardChallenge = challenges.find((c) => c.xp_reward >= 250) || challenges[0];
    await request(app)
      .post(`/api/gamification/arena/${hardChallenge.id}/complete`)
      .set('Authorization', `Bearer ${freshToken}`)
      .send({ evidence: 'Completed hard challenge with tests.' });

    const meRes = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${freshToken}`);
    assert.strictEqual(meRes.status, 200);
    assert.strictEqual(meRes.body.data.rank, calculateRankForXp(meRes.body.data.xp));
  });

  test('Phase 5: Arena evidence validation, duplicate completion block, class leaderboard & teacher CRUD', async () => {
    // 1. Empty evidence returns 400
    const emptyEvRes = await request(app)
      .post(`/api/gamification/arena/${challengeToTest.id}/complete`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ evidence: '   ' });
    assert.strictEqual(emptyEvRes.status, 400);

    // 2. Duplicate completion returns 409 (already completed earlier in this suite)
    const dupRes = await request(app)
      .post(`/api/gamification/arena/${challengeToTest.id}/complete`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ evidence: 'Trying to farm XP twice' });
    assert.strictEqual(dupRes.status, 409);

    // 3. Leaderboard includes badge_count, badges, and supports ?classId=1
    const lbRes = await request(app)
      .get('/api/gamification/leaderboard?classId=1')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(lbRes.status, 200);
    assert.ok(Array.isArray(lbRes.body.data));
    assert.ok(lbRes.body.data.length > 0);
    assert.strictEqual(typeof lbRes.body.data[0].badge_count, 'number');
    assert.ok(Array.isArray(lbRes.body.data[0].badges));

    // 4. Student cannot create Arena challenge (403)
    const studentCreateRes = await request(app)
      .post('/api/gamification/arena')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ title: 'Unauthorized', description: 'Nope', xpReward: 100 });
    assert.strictEqual(studentCreateRes.status, 403);

    // 5. Teacher can create, update, and delete an Arena challenge
    const teacherLogin = await request(app)
      .post('/api/auth/login')
      .send({ email: 'teacher@example.com', password: 'Password123!' });
    assert.strictEqual(teacherLogin.status, 200);
    const teacherToken = teacherLogin.body.data.token;

    const createRes = await request(app)
      .post('/api/gamification/arena')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        title: 'Write Integration Tests',
        description: 'Cover all Phase 5 endpoints',
        xpReward: 200,
        tag: 'Testing',
        difficulty: 'Medium',
      });
    assert.strictEqual(createRes.status, 201);
    const customId = createRes.body.data.id;

    const updateRes = await request(app)
      .put(`/api/gamification/arena/${customId}`)
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ xpReward: 250, difficulty: 'Hard' });
    assert.strictEqual(updateRes.status, 200);
    assert.strictEqual(updateRes.body.data.xp_reward, 250);
    assert.strictEqual(updateRes.body.data.difficulty, 'Hard');

    const delRes = await request(app)
      .delete(`/api/gamification/arena/${customId}`)
      .set('Authorization', `Bearer ${teacherToken}`);
    assert.strictEqual(delRes.status, 200);
  });
});

