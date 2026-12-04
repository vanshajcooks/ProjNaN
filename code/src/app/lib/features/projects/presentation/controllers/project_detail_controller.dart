import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../tasks/data/models/task_model.dart';
import '../../../tasks/presentation/controllers/tasks_controller.dart';
import '../../data/models/feedback_model.dart';
import '../../data/models/github_activity_model.dart';
import '../../data/models/project_analytics_model.dart';
import '../../data/models/project_model.dart';
import 'projects_controller.dart';

class ProjectDetailState {
  final bool isLoading;
  final bool isSyncing;
  final ProjectModel? project;
  final List<TaskModel> tasks;
  final List<GitHubActivityModel> commits;
  final List<GitHubActivityModel> pullRequests;
  final List<GitHubActivityModel> issues;
  final List<FeedbackModel> feedbacks;
  final ProjectAnalyticsModel? analytics;
  final String? errorMessage;

  const ProjectDetailState({
    this.isLoading = true,
    this.isSyncing = false,
    this.project,
    this.tasks = const [],
    this.commits = const [],
    this.pullRequests = const [],
    this.issues = const [],
    this.feedbacks = const [],
    this.analytics,
    this.errorMessage,
  });

  ProjectDetailState copyWith({
    bool? isLoading,
    bool? isSyncing,
    ProjectModel? project,
    List<TaskModel>? tasks,
    List<GitHubActivityModel>? commits,
    List<GitHubActivityModel>? pullRequests,
    List<GitHubActivityModel>? issues,
    List<FeedbackModel>? feedbacks,
    ProjectAnalyticsModel? analytics,
    String? errorMessage,
  }) {
    return ProjectDetailState(
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      project: project ?? this.project,
      tasks: tasks ?? this.tasks,
      commits: commits ?? this.commits,
      pullRequests: pullRequests ?? this.pullRequests,
      issues: issues ?? this.issues,
      feedbacks: feedbacks ?? this.feedbacks,
      analytics: analytics ?? this.analytics,
      errorMessage: errorMessage,
    );
  }
}

class ProjectDetailNotifier extends Notifier<ProjectDetailState> {
  final int projectId;

  ProjectDetailNotifier(this.projectId);

  @override
  ProjectDetailState build() {
    Future.microtask(() => loadDetails());
    return const ProjectDetailState(isLoading: true);
  }

  Future<void> loadDetails() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(projectsRepositoryProvider);
      final tasksRepo = ref.read(tasksRepositoryProvider);
      final results = await Future.wait([
        repo.getProjectById(projectId),
        repo.getCommits(projectId).catchError((_) => <GitHubActivityModel>[]),
        repo.getPullRequests(projectId).catchError((_) => <GitHubActivityModel>[]),
        repo.getIssues(projectId).catchError((_) => <GitHubActivityModel>[]),
        repo.getProjectFeedback(projectId).catchError((_) => <FeedbackModel>[]),
        repo.getProjectAnalytics(projectId),
        tasksRepo.getProjectTasks(projectId).catchError((_) => <TaskModel>[]),
      ]);

      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        project: results[0] as ProjectModel,
        commits: results[1] as List<GitHubActivityModel>,
        pullRequests: results[2] as List<GitHubActivityModel>,
        issues: results[3] as List<GitHubActivityModel>,
        feedbacks: results[4] as List<FeedbackModel>,
        analytics: results[5] as ProjectAnalyticsModel,
        tasks: results[6] as List<TaskModel>,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> syncGithub() async {
    state = state.copyWith(isSyncing: true);
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.syncRepository(projectId);
      final commits = await repo.getCommits(projectId).catchError((_) => <GitHubActivityModel>[]);
      final pulls = await repo.getPullRequests(projectId).catchError((_) => <GitHubActivityModel>[]);
      final issues = await repo.getIssues(projectId).catchError((_) => <GitHubActivityModel>[]);
      final project = await repo.getProjectById(projectId);
      final analytics = await repo.getProjectAnalytics(projectId);

      if (!ref.mounted) return false;
      state = state.copyWith(
        isSyncing: false,
        project: project,
        commits: commits,
        pullRequests: pulls,
        issues: issues,
        analytics: analytics,
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> connectGithub(String repoUrl, {String? defaultBranch, String? token}) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.connectRepository(projectId, repoUrl, defaultBranch: defaultBranch, token: token);
      await loadDetails();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> disconnectGithub() async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.disconnectRepository(projectId);
      await loadDetails();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> addMilestone(String title, String description, int xpReward) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.createMilestone(projectId, title, description, xpReward: xpReward);
      await loadDetails();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> toggleMilestone(int milestoneId, bool completed) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.updateMilestone(
        projectId,
        milestoneId,
        status: completed ? 'completed' : 'pending',
      );
      await loadDetails();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteMilestone(int milestoneId) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.deleteMilestone(projectId, milestoneId);
      await loadDetails();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> submitFeedback(String comment, int rating, String type) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.createFeedback(projectId, comment, rating: rating, type: type);
      final feedbacks = await repo.getProjectFeedback(projectId);
      state = state.copyWith(feedbacks: feedbacks);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteFeedback(int feedbackId) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.deleteFeedback(feedbackId);
      final feedbacks = await repo.getProjectFeedback(projectId);
      state = state.copyWith(feedbacks: feedbacks);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateProjectDetails({
    String? name,
    String? description,
    String? status,
    List<String>? tags,
  }) async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      final updated = await repo.updateProject(
        projectId,
        name: name,
        description: description,
        status: status,
        tags: tags,
      );
      state = state.copyWith(project: updated);
      ref.read(projectsNotifierProvider.notifier).fetchProjects();
      await loadDetails();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteProject() async {
    try {
      final repo = ref.read(projectsRepositoryProvider);
      await repo.deleteProject(projectId);
      ref.read(projectsNotifierProvider.notifier).fetchProjects();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}

final projectDetailNotifierProvider =
    NotifierProvider.autoDispose.family<ProjectDetailNotifier, ProjectDetailState, int>(
  (arg) => ProjectDetailNotifier(arg),
);
