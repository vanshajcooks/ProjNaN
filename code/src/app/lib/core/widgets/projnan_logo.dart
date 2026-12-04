import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'obsidian_motion.dart';

/// ProjNaN wordmark (`PROJNaN.` with `--pillar-pink` accent on `NaN.`).
class ProjNanLogo extends StatelessWidget {
  final double fontSize;
  final bool showSubtitle;

  const ProjNanLogo({
    super.key,
    this.fontSize = 22,
    this.showSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.9,
              color: AppTheme.textPrimary,
            ),
            children: const [
              TextSpan(text: 'PROJ'),
              TextSpan(
                text: 'NaN.',
                style: TextStyle(color: AppTheme.pink),
              ),
            ],
          ),
        ),
        if (showSubtitle) ...[
          const SizedBox(height: 2),
          const Text(
            'DETERMINISTIC TELEMETRY',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.15,
              color: AppTheme.textMuted,
              fontFamily: AppTheme.monoFont,
            ),
          ),
        ],
      ],
    );
  }
}

/// Clean Apple-inspired Bento Telemetry Card:
/// Edge-less soft luminosity wash (no clipped circles), borderless tonal icon, tabular counter.
class TelemetryStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String badgeText;
  final IconData icon;
  final Color pillarColor;
  final VoidCallback? onTap;

  const TelemetryStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.badgeText,
    required this.icon,
    required this.pillarColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final numericVal = int.tryParse(value.trim());

    return TactilePressCard(
      onTap: onTap,
      accentColor: pillarColor,
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              pillarColor.withAlpha(20),
              Colors.transparent,
            ],
            stops: const [0.0, 0.72],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: pillarColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 15, color: pillarColor),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: pillarColor.withAlpha(20),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      badgeText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: pillarColor,
                        fontFamily: AppTheme.monoFont,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (numericVal != null)
              AnimatedMetricCounter(
                value: numericVal,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  height: 1.0,
                  color: AppTheme.textPrimary,
                ),
              )
            else
              Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTheme.displayFont,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                  height: 1.0,
                  color: AppTheme.textPrimary,
                ),
              ),
            const SizedBox(height: 6),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.75,
                color: AppTheme.textMuted,
                fontFamily: AppTheme.monoFont,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
