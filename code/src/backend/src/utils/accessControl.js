import { queryOne } from '../config/database.js';

/**
 * Return true if userId is a member of the project's team or the teacher of the project's class.
 */
export function hasProjectAccess(projectId, userId) {
  if (!projectId || !userId) return false;

  const project = queryOne(
    `SELECT p.id, p.team_id, c.teacher_id
     FROM projects p
     LEFT JOIN classes c ON p.class_id = c.id
     WHERE p.id = ?;`,
    [projectId]
  );

  if (!project) return false;
  if (Number(project.teacher_id) === Number(userId)) return true;

  if (project.team_id) {
    const member = queryOne(
      'SELECT id FROM team_members WHERE team_id = ? AND user_id = ?;',
      [project.team_id, userId]
    );
    if (member) return true;
  }

  return false;
}

/**
 * Ensure project exists (404) and userId is a team member or class teacher (403).
 */
export function assertProjectAccess(projectId, userId) {
  const project = queryOne(
    `SELECT p.id, p.team_id, p.class_id, c.teacher_id
     FROM projects p
     LEFT JOIN classes c ON p.class_id = c.id
     WHERE p.id = ?;`,
    [projectId]
  );

  if (!project) {
    const err = new Error('Project not found.');
    err.statusCode = 404;
    throw err;
  }

  if (!userId) return project;

  if (Number(project.teacher_id) === Number(userId)) {
    return project;
  }

  if (project.team_id) {
    const member = queryOne(
      'SELECT id FROM team_members WHERE team_id = ? AND user_id = ?;',
      [project.team_id, userId]
    );
    if (member) return project;
  }

  const err = new Error('Forbidden. You do not have access to this project.');
  err.statusCode = 403;
  throw err;
}

/**
 * Ensure team exists (404) and requesterId is the team leader or the class teacher (403).
 */
export function assertTeamLeadershipOrTeacher(teamId, requesterId) {
  const team = queryOne(
    `SELECT t.*, c.teacher_id
     FROM teams t
     JOIN classes c ON t.class_id = c.id
     WHERE t.id = ?;`,
    [teamId]
  );

  if (!team) {
    const err = new Error('Team not found.');
    err.statusCode = 404;
    throw err;
  }

  if (!requesterId) return team;

  if (Number(team.teacher_id) === Number(requesterId) || Number(team.leader_id) === Number(requesterId)) {
    return team;
  }

  const leaderMember = queryOne(
    "SELECT id FROM team_members WHERE team_id = ? AND user_id = ? AND role = 'leader';",
    [teamId, requesterId]
  );
  if (leaderMember) return team;

  const err = new Error('Forbidden. Only the team leader or class teacher can manage team members.');
  err.statusCode = 403;
  throw err;
}
