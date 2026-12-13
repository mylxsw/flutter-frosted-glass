import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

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
  final GlobalKey _surfaceKey = GlobalKey();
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

    final effectiveInk = !widget.enabled
        ? theme.disabledInk
        : !theme.highContrast && LiquidLens.available(context)
        ? theme.primaryInk
        : ink;
    final effectiveTint = widget.enabled
        ? tint
        : tint.withValues(alpha: tint.a * 0.55);
    final isSplit =
        widget.state == GlassActionState.idle ||
        widget.state == GlassActionState.error;

    final Widget dropletGlyph = AnimatedSwitcher(
      duration: reduced
          ? GlassMotion.reducedDuration
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (widget.state) {
        GlassActionState.idle => Icon(
          widget.idleIcon,
          key: const ValueKey('idle_icon'),
          size: 17,
          color: effectiveInk,
        ),
        GlassActionState.busy => SizedBox(
          key: const ValueKey('busy'),
          width: 17,
          height: 17,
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
          size: 17,
          color: effectiveInk,
        ),
      },
    );

    final labelText = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: effectiveInk,
        fontSize: widget.size == GlassControlSize.sm ? 13 : 14,
        fontWeight: FontWeight.w600,
      ),
    );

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
                : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final actualSize = renderedSizeOr(
                  _surfaceKey,
                  Size(
                    constraints.hasBoundedWidth ? constraints.maxWidth : 180,
                    height,
                  ),
                );
                final tier = widget.state == GlassActionState.busy
                    ? GlassMaterialTier.prominent
                    : GlassMaterialTier.tinted;
                final hoverAlign = _canTap
                    ? normalizedPointerAlignment(_pointerPos, actualSize)
                    : null;
                final hoverLevel = _hovered && _canTap ? 1.0 : 0.0;

                // Idle & Error: separate floating circular glass droplet beside
                // the main capsule; Busy & Success: droplet merges into body.
                final Widget composite = Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: GlassSurface(
                        lensDepth: _pressed ? 1.55 : 1.15,
                        key: _surfaceKey,
                        tier: tier,
                        tint: effectiveTint,
                        borderColor: borderColor,
                        borderRadius: GlassRadii.pillRadius,
                        useBackdropGroup: widget.useBackdropGroup,
                        hoverAlignment: hoverAlign,
                        hoverIntensity: hoverLevel,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: height),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (!isSplit) ...[
                                  dropletGlyph,
                                  const SizedBox(width: GlassSpacing.xs),
                                ],
                                Flexible(child: labelText),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: reduced
                          ? GlassMotion.reducedDuration
                          : const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: isSplit ? 8 : 0,
                    ),
                    AnimatedContainer(
                      duration: reduced
                          ? GlassMotion.reducedDuration
                          : const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      width: isSplit ? height : 0,
                      height: height,
                      child: isSplit
                          ? GlassSurface(
                              lensDepth: _pressed ? 1.55 : 1.15,
                              tier: tier,
                              tint: effectiveTint,
                              borderColor: borderColor,
                              borderRadius: GlassRadii.pillRadius,
                              useBackdropGroup: widget.useBackdropGroup,
                              hoverAlignment: hoverAlign,
                              hoverIntensity: hoverLevel,
                              child: Center(child: dropletGlyph),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                );

                if (reduced) {
                  return composite;
                }
                return AnimatedBuilder(
                  animation: _pressController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pressController.value,
                      child: child,
                    );
                  },
                  child: composite,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
