import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

/// Lifecycle states for [GlassActionButton].
enum GlassActionState { idle, busy, success, error }

/// An asynchronous morphing frosted-glass action button with a trailing droplet
/// pill that merges into a spinner during [GlassActionState.busy] and prevents
/// duplicate re-entry while busy.
class GlassActionButton extends StatefulWidget {
  const GlassActionButton({
    super.key,
    required this.state,
    required this.onPressed,
    required this.idleLabel,
    this.busyLabel = 'Working…',
    this.successLabel = 'Done',
    this.errorLabel = 'Retry',
    this.idleIcon = Icons.arrow_forward_rounded,
    this.size = GlassControlSize.md,
    this.enabled = true,
    this.semanticLabel,
    this.useBackdropGroup = false,
  });

  final GlassActionState state;
  final VoidCallback? onPressed;
  final String idleLabel;
  final String busyLabel;
  final String successLabel;
  final String errorLabel;
  final IconData idleIcon;
  final GlassControlSize size;
  final bool enabled;
  final String? semanticLabel;
  final bool useBackdropGroup;

  @override
  State<GlassActionButton> createState() => _GlassActionButtonState();
}

class _GlassActionButtonState extends State<GlassActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  Offset? _pointerPos;

  bool get _canTap =>
      widget.enabled &&
      widget.onPressed != null &&
      widget.state != GlassActionState.busy;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.85,
      upperBound: 1.1,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _updateScale() {
    final target = !_canTap
        ? 1.0
        : _pressed
        ? 0.965
        : _hovered
        ? 1.012
        : 1.0;
    GlassMotion.animateSpring(
      _pressController,
      target: target,
      spring: GlassMotion.snappy,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  void _activate() {
    if (!_canTap) {
      return;
    }
    if (GlassTheme.isTouchPlatform(context)) {
      HapticFeedback.lightImpact();
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final height = GlassTheme.controlHeight(widget.size);
    final reduced = theme.reducedMotion;

    final (label, tint, borderColor, ink) = switch (widget.state) {
      GlassActionState.idle => (
        widget.idleLabel,
        theme.tierSpec(GlassMaterialTier.tinted).fillColor,
        theme.tierSpec(GlassMaterialTier.tinted).borderColor,
        theme.onAccent,
      ),
      GlassActionState.busy => (
        widget.busyLabel,
        theme.tierSpec(GlassMaterialTier.prominent).fillColor,
        theme.accent,
        theme.primaryInk,
      ),
      GlassActionState.success => (
        widget.successLabel,
        theme.success.withValues(alpha: theme.isDark ? 0.90 : 0.92),
        theme.success,
        theme.success.computeLuminance() > 0.45
            ? const Color(0xFF0B0B0C)
            : const Color(0xFFFFFFFF),
      ),
      GlassActionState.error => (
        widget.errorLabel,
        theme.danger.withValues(alpha: theme.isDark ? 0.90 : 0.92),
        theme.danger,
        theme.danger.computeLuminance() > 0.45
            ? const Color(0xFF0B0B0C)
            : const Color(0xFFFFFFFF),
      ),
    };

    final effectiveInk = widget.enabled ? ink : theme.disabledInk;
    final effectiveTint = widget.enabled
        ? tint
        : tint.withValues(alpha: tint.a * 0.55);

    final Widget leadingOrTrailing = AnimatedSwitcher(
      duration: reduced
          ? GlassMotion.reducedDuration
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (widget.state) {
        GlassActionState.idle => Container(
          key: const ValueKey('droplet'),
          width: height - 14,
          height: height - 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: widget.enabled ? 0.28 : 0.14),
            border: Border.all(
              color: Colors.white.withValues(
                alpha: widget.enabled ? 0.45 : 0.20,
              ),
            ),
          ),
          child: Icon(widget.idleIcon, size: 16, color: effectiveInk),
        ),
        GlassActionState.busy => SizedBox(
          key: const ValueKey('busy'),
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
          ),
        ),
        GlassActionState.success => Icon(
          Icons.check_rounded,
          key: const ValueKey('success'),
          size: 18,
          color: effectiveInk,
        ),
        GlassActionState.error => Icon(
          Icons.refresh_rounded,
          key: const ValueKey('error'),
          size: 18,
          color: effectiveInk,
        ),
      },
    );

    final rowChildren = widget.state == GlassActionState.idle
        ? [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: effectiveInk,
                  fontSize: widget.size == GlassControlSize.sm ? 13 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: GlassSpacing.sm),
            leadingOrTrailing,
          ]
        : [
            leadingOrTrailing,
            const SizedBox(width: GlassSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: effectiveInk,
                  fontSize: widget.size == GlassControlSize.sm ? 13 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ];

    return Semantics(
      button: true,
      enabled: _canTap,
      liveRegion: widget.state != GlassActionState.idle,
      label: widget.semanticLabel ?? label,
      child: GlassInteractiveWrapper(
        enabled: _canTap,
        focused: _focused,
        borderRadius: GlassRadii.pillRadius,
        cursor: widget.state == GlassActionState.busy
            ? SystemMouseCursors.wait
            : null,
        onFocusChange: (focused) {
          if (_focused != focused) {
            setState(() => _focused = focused);
          }
        },
        onHoverChange: (hovered) {
          if (_hovered != hovered) {
            setState(() => _hovered = hovered);
            _updateScale();
          }
        },
        onPointerMove: (pos) {
          if (_pointerPos != pos) {
            setState(() => _pointerPos = pos);
          }
        },
        onActivate: _activate,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _canTap
              ? (_) {
                  setState(() => _pressed = true);
                  _updateScale();
                }
              : null,
          onTapUp: _canTap
              ? (_) {
                  setState(() => _pressed = false);
                  _updateScale();
                }
              : null,
          onTapCancel: _canTap
              ? () {
                  setState(() => _pressed = false);
                  _updateScale();
                }
              : null,
          onTap: _canTap ? _activate : null,
          child: AnimatedSize(
            duration: reduced
                ? GlassMotion.reducedDuration
                : const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final approxSize = Size(
                  constraints.hasBoundedWidth ? constraints.maxWidth : 180,
                  height,
                );
                final surface = GlassSurface(
                  tier: widget.state == GlassActionState.busy
                      ? GlassMaterialTier.prominent
                      : GlassMaterialTier.tinted,
                  tint: effectiveTint,
                  borderColor: borderColor,
                  borderRadius: GlassRadii.pillRadius,
                  useBackdropGroup: widget.useBackdropGroup,
                  hoverAlignment: _canTap
                      ? normalizedPointerAlignment(_pointerPos, approxSize)
                      : null,
                  hoverIntensity: _hovered && _canTap ? 1.0 : 0.0,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: height),
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 18,
                        right: widget.state == GlassActionState.idle ? 8 : 18,
                        top: 6,
                        bottom: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: rowChildren,
                      ),
                    ),
                  ),
                );

                if (reduced) {
                  return surface;
                }
                return AnimatedBuilder(
                  animation: _pressController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pressController.value,
                      child: child,
                    );
                  },
                  child: surface,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
