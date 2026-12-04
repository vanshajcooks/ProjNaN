import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../controllers/classes_controller.dart';

class TeamDetailSheet extends ConsumerStatefulWidget {
  final int teamId;
  final int? classId;
  final VoidCallback? onChanged;

  const TeamDetailSheet({
    super.key,
    required this.teamId,
    this.classId,
    this.onChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required int teamId,
    int? classId,
    VoidCallback? onChanged,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => TeamDetailSheet(
        teamId: teamId,
        classId: classId,
        onChanged: onChanged,
      ),
    );
  }

  @override
  ConsumerState<TeamDetailSheet> createState() => _TeamDetailSheetState();
}

class _TeamDetailSheetState extends ConsumerState<TeamDetailSheet> {
  final _searchController = TextEditingController();
  Map<String, dynamic>? _teamData;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _searchResults = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _loadTeam();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTeam() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(classesRepositoryProvider).getTeamById(widget.teamId);
      if (mounted) {
        setState(() {
          _teamData = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _searching = true);
    try {
      final results = await ref.read(classesRepositoryProvider).searchUsers(
            query: query,
            role: 'student',
            classId: widget.classId,
          );
      if (mounted) {
        setState(() {
          _searchResults = results;
          _searching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _notifyParentRefresh() {
    ref.read(classesNotifierProvider.notifier).fetchClassesAndTeams();
    if (widget.classId != null) {
      ref.read(classRosterNotifierProvider(widget.classId!).notifier).fetchRoster();
    }
    widget.onChanged?.call();
  }

  Future<void> _addMember(int userId, String name) async {
    try {
      await ref.read(classesRepositoryProvider).addTeamMember(widget.teamId, userId);
      _searchController.clear();
      setState(() => _searchResults = []);
      await _loadTeam();
      _notifyParentRefresh();
      if (mounted) AppToast.showSuccess(context, '$name added to team');
    } catch (e) {
      if (mounted) AppToast.showError(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _removeMember(int userId, String name) async {
    try {
      await ref.read(classesRepositoryProvider).removeTeamMember(widget.teamId, userId);
      await _loadTeam();
      _notifyParentRefresh();
      if (mounted) AppToast.showSuccess(context, '$name removed from team');
    } catch (e) {
      if (mounted) AppToast.showError(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _joinTeam() async {
    final ok = await ref.read(classesNotifierProvider.notifier).joinTeam(widget.teamId);
    if (ok) {
      await _loadTeam();
      _notifyParentRefresh();
      if (mounted) AppToast.showSuccess(context, 'Joined team!');
    } else if (mounted) {
      AppToast.showError(context, ref.read(classesNotifierProvider).errorMessage ?? 'Failed to join team');
    }
  }

  Future<void> _leaveTeam() async {
    final ok = await ref.read(classesNotifierProvider.notifier).leaveTeam(widget.teamId);
    if (ok) {
      _notifyParentRefresh();
      if (mounted) {
        Navigator.of(context).pop();
        AppToast.showSuccess(context, 'Left team');
      }
    } else if (mounted) {
      AppToast.showError(context, ref.read(classesNotifierProvider).errorMessage ?? 'Failed to leave team');
    }
  }

  Future<void> _deleteTeam() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Delete Team?'),
        content: const Text('This will permanently delete the team and its projects.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.pink, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final ok = await ref.read(classesNotifierProvider.notifier).deleteTeam(widget.teamId);
      if (ok && mounted) {
        _notifyParentRefresh();
        Navigator.of(context).pop();
        AppToast.showSuccess(context, 'Team deleted');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    if (_loading) {
      return const SizedBox(
        height: 260,
        child: Center(child: CircularProgressIndicator(color: AppTheme.cobalt)),
      );
    }

    if (_error != null || _teamData == null) {
      return SizedBox(
        height: 240,
        child: Center(
          child: Text(_error ?? 'Team not found', style: const TextStyle(color: AppTheme.textSecondary)),
        ),
      );
    }

    final members = (_teamData!['members'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
    final leaderId = _teamData!['leader_id'];
    final isTeacherOrLeader = (user?.isTeacher ?? false) || (leaderId != null && leaderId == user?.id);
    final isMember = members.any((m) => m['id'] == user?.id);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _teamData!['name']?.toString() ?? 'Team',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_teamData!['class_name'] ?? 'Class'} · Leader: ${_teamData!['leader_name'] ?? 'Unassigned'}',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (isTeacherOrLeader)
                      IconButton(
                        icon: const Icon(LucideIcons.trash2, size: 18, color: AppTheme.pink),
                        tooltip: 'Delete Team',
                        onPressed: _deleteTeam,
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                if (user != null && !user.isTeacher) ...[
                  if (!isMember)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _joinTeam,
                        icon: const Icon(LucideIcons.userPlus, size: 16),
                        label: const Text('Join Team'),
                      ),
                    )
                  else if (leaderId != user.id)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _leaveTeam,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.pink,
                          side: const BorderSide(color: AppTheme.pink),
                        ),
                        icon: const Icon(LucideIcons.logOut, size: 15),
                        label: const Text('Leave Team'),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],

                if (isTeacherOrLeader) ...[
                  TextField(
                    controller: _searchController,
                    onChanged: _searchUsers,
                    style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Add Student to Team',
                      hintText: 'Search student by name or @username...',
                      prefixIcon: const Icon(LucideIcons.search, size: 16),
                      suffixIcon: _searching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                            )
                          : null,
                    ),
                  ),
                  if (_searchResults.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        children: _searchResults.take(5).map((u) {
                          final already = members.any((m) => m['id'] == u['id']);
                          return ListTile(
                            dense: true,
                            title: Text(u['name']?.toString() ?? '', style: const TextStyle(fontSize: 13)),
                            subtitle: Text('@${u['username'] ?? ''}', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                            trailing: already
                                ? const Text('Added', style: TextStyle(fontSize: 11, color: AppTheme.emerald))
                                : TextButton(
                                    onPressed: () => _addMember(u['id'] as int, u['name']?.toString() ?? 'Member'),
                                    child: const Text('+ Add'),
                                  ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],

                Text(
                  'TEAM MEMBERS (${members.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                    fontFamily: 'monospace',
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 10),
                if (members.isEmpty)
                  const Text('No members yet.', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary))
                else
                  ...members.map((m) {
                    final isLeader = leaderId != null && m['id'] == leaderId;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppTheme.cobalt.withAlpha(35),
                            child: Text(
                              (m['avatar']?.toString() ?? m['name']?.toString().substring(0, 1) ?? 'U').toUpperCase(),
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m['name']?.toString() ?? '',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                                ),
                                Text(
                                  '${(m['team_role'] ?? 'member').toString().toUpperCase()} · ${m['xp'] ?? 0} XP',
                                  style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary, fontFamily: 'monospace'),
                                ),
                              ],
                            ),
                          ),
                          if (isTeacherOrLeader && !isLeader)
                            IconButton(
                              icon: const Icon(LucideIcons.userMinus, size: 15, color: AppTheme.pink),
                              tooltip: 'Remove member',
                              onPressed: () => _removeMember(m['id'] as int, m['name']?.toString() ?? 'Member'),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
