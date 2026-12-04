import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:probon_app/core/theme/app_theme.dart';
import 'package:probon_app/core/utils/app_notifications.dart';
import 'package:probon_app/core/utils/validators.dart';
import 'package:probon_app/core/widgets/obsidian_motion.dart';
import 'package:probon_app/core/widgets/projnan_logo.dart';
import 'package:probon_app/features/auth/presentation/controllers/auth_state.dart';
import 'package:probon_app/features/classes/presentation/controllers/classes_controller.dart';
import 'package:probon_app/features/gamification/presentation/controllers/gamification_controller.dart';
import 'package:probon_app/features/projects/presentation/controllers/projects_controller.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key});

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  final _githubController = TextEditingController();
  final _bioController = TextEditingController();
  String? _seededForUserKey;
  bool _savingProfile = false;

  @override
  void dispose() {
    _githubController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _syncControllersFromUser(dynamic user) {
    if (user == null) return;
    final key = '${user.id}:${user.githubUsername ?? ''}:${user.bio ?? ''}';
    if (_seededForUserKey != key) {
      _seededForUserKey = key;
      _githubController.text = user.githubUsername ?? '';
      _bioController.text = user.bio ?? '';
    }
  }

  Future<void> _handleSaveProfile() async {
    setState(() => _savingProfile = true);
    try {
      await ref.read(authNotifierProvider.notifier).updateProfile(
            githubUsername: _githubController.text.trim(),
            bio: _bioController.text.trim(),
          );
      if (mounted) {
        AppToast.showSuccess(
          context,
          'Profile saved. Re-sync your project repository to claim GitHub commits.',
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(
          context,
          e.toString().replaceAll('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _savingProfile = false);
      }
    }
  }

  void _showChangePasswordDialog() {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool submitting = false;
    String? dialogError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppTheme.border),
          ),
          title: const Text(
            'Change Password',
            style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (dialogError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.pink.withAlpha(25),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.pink.withAlpha(80)),
                        ),
                        child: Text(
                          dialogError!,
                          style: const TextStyle(fontSize: 12, color: AppTheme.pink),
                        ),
                      ),
                    ],
                    TextFormField(
                      controller: currentCtrl,
                      obscureText: true,
                      validator: (v) => (v == null || v.isEmpty) ? 'Current password required' : null,
                      decoration: const InputDecoration(
                        labelText: 'Current Password',
                        prefixIcon: Icon(LucideIcons.lock, size: 16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: newCtrl,
                      obscureText: true,
                      validator: Validators.validatePassword,
                      decoration: const InputDecoration(
                        labelText: 'New Password',
                        hintText: 'Min 8 chars, Aa1!',
                        prefixIcon: Icon(LucideIcons.keyRound, size: 16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: confirmCtrl,
                      obscureText: true,
                      validator: (v) => v != newCtrl.text ? 'Passwords do not match' : null,
                      decoration: const InputDecoration(
                        labelText: 'Confirm New Password',
                        prefixIcon: Icon(LucideIcons.shieldCheck, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        submitting = true;
                        dialogError = null;
                      });
                      try {
                        await ref.read(authNotifierProvider.notifier).changePassword(
                              currentPassword: currentCtrl.text,
                              newPassword: newCtrl.text,
                            );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          AppToast.showSuccess(context, 'Password updated successfully.');
                        }
                      } catch (e) {
                        setDialogState(() {
                          submitting = false;
                          dialogError = e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppTheme.textInverse),
                      ),
                    )
                  : const Text('Update Password'),
            ),
          ],
        ),
      ),
    ).then((_) {
      currentCtrl.dispose();
      newCtrl.dispose();
      confirmCtrl.dispose();
    });
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text(
          'Sign Out of ProjNaN?',
          style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: const Text(
          'You will need to authenticate again to view your capstone projects and telemetry.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(100, 40),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(authNotifierProvider.notifier).logout();
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.user;
    _syncControllersFromUser(user);

    final gamificationState = ref.watch(gamificationNotifierProvider);
    final classesState = ref.watch(classesNotifierProvider);
    final projectsState = ref.watch(projectsNotifierProvider);

    final isWide = MediaQuery.sizeOf(context).width >= 880;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: isWide
          ? null
          : AppBar(
              title: const Text('Developer Profile'),
              actions: [
                IconButton(
                  icon: const Icon(LucideIcons.keyRound, size: 18),
                  tooltip: 'Change Password',
                  onPressed: _showChangePasswordDialog,
                ),
                IconButton(
                  icon: const Icon(LucideIcons.logOut, size: 18),
                  tooltip: 'Sign Out',
                  onPressed: () => _showSignOutDialog(context),
                ),
              ],
            ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(isWide ? 28 : 18, isWide ? 24 : 18, isWide ? 28 : 18, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 10,
                        child: _buildIdentityColumn(context, user, projectsState, classesState),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 14,
                        child: _buildSettingsColumn(context, gamificationState, classesState),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildIdentityColumn(context, user, projectsState, classesState),
                      const SizedBox(height: 16),
                      _buildSettingsColumn(context, gamificationState, classesState),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityColumn(
    BuildContext context,
    dynamic user,
    dynamic projectsState,
    dynamic classesState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ObsidianEntrance(
          index: 0,
          child: TactilePressCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: AppTheme.darkHero,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderStrong, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    (user?.avatar != null && user!.avatar!.isNotEmpty)
                        ? user.avatar!
                        : (user?.name.isNotEmpty == true ? user!.name[0] : 'U').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user?.name ?? 'ProjNaN User',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '@${user?.username ?? 'username'} · ${user?.email ?? ''}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
                if (user?.bio != null && user!.bio!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    user.bio!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    ObsidianStatusBadge(
                      label: user?.role.toUpperCase() ?? 'STUDENT',
                      color: AppTheme.cobalt,
                    ),
                    ObsidianStatusBadge(
                      label: user?.emailVerified == true ? 'VERIFIED' : 'UNVERIFIED',
                      color: user?.emailVerified == true ? AppTheme.emerald : AppTheme.amber,
                      showDot: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ObsidianEntrance(
          index: 1,
          child: ObsidianResponsiveGrid(
            columns: 2,
            spacing: 12,
            runSpacing: 12,
            children: [
              TelemetryStatCard(
                label: 'Total XP',
                value: '${user?.xp ?? 0}',
                badgeText: user?.rank ?? 'Novice',
                icon: LucideIcons.zap,
                pillarColor: AppTheme.pink,
              ),
              TelemetryStatCard(
                label: 'Points',
                value: '${user?.points ?? 0}',
                badgeText: 'CONTRIB',
                icon: LucideIcons.trophy,
                pillarColor: AppTheme.amber,
              ),
              TelemetryStatCard(
                label: 'Projects',
                value: '${projectsState.projects.length}',
                badgeText: 'ACTIVE',
                icon: LucideIcons.folderKanban,
                pillarColor: AppTheme.cobalt,
              ),
              TelemetryStatCard(
                label: 'Classes',
                value: '${classesState.classes.length}',
                badgeText: 'ENROLLED',
                icon: LucideIcons.graduationCap,
                pillarColor: AppTheme.emerald,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ObsidianEntrance(
          index: 2,
          child: TactilePressCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _buildDetailTile(
                  icon: LucideIcons.mail,
                  label: 'Email',
                  value: user?.email ?? 'Not set',
                ),
                const Divider(),
                _buildDetailTile(
                  icon: LucideIcons.shieldCheck,
                  label: 'Rank',
                  value: user?.rank ?? 'Novice',
                ),
                const Divider(),
                _buildDetailTile(
                  icon: LucideIcons.gitBranch,
                  label: 'GitHub',
                  value: user?.githubUsername != null && user!.githubUsername!.isNotEmpty
                      ? '@${user.githubUsername}'
                      : 'Not connected',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.error,
            side: const BorderSide(color: AppTheme.error, width: 1),
            minimumSize: const Size.fromHeight(44),
          ),
          icon: const Icon(LucideIcons.logOut, size: 16),
          label: const Text('Sign Out'),
          onPressed: () => _showSignOutDialog(context),
        ),
      ],
    );
  }

  Widget _buildSettingsColumn(
    BuildContext context,
    dynamic gamificationState,
    dynamic classesState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ObsidianEntrance(
          index: 1,
          child: TactilePressCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const EditorialSectionHeader(
                  eyebrow: 'DEVELOPER IDENTITY',
                  eyebrowColor: AppTheme.cobalt,
                  title: 'GitHub & Bio Settings',
                  subtitle: 'Link your exact GitHub handle so pushed commits award verified XP.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _githubController,
                  style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'GitHub Username',
                    hintText: 'e.g. vanshajcooks',
                    prefixIcon: Icon(LucideIcons.atSign, size: 16),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioController,
                  maxLines: 2,
                  style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Developer Bio',
                    hintText: 'Short developer bio or capstone focus',
                    prefixIcon: Icon(LucideIcons.fileText, size: 16),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: _savingProfile ? null : _handleSaveProfile,
                          icon: _savingProfile
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(AppTheme.textInverse),
                                  ),
                                )
                              : const Icon(LucideIcons.check, size: 15),
                          label: Text(_savingProfile ? 'Saving...' : 'Save Profile'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _showChangePasswordDialog,
                      icon: const Icon(LucideIcons.keyRound, size: 14),
                      label: const Text('Password', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ObsidianEntrance(
          index: 2,
          child: TactilePressCard(
            accentColor: AppTheme.amber,
            padding: const EdgeInsets.all(16),
            onTap: () => context.push('/arena'),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.amber.withAlpha(70)),
                  ),
                  child: const Icon(LucideIcons.swords, color: AppTheme.amber, size: 18),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly Arena & Badges',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Climb leaderboard & earn XP rewards',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(LucideIcons.chevronRight, size: 18, color: AppTheme.textSecondary),
              ],
            ),
          ),
        ),
        if (gamificationState.achievements.isNotEmpty) ...[
          const SizedBox(height: 14),
          ObsidianEntrance(
            index: 3,
            child: TactilePressCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialSectionHeader(
                    eyebrow: 'RECOGNITION',
                    eyebrowColor: AppTheme.amber,
                    title: 'Earned Badges',
                    countBadge: '${gamificationState.achievements.length}',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: gamificationState.achievements.map<Widget>((a) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(11),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              badgeIconData(a.badgeIcon),
                              size: 14,
                              color: AppTheme.amber,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              a.title,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (classesState.classes.isNotEmpty) ...[
          const SizedBox(height: 14),
          ObsidianEntrance(
            index: 4,
            child: TactilePressCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EditorialSectionHeader(
                    eyebrow: 'ENROLLMENTS',
                    eyebrowColor: AppTheme.emerald,
                    title: 'Classes & Courses',
                    countBadge: '${classesState.classes.length}',
                  ),
                  const SizedBox(height: 12),
                  ...classesState.classes.map<Widget>((cls) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                        title: Text(
                          cls.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        subtitle: Text(
                          'Code: ${cls.code} · ${cls.studentCount} students',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                        ),
                        trailing: const Icon(LucideIcons.chevronRight, size: 16, color: AppTheme.textSecondary),
                        onTap: () => context.push('/classes/${cls.id}/roster'),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 13.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.textSecondary),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
