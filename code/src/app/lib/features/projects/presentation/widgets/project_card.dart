import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../data/models/project_model.dart';

class ProjectCard extends StatelessWidget {
  final ProjectModel project;
  final VoidCallback? onTap;

  const ProjectCard({
    super.key,
    required this.project,
    this.onTap,
  });

  String get _initials {
    final parts = project.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PR';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDone = project.isCompleted;
    final accent = isDone ? AppTheme.emerald : AppTheme.cobalt;

    return TactilePressCard(
      onTap: onTap,
      accentColor: accent,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Monospace gradient avatar + status pill + animated progress ring
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withAlpha(42),
                          accent.withAlpha(14),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _initials,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        fontFamily: AppTheme.monoFont,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ObsidianStatusBadge(
                    label: project.status.toUpperCase(),
                    color: AppTheme.emerald,
                    showDot: true,
                  ),
                  const Spacer(),
                  CircularTelemetryRing(
                    progress: project.progress / 100.0,
                    size: 40,
                    strokeWidth: 3.4,
                    color: accent,
                    center: Text(
                      '${project.progress}%',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        fontFamily: AppTheme.monoFont,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Editorial Title
              Text(
                project.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.45,
                ),
              ),

              if (project.description != null &&
                  project.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  project.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],

              if (project.tags.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: project.tags.take(4).map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(11),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '#$tag',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                          fontFamily: AppTheme.monoFont,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // Slim progress line + borderless footer telemetry
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedTelemetryBar(
                value: project.progress / 100.0,
                color: accent,
                height: 4.5,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (project.teamName != null) ...[
                    const Icon(
                      LucideIcons.users,
                      size: 13,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        project.teamName!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  const Icon(
                    LucideIcons.checkSquare,
                    size: 13,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${project.completedTaskCount}/${project.taskCount} tasks',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                      fontFamily: AppTheme.monoFont,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 15,
                    color: AppTheme.textMuted,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
