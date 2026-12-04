import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../../tasks/data/models/task_model.dart';
import '../../../tasks/presentation/controllers/tasks_controller.dart';
import '../../../tasks/presentation/widgets/create_task_bottom_sheet.dart';
import '../../../tasks/presentation/widgets/task_card.dart';
import '../../../tasks/presentation/widgets/task_detail_bottom_sheet.dart';
import '../../data/models/feedback_model.dart';
import '../../data/models/github_activity_model.dart';
import '../../data/models/milestone_model.dart';
import '../../data/models/project_model.dart';
import '../controllers/project_detail_controller.dart';
import '../widgets/add_feedback_dialog.dart';
import '../widgets/add_milestone_dialog.dart';
import '../widgets/connect_repo_dialog.dart';
import '../widgets/edit_project_dialog.dart';

class ProjectCommandCenterScreen extends ConsumerStatefulWidget {
  final int projectId;

  const ProjectCommandCenterScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectCommandCenterScreen> createState() =>
      _ProjectCommandCenterScreenState();
}

class _ProjectCommandCenterScreenState
    extends ConsumerState<ProjectCommandCenterScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _githubSubTab = 0; // 0: Commits, 1: PRs, 2: Issues

  static const _memberColors = <Color>[
    AppTheme.cobalt,
    AppTheme.emerald,
    AppTheme.amber,
    AppTheme.pink,
    AppTheme.violet,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _handleSync() async {
    final success = await ref
        .read(projectDetailNotifierProvider(widget.projectId).notifier)
        .syncGithub();
    if (mounted) {
      if (success) {
        AppToast.showSuccess(
          context,
          'Repository telemetry synced from GitHub!',
        );
      } else {
        final err = ref
            .read(projectDetailNotifierProvider(widget.projectId))
            .errorMessage;
        AppToast.showError(context, err ?? 'Failed to sync repository');
      }
    }
  }

  Future<void> _confirmDisconnectRepo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text('Disconnect Repository?'),
        content: const Text(
          'This will unlink the GitHub repository from this project.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = await ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .disconnectGithub();
      if (mounted) {
        if (ok) {
          AppToast.showSuccess(context, 'Repository disconnected.');
        } else {
          AppToast.showError(context, 'Failed to disconnect repository.');
        }
      }
    }
  }

  Future<void> _confirmDeleteProject(String projectName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text('Delete Project?'),
        content: Text(
          'Are you sure you want to delete "$projectName"? All tasks, milestones, and evaluations in this project will be removed.',
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Project'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = await ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .deleteProject();
      if (mounted) {
        if (ok) {
          AppToast.showSuccess(context, 'Project deleted.');
          context.pop();
        } else {
          final err = ref
              .read(projectDetailNotifierProvider(widget.projectId))
              .errorMessage;
          AppToast.showError(context, err ?? 'Failed to delete project.');
        }
      }
    }
  }

  Future<void> _openCreateTask() async {
    await CreateTaskBottomSheet.show(
      context,
      projectId: widget.projectId,
    );
    if (mounted) {
      ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .loadDetails();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(projectDetailNotifierProvider(widget.projectId));
    final project = state.project;
    final user = ref.watch(authNotifierProvider).user;
    final canVerify = !(user?.isStudent ?? false);
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(project?.name ?? 'Project Command Center'),
        actions: [
          if (state.isSyncing)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.0),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.cobalt,
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              tooltip: 'Sync GitHub Telemetry',
              onPressed: _handleSync,
            ),
          IconButton(
            icon: const Icon(LucideIcons.messageSquare, size: 18),
            tooltip: 'Team Chat',
            onPressed: () {
              context.push(
                '/projects/${widget.projectId}/chat?name=${Uri.encodeComponent(project?.name ?? 'Project')}',
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: OutlinedButton.icon(
              onPressed: _openCreateTask,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              icon: const Icon(LucideIcons.plus, size: 13, color: AppTheme.cobalt),
              label: const Text('New Task', style: TextStyle(fontSize: 11.5)),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(LucideIcons.moreVertical, size: 19),
            color: AppTheme.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppTheme.border),
            ),
            onSelected: (val) async {
              if (val == 'edit' && project != null) {
                EditProjectDialog.show(context, project);
              } else if (val == 'repo') {
                ConnectRepoDialog.show(context, widget.projectId);
              } else if (val == 'milestone') {
                AddMilestoneDialog.show(context, widget.projectId);
              } else if (val == 'review') {
                AddFeedbackDialog.show(context, widget.projectId);
              } else if (val == 'task') {
                await _openCreateTask();
              } else if (val == 'delete' && project != null) {
                _confirmDeleteProject(project.name);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(LucideIcons.settings, size: 16, color: AppTheme.cobalt),
                    SizedBox(width: 10),
                    Text('Edit Project Details', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'task',
                child: Row(
                  children: [
                    Icon(LucideIcons.plusSquare, size: 16, color: AppTheme.cobalt),
                    SizedBox(width: 10),
                    Text('New Task', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'milestone',
                child: Row(
                  children: [
                    Icon(LucideIcons.flag, size: 16, color: AppTheme.amber),
                    SizedBox(width: 10),
                    Text('Add Milestone', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'repo',
                child: Row(
                  children: [
                    Icon(LucideIcons.gitBranch, size: 16, color: AppTheme.emerald),
                    SizedBox(width: 10),
                    Text('Connect Repository', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'review',
                child: Row(
                  children: [
                    Icon(LucideIcons.star, size: 16, color: AppTheme.amber),
                    SizedBox(width: 10),
                    Text('Post Evaluation', style: TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(LucideIcons.trash2, size: 16, color: AppTheme.error),
                    SizedBox(width: 10),
                    Text(
                      'Delete Project',
                      style: TextStyle(fontSize: 13, color: AppTheme.error),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ObsidianCanvas(
        child: state.isLoading && project == null
            ? const Center(child: CircularProgressIndicator())
            : project == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          LucideIcons.alertCircle,
                          size: 48,
                          color: AppTheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(state.errorMessage ?? 'Project not found'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => ref
                              .read(
                                projectDetailNotifierProvider(widget.projectId)
                                    .notifier,
                              )
                              .loadDetails(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : NestedScrollView(
                    headerSliverBuilder: (context, innerBoxIsScrolled) {
                      return [
                        SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1180),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  isWide ? 28 : 16,
                                  12,
                                  isWide ? 28 : 16,
                                  8,
                                ),
                                child: TactilePressCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          if (project.className != null) ...[
                                            ObsidianStatusBadge(
                                              label: project.className!,
                                              color: AppTheme.cobalt,
                                            ),
                                            const SizedBox(width: 8),
                                          ],
                                          if (project.teamName != null) ...[
                                            ObsidianStatusBadge(
                                              label: project.teamName!,
                                              color: AppTheme.textSecondary,
                                              icon: LucideIcons.users,
                                            ),
                                          ],
                                          const Spacer(),
                                          ObsidianStatusBadge(
                                            label: project.status.toUpperCase(),
                                            color: project.isCompleted
                                                ? AppTheme.emerald
                                                : AppTheme.amber,
                                            showDot: true,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        project.name,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        project.description ??
                                            'No description provided.',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: AppTheme.textSecondary,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'CAPSTONE PROGRESS',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.textMuted,
                                              fontFamily: AppTheme.monoFont,
                                              letterSpacing: 0.7,
                                            ),
                                          ),
                                          Text(
                                            '${project.progress}%',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: project.isCompleted
                                                  ? AppTheme.emerald
                                                  : AppTheme.cobalt,
                                              fontFamily: AppTheme.monoFont,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      AnimatedTelemetryBar(
                                        value: project.progress / 100.0,
                                        color: project.isCompleted
                                            ? AppTheme.emerald
                                            : AppTheme.cobalt,
                                        height: 6,
                                      ),
                                      if (project.tags.isNotEmpty) ...[
                                        const SizedBox(height: 14),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: project.tags.map((tag) {
                                            return Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.surfaceSubtle,
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                border: Border.all(
                                                  color: AppTheme.borderSubtle,
                                                ),
                                              ),
                                              child: Text(
                                                tag,
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.textSecondary,
                                                  fontFamily: AppTheme.monoFont,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _TabBarDelegate(
                            TabBar(
                              controller: _tabController,
                              labelPadding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              indicatorColor: AppTheme.cobalt,
                              indicatorWeight: 2.5,
                              labelColor: Colors.white,
                              unselectedLabelColor: AppTheme.textMuted,
                              labelStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                              tabs: const [
                                Tab(text: 'Milestones'),
                                Tab(text: 'Tasks'),
                                Tab(text: 'GitHub Hub'),
                                Tab(text: 'Evaluations'),
                                Tab(text: 'Analytics'),
                              ],
                            ),
                          ),
                        ),
                      ];
                    },
                    body: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildMilestonesTab(project, state, canVerify, isWide),
                        _buildTasksTab(state, isWide),
                        _buildGitHubTab(project, state, isWide),
                        _buildFeedbackTab(state, user?.id, canVerify, isWide),
                        _buildAnalyticsTab(project, state, isWide),
                      ],
                    ),
                  ),
      ),
    );
  }

  // TAB 1: Milestones & Goals
  Widget _buildMilestonesTab(
    ProjectModel project,
    ProjectDetailState state,
    bool isTeacher,
    bool isWide,
  ) {
    final milestones = project.milestones;
    final goals = project.goals;
    final members = project.members;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .loadDetails(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 16, 12, isWide ? 28 : 16, 36),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1140),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (goals.isNotEmpty) ...[
                    const EditorialSectionHeader(
                      eyebrow: 'OBJECTIVES',
                      eyebrowColor: AppTheme.emerald,
                      title: 'Sprint Goals',
                    ),
                    const SizedBox(height: 8),
                    TactilePressCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: goals.map<Widget>((goal) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                const Icon(
                                  LucideIcons.checkCircle2,
                                  size: 15,
                                  color: AppTheme.emerald,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    goal,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  EditorialSectionHeader(
                    eyebrow: 'ROADMAP',
                    eyebrowColor: AppTheme.amber,
                    title: 'Milestones Timeline',
                    countBadge: '${milestones.length}',
                    trailing: TextButton.icon(
                      icon: const Icon(LucideIcons.plus, size: 14),
                      label: const Text(
                        'Add Milestone',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () =>
                          AddMilestoneDialog.show(context, widget.projectId),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (milestones.isEmpty)
                    TactilePressCard(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              LucideIcons.flag,
                              size: 32,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No milestones defined yet.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => AddMilestoneDialog.show(
                                context,
                                widget.projectId,
                              ),
                              child: const Text('Add first milestone'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...milestones.asMap().entries.map<Widget>((entry) {
                      final MilestoneModel m = entry.value;
                      return ObsidianEntrance(
                        index: entry.key,
                        child: TactilePressCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          accentColor:
                              m.isCompleted ? AppTheme.emerald : AppTheme.amber,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  InkWell(
                                    onTap: isTeacher
                                        ? () async {
                                            final success = await ref
                                                .read(
                                                  projectDetailNotifierProvider(
                                                    widget.projectId,
                                                  ).notifier,
                                                )
                                                .toggleMilestone(
                                                  m.id,
                                                  !m.isCompleted,
                                                );
                                            if (mounted) {
                                              if (success) {
                                                AppToast.showSuccess(
                                                  context,
                                                  m.isCompleted
                                                      ? 'Milestone reopened'
                                                      : 'Milestone completed! +${m.xpReward} XP awarded to team!',
                                                );
                                              } else {
                                                AppToast.showError(
                                                  context,
                                                  'Failed to update milestone',
                                                );
                                              }
                                            }
                                          }
                                        : () {
                                            AppToast.showInfo(
                                              context,
                                              'Only instructors can verify milestone completion.',
                                            );
                                          },
                                    child: Icon(
                                      m.isCompleted
                                          ? LucideIcons.checkCircle
                                          : LucideIcons.circleDashed,
                                      size: 20,
                                      color: m.isCompleted
                                          ? AppTheme.emerald
                                          : AppTheme.amber,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      m.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: m.isCompleted
                                            ? AppTheme.textSecondary
                                            : AppTheme.textPrimary,
                                        decoration: m.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                  ObsidianStatusBadge(
                                    label: '+${m.xpReward} XP',
                                    color: AppTheme.amber,
                                    icon: LucideIcons.zap,
                                  ),
                                  if (isTeacher && !m.isCompleted) ...[
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: () async {
                                        final success = await ref
                                            .read(
                                              projectDetailNotifierProvider(
                                                widget.projectId,
                                              ).notifier,
                                            )
                                            .toggleMilestone(m.id, true);
                                        if (mounted && success) {
                                          AppToast.showSuccess(
                                            context,
                                            'Milestone completed! +${m.xpReward} XP awarded to team!',
                                          );
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.emerald.withAlpha(28),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: AppTheme.emerald.withAlpha(85),
                                          ),
                                        ),
                                        child: const Text(
                                          'Complete',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.emerald,
                                            fontFamily: AppTheme.monoFont,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 4),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    tooltip: 'Delete Milestone',
                                    icon: const Icon(
                                      LucideIcons.trash2,
                                      size: 14,
                                      color: AppTheme.textSecondary,
                                    ),
                                    onPressed: () async {
                                      final ok = await ref
                                          .read(
                                            projectDetailNotifierProvider(
                                              widget.projectId,
                                            ).notifier,
                                          )
                                          .deleteMilestone(m.id);
                                      if (mounted) {
                                        if (ok) {
                                          AppToast.showSuccess(
                                            context,
                                            'Milestone deleted.',
                                          );
                                        } else {
                                          AppToast.showError(
                                            context,
                                            'Could not delete milestone.',
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ],
                              ),
                              if (m.description.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  m.description,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              AnimatedTelemetryBar(
                                value: m.progressPercentage,
                                color: m.isCompleted
                                    ? AppTheme.emerald
                                    : AppTheme.cobalt,
                                height: 5,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 22),

                  if (members.isNotEmpty) ...[
                    EditorialSectionHeader(
                      eyebrow: 'SQUAD',
                      eyebrowColor: AppTheme.cobalt,
                      title: 'Team Members',
                      countBadge: '${members.length}',
                    ),
                    const SizedBox(height: 10),
                    TactilePressCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: members.map<Widget>((mem) {
                          final name = mem['name']?.toString() ?? 'Contributor';
                          final role = mem['team_role']?.toString() ?? 'member';
                          final xp = mem['xp']?.toString() ?? '0';
                          return ListTile(
                            leading: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppTheme.cobalt.withAlpha(28),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: AppTheme.cobalt.withAlpha(65),
                                ),
                              ),
                              child: Text(
                                (name.isNotEmpty ? name[0] : 'U').toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.cobalt,
                                ),
                              ),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              role.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textMuted,
                                fontFamily: AppTheme.monoFont,
                              ),
                            ),
                            trailing: Text(
                              '$xp XP',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.amber,
                                fontFamily: AppTheme.monoFont,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB 2: Project Tasks
  Widget _buildTasksTab(ProjectDetailState state, bool isWide) {
    final tasks = state.tasks;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .loadDetails(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 20, isWide ? 28 : 18, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1140),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialSectionHeader(
                    eyebrow: 'SPRINT DELIVERABLES',
                    eyebrowColor: AppTheme.emerald,
                    title: 'Project Sprint Tasks',
                    countBadge: '${tasks.length}',
                    trailing: TextButton.icon(
                      icon: const Icon(LucideIcons.plus, size: 14),
                      label: const Text(
                        'Add Task',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: _openCreateTask,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (tasks.isEmpty)
                    TactilePressCard(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              LucideIcons.checkSquare,
                              size: 36,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'No tasks created for this project yet.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _openCreateTask,
                              child: const Text('Create first task'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ObsidianResponsiveGrid(
                      columns: isWide ? 2 : 1,
                      spacing: 14,
                      runSpacing: 2,
                      children: tasks.asMap().entries.map(
                        (entry) {
                          final TaskModel task = entry.value;
                          return ObsidianEntrance(
                            index: entry.key,
                            child: TaskCard(
                              task: task,
                              onTap: () async {
                                await TaskDetailBottomSheet.show(
                                  context,
                                  task: task,
                                );
                                if (mounted) {
                                  ref
                                      .read(
                                        projectDetailNotifierProvider(
                                          widget.projectId,
                                        ).notifier,
                                      )
                                      .loadDetails();
                                }
                              },
                              onStatusChange: (newStatus) async {
                                final ok = await ref
                                    .read(tasksNotifierProvider.notifier)
                                    .updateStatus(task.id, newStatus);
                                if (mounted) {
                                  if (ok) {
                                    ref
                                        .read(
                                          projectDetailNotifierProvider(
                                            widget.projectId,
                                          ).notifier,
                                        )
                                        .loadDetails();
                                    AppToast.showSuccess(
                                      context,
                                      'Task moved to $newStatus',
                                    );
                                  } else {
                                    final err = ref
                                        .read(tasksNotifierProvider)
                                        .errorMessage;
                                    AppToast.showError(
                                      context,
                                      err ?? 'Could not update status.',
                                    );
                                  }
                                }
                              },
                            ),
                          );
                        },
                      ).toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB 3: GitHub Hub
  Widget _buildGitHubTab(
    ProjectModel project,
    ProjectDetailState state,
    bool isWide,
  ) {
    final repo = project.repository;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .loadDetails(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 20, isWide ? 28 : 18, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1140),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TactilePressCard(
                    accentColor: AppTheme.cobalt,
                    padding: const EdgeInsets.all(18),
                    child: repo != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.cobalt.withAlpha(24),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      LucideIcons.gitBranch,
                                      size: 18,
                                      color: AppTheme.cobalt,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          repo['repo_name']?.toString() ??
                                              repo['url']?.toString() ??
                                              'Repository',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Branch: ${repo['default_branch'] ?? 'main'} · Synced: ${repo['last_synced_at'] ?? 'just now'}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary,
                                            fontFamily: AppTheme.monoFont,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed:
                                          state.isSyncing ? null : _handleSync,
                                      icon: const Icon(
                                        LucideIcons.refreshCw,
                                        size: 13,
                                        color: AppTheme.cobalt,
                                      ),
                                      label: const Text(
                                        'Sync Telemetry',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  OutlinedButton.icon(
                                    onPressed: _confirmDisconnectRepo,
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: AppTheme.error.withAlpha(110),
                                      ),
                                      foregroundColor: AppTheme.error,
                                    ),
                                    icon: const Icon(
                                      LucideIcons.unlink,
                                      size: 13,
                                    ),
                                    label: const Text(
                                      'Disconnect',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              const Icon(
                                LucideIcons.gitFork,
                                size: 36,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No GitHub repository connected yet',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: () => ConnectRepoDialog.show(
                                  context,
                                  widget.projectId,
                                ),
                                icon: const Icon(LucideIcons.link, size: 15),
                                label: const Text('Connect Repository'),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 18),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildSubTabChip(
                          0,
                          'Commits (${state.commits.length})',
                          LucideIcons.gitCommit,
                        ),
                        const SizedBox(width: 8),
                        _buildSubTabChip(
                          1,
                          'Pull Requests (${state.pullRequests.length})',
                          LucideIcons.gitPullRequest,
                        ),
                        const SizedBox(width: 8),
                        _buildSubTabChip(
                          2,
                          'Issues (${state.issues.length})',
                          LucideIcons.alertCircle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _githubSubTab == 0
                        ? _buildCommitsList(state.commits)
                        : _githubSubTab == 1
                            ? _buildPullsList(state.pullRequests)
                            : _buildIssuesList(state.issues),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubTabChip(int index, String label, IconData icon) {
    final isSelected = _githubSubTab == index;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 14,
        color: isSelected ? AppTheme.textInverse : AppTheme.textSecondary,
      ),
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _githubSubTab = index),
      selectedColor: Colors.white,
      backgroundColor: AppTheme.surfaceSubtle,
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
        color: isSelected ? AppTheme.textInverse : AppTheme.textSecondary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(7),
        side: BorderSide(color: isSelected ? Colors.white : AppTheme.border),
      ),
    );
  }

  Widget _buildCommitsList(List<GitHubActivityModel> commits) {
    if (commits.isEmpty) {
      return const TactilePressCard(
        key: ValueKey('commits-empty'),
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text(
            'No commits synced yet.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    return Column(
      key: const ValueKey('commits-list'),
      children: commits.asMap().entries.map<Widget>((entry) {
        final c = entry.value;
        final hash = c.commitHash;
        final shortHash = hash != null && hash.isNotEmpty
            ? (hash.length > 7 ? hash.substring(0, 7) : hash)
            : 'commit';
        return ObsidianEntrance(
          index: entry.key,
          child: TactilePressCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  LucideIcons.gitCommit,
                  size: 16,
                  color: AppTheme.cobalt,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c.authorUsername} · $shortHash',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontFamily: AppTheme.monoFont,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPullsList(List<GitHubActivityModel> pulls) {
    if (pulls.isEmpty) {
      return const TactilePressCard(
        key: ValueKey('pulls-empty'),
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text(
            'No pull requests recorded.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    return Column(
      key: const ValueKey('pulls-list'),
      children: pulls.map<Widget>((pr) {
        return TactilePressCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(
                LucideIcons.gitPullRequest,
                size: 17,
                color: AppTheme.emerald,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pr.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Author: ${pr.authorUsername}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildIssuesList(List<GitHubActivityModel> issues) {
    if (issues.isEmpty) {
      return const TactilePressCard(
        key: ValueKey('issues-empty'),
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text(
            'No active issues found.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
        ),
      );
    }
    return Column(
      key: const ValueKey('issues-list'),
      children: issues.map<Widget>((iss) {
        return TactilePressCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(
                LucideIcons.alertCircle,
                size: 17,
                color: AppTheme.amber,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      iss.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Reported by: ${iss.authorUsername}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // TAB 4: Reviews & Evaluations
  Widget _buildFeedbackTab(
    ProjectDetailState state,
    int? currentUserId,
    bool isTeacher,
    bool isWide,
  ) {
    final feedbacks = state.feedbacks;

    return RefreshIndicator(
      onRefresh: () => ref
          .read(projectDetailNotifierProvider(widget.projectId).notifier)
          .loadDetails(),
      child: ListView(
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 20, isWide ? 28 : 18, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1140),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialSectionHeader(
                    eyebrow: 'RUBRIC & FEEDBACK',
                    eyebrowColor: AppTheme.amber,
                    title: 'Instructor & Peer Reviews',
                    countBadge: '${feedbacks.length}',
                    trailing: ElevatedButton.icon(
                      onPressed: () =>
                          AddFeedbackDialog.show(context, widget.projectId),
                      icon: const Icon(LucideIcons.plus, size: 14),
                      label: const Text(
                        'Write Review',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (feedbacks.isEmpty)
                    TactilePressCard(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              LucideIcons.star,
                              size: 36,
                              color: AppTheme.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'No evaluation reviews submitted yet.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: () => AddFeedbackDialog.show(
                                context,
                                widget.projectId,
                              ),
                              child: const Text('Submit first evaluation'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...feedbacks.asMap().entries.map<Widget>((entry) {
                      final FeedbackModel f = entry.value;
                      final canDelete = isTeacher ||
                          (currentUserId != null &&
                              f.authorId == currentUserId);
                      return ObsidianEntrance(
                        index: entry.key,
                        child: TactilePressCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          accentColor: AppTheme.amber,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppTheme.cobalt.withAlpha(28),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      f.authorAvatar ??
                                          (f.authorName.isNotEmpty
                                              ? f.authorName[0]
                                              : 'R'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.cobalt,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          f.authorName,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          f.authorRole.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textMuted,
                                            fontFamily: AppTheme.monoFont,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: List.generate(5, (index) {
                                      return Icon(
                                        LucideIcons.star,
                                        size: 14,
                                        color: index < f.rating
                                            ? AppTheme.amber
                                            : AppTheme.border,
                                      );
                                    }),
                                  ),
                                  if (canDelete) ...[
                                    const SizedBox(width: 6),
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 28,
                                        minHeight: 28,
                                      ),
                                      tooltip: 'Delete Review',
                                      icon: const Icon(
                                        LucideIcons.trash2,
                                        size: 14,
                                        color: AppTheme.textSecondary,
                                      ),
                                      onPressed: () async {
                                        final ok = await ref
                                            .read(
                                              projectDetailNotifierProvider(
                                                widget.projectId,
                                              ).notifier,
                                            )
                                            .deleteFeedback(f.id);
                                        if (mounted && ok) {
                                          AppToast.showSuccess(
                                            context,
                                            'Review deleted.',
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                f.comment,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textPrimary,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB 5: Team Contribution Analytics & Velocity
  Widget _buildAnalyticsTab(
    ProjectModel project,
    ProjectDetailState state,
    bool isWide,
  ) {
    final analytics = state.analytics;

    if (analytics == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.cobalt),
      );
    }

    final totalTasks = analytics.totalTasks;
    final completedTasks = analytics.completedTasks;
    final rate = analytics.completionRate;
    final velocity = analytics.velocityTimeline;
    final maxVelocityCount = velocity.fold<int>(
      1,
      (prev, el) => el.count > prev ? el.count : prev,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 20, isWide ? 28 : 18, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Project Velocity & Task Completion Card
              ObsidianEntrance(
                index: 0,
                child: TactilePressCard(
                  padding: const EdgeInsets.all(18),
                  accentColor: AppTheme.emerald,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                LucideIcons.trendingUp,
                                size: 17,
                                color: AppTheme.cobalt,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Project Velocity & Completion',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          ObsidianStatusBadge(
                            label: '$rate%',
                            color: AppTheme.emerald,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AnimatedTelemetryBar(
                        value: totalTasks > 0
                            ? (completedTasks / totalTasks)
                            : 0,
                        color: AppTheme.emerald,
                        height: 8,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$completedTasks of $totalTasks Tasks Completed',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            '${analytics.recentVelocityCount} acts / 14d',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.cobalt,
                              fontFamily: AppTheme.monoFont,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildStatusChip(
                            'Planned',
                            analytics.tasksByStatus['Planned'] ?? 0,
                            AppTheme.textSecondary,
                          ),
                          _buildStatusChip(
                            'In Progress',
                            analytics.tasksByStatus['In Progress'] ?? 0,
                            AppTheme.cobalt,
                          ),
                          _buildStatusChip(
                            'Review',
                            analytics.tasksByStatus['Verification Pending'] ?? 0,
                            AppTheme.amber,
                          ),
                          _buildStatusChip(
                            'Completed',
                            analytics.tasksByStatus['Completed'] ?? 0,
                            AppTheme.emerald,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Summary Row
              ObsidianEntrance(
                index: 1,
                child: Row(
                  children: [
                    Expanded(
                      child: TactilePressCard(
                        padding: const EdgeInsets.all(16),
                        accentColor: AppTheme.cobalt,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: AppTheme.cobalt.withAlpha(24),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                LucideIcons.activity,
                                size: 17,
                                color: AppTheme.cobalt,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${analytics.totalContributions}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const Text(
                                  'Activities',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactilePressCard(
                        padding: const EdgeInsets.all(16),
                        accentColor: AppTheme.amber,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: AppTheme.amber.withAlpha(24),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                LucideIcons.zap,
                                size: 17,
                                color: AppTheme.amber,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${analytics.totalXp} XP',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const Text(
                                  'Total Earned',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (analytics.memberAnalytics.isNotEmpty) ...[
                const SizedBox(height: 14),
                TactilePressCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Effort Distribution',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: SizedBox(
                          height: 10,
                          child: Row(
                            children: analytics.memberAnalytics
                                .asMap()
                                .entries
                                .map((entry) {
                              final flexVal = entry.value.percentage > 0
                                  ? entry.value.percentage
                                  : 1;
                              return Expanded(
                                flex: flexVal,
                                child: Container(
                                  color: _memberColors[
                                      entry.key % _memberColors.length],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: analytics.memberAnalytics
                            .asMap()
                            .entries
                            .map((entry) {
                          final color =
                              _memberColors[entry.key % _memberColors.length];
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${entry.value.name} (${entry.value.percentage}%)',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],

              if (velocity.isNotEmpty) ...[
                const SizedBox(height: 14),
                TactilePressCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '14-Day Velocity Trend',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 98,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: velocity.take(14).map((point) {
                            final ratio = point.count / maxVelocityCount;
                            final targetHeight =
                                (ratio * 64).clamp(4.0, 64.0);
                            final dayLabel = point.date.length >= 10
                                ? point.date.substring(8, 10)
                                : point.date;
                            return Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (point.count > 0)
                                    Text(
                                      '${point.count}',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: AppTheme.textSecondary,
                                        fontFamily: AppTheme.monoFont,
                                      ),
                                    ),
                                  const SizedBox(height: 2),
                                  TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: 2,
                                      end: targetHeight,
                                    ),
                                    duration: const Duration(milliseconds: 520),
                                    curve: Curves.easeOutQuart,
                                    builder: (context, h, _) {
                                      return Container(
                                        width: 10,
                                        height: h,
                                        decoration: BoxDecoration(
                                          color: point.count > 0
                                              ? AppTheme.cobalt
                                              : AppTheme.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dayLabel,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      color: AppTheme.textMuted,
                                      fontFamily: AppTheme.monoFont,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 22),

              EditorialSectionHeader(
                eyebrow: 'CONTRIBUTORS',
                eyebrowColor: AppTheme.cobalt,
                title: 'Member Contribution Share',
                countBadge: '${analytics.memberAnalytics.length}',
              ),
              const SizedBox(height: 12),

              if (analytics.memberAnalytics.isEmpty)
                const TactilePressCard(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No team contributions recorded yet. Push commits or complete tasks to see activity analytics.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                ...analytics.memberAnalytics.asMap().entries.map((entry) {
                  final member = entry.value;
                  final accent =
                      _memberColors[entry.key % _memberColors.length];
                  final sharePct = member.percentage;
                  return ObsidianEntrance(
                    index: entry.key,
                    child: TactilePressCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(15),
                      accentColor: accent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: accent.withAlpha(28),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  member.name.isNotEmpty
                                      ? member.name[0].toUpperCase()
                                      : 'M',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      member.name,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '@${member.username} · ${member.role}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ObsidianStatusBadge(
                                label: '$sharePct% Share',
                                color: accent,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          AnimatedTelemetryBar(
                            value: sharePct / 100.0,
                            color: accent,
                            height: 6,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${member.contributionCount} activities',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              Text(
                                '${member.tasksCompleted} tasks · ${member.xpEarned} XP',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.amber,
                                  fontFamily: AppTheme.monoFont,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withAlpha(75)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              fontFamily: AppTheme.monoFont,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _TabBarDelegate(this.tabBar);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF00E1018),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderSubtle, width: 1),
        ),
      ),
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) {
    return false;
  }
}
