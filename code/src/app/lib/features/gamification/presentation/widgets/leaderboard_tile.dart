import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../data/models/leaderboard_user_model.dart';

class LeaderboardTile extends StatelessWidget {
  final LeaderboardUserModel user;

  const LeaderboardTile({super.key, required this.user});

  Color _getPositionBadgeColor(int pos) {
    switch (pos) {
      case 1:
        return AppTheme.amber;
      case 2:
        return const Color(0xFFE2E8F0);
      case 3:
        return const Color(0xFFF59E0B);
      default:
        return AppTheme.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final posColor = _getPositionBadgeColor(user.position);
    final isTop = user.isTopThree;

    return TactilePressCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      accentColor: isTop ? posColor : null,
      child: Row(
        children: [
          // Position Indicator
          SizedBox(
            width: 34,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (user.position == 1) ...[
                  Icon(LucideIcons.crown, size: 12, color: posColor),
                  const SizedBox(height: 1),
                ],
                Text(
                  '#${user.position}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: user.position == 1 ? 12.5 : 14,
                    fontWeight: FontWeight.w800,
                    color: posColor,
                    fontFamily: AppTheme.monoFont,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Borderless Frosted Avatar Squircle
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isTop
                    ? [posColor.withAlpha(42), posColor.withAlpha(14)]
                    : [Colors.white.withAlpha(18), Colors.white.withAlpha(7)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
              style: TextStyle(
                fontFamily: AppTheme.displayFont,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isTop ? posColor : AppTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // User Info & Vector Badges
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppTheme.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${user.rank} · ${user.challengesCompleted} challenges',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (user.badges.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      ...user.badges.take(3).map(
                            (b) => Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Tooltip(
                                message: b.title,
                                child: Icon(
                                  badgeIconData(b.badgeIcon),
                                  size: 13,
                                  color: AppTheme.amber,
                                ),
                              ),
                            ),
                          ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Borderless XP Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: isTop ? posColor.withAlpha(24) : Colors.white.withAlpha(12),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.zap,
                  size: 12,
                  color: isTop ? posColor : AppTheme.amber,
                ),
                const SizedBox(width: 4),
                Text(
                  '${user.xp} XP',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isTop ? posColor : AppTheme.textPrimary,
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
