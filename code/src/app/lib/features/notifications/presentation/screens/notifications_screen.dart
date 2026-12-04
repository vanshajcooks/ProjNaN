import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../controllers/notifications_controller.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'task_verification':
        return LucideIcons.shieldCheck;
      case 'milestone':
        return LucideIcons.flag;
      case 'chat':
        return LucideIcons.messageSquare;
      case 'achievement':
        return LucideIcons.trophy;
      default:
        return LucideIcons.bell;
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'task_verification':
        return AppTheme.emerald;
      case 'milestone':
        return AppTheme.amber;
      case 'chat':
        return AppTheme.cobalt;
      case 'achievement':
        return AppTheme.pink;
      default:
        return AppTheme.cobalt;
    }
  }

  void _navigateFromNotification(
    BuildContext context,
    String type,
    Map<String, dynamic>? metadata,
  ) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;

    final rawProjId = metadata?['projectId'] ?? metadata?['project_id'];
    final projectId = rawProjId != null
        ? int.tryParse(rawProjId.toString())
        : null;

    if (projectId != null) {
      if (type.toLowerCase() == 'chat') {
        router.push('/projects/$projectId/chat');
      } else {
        router.push('/projects/$projectId');
      }
      return;
    }

    if (type.toLowerCase().contains('task')) {
      router.go('/tasks');
    } else if (type.toLowerCase() == 'achievement') {
      router.push('/arena');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsNotifierProvider);
    final notifications = state.filteredNotifications;
    bool isTeacher = false;
    try {
      isTeacher = ref.watch(authNotifierProvider).user?.isTeacher ?? false;
    } catch (_) {}

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (isTeacher)
            IconButton(
              tooltip: 'Run Deadlines & Activity Checks',
              icon: const Icon(LucideIcons.scanSearch, size: 19),
              onPressed: () async {
                final count = await ref
                    .read(notificationsNotifierProvider.notifier)
                    .runAutomatedChecks();
                if (context.mounted) {
                  if (count != null) {
                    AppToast.showSuccess(
                      context,
                      'Checks completed ($count new alerts generated).',
                    );
                  } else {
                    AppToast.showError(context, 'Failed to run checks.');
                  }
                }
              },
            ),
          if (state.unreadCount > 0)
            TextButton.icon(
              onPressed: () async {
                final success = await ref
                    .read(notificationsNotifierProvider.notifier)
                    .markAllAsRead();
                if (success && context.mounted) {
                  AppToast.showSuccess(
                    context,
                    'All notifications marked as read.',
                  );
                }
              },
              icon: const Icon(LucideIcons.checkCheck, size: 16),
              label: const Text(
                'Mark all read',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
      body: ObsidianCanvas(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                    vertical: 12.0,
                  ),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: !state.unreadOnly,
                        showCheckmark: false,
                        onSelected: (_) => ref
                            .read(notificationsNotifierProvider.notifier)
                            .toggleUnreadFilter(false),
                        selectedColor: Colors.white,
                        backgroundColor: AppTheme.surfaceSubtle,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: !state.unreadOnly ? FontWeight.bold : FontWeight.normal,
                          color: !state.unreadOnly
                              ? AppTheme.textInverse
                              : AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('Unread (${state.unreadCount})'),
                        selected: state.unreadOnly,
                        showCheckmark: false,
                        onSelected: (_) => ref
                            .read(notificationsNotifierProvider.notifier)
                            .toggleUnreadFilter(true),
                        selectedColor: Colors.white,
                        backgroundColor: AppTheme.surfaceSubtle,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: state.unreadOnly ? FontWeight.bold : FontWeight.normal,
                          color: state.unreadOnly
                              ? AppTheme.textInverse
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => ref
                        .read(notificationsNotifierProvider.notifier)
                        .fetchNotifications(),
                    child: state.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : notifications.isEmpty
                            ? ListView(
                                children: [
                                  const SizedBox(height: 100),
                                  Center(
                                    child: Column(
                                      children: [
                                        Icon(
                                          LucideIcons.bellOff,
                                          size: 46,
                                          color: AppTheme.textSecondary.withAlpha(110),
                                        ),
                                        const SizedBox(height: 14),
                                        const Text(
                                          'No notifications',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Updates on your projects and tasks appear here',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 6,
                                ),
                                itemCount: notifications.length,
                                itemBuilder: (context, index) {
                                  final notif = notifications[index];
                                  final icon = _getTypeIcon(notif.type);
                                  final color = _getTypeColor(notif.type);

                                  return ObsidianEntrance(
                                    index: index,
                                    child: Dismissible(
                                      key: Key('notif-${notif.id}'),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(right: 20),
                                        decoration: BoxDecoration(
                                          color: AppTheme.error,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          LucideIcons.trash2,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      onDismissed: (_) {
                                        ref
                                            .read(notificationsNotifierProvider.notifier)
                                            .deleteNotification(notif.id);
                                      },
                                      child: TactilePressCard(
                                        margin: const EdgeInsets.only(bottom: 10),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        accentColor: notif.isRead ? null : color,
                                        backgroundColor: notif.isRead
                                            ? AppTheme.surface
                                            : AppTheme.surfaceSubtle,
                                        onTap: () {
                                          if (!notif.isRead) {
                                            ref
                                                .read(notificationsNotifierProvider.notifier)
                                                .markAsRead(notif.id);
                                          }
                                          _navigateFromNotification(
                                            context,
                                            notif.type,
                                            notif.metadata,
                                          );
                                        },
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: color.withAlpha(24),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: color.withAlpha(65),
                                                ),
                                              ),
                                              child: Icon(icon, color: color, size: 18),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    notif.title,
                                                    style: TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight: notif.isRead
                                                          ? FontWeight.w500
                                                          : FontWeight.w700,
                                                      color: AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    notif.message,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppTheme.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (!notif.isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: AppTheme.cobalt,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
