import { githubService } from '../services/githubService.js';
import { config } from '../config/env.js';
import { verifyHmacSignature } from '../utils/cryptoUtils.js';

export const githubController = {
  connectRepository(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const { repoUrl, defaultBranch, accessToken } = req.body;
      const repo = githubService.connectRepository({
        projectId,
        repoUrl,
        defaultBranch,
        accessToken,
        userId: req.user.id,
      });

      res.status(200).json({
        success: true,
        message: 'GitHub repository linked successfully.',
        data: repo,
      });
    } catch (error) {
      next(error);
    }
  },

  getRepository(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const repo = githubService.getRepository(projectId);
      res.status(200).json({
        success: true,
        data: repo,
      });
    } catch (error) {
      next(error);
    }
  },

  async syncRepository(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const result = await githubService.syncRepository(projectId, req.user.id);
      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  },

  getProjectActivities(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const limit = req.query.limit ? parseInt(req.query.limit, 10) : 25;
      const activities = githubService.getProjectActivities(projectId, limit);
      res.status(200).json({
        success: true,
        data: activities,
      });
    } catch (error) {
      next(error);
    }
  },

  recordActivity(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      githubService.recordManualActivity({
        projectId,
        ...req.body,
        userId: req.user.id,
      });

      res.status(201).json({
        success: true,
        message: 'Activity recorded.',
      });
    } catch (error) {
      next(error);
    }
  },

  getCommits(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const limit = req.query.limit ? parseInt(req.query.limit, 10) : 50;
      const commits = githubService.getCommits(projectId, limit);
      res.status(200).json({
        success: true,
        data: commits,
      });
    } catch (error) {
      next(error);
    }
  },

  getPullRequests(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const limit = req.query.limit ? parseInt(req.query.limit, 10) : 50;
      const pulls = githubService.getPullRequests(projectId, limit);
      res.status(200).json({
        success: true,
        data: pulls,
      });
    } catch (error) {
      next(error);
    }
  },

  getIssues(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const limit = req.query.limit ? parseInt(req.query.limit, 10) : 50;
      const issues = githubService.getIssues(projectId, limit);
      res.status(200).json({
        success: true,
        data: issues,
      });
    } catch (error) {
      next(error);
    }
  },

  getSyncStatus(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const status = githubService.getSyncStatus(projectId);
      res.status(200).json({
        success: true,
        data: status,
      });
    } catch (error) {
      next(error);
    }
  },

  disconnectRepository(req, res, next) {
    try {
      const projectId = parseInt(req.params.projectId, 10);
      const result = githubService.disconnectRepository(projectId, req.user.id);
      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  },

  handleWebhook(req, res, next) {
    try {
      if (config.githubWebhookSecret) {
        const signature = req.headers['x-hub-signature-256'];
        const raw = req.rawBody || Buffer.from(JSON.stringify(req.body || {}));
        if (!verifyHmacSignature(raw, signature, config.githubWebhookSecret)) {
          return res.status(401).json({
            success: false,
            message: 'Invalid webhook signature.',
          });
        }
      }

      const event = req.headers['x-github-event'] || 'ping';
      if (event === 'ping') {
        return res.status(200).json({ success: true, message: 'pong' });
      }

      const result = githubService.processWebhook({ event, payload: req.body });
      res.status(200).json({
        success: true,
        ...result,
      });
    } catch (error) {
      next(error);
    }
  },
};
