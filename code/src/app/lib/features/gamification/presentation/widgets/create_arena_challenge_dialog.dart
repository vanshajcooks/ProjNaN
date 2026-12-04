import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../controllers/gamification_controller.dart';

class CreateArenaChallengeDialog extends ConsumerStatefulWidget {
  const CreateArenaChallengeDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const CreateArenaChallengeDialog(),
    );
  }

  @override
  ConsumerState<CreateArenaChallengeDialog> createState() =>
      _CreateArenaChallengeDialogState();
}

class _CreateArenaChallengeDialogState
    extends ConsumerState<CreateArenaChallengeDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _tagController = TextEditingController(text: 'Sprint');
  String _difficulty = 'Medium';
  int _xpReward = 150;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _handleCreate() async {
    final title = _titleController.text.trim();
    final desc = _descController.text.trim();
    if (title.isEmpty) {
      AppToast.showError(context, 'Challenge title is required.');
      return;
    }

    setState(() => _isSubmitting = true);
    final ok = await ref
        .read(gamificationNotifierProvider.notifier)
        .createChallenge(
          title: title,
          description: desc,
          xpReward: _xpReward,
          tag: _tagController.text.trim().isEmpty
              ? 'Challenge'
              : _tagController.text.trim(),
          difficulty: _difficulty,
        );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (ok) {
        Navigator.of(context).pop();
        AppToast.showSuccess(context, 'Arena challenge "$title" launched!');
      } else {
        final err = ref.read(gamificationNotifierProvider).errorMessage;
        AppToast.showError(context, err ?? 'Failed to create challenge');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.amber.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    LucideIcons.swords,
                    size: 20,
                    color: AppTheme.amber,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New Arena Challenge',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Reward students for weekly engineering feats',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Challenge Title *',
                hintText: 'e.g. Zero-Warning CI Pipeline',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Acceptance criteria for claiming reward...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tagController,
              decoration: const InputDecoration(
                labelText: 'Category Tag',
                hintText: 'e.g. Testing, Security, UI',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Difficulty',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ['Easy', 'Medium', 'Hard'].map((diff) {
                final sel = _difficulty == diff;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(diff),
                    selected: sel,
                    showCheckmark: false,
                    selectedColor: Colors.white,
                    backgroundColor: AppTheme.surface,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: sel
                          ? AppTheme.textInverse
                          : AppTheme.textSecondary,
                    ),
                    onSelected: (_) => setState(() => _difficulty = diff),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(LucideIcons.zap, size: 15, color: AppTheme.amber),
                const SizedBox(width: 6),
                const Text(
                  'XP Reward:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '+$_xpReward XP',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.amber,
                  ),
                ),
              ],
            ),
            Slider(
              value: _xpReward.toDouble(),
              min: 50,
              max: 500,
              divisions: 9,
              activeColor: AppTheme.amber,
              inactiveColor: AppTheme.border,
              onChanged: (val) => setState(() => _xpReward = val.round()),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _handleCreate,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.textInverse,
                            ),
                          )
                        : const Text('Launch Challenge'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
