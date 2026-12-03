import { execute, queryOne } from '../config/database.js';

/**
 * Compute SRS FR-9.3 gamified rank tier from cumulative XP.
 * - Novice: 0 - 249 XP
 * - Explorer: 250 - 499 XP
 * - Contributor: 500 - 999 XP
 * - Expert: 1000 - 1999 XP
 * - Master: >= 2000 XP
 */
export function calculateRankForXp(xp = 0) {
  const numericXp = Number(xp) || 0;
  if (numericXp >= 2000) return 'Master';
  if (numericXp >= 1000) return 'Expert';
  if (numericXp >= 500) return 'Contributor';
  if (numericXp >= 250) return 'Explorer';
  return 'Novice';
}

/**
 * Credit XP and contribution points to a user and recalculate their rank tier.
 */
export function awardUserXp(userId, xpDelta = 0, pointsDelta = xpDelta) {
  if (!userId) return null;

  if (xpDelta > 0 || pointsDelta > 0) {
    execute('UPDATE users SET xp = xp + ?, points = points + ? WHERE id = ?;', [
      xpDelta,
      pointsDelta,
      userId,
    ]);
  }

  const user = queryOne('SELECT id, xp, points, role, rank FROM users WHERE id = ?;', [userId]);
  if (!user) return null;

  if (user.role !== 'teacher') {
    const newRank = calculateRankForXp(user.xp);
    if (user.rank !== newRank) {
      execute('UPDATE users SET rank = ? WHERE id = ?;', [newRank, userId]);
      user.rank = newRank;
    }
  }

  return user;
}
