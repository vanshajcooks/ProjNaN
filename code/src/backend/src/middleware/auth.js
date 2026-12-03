import jwt from 'jsonwebtoken';
import { config } from '../config/env.js';
import { queryOne } from '../config/database.js';
import { hashToken } from '../utils/cryptoUtils.js';
export function authenticate(req, res, next) {
  const authHeader = req.headers.authorization;
  let token = null;
  if (authHeader && authHeader.startsWith('Bearer ')) {
    token = authHeader.split(' ')[1];
  } else if (req.query && req.query.token) {
    token = req.query.token;
  }

  if (!token) {
    return res.status(401).json({
      success: false,
      message: 'Authentication required. Please provide a Bearer token or token query param.',
    });
  }

  try {
    const tokenHash = hashToken(token);
    const revoked = queryOne('SELECT token_hash FROM revoked_tokens WHERE token_hash = ?;', [tokenHash]);
    if (revoked) {
      return res.status(401).json({
        success: false,
        message: 'Session has been revoked. Please log in again.',
      });
    }

    const decoded = jwt.verify(token, config.jwtSecret);
    const user = queryOne(
      'SELECT id, name, username, email, role, avatar, xp, points, rank, bio, github_username FROM users WHERE id = ?;',
      [decoded.userId]
    );

    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'User account no longer exists.',
      });
    }

    req.user = user;
    req.token = token;
    next();
  } catch (error) {
    return res.status(401).json({
      success: false,
      message: 'Invalid or expired authentication token.',
    });
  }
}
