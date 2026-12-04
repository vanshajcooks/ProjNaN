import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../data/models/project_model.dart';
import '../controllers/projects_controller.dart';
import '../widgets/project_card.dart';

class ExploreProjectsScreen extends ConsumerStatefulWidget {
  const ExploreProjectsScreen({super.key});

  @override
  ConsumerState<ExploreProjectsScreen> createState() =>
      _ExploreProjectsScreenState();
}

class _ExploreProjectsScreenState extends ConsumerState<ExploreProjectsScreen> {
  final _searchController = TextEditingController();
  List<ProjectModel> _allProjects = [];
  bool _isLoading = true;
  String _selectedTag = 'All';
  String _selectedStatus = 'All';

  final List<String> _tags = ['All', 'AI', 'Flutter', 'Cloud', 'Node.js', 'Web'];
  final List<String> _statuses = ['All', 'Active', 'Completed'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _fetchProjects());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchProjects() async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(projectsRepositoryProvider);
      final list = await repo.searchProjects();
      if (mounted) {
        setState(() {
          _allProjects = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<ProjectModel> get _filteredProjects {
    final query = _searchController.text.trim().toLowerCase();

    return _allProjects.where((p) {
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          (p.description?.toLowerCase().contains(query) ?? false) ||
          p.tags.any((t) => t.toLowerCase().contains(query));

      final matchesStatus = _selectedStatus == 'All' ||
          (_selectedStatus == 'Active' && !p.isCompleted) ||
          (_selectedStatus == 'Completed' && p.isCompleted);

      final matchesTag = _selectedTag == 'All' ||
          p.tags.any((t) => t.toLowerCase() == _selectedTag.toLowerCase());

      return matchesQuery && matchesStatus && matchesTag;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProjects;
    final isWide = MediaQuery.sizeOf(context).width >= 740;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Explore Capstones'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            tooltip: 'Refresh',
            onPressed: _fetchProjects,
          ),
        ],
      ),
      body: ObsidianCanvas(
        child: RefreshIndicator(
          color: AppTheme.cobalt,
          backgroundColor: AppTheme.surface,
          onRefresh: _fetchProjects,
          child: CustomScrollView(
            physics: obsidianScrollPhysics,
            slivers: [
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1220),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isWide ? 28 : 18,
                        18,
                        isWide ? 28 : 18,
                        32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ObsidianEntrance(
                            index: 0,
                            child: EditorialSectionHeader(
                              eyebrow: 'COHORT DIRECTORY',
                              eyebrowColor: AppTheme.cobalt,
                              title: 'Discover Capstones',
                              countBadge: '${filtered.length} Capstone Projects',
                              subtitle: 'Browse peer architectures, repositories, and deliverables.',
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Search Bar
                          TextField(
                            controller: _searchController,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search by title, description or tag...',
                              prefixIcon: const Icon(LucideIcons.search, size: 17),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(LucideIcons.x, size: 16),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),

                          // Tech Tag & Status Row
                          Row(
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: _tags.map((tag) {
                                      final isSelected = _selectedTag == tag;
                                        return Padding(
                                          padding: const EdgeInsets.only(right: 8.0),
                                          child: FilterChip(
                                            label: Text(tag),
                                            selected: isSelected,
                                            showCheckmark: false,
                                            selectedColor: Colors.white,
                                            backgroundColor: Colors.white.withAlpha(11),
                                            labelStyle: TextStyle(
                                              fontSize: 12,
                                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                              color: isSelected
                                                  ? AppTheme.textInverse
                                                  : AppTheme.textSecondary,
                                            ),
                                            shape: const StadiumBorder(
                                              side: BorderSide(color: Colors.transparent),
                                            ),
                                            onSelected: (_) {
                                              setState(() => _selectedTag = tag);
                                            },
                                          ),
                                        );
                                    }).toList(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                children: _statuses.map((status) {
                                  final isSel = _selectedStatus == status;
                                  return InkWell(
                                    onTap: () => setState(() => _selectedStatus = status),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                          color: isSel ? AppTheme.cobalt : AppTheme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: _isLoading
                                ? const Center(
                                    key: ValueKey('explore-loading'),
                                    child: Padding(
                                      padding: EdgeInsets.all(48),
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                : filtered.isEmpty
                                    ? TactilePressCard(
                                        key: const ValueKey('explore-empty'),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 48,
                                          horizontal: 24,
                                        ),
                                        child: Center(
                                          child: Column(
                                            children: [
                                              Icon(
                                                LucideIcons.folderSearch,
                                                size: 44,
                                                color: AppTheme.textSecondary.withAlpha(110),
                                              ),
                                              const SizedBox(height: 14),
                                              const Text(
                                                'No matching capstone projects',
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              const Text(
                                                'Try adjusting your search keywords or active filters',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: AppTheme.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : ObsidianResponsiveGrid(
                                        key: ValueKey('explore-grid-${filtered.length}-$_selectedTag-$_selectedStatus'),
                                        columns: isWide ? 2 : 1,
                                        spacing: 16,
                                        runSpacing: 16,
                                        children: filtered.asMap().entries.map((entry) {
                                          final project = entry.value;
                                          return ObsidianEntrance(
                                            index: entry.key,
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
      ),
    );
  }
}
