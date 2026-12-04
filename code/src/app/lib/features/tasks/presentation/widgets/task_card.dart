import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../data/models/task_model.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final VoidCallback? onTap;
  final ValueChanged<String>? onStatusChange;
  final bool canDirectComplete;

  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.onStatusChange,
    this.canDirectComplete = true,
  });

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'urgent':
        return AppTheme.pink;
      case 'high':
        return AppTheme.amber;
      case 'medium':
        return AppTheme.cobalt;
      case 'low':
      default:
        return AppTheme.textSecondary;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppTheme.emerald;
      case 'verification pending':
        return AppTheme.amber;
      case 'in progress':
        return AppTheme.cobalt;
      case 'planned':
      default:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = _getPriorityColor(task.priority);
    final statusColor = _getStatusColor(task.status);
    final verification = task.verification;
    final statusOptions = [
      'Planned',
      'In Progress',
      'Verification Pending',
      if (canDirectComplete) 'Completed',
    ];

    return TactilePressCard(
      onTap: onTap,
      accentColor: priorityColor,
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Soft rounded priority accent pill on left inset
            Container(
              width: 3,
              margin: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: task.isCompleted ? AppTheme.emerald : priorityColor,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Minimal metadata row (borderless pills)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  ObsidianStatusBadge(
                                    label: task.priority.toUpperCase(),
                                    color: priorityColor,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(11),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    child: Text(
                                      task.taskType.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                        fontFamily: AppTheme.monoFont,
                                        letterSpacing: 0.35,
                                      ),
                                    ),
                                  ),
                                  if (task.isPendingVerification)
                                    const ObsidianStatusBadge(
                                      label: 'Pending Review',
                                      color: AppTheme.amber,
                                      icon: LucideIcons.shieldAlert,
                                    )
                                  else if (task.isVerified)
                                    const ObsidianStatusBadge(
                                      label: 'Verified',
                                      color: AppTheme.emerald,
                                      icon: LucideIcons.shieldCheck,
                                    )
                                  else if (task.isRejected)
                                    const ObsidianStatusBadge(
                                      label: 'Revision Needed',
                                      color: AppTheme.error,
                                      icon: LucideIcons.alertTriangle,
                                    ),
                                  if (verification != null)
                                    ObsidianStatusBadge(
                                      label: '${verification.confidencePercent}% Match',
                                      color: verification.confidencePercent >= 70
                                          ? AppTheme.emerald
                                          : AppTheme.amber,
                                      icon: LucideIcons.sparkles,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.amber.withAlpha(22),
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    LucideIcons.zap,
                                    size: 11,
                                    color: AppTheme.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '+${task.xpValue} XP',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.amber,
                                      fontFamily: AppTheme.monoFont,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Crisp Display Title
                        Text(
                          task.title,
                          style: TextStyle(
                            fontFamily: AppTheme.displayFont,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.35,
                            color: task.isCompleted
                                ? AppTheme.textSecondary
                                : AppTheme.textPrimary,
                            decoration: task.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),

                        if (task.description != null &&
                            task.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            task.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ],

                        // Quiet borderless evidence pill
                        if (task.hasEvidence) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.cobalt.withAlpha(20),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  LucideIcons.link2,
                                  size: 12,
                                  color: AppTheme.cobalt,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    task.completionEvidence!,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.primaryLight,
                                      fontFamily: AppTheme.monoFont,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Clean Footer: Capsule status dropdown + muted project name
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: 'Change Status',
                          color: AppTheme.surfaceElevated,
                          onSelected: (newStatus) {
                            onStatusChange?.call(newStatus);
                          },
                          itemBuilder: (context) => statusOptions
                              .map(
                                (s) => PopupMenuItem(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5.5,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withAlpha(24),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  task.isCompleted
                                      ? LucideIcons.checkCircle2
                                      : (task.isInProgress
                                          ? LucideIcons.clock
                                          : LucideIcons.circle),
                                  size: 12,
                                  color: statusColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  task.status,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  LucideIcons.chevronDown,
                                  size: 12,
                                  color: statusColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (task.projectName != null)
                          Flexible(
                            child: Text(
                              task.projectName!,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textMuted,
                                fontFamily: AppTheme.monoFont,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
