import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../../core/widgets/obsidian_motion.dart';
import '../../../auth/presentation/controllers/auth_state.dart';
import '../../data/models/arena_challenge_model.dart';
import '../controllers/gamification_controller.dart';
import 'complete_challenge_dialog.dart';

class ArenaChallengeCard extends ConsumerWidget {
  final ArenaChallengeModel challenge;

  const ArenaChallengeCard({super.key, required this.challenge});

  Color _getDifficultyColor(String diff) {
    switch (diff.toLowerCase()) {
      case 'easy':
        return AppTheme.emerald;
      case 'hard':
        return AppTheme.pink;
      case 'medium':
      default:
        return AppTheme.amber;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diffColor = _getDifficultyColor(challenge.difficulty);
    bool isTeacher = false;
    try {
      isTeacher = ref.watch(authNotifierProvider).user?.isTeacher ?? false;
    } catch (_) {}

    final accentColor = challenge.isCompleted
        ? AppTheme.emerald
        : (challenge.isAccepted ? AppTheme.cobalt : diffColor);

    return TactilePressCard(
      accentColor: accentColor,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean borderless metadata row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: ObsidianStatusBadge(
                      label: '${challenge.tag} · ${challenge.difficulty}'.toUpperCase(),
                      color: diffColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+${challenge.xpReward} XP',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.amber,
                          fontFamily: AppTheme.monoFont,
                        ),
                      ),
                      if (isTeacher) ...[
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () async {
                            final ok = await ref
                                .read(gamificationNotifierProvider.notifier)
                                .deleteChallenge(challenge.id);
                            if (context.mounted && ok) {
                              AppToast.showSuccess(
                                context,
                                'Challenge removed.',
                              );
                            }
                          },
                          borderRadius: BorderRadius.circular(100),
                          child: const Padding(
                            padding: EdgeInsets.all(5),
                            child: Icon(
                              LucideIcons.trash2,
                              size: 14,
                              color: AppTheme.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Display Title & Clean Description
              Text(
                challenge.title,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 17.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: AppTheme.textPrimary,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                challenge.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Sleek capsule status or iOS pill CTA
          if (isTeacher)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(10),
                borderRadius: BorderRadius.circular(100),
              ),
              alignment: Alignment.center,
              child: Text(
                'Active for Students · +${challenge.xpReward} XP',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                  fontFamily: AppTheme.monoFont,
                ),
              ),
            )
          else if (challenge.isCompleted)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withAlpha(24),
                borderRadius: BorderRadius.circular(100),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    LucideIcons.checkCircle2,
                    size: 14,
                    color: AppTheme.emerald,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Completed & Claimed',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.emerald,
                    ),
                  ),
                ],
              ),
            )
          else if (challenge.isAccepted)
            Row(
              children: [
                const ObsidianStatusBadge(
                  label: 'IN PROGRESS',
                  color: AppTheme.cobalt,
                  showDot: true,
                ),
                const Spacer(),
                ObsidianPillButton(
                  label: 'Complete',
                  icon: LucideIcons.check,
                  isPrimary: true,
                  compact: true,
                  onTap: () {
                    CompleteChallengeDialog.show(
                      context,
                      challengeId: challenge.id,
                      challengeTitle: challenge.title,
                      xpReward: challenge.xpReward,
                    );
                  },
                ),
              ],
            )
          else
            Align(
              alignment: Alignment.centerRight,
              child: ObsidianPillButton(
                label: 'Accept Challenge',
                icon: LucideIcons.arrowRight,
                tintColor: AppTheme.cobalt,
                onTap: () async {
                  final success = await ref
                      .read(gamificationNotifierProvider.notifier)
                      .acceptChallenge(challenge.id);
                  if (success && context.mounted) {
                    AppToast.showSuccess(
                      context,
                      'Challenge accepted! Complete it to earn XP.',
                    );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}
