import { taskService } from '../services/taskService.js';

export const taskController = {
  createTask(req, res, next) {
    try {
      const task = taskService.createTask({
        ...req.body,
        createdById: req.user.id,
        createdByRole: req.user.role,
      });

      res.status(201).json({
        success: true,
        message: 'Task created.',
        data: task,
      });
    } catch (error) {
      next(error);
    }
  },

  getTasks(req, res, next) {
    try {
      const { projectId, assignedToId, status, taskType, priority, milestoneId, allAccessible, page, limit } = req.query;
      const all = taskService.getTasks({
        projectId: projectId ? parseInt(projectId, 10) : undefined,
        assignedToId: assignedToId ? parseInt(assignedToId, 10) : undefined,
        milestoneId: milestoneId ? parseInt(milestoneId, 10) : undefined,
        userProjectTasks: (allAccessible === 'true' || allAccessible === true) ? req.user.id : undefined,
        status,
        taskType,
        priority,
      });

      if (page || limit) {
        const p = Math.max(1, parseInt(page, 10) || 1);
        const l = Math.min(100, Math.max(1, parseInt(limit, 10) || 20));
        const total = all.length;
        const start = (p - 1) * l;
        return res.status(200).json({
          success: true,
          data: all.slice(start, start + l),
          pagination: {
            page: p,
            limit: l,
            total,
            totalPages: Math.ceil(total / l),
          },
        });
      }

      res.status(200).json({
        success: true,
        data: all,
      });
    } catch (error) {
      next(error);
    }
  },

  getMyTasks(req, res, next) {
    try {
      const { status, taskType, priority } = req.query;
      const tasks = taskService.getTasks({
        userId: req.user.id,
        status,
        taskType,
        priority,
      });

      res.status(200).json({
        success: true,
        data: tasks,
      });
    } catch (error) {
      next(error);
    }
  },

  getTaskById(req, res, next) {
    try {
      const taskId = parseInt(req.params.id, 10);
      const task = taskService.getTaskById(taskId);
      res.status(200).json({
        success: true,
        data: task,
      });
    } catch (error) {
      next(error);
    }
  },

  updateTask(req, res, next) {
    try {
      const taskId = parseInt(req.params.id, 10);
      const updated = taskService.updateTask(taskId, req.body, req.user.id, req.user.role);
      res.status(200).json({
        success: true,
        message: 'Task updated.',
        data: updated,
      });
    } catch (error) {
      next(error);
    }
  },

  submitEvidence(req, res, next) {
    try {
      const taskId = parseInt(req.params.id, 10);
      const { evidence } = req.body;
      const updated = taskService.submitEvidence(taskId, evidence, req.user.id);
      res.status(200).json({
        success: true,
        message: 'Evidence submitted for verification.',
        data: updated,
      });
    } catch (error) {
      next(error);
    }
  },

  confirmVerification(req, res, next) {
    try {
      const taskId = parseInt(req.params.id, 10);
      const { approved, feedbackNote } = req.body;
      const updated = taskService.confirmVerification(
        taskId,
        { approved, feedbackNote },
        req.user.id
      );
      res.status(200).json({
        success: true,
        message: approved ? 'Task verification confirmed.' : 'Task returned to in progress.',
        data: updated,
      });
    } catch (error) {
      next(error);
    }
  },

  deleteTask(req, res, next) {
    try {
      const taskId = parseInt(req.params.id, 10);
      const result = taskService.deleteTask(taskId, req.user.id);
      res.status(200).json(result);
    } catch (error) {
      next(error);
    }
  },
};
