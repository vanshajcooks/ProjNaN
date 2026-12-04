import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../data/models/achievement_model.dart';

class AchievementBadgeCard extends StatelessWidget {
  final AchievementModel achievement;

  const AchievementBadgeCard({super.key, required this.achievement});

  @override
  Widget build(BuildContext context) {
    return TactilePressCard(
      accentColor: AppTheme.amber,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.amber.withAlpha(38),
                  AppTheme.amber.withAlpha(12),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              badgeIconData(achievement.badgeIcon),
              size: 22,
              color: AppTheme.amber,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.title,
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.25,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  achievement.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.amber.withAlpha(22),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.zap, size: 11, color: AppTheme.amber),
                const SizedBox(width: 4),
                Text(
                  '+${achievement.xpReward}',
                  style: const TextStyle(
                    fontSize: 11,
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
    );
  }
}
