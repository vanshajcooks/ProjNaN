import { test, describe, before } from 'node:test';
import assert from 'node:assert';
import request from 'supertest';
import { app } from '../src/app.js';
import { runMigrations } from '../src/db/migrate.js';
import { encryptSecret, decryptSecret, verifyHmacSignature } from '../src/utils/cryptoUtils.js';
import crypto from 'crypto';

describe('Core Workflow Integration: Classes, Teams, Projects & Tasks', () => {
  before(() => {
    runMigrations();
  });

  let teacherToken = '';
  let studentToken = '';
  let classCode = '';
  let classId = 0;
  let teamId = 0;
  let projectId = 0;
  let taskId = 0;

  // 1. Authenticate Teacher and Student
  test('Log in Teacher and Student', async () => {
    const teacherRes = await request(app)
      .post('/api/auth/login')
      .send({ email: 'teacher@example.com', password: 'Password123!' });

    assert.strictEqual(teacherRes.status, 200);
    teacherToken = teacherRes.body.data.token;

    const studentRes = await request(app)
      .post('/api/auth/login')
      .send({ email: 'aryan@example.com', password: 'Password123!' });

    assert.strictEqual(studentRes.status, 200);
    studentToken = studentRes.body.data.token;
  });

  // 2. Class Management
  test('Teacher creates a class with unique code', async () => {
    const res = await request(app)
      .post('/api/classes')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        name: 'CS450: Distributed Systems',
        description: 'Advanced systems capstone',
      });

    assert.strictEqual(res.status, 201);
    assert.ok(res.body.data.code);
    assert.strictEqual(res.body.data.code.length, 6);
    classId = res.body.data.id;
    classCode = res.body.data.code;
  });

  test('Student joins class using code', async () => {
    // Create new student to join
    const newStudentEmail = `joiner_${Date.now()}@example.com`;
    const regRes = await request(app)
      .post('/api/auth/register')
      .send({
        name: 'New Joiner',
        username: `joiner_${Date.now()}`,
        email: newStudentEmail,
        password: 'Password123!',
        role: 'student',
      });

    assert.strictEqual(regRes.status, 201);
    const joinerToken = regRes.body.data.token;

    const joinRes = await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${joinerToken}`)
      .send({ code: classCode });

    assert.strictEqual(joinRes.status, 200);
    assert.strictEqual(joinRes.body.data.id, classId);
  });

  // 3. Team Management
  test('Student creates a team in class', async () => {
    const res = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        name: 'Cloud Ninjas',
        classId: classId,
      });

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.body.data.name, 'Cloud Ninjas');
    assert.strictEqual(res.body.data.members.length, 1);
    teamId = res.body.data.id;
  });

  // 4. Project Management
  test('Team creates a project', async () => {
    const res = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        name: 'Cloud Monitor Platform',
        description: 'Real-time telemetry and monitoring tool',
        teamId: teamId,
        classId: classId,
        goals: ['Setup metrics collector', 'Build live dashboard'],
        tags: ['Go', 'React', 'Docker'],
      });

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.body.data.name, 'Cloud Monitor Platform');
    assert.strictEqual(res.body.data.progress, 0);
    projectId = res.body.data.id;
  });

  test('Fetch newly created project by ID', async () => {
    const res = await request(app)
      .get(`/api/projects/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.data.id, projectId);
    assert.strictEqual(res.body.data.name, 'Cloud Monitor Platform');
    assert.strictEqual(res.body.data.class_id, classId);
    assert.strictEqual(res.body.data.team_id, teamId);
  });

  test('Reject project creation when team does not belong to class', async () => {
    const otherClassRes = await request(app)
      .post('/api/classes')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        name: 'CS999: Unrelated Class',
        description: 'Testing team mismatch',
      });
    const unrelatedClassId = otherClassRes.body.data.id;

    const res = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        name: 'Mismatched Project',
        description: 'Should fail validation',
        teamId: teamId,
        classId: unrelatedClassId,
      });

    assert.strictEqual(res.status, 400);
    assert.match(res.body.message, /team does not belong to the selected class/i);
  });

  test('Teacher creates project in their managed class', async () => {
    const res = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        name: 'Teacher Managed Project',
        description: 'Created directly by instructor',
        teamId: teamId,
        classId: classId,
        tags: ['Architecture', 'DevOps'],
      });

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.body.data.name, 'Teacher Managed Project');
  });

  test('Add a milestone to the project', async () => {
    const res = await request(app)
      .post(`/api/projects/${projectId}/milestones`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        title: 'Milestone 1: Agent Setup',
        description: 'Deploy host monitoring daemon',
        xpReward: 150,
      });

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.body.data.title, 'Milestone 1: Agent Setup');
  });

  // 5. Task Management
  test('Create a task with priority and deadline', async () => {
    const res = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        projectId: projectId,
        title: 'Build telemetry ingestion endpoint',
        description: 'Accept JSON metrics payloads from client daemon',
        priority: 'high',
        taskType: 'weekly',
        xpValue: 80,
      });

    assert.strictEqual(res.status, 201);
    assert.strictEqual(res.body.data.status, 'Planned');
    assert.strictEqual(res.body.data.priority, 'high');
    assert.ok(res.body.data.assigned_to_id);
    taskId = res.body.data.id;
  });

  test('Newly created task appears in GET /api/tasks/my and GET /api/tasks?projectId=...', async () => {
    // 1. Check /api/tasks/my
    const myTasksRes = await request(app)
      .get('/api/tasks/my')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(myTasksRes.status, 200);
    assert.ok(Array.isArray(myTasksRes.body.data));
    const foundInMy = myTasksRes.body.data.some((t) => t.id === taskId);
    assert.strictEqual(foundInMy, true, 'Task must appear in My Tasks');

    // 2. Check /api/tasks?projectId=...
    const projectTasksRes = await request(app)
      .get(`/api/tasks?projectId=${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(projectTasksRes.status, 200);
    assert.ok(Array.isArray(projectTasksRes.body.data));
    const foundInProject = projectTasksRes.body.data.some((t) => t.id === taskId);
    assert.strictEqual(foundInProject, true, 'Task must appear in Project Tasks');
  });

  test('Update task status: Planned -> In Progress', async () => {
    const res = await request(app)
      .put(`/api/tasks/${taskId}`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ status: 'In Progress' });

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.data.status, 'In Progress');
  });

  test('Submit completion evidence: In Progress -> Verification Pending with AI Confidence scoring', async () => {
    const res = await request(app)
      .post(`/api/tasks/${taskId}/evidence`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ evidence: 'Implemented in PR #42 with 100% test passing.' });

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.data.status, 'Verification Pending');
    assert.strictEqual(res.body.data.verification_status, 'pending');
    assert.strictEqual(res.body.data.completion_evidence, 'Implemented in PR #42 with 100% test passing.');
    assert.ok(res.body.data.verification, 'AI verification object must be attached');
    assert.ok(res.body.data.verification.confidence_score >= 0.7, 'Confidence score should reflect PR & test keywords');
    assert.ok(res.body.data.verification.explanation.includes('AI Verification'));
  });

  test('Complete task and verify project progress & XP award', async () => {
    // Check initial student XP
    const meBefore = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${studentToken}`);
    const initialXP = meBefore.body.data.xp;

    const res = await request(app)
      .post(`/api/tasks/${taskId}/verify`)
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ approved: true, feedbackNote: 'Great telemetry design and implementation.' });

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.data.status, 'Completed');
    assert.strictEqual(res.body.data.verification_status, 'verified');
    assert.strictEqual(res.body.data.verification.verification_state, 'confirmed');

    // Check project progress updated to 100% (1 of 1 completed)
    const projRes = await request(app)
      .get(`/api/projects/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(projRes.body.data.progress, 100);

    // Check user earned XP (student-created tasks are capped at 50 XP)
    const meAfter = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(meAfter.body.data.xp, initialXP + 50);
  });

  // 6. GitHub Integration & Repository Linking
  test('Connect GitHub repository to project', async () => {
    const res = await request(app)
      .post(`/api/github/${projectId}/connect`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        repoUrl: 'https://github.com/cloudninjas/monitor-daemon',
        defaultBranch: 'main',
        accessToken: 'ghp_fake_test_token_123',
      });

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.data.repo_name, 'monitor-daemon');
    assert.strictEqual(res.body.data.owner, 'cloudninjas');
    assert.strictEqual(res.body.data.default_branch, 'main');
  });

  test('Sync repository gracefully even when remote is mocked/offline', async () => {
    const res = await request(app)
      .post(`/api/github/${projectId}/sync`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
  });

  test('Query GitHub status, commits, PRs, and issues endpoints', async () => {
    // 1. Check status endpoint
    const statusRes = await request(app)
      .get(`/api/github/${projectId}/status`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(statusRes.status, 200);
    assert.strictEqual(statusRes.body.success, true);
    assert.ok(statusRes.body.data.metrics);
    assert.strictEqual(typeof statusRes.body.data.metrics.commits, 'number');
    assert.strictEqual(typeof statusRes.body.data.metrics.pullRequests, 'number');
    assert.strictEqual(typeof statusRes.body.data.metrics.issues, 'number');

    // 2. Check commits endpoint
    const commitsRes = await request(app)
      .get(`/api/github/${projectId}/commits`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(commitsRes.status, 200);
    assert.ok(Array.isArray(commitsRes.body.data));

    // 3. Check PRs endpoint
    const prsRes = await request(app)
      .get(`/api/github/${projectId}/pull-requests`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(prsRes.status, 200);
    assert.ok(Array.isArray(prsRes.body.data));

    // 4. Check issues endpoint
    const issuesRes = await request(app)
      .get(`/api/github/${projectId}/issues`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(issuesRes.status, 200);
    assert.ok(Array.isArray(issuesRes.body.data));
  });

  // 7. Dashboard Progress & Activity Feed
  test('Fetch aggregated user dashboard progress', async () => {
    const res = await request(app)
      .get('/api/progress/dashboard')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.ok(res.body.data.stats.totalXp > 0);
    assert.ok(res.body.data.stats.communityRank.startsWith('#'), 'Community rank should be ranked for student');
    assert.ok(res.body.data.stats.communityTier.startsWith('Top'), 'Community tier should be percentage tier');
    assert.ok(res.body.data.stats.weeklyXp >= 80, 'Weekly XP should include the completed task XP');
    assert.ok(res.body.data.stats.weeklyXpText.includes('this week'), 'Weekly XP text should mention this week');
    assert.ok(Array.isArray(res.body.data.projects));
    assert.ok(Array.isArray(res.body.data.recentActivities));
  });

  test('Query unified contributions and test idempotent deduplication', async () => {
    // 1. Fetch user contributions
    const userContribsRes = await request(app)
      .get('/api/progress/contributions')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(userContribsRes.status, 200);
    assert.ok(Array.isArray(userContribsRes.body.data));
    // The completed task should already have created a contribution
    const taskContrib = userContribsRes.body.data.find((c) => c.external_id === `task:${taskId}`);
    assert.ok(taskContrib, 'Completed task must generate a contribution with external_id task:<id>');

    // 2. Query project-scoped contributions
    const projContribsRes = await request(app)
      .get(`/api/progress/contributions/project/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(projContribsRes.status, 200);
    assert.ok(Array.isArray(projContribsRes.body.data));
    assert.ok(projContribsRes.body.data.length > 0);

    // 3. Record a contribution with an external_id
    const testExternalId = `review:pr:14:${Date.now()}`;
    const recordRes1 = await request(app)
      .post('/api/progress/contributions')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        projectId: projectId,
        activityType: 'code_review',
        points: 20,
        xp: 20,
        description: 'Reviewed Pull Request #14 architecture changes',
        externalId: testExternalId,
      });
    assert.strictEqual(recordRes1.status, 201);
    assert.strictEqual(recordRes1.body.data.recorded, true);

    // 4. Record identical contribution with the same external_id (idempotency check)
    const recordRes2 = await request(app)
      .post('/api/progress/contributions')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        projectId: projectId,
        activityType: 'code_review',
        points: 20,
        xp: 20,
        description: 'Reviewed Pull Request #14 architecture changes',
        externalId: testExternalId,
      });
    assert.strictEqual(recordRes2.status, 201);
    assert.strictEqual(recordRes2.body.data.recorded, false, 'Duplicate external_id should be skipped');
  });

  test('Query project analytics, velocity, and team member distribution', async () => {
    const res = await request(app)
      .get(`/api/progress/analytics/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(res.status, 200);
    assert.strictEqual(res.body.success, true);
    assert.strictEqual(res.body.data.projectId, Number(projectId));
    assert.ok(res.body.data.summary);
    assert.ok(typeof res.body.data.summary.totalTasks === 'number');
    assert.ok(typeof res.body.data.summary.completedTasks === 'number');
    assert.ok(typeof res.body.data.summary.completionRate === 'number');
    assert.ok(Array.isArray(res.body.data.memberAnalytics));
    assert.ok(res.body.data.memberAnalytics.length > 0);
    assert.ok(typeof res.body.data.memberAnalytics[0].percentage === 'number');
    assert.ok(res.body.data.activityBreakdown);
    assert.ok(Array.isArray(res.body.data.velocityTimeline));
  });

  // 8. User Scoping & Isolation between different Students, Teams, Projects, and Tasks
  test('Strict User Scoping: Student A cannot retrieve Student B team project or tasks through user-scoped endpoints', async () => {
    // 1. Register Student A
    const studentARes = await request(app)
      .post('/api/auth/register')
      .send({
        name: 'Alice Student',
        username: `alice_${Date.now()}`,
        email: `alice_${Date.now()}@example.com`,
        password: 'Password123!',
        role: 'student',
      });
    assert.strictEqual(studentARes.status, 201);
    const tokenA = studentARes.body.data.token;

    // 2. Register Student B
    const studentBRes = await request(app)
      .post('/api/auth/register')
      .send({
        name: 'Bob Student',
        username: `bob_${Date.now()}`,
        email: `bob_${Date.now()}@example.com`,
        password: 'Password123!',
        role: 'student',
      });
    assert.strictEqual(studentBRes.status, 201);
    const tokenB = studentBRes.body.data.token;

    // 3. Both join the same class
    await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${tokenA}`)
      .send({ code: classCode });

    await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${tokenB}`)
      .send({ code: classCode });

    // 4. Student A creates Team Alpha and Project Alpha
    const teamARes = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${tokenA}`)
      .send({ name: `Team Alpha ${Date.now()}`, classId: classId });
    assert.strictEqual(teamARes.status, 201);
    const teamAId = teamARes.body.data.id;

    const projARes = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${tokenA}`)
      .send({
        name: 'Alpha Secret Platform',
        description: 'Team Alpha internal project',
        teamId: teamAId,
        classId: classId,
      });
    assert.strictEqual(projARes.status, 201);
    const projAId = projARes.body.data.id;

    const taskARes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${tokenA}`)
      .send({
        projectId: projAId,
        title: 'Alpha Private Task',
        description: 'Confidential work for Team Alpha',
      });
    assert.strictEqual(taskARes.status, 201);
    const taskAId = taskARes.body.data.id;

    // 5. Student B creates Team Beta and Project Beta
    const teamBRes = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${tokenB}`)
      .send({ name: `Team Beta ${Date.now()}`, classId: classId });
    assert.strictEqual(teamBRes.status, 201);
    const teamBId = teamBRes.body.data.id;

    const projBRes = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${tokenB}`)
      .send({
        name: 'Beta Innovation System',
        description: 'Team Beta internal project',
        teamId: teamBId,
        classId: classId,
      });
    assert.strictEqual(projBRes.status, 201);
    const projBId = projBRes.body.data.id;

    const taskBRes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${tokenB}`)
      .send({
        projectId: projBId,
        title: 'Beta Private Task',
        description: 'Confidential work for Team Beta',
      });
    assert.strictEqual(taskBRes.status, 201);
    const taskBId = taskBRes.body.data.id;

    // 6. Verify User-Scoped Projects (/api/projects/my):
    // Student A must see Project A, and MUST NOT see Project B
    const aProjsRes = await request(app)
      .get('/api/projects/my')
      .set('Authorization', `Bearer ${tokenA}`);
    assert.strictEqual(aProjsRes.status, 200);
    const aProjIds = aProjsRes.body.data.map((p) => p.id);
    assert.ok(aProjIds.includes(projAId), "Student A must see Team Alpha's project");
    assert.strictEqual(aProjIds.includes(projBId), false, "Student A MUST NOT see Team Beta's project");

    // Student B must see Project B, and MUST NOT see Project A
    const bProjsRes = await request(app)
      .get('/api/projects/my')
      .set('Authorization', `Bearer ${tokenB}`);
    assert.strictEqual(bProjsRes.status, 200);
    const bProjIds = bProjsRes.body.data.map((p) => p.id);
    assert.ok(bProjIds.includes(projBId), "Student B must see Team Beta's project");
    assert.strictEqual(bProjIds.includes(projAId), false, "Student B MUST NOT see Team Alpha's project");

    // 7. Verify User-Scoped Tasks (/api/tasks/my):
    // Student A must see Task A, and MUST NOT see Task B
    const aTasksRes = await request(app)
      .get('/api/tasks/my')
      .set('Authorization', `Bearer ${tokenA}`);
    assert.strictEqual(aTasksRes.status, 200);
    const aTaskIds = aTasksRes.body.data.map((t) => t.id);
    assert.ok(aTaskIds.includes(taskAId), "Student A must see their own task");
    assert.strictEqual(aTaskIds.includes(taskBId), false, "Student A MUST NOT see Student B's task");

    // Student B must see Task B, and MUST NOT see Task A
    const bTasksRes = await request(app)
      .get('/api/tasks/my')
      .set('Authorization', `Bearer ${tokenB}`);
    assert.strictEqual(bTasksRes.status, 200);
    const bTaskIds = bTasksRes.body.data.map((t) => t.id);
    assert.ok(bTaskIds.includes(taskBId), "Student B must see their own task");
    assert.strictEqual(bTaskIds.includes(taskAId), false, "Student B MUST NOT see Student A's task");
  });

  // 9. Teacher Feedback & Evaluations
  test('Teacher creates project review feedback and student retrieves it', async () => {
    // 1. Teacher submits review
    const createRes = await request(app)
      .post('/api/feedback')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({
        projectId: projectId,
        comment: 'Outstanding progress on host daemon and test automation.',
        rating: 5,
        type: 'teacher_review',
      });

    assert.strictEqual(createRes.status, 201);
    assert.strictEqual(createRes.body.data.rating, 5);
    assert.strictEqual(createRes.body.data.author_role, 'teacher');
    const feedbackId = createRes.body.data.id;

    // 2. Student retrieves feedback for the project
    const getRes = await request(app)
      .get(`/api/feedback/project/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(getRes.status, 200);
    assert.ok(Array.isArray(getRes.body.data));
    const found = getRes.body.data.some((f) => f.id === feedbackId);
    assert.strictEqual(found, true, 'Created feedback should be visible to project members');
  });

  // 10. Notifications Lifecycle
  test('User receives notifications and marks them as read', async () => {
    // 1. Check student notifications (should contain task verification and feedback notifications)
    const notifsRes = await request(app)
      .get('/api/notifications')
      .set('Authorization', `Bearer ${studentToken}`);

    assert.strictEqual(notifsRes.status, 200);
    assert.ok(Array.isArray(notifsRes.body.data.items));
    assert.ok(notifsRes.body.data.items.length > 0, 'Student should have notifications');
    const firstNotif = notifsRes.body.data.items[0];

    // 2. Mark single notification as read
    const readRes = await request(app)
      .put(`/api/notifications/${firstNotif.id}/read`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(readRes.status, 200);
    assert.strictEqual(readRes.body.success, true);

    // 3. Mark all notifications as read
    const readAllRes = await request(app)
      .put('/api/notifications/read-all')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(readAllRes.status, 200);
    assert.strictEqual(readAllRes.body.success, true);

    // 4. Verify unreadCount is 0
    const finalNotifsRes = await request(app)
      .get('/api/notifications?unreadOnly=true')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(finalNotifsRes.status, 200);
    assert.strictEqual(finalNotifsRes.body.data.unreadCount, 0);
  });

  // 11. Phase 1 Regressions: Task Rejection Notification & GitHub Sync Error Status
  test('Teacher rejection of task evidence sends rejection notification and does not award XP', async () => {
    // 1. Create a task assigned to student
    const createRes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        projectId,
        title: 'Task for Rejection Test',
        priority: 'medium',
        xpValue: 80,
      });
    assert.strictEqual(createRes.status, 201);
    const rejTaskId = createRes.body.data.id;

    // 2. Submit evidence
    const evRes = await request(app)
      .post(`/api/tasks/${rejTaskId}/evidence`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ evidence: 'Initial draft without tests' });
    assert.strictEqual(evRes.status, 200);

    // 3. Teacher rejects evidence
    const rejectRes = await request(app)
      .post(`/api/tasks/${rejTaskId}/verify`)
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ approved: false, feedbackNote: 'Please add unit tests before approval.' });
    assert.strictEqual(rejectRes.status, 200);
    assert.strictEqual(rejectRes.body.data.status, 'In Progress');
    assert.strictEqual(rejectRes.body.data.verification_status, 'rejected');

    // 4. Verify student received rejection notification
    const notifsRes = await request(app)
      .get('/api/notifications')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(notifsRes.status, 200);
    const rejNotif = notifsRes.body.data.items.find(
      (n) => n.type === 'task_verification' && n.title === 'Task Verification Rejected'
    );
    assert.ok(rejNotif, 'Student should receive a Task Verification Rejected notification');
    assert.ok(rejNotif.message.includes('Please add unit tests'));
  });

  test('GitHub sync sets sync_status to error when remote returns 404 or fetch fails', async () => {
    const originalFetch = globalThis.fetch;
    globalThis.fetch = async () => ({
      ok: false,
      status: 404,
      statusText: 'Not Found',
      json: async () => ({ message: 'Not Found' }),
    });
    try {
      const sync404Res = await request(app)
        .post(`/api/github/${projectId}/sync`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(sync404Res.status, 200);
      assert.strictEqual(sync404Res.body.syncStatus, 'error');

      const repo404Res = await request(app)
        .get(`/api/github/${projectId}`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(repo404Res.status, 200);
      assert.strictEqual(repo404Res.body.data.sync_status, 'error');
      assert.ok(repo404Res.body.data.sync_error.includes('404'));
    } finally {
      globalThis.fetch = originalFetch;
    }

    globalThis.fetch = async () => {
      throw new Error('Network unreachable');
    };
    try {
      const syncRes = await request(app)
        .post(`/api/github/${projectId}/sync`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(syncRes.status, 200);
      assert.strictEqual(syncRes.body.syncStatus, 'error');

      const repoRes = await request(app)
        .get(`/api/github/${projectId}`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(repoRes.status, 200);
      assert.strictEqual(repoRes.body.data.sync_status, 'error');
      assert.ok(repoRes.body.data.sync_error.includes('Network unreachable'));
    } finally {
      globalThis.fetch = originalFetch;
    }
  });

  // 12. Phase 3: Full CRUD Lifecycle (Update / Leave / Delete)
  test('Phase 3 CRUD: update class, update/leave/delete team, delete milestone/project, disconnect GitHub', async () => {
    // 1. Teacher updates class
    const updClassRes = await request(app)
      .put(`/api/classes/${classId}`)
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'Renamed SE Capstone', description: 'Updated class description' });
    assert.strictEqual(updClassRes.status, 200);
    assert.strictEqual(updClassRes.body.data.name, 'Renamed SE Capstone');

    // 2. Register a second student, join class, add to team, and test leaveTeam + leadership transfer
    const u = Date.now();
    const s2Res = await request(app)
      .post('/api/auth/register')
      .send({
        name: 'Teammate Two',
        username: `teammate2_${u}`,
        email: `teammate2_${u}@example.com`,
        password: 'Password123!',
        role: 'student',
      });
    assert.strictEqual(s2Res.status, 201);
    const s2Token = s2Res.body.data.token;
    const s2Id = s2Res.body.data.user.id;

    const addMemRes = await request(app)
      .post(`/api/teams/${teamId}/members`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ userId: s2Id, role: 'member' });
    assert.strictEqual(addMemRes.status, 200);

    // Leader cannot leave without transferring leadership
    const leaderLeaveRes = await request(app)
      .post(`/api/teams/${teamId}/leave`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(leaderLeaveRes.status, 400);

    // Non-leader member can leave
    const s2LeaveRes = await request(app)
      .post(`/api/teams/${teamId}/leave`)
      .set('Authorization', `Bearer ${s2Token}`);
    assert.strictEqual(s2LeaveRes.status, 200);

    // Rename team
    const updTeamRes = await request(app)
      .put(`/api/teams/${teamId}`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'Cloud Ninjas v2' });
    assert.strictEqual(updTeamRes.status, 200);
    assert.strictEqual(updTeamRes.body.data.name, 'Cloud Ninjas v2');

    // 3. Disconnect GitHub repo
    const discGhRes = await request(app)
      .delete(`/api/github/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(discGhRes.status, 200);

    // 4. Create & delete milestone
    const msCreateRes = await request(app)
      .post(`/api/projects/${projectId}/milestones`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ title: 'Temp Milestone', xpReward: 50 });
    assert.strictEqual(msCreateRes.status, 201);
    const tempMilestoneId = msCreateRes.body.data.id;

    const delMsRes = await request(app)
      .delete(`/api/projects/${projectId}/milestones/${tempMilestoneId}`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(delMsRes.status, 200);

    // 5. Delete project, team, and class
    const delProjRes = await request(app)
      .delete(`/api/projects/${projectId}`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(delProjRes.status, 200);

    const delTeamRes = await request(app)
      .delete(`/api/teams/${teamId}`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(delTeamRes.status, 200);

    const delClassRes = await request(app)
      .delete(`/api/classes/${classId}`)
      .set('Authorization', `Bearer ${teacherToken}`);
    assert.strictEqual(delClassRes.status, 200);
  });

  // 13. Phase 4: Automated Overdue, Milestone & Scheduled Notification Checks
  test('Phase 4 Notifications: milestone completion, overdue task, due-soon milestone, and deduplication', async () => {
    // 1. Create a fresh class, team, project, overdue task, and due-soon milestone
    const clsRes = await request(app)
      .post('/api/classes')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'Notif Test Class', description: 'Testing automated alerts' });
    assert.strictEqual(clsRes.status, 201);
    const nClassId = clsRes.body.data.id;
    const nClassCode = clsRes.body.data.code;

    await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ code: nClassCode });

    const tmRes = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'Notif Team', classId: nClassId });
    assert.strictEqual(tmRes.status, 201);
    const nTeamId = tmRes.body.data.id;

    const pjRes = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'Notif Project', teamId: nTeamId, classId: nClassId });
    assert.strictEqual(pjRes.status, 201);
    const nProjId = pjRes.body.data.id;

    // Overdue task (deadline in the past)
    const pastDate = new Date(Date.now() - 48 * 3600 * 1000).toISOString();
    const overdueTaskRes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ projectId: nProjId, title: 'Overdue Task Item', deadline: pastDate });
    assert.strictEqual(overdueTaskRes.status, 201);

    // Due-soon milestone (due in 12 hours)
    const soonDate = new Date(Date.now() + 12 * 3600 * 1000).toISOString();
    const msSoonRes = await request(app)
      .post(`/api/projects/${nProjId}/milestones`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ title: 'Due Soon Milestone', dueDate: soonDate, xpReward: 100 });
    assert.strictEqual(msSoonRes.status, 201);

    // Milestone completion triggers immediate milestone notification
    const msCompRes = await request(app)
      .post(`/api/projects/${nProjId}/milestones`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ title: 'Completed Milestone', xpReward: 75 });
    assert.strictEqual(msCompRes.status, 201);
    const compMsId = msCompRes.body.data.id;

    const updMsRes = await request(app)
      .put(`/api/projects/${nProjId}/milestones/${compMsId}`)
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ status: 'completed' });
    assert.strictEqual(updMsRes.status, 200);

    // 2. Student is forbidden from running scheduled checks
    const forbiddenRes = await request(app)
      .post('/api/notifications/run-checks')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(forbiddenRes.status, 403);

    // 3. Teacher triggers scheduled checks
    const checkRes = await request(app)
      .post('/api/notifications/run-checks')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({});
    assert.strictEqual(checkRes.status, 200);
    assert.ok(checkRes.body.data.overdueAlerts >= 1);
    assert.ok(checkRes.body.data.milestoneAlerts >= 1);

    // 4. Re-running immediately should deduplicate those alerts
    const repeatRes = await request(app)
      .post('/api/notifications/run-checks')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({});
    assert.strictEqual(repeatRes.status, 200);
    assert.strictEqual(repeatRes.body.data.overdueAlerts, 0);
    assert.strictEqual(repeatRes.body.data.milestoneAlerts, 0);

    // 5. Verify student notifications contain both overdue and milestone types
    const notifsRes = await request(app)
      .get('/api/notifications')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(notifsRes.status, 200);
    const items = notifsRes.body.data.items;
    assert.ok(items.some((n) => n.type === 'overdue' && n.message.includes('Overdue Task Item')));
    assert.ok(items.some((n) => n.type === 'milestone' && n.title === 'Milestone Completed'));
    assert.ok(items.some((n) => n.type === 'milestone' && n.title === 'Milestone Due Soon'));
  });

  // 14. Phase 6: Crypto PAT Encryption, GitHub Webhook & Pagination
  test('Phase 6: PAT encryption round-trip, GitHub webhook ingestion, and pagination', async () => {
    // 1. Encryption round-trip
    const encrypted = encryptSecret('ghp_super_secret_token');
    assert.ok(encrypted.startsWith('enc:'));
    assert.strictEqual(decryptSecret(encrypted), 'ghp_super_secret_token');

    // 2. HMAC signature helper
    const bodyStr = JSON.stringify({ hello: 'world' });
    const sig = 'sha256=' + crypto.createHmac('sha256', 'mysecret').update(bodyStr).digest('hex');
    assert.strictEqual(verifyHmacSignature(Buffer.from(bodyStr), sig, 'mysecret'), true);
    assert.strictEqual(verifyHmacSignature(Buffer.from(bodyStr), 'sha256=bad', 'mysecret'), false);

    // 3. GitHub Webhook push event ingests commit into linked project 1
    const connRes = await request(app)
      .post('/api/github/1/connect')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ repoUrl: 'https://github.com/projnan/webhook-demo', accessToken: 'ghp_demo_123' });
    assert.strictEqual(connRes.status, 200);

    const uniqueSha = crypto.randomBytes(4).toString('hex').substring(0, 7);
    const webhookRes = await request(app)
      .post('/api/github/webhook')
      .set('x-github-event', 'push')
      .send({
        ref: 'refs/heads/main',
        repository: { full_name: 'projnan/webhook-demo' },
        commits: [
          {
            id: uniqueSha,
            message: 'feat(webhook): real-time commit ingestion',
            author: { username: 'aryanthakkar' },
            url: `https://github.com/projnan/webhook-demo/commit/${uniqueSha}`,
            timestamp: new Date().toISOString(),
          },
        ],
      });
    assert.strictEqual(webhookRes.status, 200);
    assert.strictEqual(webhookRes.body.processed, true);
    assert.strictEqual(webhookRes.body.ingested, 1);

    // 4. Pagination on /api/projects and /api/tasks
    const projPageRes = await request(app)
      .get('/api/projects?page=1&limit=2')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(projPageRes.status, 200);
    assert.ok(Array.isArray(projPageRes.body.data));
    assert.ok(projPageRes.body.data.length <= 2);
    assert.ok(projPageRes.body.pagination);
    assert.strictEqual(projPageRes.body.pagination.page, 1);
    assert.strictEqual(projPageRes.body.pagination.limit, 2);

    const taskPageRes = await request(app)
      .get('/api/tasks?page=1&limit=3')
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(taskPageRes.status, 200);
    assert.ok(taskPageRes.body.pagination);
    assert.strictEqual(taskPageRes.body.pagination.limit, 3);
  });

  test('Prevent students from self-awarding XP via milestones, tasks, or direct contributions', async () => {
    const clsRes = await request(app)
      .post('/api/classes')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'Exploit Guard Class' });
    assert.strictEqual(clsRes.status, 201);
    const guardClassId = clsRes.body.data.id;

    await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ joinCode: clsRes.body.data.join_code });

    const tmRes = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'Exploit Guard Team', classId: guardClassId });
    assert.strictEqual(tmRes.status, 201);

    const pjRes = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'Exploit Guard Project', teamId: tmRes.body.data.id, classId: guardClassId });
    assert.strictEqual(pjRes.status, 201);
    const guardProjId = pjRes.body.data.id;

    // 1. Student cannot set inflated XP on a milestone (forced to 100)
    const msRes = await request(app)
      .post(`/api/projects/${guardProjId}/milestones`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ title: 'Exploit Milestone', xpReward: 1800 });
    assert.strictEqual(msRes.status, 201);
    assert.strictEqual(msRes.body.data.xp_reward, 100);

    // 2. Student cannot mark a milestone completed to claim XP
    const msCompRes = await request(app)
      .put(`/api/projects/${guardProjId}/milestones/${msRes.body.data.id}`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ status: 'completed' });
    assert.strictEqual(msCompRes.status, 403);

    // 3. Student cannot set inflated XP on a task (forced to 50)
    const taskRes = await request(app)
      .post('/api/tasks')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ projectId: guardProjId, title: 'Exploit Task', xpValue: 5000 });
    assert.strictEqual(taskRes.status, 201);
    assert.strictEqual(taskRes.body.data.xp_value, 50);

    // 4. Student cannot directly mark a task Completed via PUT /api/tasks/:id
    const taskCompRes = await request(app)
      .put(`/api/tasks/${taskRes.body.data.id}`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ status: 'Completed' });
    assert.strictEqual(taskCompRes.status, 403);

    // 5. Student cannot post arbitrary contributions/XP directly
    const contribRes = await request(app)
      .post('/api/progress/contributions')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ projectId: guardProjId, activityType: 'commit', points: 999, xp: 9999 });
    assert.strictEqual(contribRes.status, 403);
  });

  test('Enrolled student can join a teacher-created team and cannot delete team project as non-leader', async () => {
    const clsRes = await request(app)
      .post('/api/classes')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'Team Join Class' });
    assert.strictEqual(clsRes.status, 201);
    const joinClsId = clsRes.body.data.id;

    // Teacher creates a team in that class
    const tTeamRes = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'Mam Team Alpha', classId: joinClsId });
    assert.strictEqual(tTeamRes.status, 201);
    const mamTeamId = tTeamRes.body.data.id;

    // Student not yet enrolled in class cannot join team
    const unEnrolledJoin = await request(app)
      .post(`/api/teams/${mamTeamId}/join`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(unEnrolledJoin.status, 403);

    // Student enrolls in class and joins Mam Team Alpha
    const enrollRes = await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ code: clsRes.body.data.code });
    assert.strictEqual(enrollRes.status, 200);

    const joinTeamRes = await request(app)
      .post(`/api/teams/${mamTeamId}/join`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(joinTeamRes.status, 200);
    assert.ok(joinTeamRes.body.data.members.some((m) => m.role === 'student'));

    // Teacher creates a project under Mam Team Alpha; non-leader student cannot delete it
    const projRes = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'FinBud Test', teamId: mamTeamId, classId: joinClsId });
    assert.strictEqual(projRes.status, 201);
    assert.ok(projRes.body.data.team_leader_id);

    const delAttempt = await request(app)
      .delete(`/api/projects/${projRes.body.data.id}`)
      .set('Authorization', `Bearer ${studentToken}`);
    assert.strictEqual(delAttempt.status, 403);
  });

  test('GitHub sync reconciles previously unattributed commits after student links github_username', async () => {
    const clsRes = await request(app)
      .post('/api/classes')
      .set('Authorization', `Bearer ${teacherToken}`)
      .send({ name: 'GitHub Attribution Class' });
    assert.strictEqual(clsRes.status, 201);

    await request(app)
      .post('/api/classes/join')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ code: clsRes.body.data.code });

    const tmRes = await request(app)
      .post('/api/teams')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'GitHub Attribution Team', classId: clsRes.body.data.id });
    assert.strictEqual(tmRes.status, 201);

    const pjRes = await request(app)
      .post('/api/projects')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ name: 'GitHub Reconcile Proj', teamId: tmRes.body.data.id, classId: clsRes.body.data.id });
    assert.strictEqual(pjRes.status, 201);
    const ghProjId = pjRes.body.data.id;

    await request(app)
      .post(`/api/github/${ghProjId}/connect`)
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ repoUrl: 'https://github.com/vanshajcooks/sample', defaultBranch: 'main' });

    const originalFetch = global.fetch;
    global.fetch = async (url) => {
      if (url.includes('/commits')) {
        return {
          ok: true,
          status: 200,
          json: async () => [
            {
              sha: 'abc1234567890',
              html_url: 'https://github.com/vanshajcooks/sample/commit/abc1234567890',
              author: { login: 'vanshajcooks' },
              commit: { message: 'feat: initial finbud setup', author: { name: 'Vanshaj', date: new Date().toISOString() } },
            },
          ],
        };
      }
      if (url.includes('/issues')) {
        return {
          ok: true,
          status: 200,
          json: async () => [
            {
              number: 7,
              title: 'Setup ledger table',
              body: 'Schema work',
              user: { login: 'vanshajcooks' },
              created_at: new Date().toISOString(),
            },
          ],
        };
      }
      return { ok: true, status: 200, json: async () => [] };
    };

    try {
      // 1. Sync before student links github_username -> stored unattributed, sync_status = synced
      const sync1 = await request(app)
        .post(`/api/github/${ghProjId}/sync`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(sync1.status, 200);
      const status1 = await request(app)
        .get(`/api/github/${ghProjId}/status`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(status1.body.data.repository.sync_status, 'synced');

      const meBefore = await request(app).get('/api/auth/me').set('Authorization', `Bearer ${studentToken}`);
      const xpBefore = meBefore.body.data.xp;

      // 2. Student links github_username = 'vanshajcooks' and re-syncs -> retroactive +15 (commit) +10 (issue) = +25 XP
      await request(app)
        .put('/api/auth/profile')
        .set('Authorization', `Bearer ${studentToken}`)
        .send({ github_username: 'vanshajcooks' });

      const sync2 = await request(app)
        .post(`/api/github/${ghProjId}/sync`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(sync2.status, 200);
      const status2 = await request(app)
        .get(`/api/github/${ghProjId}/status`)
        .set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(status2.body.data.repository.sync_status, 'synced');

      const meAfter = await request(app).get('/api/auth/me').set('Authorization', `Bearer ${studentToken}`);
      assert.strictEqual(meAfter.body.data.xp, xpBefore + 25);
    } finally {
      global.fetch = originalFetch;
    }
  });
});
