import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:probon_app/core/theme/app_theme.dart';
import 'package:probon_app/core/widgets/obsidian_motion.dart';
import 'package:probon_app/features/projects/presentation/controllers/projects_controller.dart';
import 'package:probon_app/features/projects/presentation/widgets/create_project_bottom_sheet.dart';
import 'package:probon_app/features/projects/presentation/widgets/project_card.dart';
import 'package:probon_app/features/projects/presentation/widgets/project_card_skeleton.dart';

class ProjectsTab extends ConsumerWidget {
  const ProjectsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsState = ref.watch(projectsNotifierProvider);
    final projects = projectsState.filteredProjects;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = screenWidth >= 740;
    final isDesktop = screenWidth >= 920;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: isDesktop
          ? null
          : AppBar(
              title: const Text('Projects'),
              actions: [
                IconButton(
                  icon: const Icon(LucideIcons.compass, size: 19),
                  tooltip: 'Explore & Search Capstones',
                  onPressed: () => context.push('/explore'),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ObsidianPillButton(
                    label: 'New Project',
                    icon: LucideIcons.plus,
                    isPrimary: true,
                    compact: true,
                    onTap: () => CreateProjectBottomSheet.show(context),
                  ),
                ),
              ],
            ),
      body: RefreshIndicator(
        color: AppTheme.cobalt,
        backgroundColor: AppTheme.surface,
        onRefresh: () async {
          await ref.read(projectsNotifierProvider.notifier).fetchProjects();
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
                      isDesktop ? 24 : 16,
                      isDesktop ? 28 : 18,
                      28,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isDesktop) ...[
                          ObsidianEntrance(
                            index: 0,
                            child: EditorialSectionHeader(
                              eyebrow: 'CAPSTONE WORKSPACES',
                              eyebrowColor: AppTheme.cobalt,
                              title: 'Active Projects',
                              countBadge: '${projects.length}',
                              subtitle: 'Collaborate on repositories, track milestones, and ship sprint tasks.',
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ObsidianPillButton(
                                    label: 'Explore',
                                    icon: LucideIcons.compass,
                                    onTap: () => context.push('/explore'),
                                  ),
                                  const SizedBox(width: 10),
                                  ObsidianPillButton(
                                    label: 'New Project',
                                    icon: LucideIcons.plus,
                                    isPrimary: true,
                                    onTap: () => CreateProjectBottomSheet.show(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Sleek Sliding iOS Segmented Filter
                        ObsidianEntrance(
                          index: 1,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 340),
                            child: ObsidianSegmentedControl<String>(
                              values: const ['All', 'Active', 'Completed'],
                              selectedValue: projectsState.selectedFilter,
                              labelBuilder: (f) => f,
                              onChanged: (f) => ref
                                  .read(projectsNotifierProvider.notifier)
                                  .setFilter(f),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          child: projectsState.isLoading
                              ? ObsidianResponsiveGrid(
                                  key: const ValueKey('proj-loading'),
                                  columns: isWide ? 2 : 1,
                                  children: List.generate(
                                    4,
                                    (_) => const ProjectCardSkeleton(),
                                  ),
                                )
                              : projects.isEmpty
                                  ? TactilePressCard(
                                      key: const ValueKey('proj-empty'),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 52,
                                        horizontal: 24,
                                      ),
                                      child: Center(
                                        child: Column(
                                          children: [
                                            Icon(
                                              LucideIcons.folderX,
                                              size: 44,
                                              color: AppTheme.textSecondary.withAlpha(110),
                                            ),
                                            const SizedBox(height: 14),
                                            const Text(
                                              'No projects found',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            const Text(
                                              'Create a workspace or adjust the filter above.',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 18),
                                            ElevatedButton.icon(
                                              onPressed: () =>
                                                  CreateProjectBottomSheet.show(context),
                                              icon: const Icon(LucideIcons.plus, size: 15),
                                              label: const Text('Create First Project'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : ObsidianResponsiveGrid(
                                      key: ValueKey('proj-grid-${projectsState.selectedFilter}-${projects.length}'),
                                      columns: isWide ? 2 : 1,
                                      spacing: 16,
                                      runSpacing: 16,
                                      children: projects.asMap().entries.map((entry) {
                                        final project = entry.value;
                                        return ObsidianEntrance(
                                          index: entry.key + 1,
                                          child: ProjectCard(
                                            project: project,
                                            onTap: () => context.push('/projects/${project.id}'),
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
