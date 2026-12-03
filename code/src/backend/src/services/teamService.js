import { execute, queryAll, queryOne, transaction } from '../config/database.js';
import { assertTeamLeadershipOrTeacher } from '../utils/accessControl.js';

export const teamService = {
  createTeam({ name, classId, leaderId }) {
    if (!name || !name.trim() || !classId) {
      const err = new Error('Team name and class ID are required.');
      err.statusCode = 400;
      throw err;
    }

    // Verify class exists
    const classData = queryOne('SELECT id FROM classes WHERE id = ?;', [classId]);
    if (!classData) {
      const err = new Error('Class not found.');
      err.statusCode = 404;
      throw err;
    }

    return transaction(() => {
      const result = execute(
        `INSERT INTO teams (name, class_id, leader_id)
         VALUES (?, ?, ?);`,
        [name.trim(), classId, leaderId]
      );

      const teamId = Number(result.lastInsertRowid);

      // Add leader to team_members
      execute(
        `INSERT INTO team_members (team_id, user_id, role)
         VALUES (?, ?, 'leader');`,
        [teamId, leaderId]
      );

      return this.getTeamById(teamId);
    });
  },

  getTeamById(teamId) {
    const team = queryOne(
      `SELECT t.*, c.name as class_name, u.name as leader_name, u.email as leader_email
       FROM teams t
       JOIN classes c ON t.class_id = c.id
       LEFT JOIN users u ON t.leader_id = u.id
       WHERE t.id = ?;`,
      [teamId]
    );

    if (!team) {
      const err = new Error('Team not found.');
      err.statusCode = 404;
      throw err;
    }

    const members = queryAll(
      `SELECT u.id, u.name, u.username, u.email, u.avatar, u.role, u.xp, u.points, u.rank, tm.role as team_role, tm.joined_at
       FROM team_members tm
       JOIN users u ON tm.user_id = u.id
       WHERE tm.team_id = ?
       ORDER BY tm.role DESC, u.name ASC;`,
      [teamId]
    );

    const projects = queryAll(
      `SELECT p.* FROM projects p WHERE p.team_id = ? ORDER BY p.created_at DESC;`,
      [teamId]
    );

    return {
      ...team,
      members,
      projects,
    };
  },

  getUserTeams(userId) {
    const user = queryOne('SELECT role FROM users WHERE id = ?;', [userId]);
    const isTeacher = user?.role === 'teacher';

    if (isTeacher) {
      return queryAll(
        `SELECT t.id, t.name, t.class_id, t.leader_id, t.created_at,
                c.name as class_name, 'instructor' as member_role,
                (SELECT COUNT(*) FROM team_members WHERE team_id = t.id) as member_count,
                (SELECT COUNT(*) FROM projects WHERE team_id = t.id) as project_count
         FROM teams t
         JOIN classes c ON t.class_id = c.id
         WHERE c.teacher_id = ?
         ORDER BY t.created_at DESC;`,
        [userId]
      );
    }

    return queryAll(
      `SELECT DISTINCT t.id, t.name, t.class_id, t.leader_id, t.created_at,
              c.name as class_name, COALESCE(tm.role, 'none') as member_role,
              CASE WHEN tm.user_id IS NOT NULL THEN 1 ELSE 0 END as is_member,
              (SELECT COUNT(*) FROM team_members WHERE team_id = t.id) as member_count,
              (SELECT COUNT(*) FROM projects WHERE team_id = t.id) as project_count
       FROM teams t
       JOIN classes c ON t.class_id = c.id
       LEFT JOIN team_members tm ON t.id = tm.team_id AND tm.user_id = ?
       LEFT JOIN class_members cm ON t.class_id = cm.class_id
       WHERE tm.user_id = ? OR cm.user_id = ?
       ORDER BY t.created_at DESC;`,
      [userId, userId, userId]
    );
  },

  joinTeam({ teamId, userId }) {
    const team = queryOne('SELECT * FROM teams WHERE id = ?;', [teamId]);
    if (!team) {
      const err = new Error('Team not found.');
      err.statusCode = 404;
      throw err;
    }

    const classMember = queryOne(
      'SELECT id FROM class_members WHERE class_id = ? AND user_id = ?;',
      [team.class_id, userId]
    );
    if (!classMember) {
      const err = new Error('You must join the class before joining this team.');
      err.statusCode = 403;
      throw err;
    }

    execute(
      `INSERT OR IGNORE INTO team_members (team_id, user_id, role)
       VALUES (?, ?, 'member');`,
      [teamId, userId]
    );

    return this.getTeamById(teamId);
  },

  addMember({ teamId, userId, role = 'member', requesterId }) {
    const team = assertTeamLeadershipOrTeacher(teamId, requesterId);

    // Check user exists
    const user = queryOne('SELECT id FROM users WHERE id = ?;', [userId]);
    if (!user) {
      const err = new Error('User to add not found.');
      err.statusCode = 404;
      throw err;
    }

    // Ensure user is also enrolled in the class
    const classMember = queryOne('SELECT id FROM class_members WHERE class_id = ? AND user_id = ?;', [
      team.class_id,
      userId,
    ]);
    if (!classMember) {
      execute('INSERT OR IGNORE INTO class_members (class_id, user_id, role) VALUES (?, ?, ?);', [
        team.class_id,
        userId,
        'student',
      ]);
    }

    execute(
      `INSERT OR REPLACE INTO team_members (team_id, user_id, role)
       VALUES (?, ?, ?);`,
      [teamId, userId, role]
    );

    return this.getTeamById(teamId);
  },

  removeMember({ teamId, userId, requesterId }) {
    const team = assertTeamLeadershipOrTeacher(teamId, requesterId);

    // Cannot remove leader unless transferred
    if (team.leader_id === userId) {
      const err = new Error('Cannot remove team leader. Transfer leadership first.');
      err.statusCode = 400;
      throw err;
    }

    execute('DELETE FROM team_members WHERE team_id = ? AND user_id = ?;', [teamId, userId]);

    return { success: true, message: 'Member removed from team.' };
  },

  updateTeam(teamId, { name, leaderId }, requesterId) {
    const team = assertTeamLeadershipOrTeacher(teamId, requesterId);

    const updatedName = name !== undefined ? name.trim() : team.name;
    if (!updatedName) {
      const err = new Error('Team name cannot be empty.');
      err.statusCode = 400;
      throw err;
    }

    return transaction(() => {
      let updatedLeaderId = team.leader_id;
      if (leaderId !== undefined && leaderId !== null && Number(leaderId) !== Number(team.leader_id)) {
        const targetMember = queryOne(
          'SELECT id FROM team_members WHERE team_id = ? AND user_id = ?;',
          [teamId, leaderId]
        );
        if (!targetMember) {
          const err = new Error('New leader must already be a member of the team.');
          err.statusCode = 400;
          throw err;
        }
        if (team.leader_id) {
          execute("UPDATE team_members SET role = 'member' WHERE team_id = ? AND user_id = ?;", [
            teamId,
            team.leader_id,
          ]);
        }
        execute("UPDATE team_members SET role = 'leader' WHERE team_id = ? AND user_id = ?;", [
          teamId,
          leaderId,
        ]);
        updatedLeaderId = Number(leaderId);
      }

      execute(
        'UPDATE teams SET name = ?, leader_id = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?;',
        [updatedName, updatedLeaderId, teamId]
      );

      return this.getTeamById(teamId);
    });
  },

  deleteTeam(teamId, requesterId) {
    assertTeamLeadershipOrTeacher(teamId, requesterId);
    execute('DELETE FROM teams WHERE id = ?;', [teamId]);
    return { success: true, message: 'Team deleted successfully.' };
  },

  leaveTeam(teamId, userId) {
    const team = queryOne('SELECT * FROM teams WHERE id = ?;', [teamId]);
    if (!team) {
      const err = new Error('Team not found.');
      err.statusCode = 404;
      throw err;
    }

    const membership = queryOne(
      'SELECT id FROM team_members WHERE team_id = ? AND user_id = ?;',
      [teamId, userId]
    );
    if (!membership) {
      const err = new Error('You are not a member of this team.');
      err.statusCode = 404;
      throw err;
    }

    if (Number(team.leader_id) === Number(userId)) {
      const err = new Error('Team leader cannot leave without transferring leadership or deleting the team.');
      err.statusCode = 400;
      throw err;
    }

    execute('DELETE FROM team_members WHERE team_id = ? AND user_id = ?;', [teamId, userId]);
    return { success: true, message: 'Left team successfully.' };
  },
};
