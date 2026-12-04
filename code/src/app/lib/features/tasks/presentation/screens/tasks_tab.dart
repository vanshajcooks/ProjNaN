import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:probon_app/core/theme/app_theme.dart';
import 'package:probon_app/core/utils/app_notifications.dart';
import 'package:probon_app/core/widgets/obsidian_motion.dart';
import 'package:probon_app/features/auth/presentation/controllers/auth_state.dart';
import 'package:probon_app/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:probon_app/features/tasks/presentation/widgets/create_task_bottom_sheet.dart';
import 'package:probon_app/features/tasks/presentation/widgets/task_card.dart';
import 'package:probon_app/features/tasks/presentation/widgets/task_card_skeleton.dart';
import 'package:probon_app/features/tasks/presentation/widgets/task_detail_bottom_sheet.dart';

class TasksTab extends ConsumerStatefulWidget {
  const TasksTab({super.key});

  @override
  ConsumerState<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends ConsumerState<TasksTab> {
  final _searchController = TextEditingController();
  bool _initializedRole = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      bool isTeacher = false;
      try {
        isTeacher = ref.read(authNotifierProvider).user?.isTeacher ?? false;
      } catch (_) {}
      final notifier = ref.read(tasksNotifierProvider.notifier);
      if (isTeacher && !_initializedRole) {
        _initializedRole = true;
        notifier.toggleScope(false);
        notifier.setFilter('Verification Pending');
      } else {
        notifier.fetchTasks();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksNotifierProvider);
    final tasks = tasksState.filteredTasks;
    bool isTeacher = false;
    try {
      isTeacher = ref.watch(authNotifierProvider).user?.isTeacher ?? false;
    } catch (_) {}

    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 760;
    final isDesktop = screenWidth >= 920;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: isDesktop
          ? null
          : AppBar(
              title: const Text('Tasks'),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ObsidianPillButton(
                    label: 'New Task',
                    icon: LucideIcons.plus,
                    isPrimary: true,
                    compact: true,
                    onTap: () => CreateTaskBottomSheet.show(context),
                  ),
                ),
              ],
            ),
      body: RefreshIndicator(
        color: AppTheme.emerald,
        backgroundColor: AppTheme.surface,
        onRefresh: () async {
          await ref.read(tasksNotifierProvider.notifier).fetchTasks();
        },
        child: CustomScrollView(
          physics: obsidianScrollPhysics,
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1220),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isDesktop ? 28 : 18,
                      isDesktop ? 24 : 14,
                      isDesktop ? 28 : 18,
                      32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isDesktop) ...[
                          ObsidianEntrance(
                            index: 0,
                            child: EditorialSectionHeader(
                              eyebrow: 'SPRINT PIPELINE',
                              eyebrowColor: AppTheme.emerald,
                              title: 'Tasks & Deliverables',
                              countBadge: '${tasks.length}',
                              subtitle: 'Track work items, submit PR evidence, and review cohort submissions.',
                              trailing: ObsidianPillButton(
                                label: 'New Task',
                                icon: LucideIcons.plus,
                                isPrimary: true,
                                onTap: () => CreateTaskBottomSheet.show(context),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Sleek Sliding Scope Segmented Switch + Search Bar
                        ObsidianEntrance(
                          index: 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ObsidianSegmentedControl<bool>(
                                values: const [true, false],
                                selectedValue: tasksState.showOnlyMyTasks,
                                labelBuilder: (onlyMine) =>
                                    onlyMine ? 'My Tasks' : 'All Team Tasks',
                                onChanged: (onlyMine) => ref
                                    .read(tasksNotifierProvider.notifier)
                                    .toggleScope(onlyMine),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _searchController,
                                onChanged: (val) => ref
                                    .read(tasksNotifierProvider.notifier)
                                    .setSearchQuery(val),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search tasks by title, project...',
                                  prefixIcon: const Icon(
                                    LucideIcons.search,
                                    size: 16,
                                    color: AppTheme.textSecondary,
                                  ),
                                  suffixIcon: tasksState.searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(LucideIcons.x, size: 14),
                                          onPressed: () {
                                            _searchController.clear();
                                            ref
                                                .read(tasksNotifierProvider.notifier)
                                                .setSearchQuery('');
                                          },
                                        )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Borderless Capsule Status, Cadence & Priority Filter Rail
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: obsidianScrollPhysics,
                          child: Row(
                            children: [
                              ...[
                                'All',
                                'Planned',
                                'In Progress',
                                'Verification Pending',
                                'Completed',
                              ].map((filter) {
                                final isSelected = tasksState.selectedFilter == filter;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6.0),
                                  child: ChoiceChip(
                                    label: Text(filter),
                                    selected: isSelected,
                                    showCheckmark: false,
                                    onSelected: (_) => ref
                                        .read(tasksNotifierProvider.notifier)
                                        .setFilter(filter),
                                    selectedColor: Colors.white,
                                    backgroundColor: Colors.white.withAlpha(11),
                                    labelStyle: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected
                                          ? AppTheme.textInverse
                                          : AppTheme.textSecondary,
                                    ),
                                    shape: const StadiumBorder(
                                      side: BorderSide(color: Colors.transparent),
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(width: 6),
                              Container(height: 18, width: 1, color: Colors.white.withAlpha(20)),
                              const SizedBox(width: 10),
                              ...['All', 'Daily', 'Weekly', 'Monthly'].map((cadence) {
                                final isSelected =
                                    tasksState.selectedTaskType.toLowerCase() ==
                                        cadence.toLowerCase();
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6.0),
                                  child: FilterChip(
                                    label: Text(
                                      cadence == 'All' ? 'All Cadence' : cadence,
                                    ),
                                    selected: isSelected,
                                    showCheckmark: false,
                                    onSelected: (_) => ref
                                        .read(tasksNotifierProvider.notifier)
                                        .setTaskTypeFilter(cadence),
                                    selectedColor: AppTheme.cobalt.withAlpha(32),
                                    backgroundColor: Colors.white.withAlpha(11),
                                    labelStyle: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected
                                          ? AppTheme.primaryLight
                                          : AppTheme.textSecondary,
                                    ),
                                    shape: const StadiumBorder(
                                      side: BorderSide(color: Colors.transparent),
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(width: 6),
                              Container(height: 18, width: 1, color: Colors.white.withAlpha(20)),
                              const SizedBox(width: 10),
                              ...['All', 'Urgent', 'High', 'Medium', 'Low'].map((prio) {
                                final isSelected =
                                    tasksState.selectedPriority.toLowerCase() ==
                                        prio.toLowerCase();
                                Color prioColor = AppTheme.textSecondary;
                                if (prio == 'Urgent') prioColor = AppTheme.pink;
                                if (prio == 'High') prioColor = AppTheme.amber;
                                if (prio == 'Medium') prioColor = AppTheme.cobalt;
                                if (prio == 'Low') prioColor = AppTheme.emerald;

                                return Padding(
                                  padding: const EdgeInsets.only(right: 6.0),
                                  child: FilterChip(
                                    label: Text(prio == 'All' ? 'All Priority' : prio),
                                    selected: isSelected,
                                    showCheckmark: false,
                                    onSelected: (_) => ref
                                        .read(tasksNotifierProvider.notifier)
                                        .setPriorityFilter(prio),
                                    selectedColor: prioColor.withAlpha(32),
                                    backgroundColor: Colors.white.withAlpha(11),
                                    labelStyle: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected ? prioColor : AppTheme.textSecondary,
                                    ),
                                    shape: const StadiumBorder(
                                      side: BorderSide(color: Colors.transparent),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          child: tasksState.isLoading
                              ? ObsidianResponsiveGrid(
                                  key: const ValueKey('tasks-loading'),
                                  columns: isWide ? 2 : 1,
                                  children: List.generate(
                                    4,
                                    (_) => const TaskCardSkeleton(),
                                  ),
                                )
                              : tasks.isEmpty
                                  ? TactilePressCard(
                                      key: const ValueKey('tasks-empty'),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 48,
                                        horizontal: 24,
                                      ),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Icon(
                                              LucideIcons.checkSquare,
                                              size: 42,
                                              color: AppTheme.textSecondary.withAlpha(110),
                                            ),
                                            const SizedBox(height: 14),
                                            Text(
                                              tasksState.showOnlyMyTasks
                                                  ? 'No tasks assigned to you'
                                                  : 'No tasks found',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              tasksState.showOnlyMyTasks
                                                  ? 'Collaborative deliverables will appear here'
                                                  : 'Create a task or change the filter',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : ObsidianResponsiveGrid(
                                      key: ValueKey('tasks-grid-${tasksState.showOnlyMyTasks}-${tasksState.selectedFilter}-${tasks.length}'),
                                      columns: isWide ? 2 : 1,
                                      spacing: 14,
                                      runSpacing: 2,
                                      children: tasks.asMap().entries.map((entry) {
                                        final task = entry.value;
                                        return ObsidianEntrance(
                                          index: entry.key,
                                          child: TaskCard(
                                            task: task,
                                            canDirectComplete: isTeacher,
                                            onTap: () {
                                              TaskDetailBottomSheet.show(
                                                context,
                                                task: task,
                                                isTeacher: isTeacher,
                                                onStatusChange: (tId, newStatus) {
                                                  return ref
                                                      .read(tasksNotifierProvider.notifier)
                                                      .updateStatus(tId, newStatus);
                                                },
                                              );
                                            },
                                            onStatusChange: (newStatus) async {
                                              final success = await ref
                                                  .read(tasksNotifierProvider.notifier)
                                                  .updateStatus(task.id, newStatus);
                                              if (success && context.mounted) {
                                                AppToast.showSuccess(
                                                  context,
                                                  'Task status updated to $newStatus',
                                                );
                                              }
                                            },
                                          ),
                                        );
                                      }).toList(),
                                    ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
