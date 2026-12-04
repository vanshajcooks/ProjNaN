import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../../classes/data/models/class_model.dart';
import '../../../classes/presentation/controllers/classes_controller.dart';
import '../controllers/gamification_controller.dart';
import '../widgets/achievement_badge_card.dart';
import '../widgets/arena_challenge_card.dart';
import '../widgets/create_arena_challenge_dialog.dart';
import '../widgets/leaderboard_tile.dart';

class WeeklyArenaScreen extends ConsumerStatefulWidget {
  const WeeklyArenaScreen({super.key});

  @override
  ConsumerState<WeeklyArenaScreen> createState() => _WeeklyArenaScreenState();
}

class _WeeklyArenaScreenState extends ConsumerState<WeeklyArenaScreen> {
  int _activeSegment = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gamificationNotifierProvider);
    bool isTeacher = false;
    List<ClassModel> classes = const [];
    try {
      isTeacher = ref.watch(authNotifierProvider).user?.isTeacher ?? false;
      classes = ref.watch(classesNotifierProvider).classes;
    } catch (_) {}

    final segmentValues = isTeacher ? const [0, 1] : const [0, 1, 2];
    if (!segmentValues.contains(_activeSegment)) {
      _activeSegment = 0;
    }
    final isWide = MediaQuery.sizeOf(context).width >= 740;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Weekly Arena'),
        actions: [
          if (isTeacher)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ObsidianPillButton(
                label: 'New Challenge',
                icon: LucideIcons.plus,
                isPrimary: true,
                compact: true,
                onTap: () => CreateArenaChallengeDialog.show(context),
              ),
            ),
        ],
      ),
      body: ObsidianCanvas(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 14, isWide ? 28 : 18, 6),
                  child: ObsidianSegmentedControl<int>(
                    values: segmentValues,
                    selectedValue: _activeSegment,
                    labelBuilder: (idx) {
                      switch (idx) {
                        case 0:
                          return 'Arena Challenges';
                        case 1:
                          return 'Leaderboard';
                        default:
                          return 'Badges';
                      }
                    },
                    onChanged: (idx) => setState(() => _activeSegment = idx),
                  ),
                ),
              ),
            ),
            Expanded(
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: const Cubic(0.16, 1.0, 0.3, 1.0),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.018),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey('arena-seg-$_activeSegment'),
                        child: _activeSegment == 0
                            ? _buildArenaChallengesTab(state, isWide, isTeacher)
                            : (_activeSegment == 1
                                ? _buildLeaderboardTab(state, classes, isWide)
                                : _buildBadgesTab(state, isWide)),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // TAB 1: Challenges
  Widget _buildArenaChallengesTab(
    GamificationState state,
    bool isWide,
    bool isTeacher,
  ) {
    final challenges = state.challenges;
    final doneCount = challenges.where((c) => c.isCompleted).length;

    return RefreshIndicator(
      color: AppTheme.amber,
      backgroundColor: AppTheme.surface,
      onRefresh: () =>
          ref.read(gamificationNotifierProvider.notifier).loadAll(),
      child: ListView(
        physics: obsidianScrollPhysics,
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 14, isWide ? 28 : 18, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Obsidian Editorial Banner
                  ObsidianEntrance(
                    index: 0,
                    child: TactilePressCard(
                      accentColor: AppTheme.amber,
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppTheme.amber.withAlpha(38),
                                  AppTheme.amber.withAlpha(12),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              LucideIcons.swords,
                              size: 20,
                              color: AppTheme.amber,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                SizedBox(height: 3),
                                Text(
                                  'Weekly Arena Active',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.35,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'Solve coding challenges, review peers, and earn bonus community XP every week.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  ObsidianEntrance(
                    index: 1,
                    child: EditorialSectionHeader(
                      eyebrow: 'SPRINT CHALLENGES',
                      eyebrowColor: AppTheme.amber,
                      title: 'Open Challenges',
                      countBadge: '$doneCount/${challenges.length} Done',
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (challenges.isEmpty)
                    const TactilePressCard(
                      padding: EdgeInsets.all(36),
                      child: Center(
                        child: Text(
                          'No active arena challenges currently.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else
                    ObsidianResponsiveGrid(
                      columns: isWide ? 2 : 1,
                      spacing: 14,
                      runSpacing: 14,
                      children: challenges.asMap().entries.map((entry) {
                        return ObsidianEntrance(
                          index: entry.key + 1,
                          child: ArenaChallengeCard(challenge: entry.value),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TAB 2: Leaderboard
  Widget _buildLeaderboardTab(
    GamificationState state,
    List<ClassModel> classes,
    bool isWide,
  ) {
    final leaderboard = state.leaderboard;

    return RefreshIndicator(
      color: AppTheme.amber,
      backgroundColor: AppTheme.surface,
      onRefresh: () =>
          ref.read(gamificationNotifierProvider.notifier).loadAll(),
      child: ListView(
        physics: obsidianScrollPhysics,
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 14, isWide ? 28 : 18, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1020),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialSectionHeader(
                    eyebrow: 'STANDINGS',
                    eyebrowColor: AppTheme.amber,
                    title: 'Top Contributors',
                    countBadge: '${leaderboard.length}',
                    trailing: classes.isNotEmpty
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(12),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int?>(
                                value: state.selectedClassId,
                                hint: const Text(
                                  'All Classes',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                dropdownColor: AppTheme.surfaceElevated,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textPrimary,
                                ),
                                items: [
                                  const DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text('All Classes'),
                                  ),
                                  ...classes.map(
                                    (c) => DropdownMenuItem<int?>(
                                      value: c.id,
                                      child: Text(c.name),
                                    ),
                                  ),
                                ],
                                onChanged: (val) => ref
                                    .read(gamificationNotifierProvider.notifier)
                                    .filterLeaderboard(val),
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 14),
                  if (leaderboard.isEmpty)
                    const TactilePressCard(
                      padding: EdgeInsets.all(36),
                      child: Center(
                        child: Text(
                          'No leaderboard rankings recorded yet.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else
                    ...leaderboard.asMap().entries.map((entry) {
                      return ObsidianEntrance(
                        index: entry.key,
                        child: LeaderboardTile(user: entry.value),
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

  // TAB 3: Badges (Students only)
  Widget _buildBadgesTab(GamificationState state, bool isWide) {
    final achievements = state.achievements;

    return RefreshIndicator(
      color: AppTheme.amber,
      backgroundColor: AppTheme.surface,
      onRefresh: () =>
          ref.read(gamificationNotifierProvider.notifier).loadAll(),
      child: ListView(
        physics: obsidianScrollPhysics,
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, 14, isWide ? 28 : 18, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialSectionHeader(
                    eyebrow: 'ACHIEVEMENTS',
                    eyebrowColor: AppTheme.amber,
                    title: 'My Badges & Achievements',
                    countBadge: '${achievements.length}',
                  ),
                  const SizedBox(height: 14),
                  if (achievements.isEmpty)
                    const TactilePressCard(
                      padding: EdgeInsets.all(36),
                      child: Center(
                        child: Text(
                          'Complete challenges and tasks to unlock badges!',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else
                    ObsidianResponsiveGrid(
                      columns: isWide ? 2 : 1,
                      spacing: 14,
                      runSpacing: 14,
                      children: achievements.asMap().entries.map((entry) {
                        return ObsidianEntrance(
                          index: entry.key,
                          child: AchievementBadgeCard(achievement: entry.value),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
