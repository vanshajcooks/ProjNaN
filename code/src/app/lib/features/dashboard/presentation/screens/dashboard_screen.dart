import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:probon_app/core/theme/app_theme.dart';
import 'package:probon_app/core/widgets/obsidian_motion.dart';
import 'package:probon_app/core/widgets/projnan_logo.dart';
import 'package:probon_app/features/auth/presentation/controllers/auth_state.dart';
import 'package:probon_app/features/classes/presentation/controllers/classes_controller.dart';
import 'package:probon_app/features/dashboard/data/dashboard_progress_repository.dart';
import 'package:probon_app/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:probon_app/features/projects/presentation/controllers/projects_controller.dart';
import 'package:probon_app/features/projects/presentation/screens/projects_tab.dart';
import 'package:probon_app/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:probon_app/features/tasks/presentation/screens/tasks_tab.dart';
import 'tabs/dashboard_tab.dart';
import 'tabs/profile_tab.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final int initialTab;
  const DashboardScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late int _currentIndex;

  static const _tabBreadcrumbs = ['OVERVIEW', 'PROJECTS', 'TASKS', 'PROFILE'];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(projectsNotifierProvider.notifier).fetchProjects();
      ref.read(tasksNotifierProvider.notifier).fetchTasks();
      ref.read(classesNotifierProvider.notifier).fetchClassesAndTeams();
      ref.read(dashboardProgressProvider.notifier).fetchDashboard();
    });
  }

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() {
        _currentIndex = widget.initialTab.clamp(0, 3);
      });
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = screenWidth >= 920;

    final tabs = [
      DashboardTab(key: const ValueKey('tab-0'), onNavigateToTab: _onTabTapped),
      const ProjectsTab(key: ValueKey('tab-1')),
      const TasksTab(key: ValueKey('tab-2')),
      const ProfileTab(key: ValueKey('tab-3')),
    ];

    final animatedBody = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey('active-tab-$_currentIndex'),
        child: tabs[_currentIndex],
      ),
    );

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppTheme.background,
        body: Row(
          children: [
            _ObsidianSidebar(
              currentIndex: _currentIndex,
              onSelectTab: _onTabTapped,
            ),
            Expanded(
              child: ObsidianCanvas(
                child: Column(
                  children: [
                    _DesktopTopBar(
                      sectionName: _tabBreadcrumbs[_currentIndex],
                      onProfileTap: () => _onTabTapped(3),
                    ),
                    Expanded(child: animatedBody),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ObsidianCanvas(child: animatedBody),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xCC121520),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withAlpha(22),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(140),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: NavigationBar(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: _onTabTapped,
                  backgroundColor: Colors.transparent,
                  indicatorColor: Colors.white.withAlpha(20),
                  indicatorShape: const StadiumBorder(),
                  elevation: 0,
                  height: 60,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(LucideIcons.layoutDashboard, size: 19, color: AppTheme.textMuted),
                      selectedIcon: Icon(LucideIcons.layoutDashboard, size: 19, color: Colors.white),
                      label: 'Overview',
                    ),
                    NavigationDestination(
                      icon: Icon(LucideIcons.folder, size: 19, color: AppTheme.textMuted),
                      selectedIcon: Icon(LucideIcons.folder, size: 19, color: Colors.white),
                      label: 'Projects',
                    ),
                    NavigationDestination(
                      icon: Icon(LucideIcons.checkSquare, size: 19, color: AppTheme.textMuted),
                      selectedIcon: Icon(LucideIcons.checkSquare, size: 19, color: Colors.white),
                      label: 'Tasks',
                    ),
                    NavigationDestination(
                      icon: Icon(LucideIcons.user, size: 19, color: AppTheme.textMuted),
                      selectedIcon: Icon(LucideIcons.user, size: 19, color: Colors.white),
                      label: 'Profile',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ObsidianSidebar extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  const _ObsidianSidebar({
    required this.currentIndex,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    final projects = ref.watch(projectsNotifierProvider).projects;
    int unreadCount = 0;
    try {
      unreadCount = ref.watch(notificationsNotifierProvider).unreadCount;
    } catch (_) {}

    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(right: BorderSide(color: AppTheme.borderSubtle, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: ProjNanLogo(fontSize: 22, showSubtitle: true),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: [
                const _SidebarGroupTitle('WORKSPACE'),
                _SidebarNavItem(
                  icon: LucideIcons.layoutDashboard,
                  label: 'Overview',
                  isActive: currentIndex == 0,
                  accentColor: Colors.white,
                  onTap: () => onSelectTab(0),
                ),
                _SidebarNavItem(
                  icon: LucideIcons.folderKanban,
                  label: 'Projects',
                  isActive: currentIndex == 1,
                  accentColor: AppTheme.cobalt,
                  onTap: () => onSelectTab(1),
                ),
                _SidebarNavItem(
                  icon: LucideIcons.checkSquare,
                  label: 'Tasks',
                  isActive: currentIndex == 2,
                  accentColor: AppTheme.emerald,
                  onTap: () => onSelectTab(2),
                ),
                const SizedBox(height: 16),
                const _SidebarGroupTitle('MODULES'),
                _SidebarNavItem(
                  icon: LucideIcons.swords,
                  label: 'Weekly Arena',
                  accentColor: AppTheme.amber,
                  onTap: () => context.push('/arena'),
                ),
                _SidebarNavItem(
                  icon: LucideIcons.compass,
                  label: 'Explore',
                  accentColor: AppTheme.cobalt,
                  onTap: () => context.push('/explore'),
                ),
                _SidebarNavItem(
                  icon: LucideIcons.messageSquare,
                  label: 'Team Chat',
                  accentColor: AppTheme.violet,
                  onTap: () => context.push('/chat'),
                ),
                _SidebarNavItem(
                  icon: LucideIcons.bell,
                  label: 'Notifications',
                  accentColor: AppTheme.pink,
                  badgeCount: unreadCount,
                  onTap: () => context.push('/notifications'),
                ),
                _SidebarNavItem(
                  icon: LucideIcons.user,
                  label: 'Profile',
                  isActive: currentIndex == 3,
                  accentColor: AppTheme.pink,
                  onTap: () => onSelectTab(3),
                ),
                if (projects.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _SidebarGroupTitle('PROJECTS (${projects.length})'),
                  ...projects.take(5).map((p) {
                    final initials = p.name
                        .trim()
                        .split(RegExp(r'\s+'))
                        .where((s) => s.isNotEmpty)
                        .take(2)
                        .map((s) => s[0].toUpperCase())
                        .join();
                    return _SidebarProjectItem(
                      initials: initials.isEmpty ? 'PR' : initials,
                      name: p.name,
                      onTap: () => context.push('/projects/${p.id}'),
                    );
                  }),
                ],
              ],
            ),
          ),
          const Divider(height: 20),
          InkWell(
            onTap: () => onSelectTab(3),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.darkHero,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Text(
                      (user?.avatar?.isNotEmpty == true
                              ? user!.avatar!
                              : (user?.name.isNotEmpty == true ? user!.name[0] : 'U'))
                          .toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'ProjNaN User',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          '${user?.xp ?? 0} XP · ${(user?.role ?? 'student').toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppTheme.textMuted,
                            fontFamily: AppTheme.monoFont,
                          ),
                        ),
                      ],
                    ),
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

class _SidebarGroupTitle extends StatelessWidget {
  final String title;
  const _SidebarGroupTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: AppTheme.textMuted,
          fontFamily: AppTheme.monoFont,
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color accentColor;
  final int badgeCount;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.label,
    this.isActive = false,
    required this.accentColor,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isActive;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: const Cubic(0.22, 1.0, 0.36, 1.0),
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9.5),
          decoration: BoxDecoration(
            color: active
                ? Colors.white.withAlpha(16)
                : (_hovered ? Colors.white.withAlpha(8) : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: active || _hovered ? widget.accentColor : AppTheme.textSecondary,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? Colors.white : AppTheme.textSecondary,
                  ),
                ),
              ),
              if (widget.badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.pink,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${widget.badgeCount}',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      fontFamily: AppTheme.monoFont,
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

class _SidebarProjectItem extends StatefulWidget {
  final String initials;
  final String name;
  final VoidCallback onTap;

  const _SidebarProjectItem({
    required this.initials,
    required this.name,
    required this.onTap,
  });

  @override
  State<_SidebarProjectItem> createState() => _SidebarProjectItemState();
}

class _SidebarProjectItemState extends State<_SidebarProjectItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered ? AppTheme.surfaceSubtle : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  widget.initials,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textSecondary,
                    fontFamily: AppTheme.monoFont,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: _hovered ? AppTheme.textPrimary : AppTheme.textSecondary,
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

class _DesktopTopBar extends ConsumerWidget {
  final String sectionName;
  final VoidCallback onProfileTap;

  const _DesktopTopBar({
    required this.sectionName,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    int unread = 0;
    try {
      unread = ref.watch(notificationsNotifierProvider).unreadCount;
    } catch (_) {}

    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Color(0xD810121A),
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle, width: 1)),
      ),
      child: Row(
        children: [
          Row(
            children: [
              const Text(
                'PROJNAN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMuted,
                  fontFamily: AppTheme.monoFont,
                  letterSpacing: 1.0,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '/',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.borderStrong,
                    fontFamily: AppTheme.monoFont,
                  ),
                ),
              ),
              Text(
                sectionName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  fontFamily: AppTheme.monoFont,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const Spacer(),
          _TopbarIconButton(
            icon: LucideIcons.compass,
            tooltip: 'Explore Capstones',
            onTap: () => context.push('/explore'),
          ),
          const SizedBox(width: 8),
          _TopbarIconButton(
            icon: LucideIcons.messageSquare,
            tooltip: 'Team Chat',
            onTap: () => context.push('/chat'),
          ),
          const SizedBox(width: 8),
          Stack(
            clipBehavior: Clip.none,
            children: [
              _TopbarIconButton(
                icon: LucideIcons.bell,
                tooltip: 'Notifications',
                onTap: () => context.push('/notifications'),
              ),
              if (unread > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.pink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.darkHero,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                (user?.avatar?.isNotEmpty == true
                        ? user!.avatar!
                        : (user?.name.isNotEmpty == true ? user!.name[0] : 'U'))
                    .toUpperCase(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopbarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TopbarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.border),
          ),
          child: Icon(icon, size: 15, color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}
