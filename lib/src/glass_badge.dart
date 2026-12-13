import 'package:flutter/material.dart';

import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// A compact frosted-glass pill badge with semantic tone and optional
/// pulsing status indicator dot.
class GlassBadge extends StatefulWidget {
  const GlassBadge({
    super.key,
    required this.label,
    this.tone = GlassTone.neutral,
    this.leadingIcon,
    this.showDot = false,
    this.pulseDot = false,
    this.size = GlassControlSize.sm,
    this.useBackdropGroup = false,
  });

  final String label;
  final GlassTone tone;
  final IconData? leadingIcon;
  final bool showDot;
  final bool pulseDot;
  final GlassControlSize size;
  final bool useBackdropGroup;

  @override
  State<GlassBadge> createState() => _GlassBadgeState();
}

class _GlassBadgeState extends State<GlassBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(GlassBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showDot != widget.showDot ||
        oldWidget.pulseDot != widget.pulseDot) {
      _syncPulse();
    }
  }

  void _syncPulse() {
    final reduced = GlassTheme.of(context).reducedMotion;
    final shouldPulse = widget.showDot && widget.pulseDot && !reduced;
    if (shouldPulse) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final toneColor = theme.toneColor(widget.tone);
    final isNeutral = widget.tone == GlassTone.neutral;

    final height = switch (widget.size) {
      GlassControlSize.sm => 24.0,
      GlassControlSize.md => 28.0,
      GlassControlSize.lg => 34.0,
    };

    final fill = isNeutral
        ? theme.tierSpec(GlassMaterialTier.subtle).fillColor
        : toneColor.withValues(alpha: theme.isDark ? 0.86 : 0.90);

    final border = isNeutral
        ? theme.tierSpec(GlassMaterialTier.subtle).borderColor
        : Colors.white.withValues(alpha: theme.isDark ? 0.34 : 0.40);

    final ink =
        isNeutral || (!theme.highContrast && LiquidLens.available(context))
        ? theme.primaryInk
        : (toneColor.computeLuminance() > 0.52
              ? const Color(0xFF0B0B0C)
              : const Color(0xFFFFFFFF));

    return Semantics(
      label: widget.label,
      child: GlassSurface(
        lensDepth: .7,
        tier: GlassMaterialTier.subtle,
        blurSigma: 10,
        tint: fill,
        borderColor: border,
        borderRadius: GlassRadii.pillRadius,
        showShadow: false,
        useBackdropGroup: widget.useBackdropGroup,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: widget.size == GlassControlSize.sm ? 10 : 12,
              vertical: 3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.showDot) ...[
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, _) {
                      final scale = 1.0 + _pulseController.value * 0.35;
                      final dotColor = isNeutral ? theme.accent : toneColor;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor,
                            boxShadow: [
                              BoxShadow(
                                color: dotColor.withValues(alpha: 0.45),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                ],
                if (widget.leadingIcon != null) ...[
                  Icon(widget.leadingIcon, size: 13, color: ink),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: widget.size == GlassControlSize.sm
                          ? 11.5
                          : 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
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
