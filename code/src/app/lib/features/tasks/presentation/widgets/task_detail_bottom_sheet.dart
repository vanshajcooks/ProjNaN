import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../data/models/task_model.dart';
import '../controllers/tasks_controller.dart';
import 'submit_evidence_dialog.dart';
import 'verify_task_dialog.dart';

class TaskDetailBottomSheet extends ConsumerWidget {
  final TaskModel task;
  final Future<bool> Function(int taskId, String newStatus)? onStatusChange;
  final bool? isTeacher;

  const TaskDetailBottomSheet({
    super.key,
    required this.task,
    this.onStatusChange,
    this.isTeacher,
  });

  static Future<void> show(
    BuildContext context, {
    required TaskModel task,
    Future<bool> Function(int taskId, String newStatus)? onStatusChange,
    bool? isTeacher,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (ctx) => TaskDetailBottomSheet(
        task: task,
        onStatusChange: onStatusChange,
        isTeacher: isTeacher,
      ),
    );
  }

  Future<void> _handleDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.border),
        ),
        title: const Text('Delete Task?'),
        content: Text(
          'Are you sure you want to delete "${task.title}"? This action cannot be undone.',
          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop();
      final success =
          await ref.read(tasksNotifierProvider.notifier).deleteTask(task.id);
      if (context.mounted) {
        if (success) {
          AppToast.showSuccess(context, 'Task deleted successfully.');
        } else {
          AppToast.showError(context, 'Failed to delete task.');
        }
      }
    }
  }

  bool _resolveIsTeacher(WidgetRef ref) {
    if (isTeacher != null) return isTeacher!;
    try {
      return ref.watch(authNotifierProvider).user?.isTeacher ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effectiveIsTeacher = _resolveIsTeacher(ref);
    final verification = task.verification;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Priority, Cadence & XP header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cobalt.withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          task.priority.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.cobalt,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Text(
                          task.taskType.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.zap,
                              size: 13,
                              color: AppTheme.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '+${task.xpValue} XP',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.amber,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          LucideIcons.trash2,
                          size: 18,
                          color: AppTheme.error,
                        ),
                        tooltip: 'Delete Task',
                        onPressed: () => _handleDelete(context, ref),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Title
              Text(
                task.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),

              if (task.projectName != null || task.assignedToName != null) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (task.projectName != null)
                      Text(
                        task.projectName!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    if (task.assignedToName != null)
                      Text(
                        'Assigned: ${task.assignedToName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.cobalt,
                        ),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),

              // Description
              const Text(
                'Description',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                task.description != null && task.description!.isNotEmpty
                    ? task.description!
                    : 'No detailed description provided for this task.',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.textPrimary,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 16),

              // Evidence & AI Verification Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              LucideIcons.fileCheck2,
                              size: 16,
                              color: AppTheme.cobalt,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Proof of Work & Verification',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        if (task.isPendingVerification)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.amber.withAlpha(30),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Pending Review',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.amber,
                              ),
                            ),
                          )
                        else if (task.isVerified)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.emerald.withAlpha(30),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Verified',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.emerald,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (task.hasEvidence) ...[
                      Text(
                        task.completionEvidence!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.cobalt,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ] else
                      const Text(
                        'No evidence submitted yet. Provide a GitHub PR link or commit hash for teacher verification.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),

                    // AI Verification Result
                    if (verification != null) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: verification.confidencePercent >= 70
                                ? AppTheme.emerald.withAlpha(70)
                                : AppTheme.amber.withAlpha(70),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.sparkles,
                                  size: 13,
                                  color: verification.confidencePercent >= 70
                                      ? AppTheme.emerald
                                      : AppTheme.amber,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'AI Evidence Match: ${verification.confidencePercent}%',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: verification.confidencePercent >= 70
                                        ? AppTheme.emerald
                                        : AppTheme.amber,
                                  ),
                                ),
                              ],
                            ),
                            if (verification.explanation != null &&
                                verification.explanation!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                verification.explanation!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (!task.isCompleted)
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(
                                LucideIcons.uploadCloud,
                                size: 14,
                              ),
                              label: Text(
                                task.hasEvidence
                                    ? 'Update Evidence'
                                    : 'Submit Evidence',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppTheme.cobalt),
                                foregroundColor: AppTheme.cobalt,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              onPressed: () {
                                Navigator.of(context).pop();
                                SubmitEvidenceDialog.show(
                                  context,
                                  taskId: task.id,
                                  taskTitle: task.title,
                                );
                              },
                            ),
                          ),
                        if (effectiveIsTeacher && !task.isCompleted) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(
                                LucideIcons.shieldCheck,
                                size: 14,
                              ),
                              label: const Text(
                                'Teacher Verify',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: AppTheme.amber),
                                foregroundColor: AppTheme.amber,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              onPressed: () {
                                Navigator.of(context).pop();
                                VerifyTaskDialog.show(context, task: task);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Status Action Section
              const Text(
                'Update Progress',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  if (task.status != 'In Progress' && !task.isCompleted)
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.cobalt,
                          side: const BorderSide(color: AppTheme.cobalt),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () async {
                          Navigator.of(context).pop();
                          if (onStatusChange != null) {
                            final success =
                                await onStatusChange!(task.id, 'In Progress');
                            if (success && context.mounted) {
                              AppToast.showSuccess(
                                context,
                                'Task set to In Progress',
                              );
                            }
                          } else {
                            final success = await ref
                                .read(tasksNotifierProvider.notifier)
                                .updateStatus(task.id, 'In Progress');
                            if (success && context.mounted) {
                              AppToast.showSuccess(
                                context,
                                'Task set to In Progress',
                              );
                            }
                          }
                        },
                        child: const Text(
                          'Start Task',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  if (effectiveIsTeacher &&
                      task.status != 'In Progress' &&
                      !task.isCompleted)
                    const SizedBox(width: 10),
                  if (effectiveIsTeacher && !task.isCompleted)
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.emerald,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () async {
                          Navigator.of(context).pop();
                          if (onStatusChange != null) {
                            final success =
                                await onStatusChange!(task.id, 'Completed');
                            if (success && context.mounted) {
                              AppToast.showSuccess(
                                context,
                                'Task marked as Completed! (+${task.xpValue} XP)',
                              );
                            }
                          } else {
                            final success = await ref
                                .read(tasksNotifierProvider.notifier)
                                .updateStatus(task.id, 'Completed');
                            if (success && context.mounted) {
                              AppToast.showSuccess(
                                context,
                                'Task marked as Completed! (+${task.xpValue} XP)',
                              );
                            }
                          }
                        },
                        child: const Text(
                          'Complete Task',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
