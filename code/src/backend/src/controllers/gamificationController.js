import { gamificationService } from '../services/gamificationService.js';

export const gamificationController = {
  getArena(req, res, next) {
    try {
      const challenges = gamificationService.getArenaChallenges(req.user.id);
      res.status(200).json({
        success: true,
        data: challenges,
      });
    } catch (error) {
      next(error);
    }
  },

  acceptChallenge(req, res, next) {
    try {
      const challengeId = parseInt(req.params.id, 10);
      const result = gamificationService.acceptChallenge(req.user.id, challengeId);
      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  },

  completeChallenge(req, res, next) {
    try {
      const challengeId = parseInt(req.params.id, 10);
      const { evidence } = req.body;
      const result = gamificationService.completeChallenge(req.user.id, challengeId, evidence);
      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  },

  getLeaderboard(req, res, next) {
    try {
      const limit = req.query.limit ? parseInt(req.query.limit, 10) : 10;
      const classId = req.query.classId ? parseInt(req.query.classId, 10) : null;
      const leaderboard = gamificationService.getLeaderboard({ limit, classId });
      res.status(200).json({
        success: true,
        data: leaderboard,
      });
    } catch (error) {
      next(error);
    }
  },

  getAchievements(req, res, next) {
    try {
      const achievements = gamificationService.getUserAchievements(req.user.id);
      res.status(200).json({
        success: true,
        data: achievements,
      });
    } catch (error) {
      next(error);
    }
  },

  createChallenge(req, res, next) {
    try {
      const created = gamificationService.createChallenge(req.body);
      res.status(201).json({
        success: true,
        message: 'Arena challenge created.',
        data: created,
      });
    } catch (error) {
      next(error);
    }
  },

  updateChallenge(req, res, next) {
    try {
      const challengeId = parseInt(req.params.id, 10);
      const updated = gamificationService.updateChallenge(challengeId, req.body);
      res.status(200).json({
        success: true,
        message: 'Arena challenge updated.',
        data: updated,
      });
    } catch (error) {
      next(error);
    }
  },

  deleteChallenge(req, res, next) {
    try {
      const challengeId = parseInt(req.params.id, 10);
      const result = gamificationService.deleteChallenge(challengeId);
      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  },
};
