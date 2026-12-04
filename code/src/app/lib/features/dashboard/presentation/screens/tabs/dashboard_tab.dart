import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:probon_app/core/theme/app_theme.dart';
import 'package:probon_app/core/utils/app_notifications.dart';
import 'package:probon_app/core/widgets/obsidian_motion.dart';
import 'package:probon_app/core/widgets/projnan_logo.dart';
import 'package:probon_app/features/auth/presentation/controllers/auth_state.dart';
import 'package:probon_app/features/classes/presentation/controllers/classes_controller.dart';
import 'package:probon_app/features/classes/presentation/widgets/create_class_dialog.dart';
import 'package:probon_app/features/classes/presentation/widgets/create_team_dialog.dart';
import 'package:probon_app/features/classes/presentation/widgets/join_class_dialog.dart';
import 'package:probon_app/features/classes/presentation/widgets/team_detail_sheet.dart';
import 'package:probon_app/features/dashboard/data/dashboard_progress_repository.dart';
import 'package:probon_app/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:probon_app/features/projects/presentation/controllers/projects_controller.dart';
import 'package:probon_app/features/projects/presentation/widgets/create_project_bottom_sheet.dart';
import 'package:probon_app/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:probon_app/features/tasks/presentation/widgets/create_task_bottom_sheet.dart';
import 'package:probon_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:probon_app/features/tasks/presentation/widgets/task_detail_bottom_sheet.dart';
import '../../widgets/email_verification_banner.dart';

class DashboardTab extends ConsumerWidget {
  final void Function(int tabIndex)? onNavigateToTab;

  const DashboardTab({super.key, this.onNavigateToTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final projectsState = ref.watch(projectsNotifierProvider);
    final tasksState = ref.watch(tasksNotifierProvider);
    final classesState = ref.watch(classesNotifierProvider);
    final progressData = ref.watch(dashboardProgressProvider);
    final user = authState.user;
    final isTeacher = user?.isTeacher ?? false;

    final activeProjects = projectsState.projects.where((p) => !p.isCompleted).length;
    final pendingTasks = tasksState.pendingCount;
    final completedTasks = tasksState.completedCount;

    final notifsState = ref.watch(notificationsNotifierProvider);
    final unreadCount = notifsState.unreadCount;

    final stats = progressData.stats;
    final displayXp = stats.totalXp > 0 ? stats.totalXp : (user?.xp ?? 0);
    final displayPoints = stats.contributionPoints > 0 ? stats.contributionPoints : (user?.points ?? 0);
    final displayProjects = stats.projectCount > 0 ? stats.projectCount : projectsState.projects.length;
    final displayActive = stats.activeProjectCount > 0 ? stats.activeProjectCount : activeProjects;
    final firstName = (user?.name.trim().isNotEmpty == true)
        ? user!.name.trim().split(RegExp(r'\s+')).first
        : 'Developer';

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 920;
    final isMedium = screenWidth >= 740;

    return RefreshIndicator(
      color: AppTheme.cobalt,
      backgroundColor: AppTheme.surface,
      onRefresh: () async {
        await Future.wait([
          ref.read(projectsNotifierProvider.notifier).fetchProjects(),
          ref.read(tasksNotifierProvider.notifier).fetchTasks(),
          ref.read(classesNotifierProvider.notifier).fetchClassesAndTeams(),
          ref.read(dashboardProgressProvider.notifier).fetchDashboard(),
          ref.read(notificationsNotifierProvider.notifier).fetchNotifications(),
          ref.read(authNotifierProvider.notifier).checkAuthStatus(),
        ]);
      },
      child: SafeArea(
        child: SingleChildScrollView(
          physics: obsidianScrollPhysics,
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 28 : 18,
            isDesktop ? 24 : 12,
            isDesktop ? 28 : 18,
            36,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1220),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mobile Header (on desktop, Sidebar + TopBar handles navigation cleanly)
                  if (!isDesktop) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const ProjNanLogo(fontSize: 21),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HeaderIconButton(
                              icon: LucideIcons.compass,
                              tooltip: 'Explore Projects',
                              onPressed: () => context.push('/explore'),
                            ),
                            const SizedBox(width: 8),
                            _HeaderIconButton(
                              icon: LucideIcons.messageSquare,
                              tooltip: 'Group Chat',
                              onPressed: () => context.push('/chat'),
                            ),
                            const SizedBox(width: 8),
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                _HeaderIconButton(
                                  icon: LucideIcons.bell,
                                  tooltip: 'Notifications',
                                  onPressed: () => context.push('/notifications'),
                                ),
                                if (unreadCount > 0)
                                  Positioned(
                                    right: -3,
                                    top: -3,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: AppTheme.pink,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$unreadCount',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Email verification alert if not verified
                  if (user != null && !user.emailVerified) const EmailVerificationBanner(),

                  // Editorial Apple-Grade Overview Banner
                  ObsidianEntrance(
                    index: 0,
                    child: TactilePressCard(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const ObsidianStatusBadge(
                                label: 'LIVE SPRINT CYCLE',
                                color: AppTheme.emerald,
                                showDot: true,
                              ),
                              const Spacer(),
                              ObsidianStatusBadge(
                                label: isTeacher ? 'FACULTY ADVISOR' : (user?.rank ?? 'Contributor'),
                                color: AppTheme.violet,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withAlpha(24),
                                      Colors.white.withAlpha(8),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Text(
                                  (user?.avatar?.isNotEmpty == true
                                          ? user!.avatar!
                                          : (user?.name.isNotEmpty == true ? user!.name[0] : 'U'))
                                      .toUpperCase(),
                                  style: const TextStyle(
                                    fontFamily: AppTheme.displayFont,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user?.name ?? 'Welcome back, $firstName',
                                      style: const TextStyle(
                                        fontFamily: AppTheme.displayFont,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.textPrimary,
                                        letterSpacing: -0.65,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      isTeacher
                                          ? 'Manage classes, join codes, rosters & project reviews'
                                          : 'Track commits, tasks & verified sprint deliverables',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.amber.withAlpha(22),
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(LucideIcons.zap, size: 14, color: AppTheme.amber),
                                    const SizedBox(width: 5),
                                    AnimatedMetricCounter(
                                      value: user?.xp ?? displayXp,
                                      suffix: ' XP',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.amber,
                                        fontFamily: AppTheme.monoFont,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ObsidianPillButton(
                                onTap: () => CreateProjectBottomSheet.show(context),
                                icon: LucideIcons.folderPlus,
                                label: 'New Project',
                                isPrimary: true,
                              ),
                              ObsidianPillButton(
                                onTap: () => CreateTaskBottomSheet.show(context),
                                icon: LucideIcons.plus,
                                label: 'New Task',
                              ),
                              if (!isTeacher)
                                ObsidianPillButton(
                                  onTap: () => JoinClassDialog.show(context),
                                  icon: LucideIcons.graduationCap,
                                  label: 'Join Class',
                                ),
                              if (isTeacher) ...[
                                ObsidianPillButton(
                                  onTap: () => CreateClassDialog.show(context),
                                  icon: LucideIcons.bookPlus,
                                  label: 'Create Class',
                                ),
                                ObsidianPillButton(
                                  onTap: () => CreateTeamDialog.show(context),
                                  icon: LucideIcons.users,
                                  label: 'Create Team',
                                ),
                              ],
                              ObsidianPillButton(
                                onTap: () => context.push('/arena'),
                                icon: LucideIcons.swords,
                                label: 'Weekly Arena',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 4 Telemetry Pillars Grid (4-col on desktop, 2x2 on mobile)
                  ObsidianEntrance(
                    index: 1,
                    child: ObsidianResponsiveGrid(
                      columns: isDesktop ? 4 : 2,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        TelemetryStatCard(
                          label: 'Total Verified XP',
                          value: '$displayXp',
                          badgeText: stats.weeklyXpText,
                          icon: LucideIcons.zap,
                          pillarColor: AppTheme.amber,
                          onTap: () => context.push('/arena'),
                        ),
                        TelemetryStatCard(
                          label: 'Contribution Pts',
                          value: '$displayPoints',
                          badgeText: stats.weeklyPointsText,
                          icon: LucideIcons.trophy,
                          pillarColor: AppTheme.emerald,
                          onTap: () => context.push('/arena'),
                        ),
                        TelemetryStatCard(
                          label: 'Squad Workspaces',
                          value: '$displayProjects',
                          badgeText: '$displayActive active',
                          icon: LucideIcons.folderKanban,
                          pillarColor: AppTheme.cobalt,
                          onTap: () => onNavigateToTab?.call(1),
                        ),
                        TelemetryStatCard(
                          label: 'Cohort Ranking',
                          value: stats.communityRank,
                          badgeText: stats.communityTier,
                          icon: LucideIcons.trendingUp,
                          pillarColor: AppTheme.pink,
                          onTap: () => context.push('/arena'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Unified Clean Sprint Strip (zero fragmented boxes)
                  ObsidianEntrance(
                    index: 2,
                    child: TactilePressCard(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildMetricSegment(
                                label: 'Projects',
                                value: '$activeProjects',
                                icon: LucideIcons.folderGit2,
                                color: AppTheme.cobalt,
                                onTap: () => onNavigateToTab?.call(1),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 0.8,
                              color: Colors.white.withAlpha(14),
                            ),
                            Expanded(
                              child: _buildMetricSegment(
                                label: 'Pending',
                                value: '$pendingTasks',
                                icon: LucideIcons.clock,
                                color: AppTheme.amber,
                                onTap: () => onNavigateToTab?.call(2),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 0.8,
                              color: Colors.white.withAlpha(14),
                            ),
                            Expanded(
                              child: _buildMetricSegment(
                                label: 'Completed',
                                value: '$completedTasks',
                                icon: LucideIcons.checkCircle2,
                                color: AppTheme.emerald,
                                onTap: () => onNavigateToTab?.call(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Bento Split on wide viewports; clean single column on mobile
                  if (isMedium)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 14,
                          child: _buildPrimaryColumn(
                            context,
                            ref,
                            isTeacher,
                            classesState,
                            tasksState,
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          flex: 10,
                          child: _buildSecondaryColumn(
                            context,
                            progressData,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _buildPrimaryColumn(
                      context,
                      ref,
                      isTeacher,
                      classesState,
                      tasksState,
                    ),
                    const SizedBox(height: 24),
                    _buildSecondaryColumn(context, progressData),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryColumn(
    BuildContext context,
    WidgetRef ref,
    bool isTeacher,
    dynamic classesState,
    dynamic tasksState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isTeacher && classesState.classes.isNotEmpty) ...[
          EditorialSectionHeader(
            eyebrow: 'INSTRUCTOR CONTROLS',
            eyebrowColor: AppTheme.amber,
            title: 'Class Management & Rosters',
            countBadge: '${classesState.classes.length}',
            trailing: OutlinedButton(
              onPressed: () => CreateClassDialog.show(context),
              child: const Text('+ New Class', style: TextStyle(fontSize: 12)),
            ),
          ),
          const SizedBox(height: 12),
          ...classesState.classes.asMap().entries.map((entry) {
            final idx = entry.key;
            final cls = entry.value;
            return ObsidianEntrance(
              index: idx + 3,
              child: TactilePressCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                accentColor: AppTheme.violet,
                onTap: () => context.push('/classes/${cls.id}/roster'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            cls.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: cls.code));
                            AppToast.showSuccess(context, 'Code ${cls.code} copied!');
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.violet.withAlpha(24),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.violet.withAlpha(80)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  cls.code,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFC4B5FD),
                                    fontFamily: AppTheme.monoFont,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                const Icon(LucideIcons.copy, size: 11, color: Color(0xFFC4B5FD)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${cls.studentCount} Students · ${cls.teamCount} Teams · ${cls.projectCount} Projects',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => context.push('/classes/${cls.id}/roster'),
                            child: const Text('View Roster & Teams', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => CreateTeamDialog.show(context, initialClassId: cls.id),
                          child: const Text('+ Team', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
        ],

        if (!isTeacher && classesState.teams.isNotEmpty) ...[
          EditorialSectionHeader(
            eyebrow: 'SQUADS',
            eyebrowColor: AppTheme.cobalt,
            title: 'Class Teams (${classesState.teams.length})',
          ),
          const SizedBox(height: 12),
          ...classesState.teams.asMap().entries.map((entry) {
            final idx = entry.key;
            final team = entry.value;
            return ObsidianEntrance(
              index: idx + 3,
              child: TactilePressCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                accentColor: team.isMember ? AppTheme.emerald : AppTheme.cobalt,
                onTap: () => TeamDetailSheet.show(
                  context,
                  teamId: team.id,
                  classId: team.classId,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.cobalt.withAlpha(24),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.cobalt.withAlpha(60)),
                      ),
                      child: const Icon(LucideIcons.users, size: 16, color: AppTheme.cobalt),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  team.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              ObsidianStatusBadge(
                                label: team.isMember
                                    ? 'JOINED · ${(team.memberRole ?? 'member').toUpperCase()}'
                                    : 'OPEN',
                                color: team.isMember ? AppTheme.emerald : AppTheme.textSecondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${team.className ?? 'Class'} · ${team.memberCount} Members · ${team.projectCount} Projects',
                            style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (!team.isMember)
                      ElevatedButton(
                        onPressed: () async {
                          final ok = await ref.read(classesNotifierProvider.notifier).joinTeam(team.id);
                          if (context.mounted) {
                            if (ok) {
                              AppToast.showSuccess(context, 'Joined ${team.name}!');
                            } else {
                              AppToast.showError(
                                context,
                                ref.read(classesNotifierProvider).errorMessage ?? 'Failed to join team',
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(68, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Join', style: TextStyle(fontSize: 11.5)),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
        ],

        EditorialSectionHeader(
          eyebrow: 'SPRINT QUEUE',
          eyebrowColor: AppTheme.emerald,
          title: 'My Active Tasks',
          trailing: TextButton(
            onPressed: () => onNavigateToTab?.call(2),
            child: const Text('View All →'),
          ),
        ),
        const SizedBox(height: 12),

        if (tasksState.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(28.0),
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        else if (tasksState.tasks.isEmpty)
          TactilePressCard(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            child: Center(
              child: Column(
                children: [
                  Icon(LucideIcons.clipboardCheck, size: 36, color: AppTheme.textSecondary.withAlpha(120)),
                  const SizedBox(height: 10),
                  const Text(
                    'No tasks assigned yet',
                    style: TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else
          ...tasksState.tasks.take(4).toList().asMap().entries.map(
                (entry) => ObsidianEntrance(
                  index: entry.key + 3,
                  child: TaskCard(
                    task: entry.value,
                    onTap: () {
                      TaskDetailBottomSheet.show(
                        context,
                        task: entry.value,
                        onStatusChange: (tId, newStatus) {
                          return ref.read(tasksNotifierProvider.notifier).updateStatus(tId, newStatus);
                        },
                      );
                    },
                    onStatusChange: (newStatus) async {
                      final success = await ref
                          .read(tasksNotifierProvider.notifier)
                          .updateStatus(entry.value.id, newStatus);
                      if (success && context.mounted) {
                        AppToast.showSuccess(context, 'Task status updated to $newStatus');
                      }
                    },
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildSecondaryColumn(BuildContext context, dynamic progressData) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Weekly Arena Spotlight Panel
        ObsidianEntrance(
          index: 3,
          child: TactilePressCard(
            accentColor: AppTheme.pink,
            onTap: () => context.push('/arena'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'WEEKLY ARENA',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.pink,
                        fontFamily: AppTheme.monoFont,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Icon(LucideIcons.swords, size: 16, color: AppTheme.amber),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Earn Bonus Cohort XP',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Claim active challenges, submit PR verification proofs, and climb the cohort standings.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    ObsidianPillButton(
                      label: 'Enter Arena',
                      icon: LucideIcons.arrowRight,
                      isPrimary: true,
                      onTap: () => context.push('/arena'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (progressData.recentActivities.isNotEmpty) ...[
          const SizedBox(height: 22),
          const EditorialSectionHeader(
            eyebrow: 'TELEMETRY STREAM',
            eyebrowColor: AppTheme.textMuted,
            title: 'Recent Activity',
          ),
          const SizedBox(height: 12),
          TactilePressCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: progressData.recentActivities.take(6).map<Widget>((act) {
                final isGit = act.activityType.startsWith('github');
                final isTask = act.activityType == 'task_completion';
                final color = isGit
                    ? AppTheme.violet
                    : (isTask ? AppTheme.emerald : AppTheme.amber);
                final icon = isGit
                    ? LucideIcons.gitCommitHorizontal
                    : (isTask ? LucideIcons.check : LucideIcons.zap);

                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppTheme.borderSubtle, width: 0.8)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color.withAlpha(22),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(icon, size: 14, color: color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              act.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              act.projectName ?? 'Project',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppTheme.textMuted,
                                fontFamily: AppTheme.monoFont,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (act.xp > 0)
                        Text(
                          '+${act.xp} XP',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.pink,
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
      ],
    );
  }

  Widget _buildMetricSegment({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    final numericVal = int.tryParse(value.trim());
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withAlpha(22),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (numericVal != null)
                    AnimatedMetricCounter(
                      value: numericVal,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: AppTheme.textPrimary,
                      ),
                    )
                  else
                    Text(
                      value,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}
