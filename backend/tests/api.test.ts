import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import request from 'supertest';
import { beforeEach, describe, expect, it } from 'vitest';
import { createApp } from '../src/app';
import { env } from '../src/config/env';
import { InMemoryTaskRepository, InMemoryUserRepository } from './inMemoryRepositories';

describe('Task Manager API - Auth, RBAC, and Task Operations', () => {
  let userRepo: InMemoryUserRepository;
  let taskRepo: InMemoryTaskRepository;
  let app: ReturnType<typeof createApp>;

  let leadToken: string;
  let member1Token: string;
  let member2Token: string;
  let leadId: string;
  let member1Id: string;
  let member2Id: string;

  beforeEach(async () => {
    userRepo = new InMemoryUserRepository();
    taskRepo = new InMemoryTaskRepository();
    app = createApp({ userRepo, taskRepo });

    const passwordHash = await bcrypt.hash('Password123!', 4);
    const now = new Date().toISOString();

    leadId = 'lead-1';
    await userRepo.createUser({
      userId: leadId,
      name: 'Alex Lead',
      email: 'lead@example.com',
      passwordHash,
      role: 'TEAM_LEAD',
      teamLeadId: leadId,
      createdAt: now,
      updatedAt: now,
    });

    const leadLogin = await request(app)
      .post('/auth/login')
      .send({ email: 'lead@example.com', password: 'Password123!' });
    leadToken = leadLogin.body.token;

    const m1Res = await request(app)
      .post('/users')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({ name: 'Sam Member', email: 'sam@example.com', password: 'Password123!' });
    member1Id = m1Res.body.user.userId;

    const m2Res = await request(app)
      .post('/users')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({ name: 'Jamie Member', email: 'jamie@example.com', password: 'Password123!' });
    member2Id = m2Res.body.user.userId;

    const m1Login = await request(app)
      .post('/auth/login')
      .send({ email: 'sam@example.com', password: 'Password123!' });
    member1Token = m1Login.body.token;

    const m2Login = await request(app)
      .post('/auth/login')
      .send({ email: 'jamie@example.com', password: 'Password123!' });
    member2Token = m2Login.body.token;
  });

  it('logs in Team Lead and Member and returns /me profile', async () => {
    const leadMe = await request(app).get('/me').set('Authorization', `Bearer ${leadToken}`);
    expect(leadMe.status).toBe(200);
    expect(leadMe.body.user.role).toBe('TEAM_LEAD');

    const memberMe = await request(app).get('/me').set('Authorization', `Bearer ${member1Token}`);
    expect(memberMe.status).toBe(200);
    expect(memberMe.body.user.role).toBe('TEAM_MEMBER');
  });

  it('rejects invalid credentials, missing token, and expired JWT', async () => {
    const badLogin = await request(app)
      .post('/auth/login')
      .send({ email: 'lead@example.com', password: 'WrongPassword!' });
    expect(badLogin.status).toBe(401);

    const noToken = await request(app).get('/me');
    expect(noToken.status).toBe(401);

    const expiredToken = jwt.sign(
      { userId: leadId, email: 'lead@example.com', role: 'TEAM_LEAD', name: 'Alex Lead' },
      env.JWT_SECRET,
      { expiresIn: -10 }
    );
    const expiredRes = await request(app)
      .get('/me')
      .set('Authorization', `Bearer ${expiredToken}`);
    expect(expiredRes.status).toBe(401);
    expect(expiredRes.body.error.code).toBe('TOKEN_EXPIRED');
  });

  it('prevents members from listing or creating user accounts', async () => {
    const listRes = await request(app)
      .get('/users')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(listRes.status).toBe(403);

    const createRes = await request(app)
      .post('/users')
      .set('Authorization', `Bearer ${member1Token}`)
      .send({ name: 'Hacker', email: 'hacker@example.com', password: 'Password123!' });
    expect(createRes.status).toBe(403);
  });

  it('allows members to create, edit, and delete their own personal tasks while keeping them private', async () => {
    const createRes = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${member1Token}`)
      .send({
        title: 'Dentist Appointment',
        description: 'Routine checkup',
        startAt: '2026-12-10T09:00:00.000Z',
        endAt: '2026-12-10T10:00:00.000Z',
        type: 'PERSONAL',
      });
    expect(createRes.status).toBe(201);
    const taskId = createRes.body.task.taskId;

    // Member 1 sees it in their calendar
    const m1Cal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1Cal.status).toBe(200);
    expect(m1Cal.body.tasks).toHaveLength(1);

    // Member 2 cannot see it in calendar or access/edit/delete it
    const m2Cal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member2Token}`);
    expect(m2Cal.body.tasks).toHaveLength(0);

    const m2Get = await request(app)
      .get(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member2Token}`);
    expect(m2Get.status).toBe(403);

    const m2Patch = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member2Token}`)
      .send({ title: 'Stolen' });
    expect(m2Patch.status).toBe(403);

    // Team Lead also cannot access or modify a member's personal task
    const leadCal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${leadToken}`);
    expect(leadCal.body.tasks).toHaveLength(0);

    const leadGet = await request(app)
      .get(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${leadToken}`);
    expect(leadGet.status).toBe(403);

    // Member 1 can edit and delete their own personal task
    const m1Patch = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`)
      .send({ title: 'Updated Dentist Appointment' });
    expect(m1Patch.status).toBe(200);
    expect(m1Patch.body.task.title).toBe('Updated Dentist Appointment');

    const m1Delete = await request(app)
      .delete(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1Delete.status).toBe(204);
  });

  it('allows Team Lead to assign, edit, reassign, filter, and delete assigned tasks while blocking members', async () => {
    // Member cannot assign tasks
    const memberAssign = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${member1Token}`)
      .send({
        title: 'Unauthorized',
        startAt: '2026-12-12T10:00:00.000Z',
        endAt: '2026-12-12T11:00:00.000Z',
        type: 'ASSIGNED',
        assigneeId: member2Id,
      });
    expect(memberAssign.status).toBe(403);

    // Team Lead assigns task to Member 1
    const assignRes = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: 'Prepare Sprint Demo',
        description: 'Slides and live build',
        startAt: '2026-12-12T14:00:00.000Z',
        endAt: '2026-12-12T15:30:00.000Z',
        type: 'ASSIGNED',
        assigneeId: member1Id,
      });
    expect(assignRes.status).toBe(201);
    const taskId = assignRes.body.task.taskId;

    // Appears in both Member 1's calendar and Team Lead's calendar
    const m1Cal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1Cal.body.tasks.map((t: { taskId: string }) => t.taskId)).toContain(taskId);

    const leadCal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${leadToken}`);
    expect(leadCal.body.tasks.map((t: { taskId: string }) => t.taskId)).toContain(taskId);

    // Member 1 cannot edit title or delete assigned task, but CAN update status
    const m1Patch = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`)
      .send({ title: 'Changed by member' });
    expect(m1Patch.status).toBe(403);

    const m1StatusInProgress = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`)
      .send({ status: 'IN_PROGRESS' });
    expect(m1StatusInProgress.status).toBe(200);
    expect(m1StatusInProgress.body.task.status).toBe('IN_PROGRESS');

    const m1StatusComplete = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`)
      .send({ status: 'COMPLETED' });
    expect(m1StatusComplete.status).toBe(200);
    expect(m1StatusComplete.body.task.status).toBe('COMPLETED');

    const m1Delete = await request(app)
      .delete(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1Delete.status).toBe(403);

    // Member cannot call /team/assigned
    const memberTeam = await request(app)
      .get('/team/assigned?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(memberTeam.status).toBe(403);

    // Team Lead cannot update status on an assigned task (only assigned member can)
    const leadStatusAttempt = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${leadToken}`)
      .send({ status: 'PENDING' });
    expect(leadStatusAttempt.status).toBe(403);

    // Team Lead reassigns task from Member 1 to Member 2 and moves date
    const reassignRes = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: 'Prepare Sprint Demo (Updated)',
        assigneeId: member2Id,
        startAt: '2026-12-15T14:00:00.000Z',
        endAt: '2026-12-15T15:30:00.000Z',
      });
    expect(reassignRes.status).toBe(200);
    expect(reassignRes.body.task.assigneeId).toBe(member2Id);

    // Member 1 no longer sees it; Member 2 now sees it
    const m1CalAfter = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1CalAfter.body.tasks).toHaveLength(0);

    const m2CalAfter = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member2Token}`);
    expect(m2CalAfter.body.tasks).toHaveLength(1);
    expect(m2CalAfter.body.tasks[0].taskId).toBe(taskId);

    // Team Lead filters /team/assigned by memberId
    const teamFilteredM1 = await request(app)
      .get(`/team/assigned?from=2026-12-01&to=2026-12-31&memberId=${member1Id}`)
      .set('Authorization', `Bearer ${leadToken}`);
    expect(teamFilteredM1.status).toBe(200);
    expect(teamFilteredM1.body.tasks).toHaveLength(0);

    const teamFilteredM2 = await request(app)
      .get(`/team/assigned?from=2026-12-01&to=2026-12-31&memberId=${member2Id}`)
      .set('Authorization', `Bearer ${leadToken}`);
    expect(teamFilteredM2.status).toBe(200);
    expect(teamFilteredM2.body.tasks).toHaveLength(1);

    // Team Lead deletes assigned task
    const leadDelete = await request(app)
      .delete(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${leadToken}`);
    expect(leadDelete.status).toBe(204);

    const m2CalDeleted = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member2Token}`);
    expect(m2CalDeleted.body.tasks).toHaveLength(0);
  });

  it('returns /health ok and handles 404 routes', async () => {
    const health = await request(app).get('/health');
    expect(health.status).toBe(200);
    expect(health.body.status).toBe('ok');

    const notFound = await request(app).get('/non-existent-route');
    expect(notFound.status).toBe(404);
    expect(notFound.body.error.code).toBe('NOT_FOUND');
  });

  it('validates date ranges, duplicate emails, and missing resources', async () => {
    const invalidRange = await request(app)
      .get('/calendar?from=2026-12-31&to=2026-12-01')
      .set('Authorization', `Bearer ${leadToken}`);
    expect(invalidRange.status).toBe(400);
    expect(invalidRange.body.error.code).toBe('INVALID_DATE_RANGE');

    const dupEmail = await request(app)
      .post('/users')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({ name: 'Dup Sam', email: 'sam@example.com', password: 'Password123!' });
    expect(dupEmail.status).toBe(409);

    const missingTask = await request(app)
      .get('/tasks/non-existent-id')
      .set('Authorization', `Bearer ${leadToken}`);
    expect(missingTask.status).toBe(404);
    expect(missingTask.body.error.code).toBe('TASK_NOT_FOUND');

    const missingAssignee = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: 'Ghost Assignee',
        startAt: '2026-12-12T10:00:00.000Z',
        endAt: '2026-12-12T11:00:00.000Z',
        type: 'ASSIGNED',
        assigneeId: 'non-existent-user',
      });
    expect(missingAssignee.status).toBe(404);
    expect(missingAssignee.body.error.code).toBe('ASSIGNEE_NOT_FOUND');
  });

  it('supports task status updates and keeps Team Lead personal tasks private', async () => {
    const leadPersonal = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: 'Lead 1:1 Notes',
        startAt: '2026-12-14T09:00:00.000Z',
        endAt: '2026-12-14T09:30:00.000Z',
        type: 'PERSONAL',
      });
    expect(leadPersonal.status).toBe(201);
    const taskId = leadPersonal.body.task.taskId;

    const m1Get = await request(app)
      .get(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1Get.status).toBe(403);

    const statusUpdate = await request(app)
      .patch(`/tasks/${taskId}`)
      .set('Authorization', `Bearer ${leadToken}`)
      .send({ status: 'COMPLETED' });
    expect(statusUpdate.status).toBe(200);
    expect(statusUpdate.body.task.status).toBe('COMPLETED');
    expect(statusUpdate.body.task.priority).toBe('MEDIUM');
  });

  it('supports Team Lead self-registration, member editing/deletion, and task priority/alerts', async () => {
    // Register a new Team Lead
    const regRes = await request(app)
      .post('/auth/register-lead')
      .send({
        name: 'New Lead',
        email: 'newlead@example.com',
        password: 'LeadPassword123!',
      });
    expect(regRes.status).toBe(201);
    expect(regRes.body.token).toBeTruthy();
    expect(regRes.body.user.role).toBe('TEAM_LEAD');

    // Duplicate email rejected
    const dupReg = await request(app)
      .post('/auth/register-lead')
      .send({
        name: 'Dup Lead',
        email: 'newlead@example.com',
        password: 'LeadPassword123!',
      });
    expect(dupReg.status).toBe(409);

    const newLeadToken = regRes.body.token;
    const newLeadId = regRes.body.user.userId;

    // Create member, edit member, then delete member
    const createMem = await request(app)
      .post('/users')
      .set('Authorization', `Bearer ${newLeadToken}`)
      .send({ name: 'Temp User', email: 'temp@example.com', password: 'Password123!' });
    expect(createMem.status).toBe(201);
    const tempId = createMem.body.user.userId;

    const editMem = await request(app)
      .patch(`/users/${tempId}`)
      .set('Authorization', `Bearer ${newLeadToken}`)
      .send({ name: 'Updated User', email: 'updated@example.com' });
    expect(editMem.status).toBe(200);
    expect(editMem.body.user.name).toBe('Updated User');
    expect(editMem.body.user.email).toBe('updated@example.com');

    // Cannot delete self
    const selfDelete = await request(app)
      .delete(`/users/${newLeadId}`)
      .set('Authorization', `Bearer ${newLeadToken}`);
    expect(selfDelete.status).toBe(400);

    // Delete member succeeds
    const delMem = await request(app)
      .delete(`/users/${tempId}`)
      .set('Authorization', `Bearer ${newLeadToken}`);
    expect(delMem.status).toBe(204);

    // Task priority & alertBeforeMinutes
    const prioTask = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${newLeadToken}`)
      .send({
        title: 'Urgent Deadline',
        startAt: '2026-12-20T09:00:00.000Z',
        endAt: '2026-12-20T17:00:00.000Z',
        type: 'PERSONAL',
        priority: 'URGENT',
        alertBeforeMinutes: 60,
      });
    expect(prioTask.status).toBe(201);
    expect(prioTask.body.task.priority).toBe('URGENT');
    expect(prioTask.body.task.alertBeforeMinutes).toBe(60);

    // Private workspace isolation: newLead cannot see or modify lead-1's members
    const newLeadUsers = await request(app)
      .get('/users')
      .set('Authorization', `Bearer ${newLeadToken}`);
    expect(newLeadUsers.status).toBe(200);
    expect(newLeadUsers.body.users).toHaveLength(1);
    expect(newLeadUsers.body.users[0].userId).toBe(newLeadId);

    const crossEdit = await request(app)
      .patch(`/users/${member1Id}`)
      .set('Authorization', `Bearer ${newLeadToken}`)
      .send({ name: 'Hijacked' });
    expect(crossEdit.status).toBe(403);

    const crossDelete = await request(app)
      .delete(`/users/${member1Id}`)
      .set('Authorization', `Bearer ${newLeadToken}`);
    expect(crossDelete.status).toBe(403);

    const crossAssign = await request(app)
      .post('/tasks')
      .set('Authorization', `Bearer ${newLeadToken}`)
      .send({
        title: 'Cross-team task',
        startAt: '2026-12-20T09:00:00.000Z',
        endAt: '2026-12-20T10:00:00.000Z',
        type: 'ASSIGNED',
        assigneeId: member1Id,
      });
    expect(crossAssign.status).toBe(403);
  });

  it('schedules team meetings with URL normalization, platform detection, and calendar auto-sync', async () => {
    // Member cannot schedule a team meeting
    const memberAttempt = await request(app)
      .post('/meetings')
      .set('Authorization', `Bearer ${member1Token}`)
      .send({
        title: 'Unauthorized Meeting',
        meetingUrl: 'meet.google.com/abc-defg-hij',
        startAt: '2026-12-07T10:00:00.000Z',
        endAt: '2026-12-07T10:30:00.000Z',
        audienceType: 'ALL',
      });
    expect(memberAttempt.status).toBe(403);

    // Lead schedules an ALL-member meeting without https:// protocol
    const allMeetingRes = await request(app)
      .post('/meetings')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: 'Weekly Sprint Sync',
        meetingUrl: 'zoom.us/j/123456',
        startAt: '2026-12-07T10:00:00.000Z',
        endAt: '2026-12-07T10:30:00.000Z',
        audienceType: 'ALL',
      });
    expect(allMeetingRes.status).toBe(201);
    expect(allMeetingRes.body.task.type).toBe('MEETING');
    expect(allMeetingRes.body.task.meetingUrl).toBe('https://zoom.us/j/123456');
    expect(allMeetingRes.body.task.platformName).toBe('Zoom');
    expect(allMeetingRes.body.task.attendeeIds).toContain(member1Id);
    expect(allMeetingRes.body.task.attendeeIds).toContain(member2Id);

    // Both Lead and Member 1 see the meeting on their calendar
    const leadCal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${leadToken}`);
    expect(leadCal.status).toBe(200);
    expect(leadCal.body.tasks.some((t: { title: string }) => t.title === 'Weekly Sprint Sync')).toBe(true);

    const m1Cal = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1Cal.status).toBe(200);
    expect(m1Cal.body.tasks.some((t: { title: string }) => t.title === 'Weekly Sprint Sync')).toBe(true);

    // Lead schedules a SELECTED-member meeting only for Member 1
    const selMeetingRes = await request(app)
      .post('/meetings')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: '1:1 Design Review',
        meetingUrl: 'https://meet.google.com/xyz-abcd-efg',
        startAt: '2026-12-08T11:00:00.000Z',
        endAt: '2026-12-08T11:30:00.000Z',
        audienceType: 'SELECTED',
        attendeeIds: [member1Id],
      });
    expect(selMeetingRes.status).toBe(201);
    expect(selMeetingRes.body.task.platformName).toBe('Google Meet');

    const m1After = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member1Token}`);
    expect(m1After.body.tasks.some((t: { title: string }) => t.title === '1:1 Design Review')).toBe(true);

    const m2After = await request(app)
      .get('/calendar?from=2026-12-01&to=2026-12-31')
      .set('Authorization', `Bearer ${member2Token}`);
    expect(m2After.body.tasks.some((t: { title: string }) => t.title === '1:1 Design Review')).toBe(false);

    // Lead schedules an Offline (In-Person) meeting without a meetingUrl
    const offlineMeetingRes = await request(app)
      .post('/meetings')
      .set('Authorization', `Bearer ${leadToken}`)
      .send({
        title: 'Office Standup',
        startAt: '2026-12-09T09:00:00.000Z',
        endAt: '2026-12-09T09:30:00.000Z',
        audienceType: 'ALL',
      });
    expect(offlineMeetingRes.status).toBe(201);
    expect(offlineMeetingRes.body.task.meetingUrl).toBeNull();
    expect(offlineMeetingRes.body.task.platformName).toBe('Offline');
  });
});
