import { execute, queryAll, queryOne, transaction } from '../config/database.js';
import { awardUserXp } from '../utils/xpUtils.js';

export const gamificationService = {
  getArenaChallenges(userId) {
    // Ensure challenges exist
    const count = queryOne('SELECT COUNT(*) as count FROM arena_challenges;')?.count || 0;
    if (count === 0) {
      execute(
        `INSERT INTO arena_challenges (title, description, xp_reward, tag, difficulty) VALUES
         ('Fix a project issue', 'Debug and submit a solution with verified evidence or pull request', 200, 'Debugging', 'Medium'),
         ('Improve existing code', 'Refactor a project component for modularity and testability', 150, 'Refactor', 'Easy'),
         ('Help another developer', 'Review or contribute to a peer team member pull request', 250, 'Collaboration', 'Medium'),
         ('Solve the weekly challenge', 'Implement full end-to-end integration and automated tests', 300, 'Challenge', 'Hard');`
      );
    }

    const challenges = queryAll(
      `SELECT ac.*,
              COALESCE(uc.status, 'available') as user_status,
              uc.evidence,
              uc.completed_at
       FROM arena_challenges ac
       LEFT JOIN user_challenges uc ON ac.id = uc.challenge_id AND uc.user_id = ?
       ORDER BY ac.xp_reward ASC;`,
      [userId]
    );

    return challenges;
  },

  acceptChallenge(userId, challengeId) {
    const challenge = queryOne('SELECT * FROM arena_challenges WHERE id = ?;', [challengeId]);
    if (!challenge) {
      const err = new Error('Challenge not found.');
      err.statusCode = 404;
      throw err;
    }

    execute(
      `INSERT INTO user_challenges (user_id, challenge_id, status)
       VALUES (?, ?, 'accepted')
       ON CONFLICT(user_id, challenge_id) DO UPDATE SET status = 'accepted';`,
      [userId, challengeId]
    );

    return { success: true, message: `Accepted challenge: ${challenge.title}` };
  },

  completeChallenge(userId, challengeId, evidence = '') {
    if (!evidence || !String(evidence).trim()) {
      const err = new Error('Completion evidence is required to complete an Arena challenge.');
      err.statusCode = 400;
      throw err;
    }

    const challenge = queryOne('SELECT * FROM arena_challenges WHERE id = ?;', [challengeId]);
    if (!challenge) {
      const err = new Error('Challenge not found.');
      err.statusCode = 404;
      throw err;
    }

    const existingCompletion = queryOne(
      "SELECT id FROM user_challenges WHERE user_id = ? AND challenge_id = ? AND status = 'completed';",
      [userId, challengeId]
    );
    if (existingCompletion) {
      const err = new Error('You have already completed this challenge.');
      err.statusCode = 409;
      throw err;
    }

    return transaction(() => {
      execute(
        `INSERT INTO user_challenges (user_id, challenge_id, status, evidence, completed_at)
         VALUES (?, ?, 'completed', ?, CURRENT_TIMESTAMP)
         ON CONFLICT(user_id, challenge_id) DO UPDATE SET
           status = 'completed',
           evidence = excluded.evidence,
           completed_at = CURRENT_TIMESTAMP;`,
        [userId, challengeId, String(evidence).trim()]
      );

      // Award XP and points
      awardUserXp(userId, challenge.xp_reward, challenge.xp_reward);

      // Record contribution to user's active project or system project
      const userProj = queryOne(
        `SELECT p.id FROM projects p
         LEFT JOIN team_members tm ON p.team_id = tm.team_id
         WHERE tm.user_id = ?
         LIMIT 1;`,
        [userId]
      ) || queryOne('SELECT id FROM projects LIMIT 1;');

      if (userProj) {
        execute(
          `INSERT INTO contributions (user_id, project_id, activity_type, points, xp, description, external_id)
           VALUES (?, ?, 'arena_challenge', ?, ?, ?, ?);`,
          [
            userId,
            userProj.id,
            challenge.xp_reward,
            challenge.xp_reward,
            `Completed Arena Challenge: ${challenge.title}`,
            `challenge:${challengeId}:${userId}`,
          ]
        );
      }

      const updatedUser = queryOne('SELECT id, xp, points FROM users WHERE id = ?;', [userId]);

      return {
        success: true,
        message: `Challenge completed! +${challenge.xp_reward} XP awarded!`,
        earnedXp: challenge.xp_reward,
        totalXp: updatedUser.xp,
      };
    });
  },

  createChallenge({ title, description, xpReward = 150, tag = 'Challenge', difficulty = 'Medium' }) {
    if (!title || !String(title).trim() || !description || !String(description).trim()) {
      const err = new Error('Challenge title and description are required.');
      err.statusCode = 400;
      throw err;
    }

    const validDifficulty = ['Easy', 'Medium', 'Hard'].includes(difficulty) ? difficulty : 'Medium';
    const numericXp = Math.max(10, parseInt(xpReward, 10) || 150);

    const res = execute(
      `INSERT INTO arena_challenges (title, description, xp_reward, tag, difficulty)
       VALUES (?, ?, ?, ?, ?);`,
      [String(title).trim(), String(description).trim(), numericXp, String(tag || 'Challenge').trim(), validDifficulty]
    );

    return queryOne('SELECT * FROM arena_challenges WHERE id = ?;', [Number(res.lastInsertRowid)]);
  },

  updateChallenge(challengeId, { title, description, xpReward, tag, difficulty }) {
    const existing = queryOne('SELECT * FROM arena_challenges WHERE id = ?;', [challengeId]);
    if (!existing) {
      const err = new Error('Challenge not found.');
      err.statusCode = 404;
      throw err;
    }

    const updatedTitle = title !== undefined ? String(title).trim() : existing.title;
    const updatedDesc = description !== undefined ? String(description).trim() : existing.description;
    if (!updatedTitle || !updatedDesc) {
      const err = new Error('Challenge title and description cannot be empty.');
      err.statusCode = 400;
      throw err;
    }
    const updatedDifficulty = ['Easy', 'Medium', 'Hard'].includes(difficulty) ? difficulty : existing.difficulty;
    const updatedXp = xpReward !== undefined ? Math.max(10, parseInt(xpReward, 10) || existing.xp_reward) : existing.xp_reward;
    const updatedTag = tag !== undefined ? String(tag).trim() || existing.tag : existing.tag;

    execute(
      `UPDATE arena_challenges
       SET title = ?, description = ?, xp_reward = ?, tag = ?, difficulty = ?
       WHERE id = ?;`,
      [updatedTitle, updatedDesc, updatedXp, updatedTag, updatedDifficulty, challengeId]
    );

    return queryOne('SELECT * FROM arena_challenges WHERE id = ?;', [challengeId]);
  },

  deleteChallenge(challengeId) {
    const existing = queryOne('SELECT id FROM arena_challenges WHERE id = ?;', [challengeId]);
    if (!existing) {
      const err = new Error('Challenge not found.');
      err.statusCode = 404;
      throw err;
    }
    execute('DELETE FROM arena_challenges WHERE id = ?;', [challengeId]);
    return { success: true, message: 'Challenge deleted successfully.' };
  },

  getLeaderboard(options = 10) {
    const limit = typeof options === 'number' ? options : (options?.limit || 10);
    const classId = typeof options === 'object' && options !== null ? options.classId : null;
    const lim = Math.min(Math.max(parseInt(limit, 10) || 10, 1), 100);

    let sql = `
      SELECT u.id, u.name, u.username, u.avatar, u.role, u.xp, u.points, u.rank,
             (SELECT COUNT(*) FROM user_challenges WHERE user_id = u.id AND status = 'completed') as challenges_completed,
             (SELECT COUNT(*) FROM contributions WHERE user_id = u.id) as contribution_count,
             (SELECT COUNT(*) FROM achievements WHERE user_id = u.id) as badge_count
      FROM users u
    `;
    const params = [];

    if (classId) {
      sql += ' JOIN class_members cm ON u.id = cm.user_id AND cm.class_id = ?';
      params.push(classId);
    }

    sql += `
      WHERE u.role = 'student'
      ORDER BY u.xp DESC, u.points DESC
      LIMIT ?;
    `;
    params.push(lim);

    const leaderboard = queryAll(sql, params);

    return leaderboard.map((user, idx) => {
      const badges = queryAll(
        'SELECT title, badge_icon FROM achievements WHERE user_id = ? ORDER BY unlocked_at DESC;',
        [user.id]
      );
      return {
        ...user,
        badges,
        position: idx + 1,
      };
    });
  },

  unlockAchievement(userId, title, badgeIcon, description, xpReward = 50) {
    const existing = queryOne(
      'SELECT id FROM achievements WHERE user_id = ? AND title = ?;',
      [userId, title]
    );

    if (existing) {
      return { id: existing.id, unlocked: false };
    }

    return transaction(() => {
      const res = execute(
        `INSERT INTO achievements (user_id, title, badge_icon, description, xp_reward)
         VALUES (?, ?, ?, ?, ?);`,
        [userId, title, badgeIcon, description, xpReward]
      );

      if (xpReward > 0) {
        awardUserXp(userId, xpReward, xpReward);
      }

      return { id: Number(res.lastInsertRowid), unlocked: true, xpReward };
    });
  },

  getUserAchievements(userId) {
    // Auto-check achievement thresholds
    const user = queryOne('SELECT id, xp, points FROM users WHERE id = ?;', [userId]);
    if (user) {
      const contribCount = queryOne('SELECT COUNT(*) as count FROM contributions WHERE user_id = ?;', [userId])?.count || 0;
      const challengeCount = queryOne("SELECT COUNT(*) as count FROM user_challenges WHERE user_id = ? AND status = 'completed';", [userId])?.count || 0;

      if (contribCount >= 1) {
        this.unlockAchievement(userId, 'First Step', '🌱', 'Recorded your very first project contribution', 50);
      }
      if (contribCount >= 5) {
        this.unlockAchievement(userId, 'Active Contributor', '⚡', 'Reached 5 verified project contributions', 100);
      }
      if (challengeCount >= 1) {
        this.unlockAchievement(userId, 'Gladiator', '⚔', 'Completed your first Weekly Arena challenge', 75);
      }
      if (user.xp >= 500) {
        this.unlockAchievement(userId, 'XP Vanguard', '💎', 'Earned over 500 total community experience points', 150);
      }
    }

    return queryAll(
      'SELECT * FROM achievements WHERE user_id = ? ORDER BY unlocked_at DESC;',
      [userId]
    );
  },
};
