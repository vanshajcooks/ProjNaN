import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

/// Unified smooth iOS-like scroll physics across web, Android, and desktop.
const ScrollPhysics obsidianScrollPhysics = BouncingScrollPhysics(
  parent: AlwaysScrollableScrollPhysics(),
);

/// Maps legacy backend emoji/string badge tokens into crisp vector Lucide icons.
/// Eliminates sloppy OS emoji rendering while preserving semantic meaning.
IconData badgeIconData(String? raw) {
  final val = (raw ?? '').trim().toLowerCase();
  if (val.contains('🏆') || val.contains('trophy') || val.contains('win')) {
    return LucideIcons.trophy;
  }
  if (val.contains('🏅') || val.contains('medal') || val.contains('award')) {
    return LucideIcons.award;
  }
  if (val.contains('🚀') || val.contains('rocket') || val.contains('ship') || val.contains('launch')) {
    return LucideIcons.rocket;
  }
  if (val.contains('🔥') || val.contains('fire') || val.contains('streak')) {
    return LucideIcons.flame;
  }
  if (val.contains('⚡') || val.contains('zap') || val.contains('fast') || val.contains('xp')) {
    return LucideIcons.zap;
  }
  if (val.contains('👑') || val.contains('crown') || val.contains('leader') || val.contains('master')) {
    return LucideIcons.crown;
  }
  if (val.contains('🎯') || val.contains('target') || val.contains('goal')) {
    return LucideIcons.target;
  }
  if (val.contains('💻') || val.contains('code') || val.contains('commit') || val.contains('git')) {
    return LucideIcons.code2;
  }
  if (val.contains('🛡️') || val.contains('shield') || val.contains('verify')) {
    return LucideIcons.shieldCheck;
  }
  if (val.contains('⭐') || val.contains('🌟') || val.contains('star')) {
    return LucideIcons.sparkles;
  }
  return LucideIcons.award;
}

/// Deep Apple-dark obsidian canvas with smooth, edge-less top ambient lighting.
class ObsidianCanvas extends StatelessWidget {
  final Widget child;
  final bool showGrid;

  const ObsidianCanvas({
    super.key,
    required this.child,
    this.showGrid = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0A0C14),
            AppTheme.background,
            AppTheme.darkHero,
          ],
          stops: [0.0, 0.45, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (showGrid)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _ObsidianBackdropPainter()),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _ObsidianBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cobaltPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.7, -1.05),
        radius: 1.25,
        colors: [
          AppTheme.cobalt.withAlpha(22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), cobaltPaint);

    final violetPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, -0.95),
        radius: 1.0,
        colors: [
          AppTheme.violet.withAlpha(14),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), violetPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Smooth iOS-inspired staggered entrance (fade + glide + micro-scale settle).
/// Finite & deterministic so widget tests (`pumpAndSettle`) always finish cleanly.
class ObsidianEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final double offsetY;

  const ObsidianEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = const Duration(milliseconds: 340),
    this.offsetY = 12.0,
  });

  @override
  State<ObsidianEntrance> createState() => _ObsidianEntranceState();
}

class _ObsidianEntranceState extends State<ObsidianEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.16, 1.0, 0.3, 1.0),
    );
    _opacity = curved;
    _scale = Tween<double>(begin: 0.975, end: 1.0).animate(curved);
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY / 100),
      end: Offset.zero,
    ).animate(curved);

    final delayMs = (widget.index * 38).clamp(0, 220);
    if (delayMs == 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ScaleTransition(
        scale: _scale,
        child: SlideTransition(
          position: _slide,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Award-grade elevated dark surface card:
/// - Smooth squircle radius (`18px`), diagonal surface luminosity
/// - Quiet translucent border (`white @ 14`), soft inner specular top catchlight
/// - Subtle hover elevation lift & spring press feedback (`0.98`)
class TactilePressCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? accentColor;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;

  const TactilePressCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.accentColor,
    this.backgroundColor,
    this.borderRadius,
  });

  @override
  State<TactilePressCard> createState() => _TactilePressCardState();
}

class _TactilePressCardState extends State<TactilePressCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final radius = widget.borderRadius ?? BorderRadius.circular(18);
    final activeColor = widget.accentColor ?? Colors.white;
    final borderColor = _isPressed || _isHovered
        ? activeColor.withAlpha(widget.accentColor != null ? 95 : 38)
        : Colors.white.withAlpha(15);

    return Padding(
      padding: widget.margin,
      child: MouseRegion(
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() {
          _isHovered = false;
          _isPressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: widget.onTap != null
              ? (_) => setState(() => _isPressed = true)
              : null,
          onTapUp: widget.onTap != null
              ? (_) => setState(() => _isPressed = false)
              : null,
          onTapCancel: widget.onTap != null
              ? () => setState(() => _isPressed = false)
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            curve: const Cubic(0.22, 1.0, 0.36, 1.0),
            transform: Matrix4.identity()
              ..translateByDouble(
                0.0,
                _isHovered && !_isPressed ? -2.0 : 0.0,
                0.0,
                1.0,
              )
              ..scaleByDouble(
                _isPressed ? 0.982 : 1.0,
                _isPressed ? 0.982 : 1.0,
                1.0,
                1.0,
              ),
            transformAlignment: Alignment.center,
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              gradient: widget.backgroundColor == null
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _isHovered
                          ? const [Color(0xFF191D2D), Color(0xFF121521)]
                          : const [Color(0xFF141825), Color(0xFF0E1019)],
                    )
                  : null,
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 0.9),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(_isHovered ? 135 : 90),
                  blurRadius: _isHovered ? 28 : 16,
                  offset: Offset(0, _isHovered ? 12 : 6),
                ),
                if (_isHovered && widget.accentColor != null)
                  BoxShadow(
                    color: widget.accentColor!.withAlpha(24),
                    blurRadius: 22,
                    spreadRadius: 0,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withAlpha(_isHovered ? 28 : 16),
                      width: 0.8,
                    ),
                  ),
                ),
                padding: widget.padding,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sleek iOS-style capsule CTA button:
/// `isPrimary: true` renders crisp luminous alabaster pill; `false` renders borderless frosted glass.
class ObsidianPillButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isPrimary;
  final Color? tintColor;
  final bool compact;

  const ObsidianPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.isPrimary = false,
    this.tintColor,
    this.compact = false,
  });

  @override
  State<ObsidianPillButton> createState() => _ObsidianPillButtonState();
}

class _ObsidianPillButtonState extends State<ObsidianPillButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tint = widget.tintColor;
    final bgColor = widget.isPrimary
        ? (_hovered ? Colors.white : const Color(0xFFF1F5F9))
        : (tint != null
            ? tint.withAlpha(_hovered ? 38 : 24)
            : Colors.white.withAlpha(_hovered ? 22 : 13));

    final fgColor = widget.isPrimary
        ? AppTheme.textInverse
        : (tint ?? AppTheme.textPrimary);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
        onTapUp: widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: widget.onTap != null ? () => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 12 : 16,
              vertical: widget.compact ? 8 : 10,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(100),
              boxShadow: widget.isPrimary
                  ? [
                      BoxShadow(
                        color: Colors.white.withAlpha(_hovered ? 38 : 18),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: widget.compact ? 14 : 15, color: fgColor),
                  const SizedBox(width: 7),
                ],
                Text(
                  widget.label,
                  style: TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: widget.compact ? 12.5 : 13,
                    fontWeight: widget.isPrimary ? FontWeight.w700 : FontWeight.w600,
                    color: fgColor,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// iOS-grade sliding pill segmented control (`AnimatedPositioned` thumb).
class ObsidianSegmentedControl<T> extends StatelessWidget {
  final List<T> values;
  final T selectedValue;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;

  const ObsidianSegmentedControl({
    super.key,
    required this.values,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activeIdx = values.indexOf(selectedValue).clamp(0, values.length - 1);

    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withAlpha(12), width: 0.7),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / values.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 240),
                curve: const Cubic(0.22, 1.0, 0.36, 1.0),
                left: activeIdx * itemWidth,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF23283B),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: Colors.white.withAlpha(24),
                      width: 0.7,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(80),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: values.map((val) {
                  final isSel = val == selectedValue;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(val),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            fontFamily: AppTheme.displayFont,
                            fontSize: 12.5,
                            fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                            color: isSel ? Colors.white : AppTheme.textSecondary,
                            letterSpacing: -0.15,
                          ),
                          child: Text(
                            labelBuilder(val),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Animated Apple Watch / Fitness-inspired circular progress ring.
class CircularTelemetryRing extends StatelessWidget {
  final double progress; // 0.0 .. 1.0
  final double size;
  final double strokeWidth;
  final Color color;
  final Widget? center;

  const CircularTelemetryRing({
    super.key,
    required this.progress,
    this.size = 44,
    this.strokeWidth = 4.0,
    this.color = AppTheme.cobalt,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: const Duration(milliseconds: 620),
      curve: const Cubic(0.16, 1.0, 0.3, 1.0),
      builder: (context, animVal, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _TelemetryRingPainter(
              progress: animVal,
              strokeWidth: strokeWidth,
              color: color,
            ),
            child: center != null ? Center(child: center) : null,
          ),
        );
      },
    );
  }
}

class _TelemetryRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color color;

  _TelemetryRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = Colors.white.withAlpha(18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.005) {
      final glowPaint = Paint()
        ..color = color.withAlpha(55)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth + 2.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      final sweep = 2 * math.pi * progress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        glowPaint,
      );

      final arcPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TelemetryRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Animated numeric counter with tabular figures to eliminate horizontal jitter.
class AnimatedMetricCounter extends StatelessWidget {
  final num value;
  final String prefix;
  final String suffix;
  final TextStyle style;
  final Duration duration;

  const AnimatedMetricCounter({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    required this.style,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: const Cubic(0.16, 1.0, 0.3, 1.0),
      builder: (context, animatedVal, _) {
        return Text(
          '$prefix${animatedVal.round()}$suffix',
          style: style.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}

/// Sleek borderless progress track with smooth width fill animation.
class AnimatedTelemetryBar extends StatelessWidget {
  final double value; // 0.0 .. 1.0
  final Color color;
  final double height;
  final Color? trackColor;

  const AnimatedTelemetryBar({
    super.key,
    required this.value,
    this.color = AppTheme.cobalt,
    this.height = 5.0,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: trackColor ?? Colors.white.withAlpha(14),
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: clamped),
        duration: const Duration(milliseconds: 580),
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
        builder: (context, animVal, _) {
          return FractionallySizedBox(
            widthFactor: animVal,
            heightFactor: 1.0,
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
                boxShadow: animVal > 0.03
                    ? [
                        BoxShadow(
                          color: color.withAlpha(105),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Borderless tonal capsule pill (clean iOS aesthetic instead of heavy bordered rectangles).
class ObsidianStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool showDot;
  final IconData? icon;

  const ObsidianStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.showDot = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 5.5,
              height: 5.5,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: color.withAlpha(145), blurRadius: 5),
                ],
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              fontFamily: AppTheme.monoFont,
              letterSpacing: 0.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial header: quiet mono eyebrow, crisp Plus Jakarta display title, borderless pill count.
class EditorialSectionHeader extends StatelessWidget {
  final String? eyebrow;
  final Color eyebrowColor;
  final String title;
  final String? subtitle;
  final String? countBadge;
  final Widget? trailing;

  const EditorialSectionHeader({
    super.key,
    this.eyebrow,
    this.eyebrowColor = AppTheme.cobalt,
    required this.title,
    this.subtitle,
    this.countBadge,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: eyebrowColor.withAlpha(220),
                    fontFamily: AppTheme.monoFont,
                    letterSpacing: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
              ],
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.65,
                        color: AppTheme.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (countBadge != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(14),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        countBadge!,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                          fontFamily: AppTheme.monoFont,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

/// Responsive two-column (or 1-column on mobile) grid builder.
class ObsidianResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  final double spacing;
  final double runSpacing;

  const ObsidianResponsiveGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.spacing = 14,
    this.runSpacing = 14,
  });

  @override
  Widget build(BuildContext context) {
    if (columns <= 1 || children.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: runSpacing),
            children[i],
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < children.length; i += columns) {
      final slice = children.sublist(
        i,
        (i + columns) > children.length ? children.length : i + columns,
      );
      if (i > 0) rows.add(SizedBox(height: runSpacing));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int j = 0; j < columns; j++) ...[
              if (j > 0) SizedBox(width: spacing),
              Expanded(
                child: j < slice.length ? slice[j] : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}
