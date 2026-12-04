import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../../projects/presentation/controllers/projects_controller.dart';
import '../../data/models/chat_message_model.dart';
import '../controllers/chat_controller.dart';

class ProjectChatScreen extends ConsumerStatefulWidget {
  final int? projectId;
  final String? projectName;

  const ProjectChatScreen({
    super.key,
    this.projectId,
    this.projectName,
  });

  @override
  ConsumerState<ProjectChatScreen> createState() => _ProjectChatScreenState();
}

class _ProjectChatScreenState extends ConsumerState<ProjectChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  int? _activeProjectId;
  String? _activeProjectName;

  @override
  void initState() {
    super.initState();
    _activeProjectId = widget.projectId;
    _activeProjectName = widget.projectName;

    if (_activeProjectId == null) {
      Future.microtask(() async {
        final projNotifier = ref.read(projectsNotifierProvider.notifier);
        if (ref.read(projectsNotifierProvider).projects.isEmpty) {
          await projNotifier.fetchProjects();
        }
        if (!mounted) return;
        final projects = ref.read(projectsNotifierProvider).projects;
        if (projects.isNotEmpty) {
          setState(() {
            _activeProjectId = projects.first.id;
            _activeProjectName = projects.first.name;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _handleSendMessage() async {
    final pid = _activeProjectId;
    final text = _messageController.text.trim();
    if (pid == null || text.isEmpty) return;

    _messageController.clear();
    final success = await ref
        .read(projectChatNotifierProvider(pid).notifier)
        .sendMessage(text);

    if (mounted) {
      if (success) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      } else {
        AppToast.showError(context, 'Failed to deliver message.');
      }
    }
  }

  Future<void> _showCreateChannelDialog(int pid) async {
    final nameController = TextEditingController();
    String selectedIcon = '#';
    const icons = ['#', '</>', 'AI', 'UI', 'QA', 'LOG', 'OPS'];

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppTheme.border),
          ),
          title: const Text('New Channel'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Channel Name *',
                  hintText: 'e.g. architecture',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Channel Tag',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: icons.map((ic) {
                  final sel = selectedIcon == ic;
                  return ChoiceChip(
                    label: Text(ic),
                    selected: sel,
                    showCheckmark: false,
                    selectedColor: Colors.white,
                    backgroundColor: AppTheme.surface,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: sel ? AppTheme.textInverse : AppTheme.textSecondary,
                    ),
                    onSelected: (_) => setDialogState(() => selectedIcon = ic),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final ok = await ref
                    .read(projectChatNotifierProvider(pid).notifier)
                    .createChannel(name, icon: selectedIcon);
                if (ctx.mounted) Navigator.of(ctx).pop(ok);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();

    if (created == true && mounted) {
      AppToast.showSuccess(context, 'Channel created!');
    }
  }

  Future<void> _confirmDeleteMessage(int pid, ChatMessageModel msg) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text('Delete Message?'),
        content: Text(
          msg.message,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = await ref
          .read(projectChatNotifierProvider(pid).notifier)
          .deleteMessage(msg.id);
      if (mounted && !ok) {
        AppToast.showError(context, 'Could not delete message.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pid = _activeProjectId;

    if (pid == null) {
      final projectsState = ref.watch(projectsNotifierProvider);
      return Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(title: const Text('Team Chat')),
        body: ObsidianCanvas(
          child: projectsState.isLoading
              ? const Center(child: CircularProgressIndicator())
              : projectsState.projects.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Join or create a project first to open team chat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: projectsState.projects.length,
                      itemBuilder: (context, idx) {
                        final p = projectsState.projects[idx];
                        return TactilePressCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          accentColor: AppTheme.cobalt,
                          onTap: () {
                            setState(() {
                              _activeProjectId = p.id;
                              _activeProjectName = p.name;
                            });
                          },
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.messageSquare,
                                color: AppTheme.cobalt,
                                size: 18,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      p.teamName ?? p.className ?? 'Project',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(LucideIcons.chevronRight, size: 16),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      );
    }

    final chatState = ref.watch(projectChatNotifierProvider(pid));
    final activeChannel = chatState.activeChannel;
    int? currentUserId;
    bool isTeacher = false;
    try {
      final user = ref.watch(authNotifierProvider).user;
      currentUserId = user?.id;
      isTeacher = user?.isTeacher ?? false;
    } catch (_) {}

    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    activeChannel != null ? '# ${activeChannel.name}' : 'Team Chat',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ObsidianStatusBadge(
                  label: chatState.isLiveConnected ? 'LIVE' : 'SYNC',
                  color: chatState.isLiveConnected ? AppTheme.emerald : AppTheme.amber,
                  showDot: true,
                ),
              ],
            ),
            if (_activeProjectName != null)
              Text(
                _activeProjectName!,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.plusCircle, size: 19),
            tooltip: 'New Channel',
            onPressed: () => _showCreateChannelDialog(pid),
          ),
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            tooltip: 'Refresh Chat',
            onPressed: () => ref
                .read(projectChatNotifierProvider(pid).notifier)
                .loadChannelsAndMessages(),
          ),
        ],
      ),
      body: ObsidianCanvas(
        child: Row(
          children: [
            // Wide viewport Channel Rail
            if (isWide && chatState.channels.isNotEmpty)
              Container(
                width: 224,
                decoration: const BoxDecoration(
                  color: AppTheme.surface,
                  border: Border(
                    right: BorderSide(color: AppTheme.borderSubtle, width: 1),
                  ),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'CHANNELS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                            fontFamily: AppTheme.monoFont,
                            letterSpacing: 1.1,
                          ),
                        ),
                        InkWell(
                          onTap: () => _showCreateChannelDialog(pid),
                          borderRadius: BorderRadius.circular(5),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              LucideIcons.plus,
                              size: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemCount: chatState.channels.length,
                        itemBuilder: (context, index) {
                          final ch = chatState.channels[index];
                          final isSelected = activeChannel?.id == ch.id;
                          return InkWell(
                            onTap: () => ref
                                .read(projectChatNotifierProvider(pid).notifier)
                                .selectChannel(ch),
                            borderRadius: BorderRadius.circular(7),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.surfaceHover
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: isSelected
                                      ? AppTheme.border
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                '# ${ch.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

            // Message Timeline & Composer
            Expanded(
              child: Column(
                children: [
                  if (!isWide && chatState.channels.isNotEmpty)
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: const BoxDecoration(
                        color: AppTheme.surface,
                        border: Border(bottom: BorderSide(color: AppTheme.border)),
                      ),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: chatState.channels.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final ch = chatState.channels[index];
                          final isSelected = activeChannel?.id == ch.id;
                          return ChoiceChip(
                            label: Text('# ${ch.name}'),
                            selected: isSelected,
                            showCheckmark: false,
                            selectedColor: Colors.white,
                            backgroundColor: AppTheme.surfaceSubtle,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected
                                  ? AppTheme.textInverse
                                  : AppTheme.textSecondary,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7),
                              side: BorderSide(
                                color: isSelected ? Colors.white : AppTheme.border,
                              ),
                            ),
                            onSelected: (_) {
                              ref
                                  .read(projectChatNotifierProvider(pid).notifier)
                                  .selectChannel(ch);
                            },
                          );
                        },
                      ),
                    ),

                  Expanded(
                    child: chatState.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : chatState.messages.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      LucideIcons.messagesSquare,
                                      size: 44,
                                      color: AppTheme.textSecondary.withAlpha(110),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No messages in #${activeChannel?.name ?? 'channel'} yet',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Start the collaboration by sending the first message!',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(18),
                                itemCount: chatState.messages.length,
                                itemBuilder: (context, index) {
                                  final msg = chatState.messages[index];
                                  final isOwn =
                                      currentUserId != null && msg.senderId == currentUserId;
                                  final canDelete = isOwn || isTeacher;

                                  return ObsidianEntrance(
                                    index: index < 8 ? index : 4,
                                    duration: const Duration(milliseconds: 220),
                                    child: GestureDetector(
                                      onLongPress: canDelete
                                          ? () => _confirmDeleteMessage(pid, msg)
                                          : null,
                                      child: Padding(
                                        padding: const EdgeInsets.only(bottom: 12.0),
                                        child: Row(
                                          mainAxisAlignment: isOwn
                                              ? MainAxisAlignment.end
                                              : MainAxisAlignment.start,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (!isOwn) ...[
                                              Container(
                                                width: 32,
                                                height: 32,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: AppTheme.cobalt.withAlpha(28),
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: AppTheme.cobalt.withAlpha(70),
                                                  ),
                                                ),
                                                child: Text(
                                                  (msg.senderAvatar != null &&
                                                          msg.senderAvatar!.isNotEmpty)
                                                      ? msg.senderAvatar!
                                                      : (msg.senderName.isNotEmpty
                                                          ? msg.senderName[0].toUpperCase()
                                                          : 'U'),
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppTheme.cobalt,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                            ],
                                            Flexible(
                                              child: Column(
                                                crossAxisAlignment: isOwn
                                                    ? CrossAxisAlignment.end
                                                    : CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        isOwn ? 'You' : msg.senderName,
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w700,
                                                          color: AppTheme.textPrimary,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                        msg.displayTime,
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          color: AppTheme.textMuted,
                                                          fontFamily: AppTheme.monoFont,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 13,
                                                      vertical: 9,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: isOwn
                                                          ? AppTheme.cobalt
                                                          : AppTheme.surface,
                                                      borderRadius: BorderRadius.circular(10),
                                                      border: Border.all(
                                                        color: isOwn
                                                            ? AppTheme.cobalt
                                                            : AppTheme.border,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      msg.message,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: isOwn
                                                            ? Colors.white
                                                            : AppTheme.textPrimary,
                                                        height: 1.4,
                                                      ),
                                                    ),
                                                  ),
                                                ],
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

                  // Composer Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: const BoxDecoration(
                      color: AppTheme.surface,
                      border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
                    ),
                    child: SafeArea(
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    'Message #${activeChannel?.name ?? 'channel'}...',
                                filled: true,
                                fillColor: AppTheme.surfaceSubtle,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                              onSubmitted: (_) => _handleSendMessage(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(44, 42),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            onPressed: chatState.isSending ? null : _handleSendMessage,
                            child: chatState.isSending
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.textInverse,
                                    ),
                                  )
                                : const Icon(LucideIcons.send, size: 16),
                          ),
                        ],
                      ),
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
