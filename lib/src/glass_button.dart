import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'liquid_backdrop.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

/// Visual prominence variants for [GlassButton].
enum GlassButtonVariant { regular, tinted, subtle }

/// A frosted-glass button with pointer hover sheen, snappy spring press
/// compression, keyboard navigation, and accessible minimum hit targets.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.leading,
    this.trailing,
    this.variant = GlassButtonVariant.regular,
    this.size = GlassControlSize.md,
    this.borderRadius = GlassRadii.pillRadius,
    this.expanded = false,
    this.semanticLabel,
    this.blurSigma,
    this.useBackdropGroup = false,
    this.tint,
    this.foregroundColor,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Widget? leading;
  final Widget? trailing;
  final GlassButtonVariant variant;
  final GlassControlSize size;
  final BorderRadiusGeometry borderRadius;
  final bool expanded;
  final String? semanticLabel;
  final double? blurSigma;
  final bool useBackdropGroup;
  final Color? tint;
  final Color? foregroundColor;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton>
    with SingleTickerProviderStateMixin {
  final GlobalKey _surfaceKey = GlobalKey();
  final FocusNode _focusNode = FocusNode(debugLabel: 'GlassButton');
  late final AnimationController _scaleController;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  Offset? _pointerPos;

  bool get _enabled => widget.onPressed != null;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.85,
      upperBound: 1.1,
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  void _updateScale() {
    final target = !_enabled
        ? 1.0
        : _pressed
        ? 0.965
        : _hovered
        ? 1.015
        : 1.0;
    GlassMotion.animateSpring(
      _scaleController,
      target: target,
      spring: GlassMotion.snappy,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  void _activate() {
    if (!_enabled) {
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
    final tier = switch (widget.variant) {
      GlassButtonVariant.regular => GlassMaterialTier.regular,
      GlassButtonVariant.tinted => GlassMaterialTier.tinted,
      GlassButtonVariant.subtle => GlassMaterialTier.subtle,
    };
    final spec = theme.tierSpec(tier);
    final height = GlassTheme.controlHeight(widget.size);
    final horizontalPad = switch (widget.size) {
      GlassControlSize.sm => 14.0,
      GlassControlSize.md => 18.0,
      GlassControlSize.lg => 22.0,
    };

    final ink = !_enabled
        ? theme.disabledInk
        : widget.foregroundColor ??
              (widget.variant == GlassButtonVariant.tinted
                  ? theme.onAccent
                  : theme.primaryInk);

    final borderColor = !_enabled
        ? spec.borderColor.withValues(alpha: spec.borderColor.a * 0.5)
        : _hovered
        ? Color.lerp(spec.borderColor, Colors.white, 0.25)
        : spec.borderColor;

    final customTint = widget.tint;
    final tint = !_enabled
        ? (customTint ?? spec.fillColor).withValues(
            alpha: (customTint ?? spec.fillColor).a * 0.65,
          )
        : customTint != null
        ? (_pressed
              ? Color.lerp(customTint, Colors.black, 0.10)
              : _hovered
              ? Color.lerp(customTint, Colors.white, 0.08)
              : customTint)
        : _pressed && widget.variant == GlassButtonVariant.tinted
        ? theme.accentPressed.withValues(alpha: spec.fillColor.a)
        : _hovered && widget.variant == GlassButtonVariant.tinted
        ? theme.accentHover.withValues(alpha: spec.fillColor.a)
        : null;

    final row = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.leading != null) ...[
          widget.leading!,
          const SizedBox(width: GlassSpacing.xs),
        ],
        Flexible(child: widget.child),
        if (widget.trailing != null) ...[
          const SizedBox(width: GlassSpacing.xs),
          widget.trailing!,
        ],
      ],
    );

    final labelStyle = TextStyle(
      color: ink,
      fontSize: widget.size == GlassControlSize.sm ? 13 : 14,
      fontWeight: FontWeight.w600,
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      child: GlassInteractiveWrapper(
        focusNode: _focusNode,
        enabled: _enabled,
        focused: _focused,
        borderRadius: widget.borderRadius,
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
          onTapDown: _enabled
              ? (_) {
                  setState(() => _pressed = true);
                  _updateScale();
                }
              : null,
          onTapUp: _enabled
              ? (details) {
                  if (details.kind == PointerDeviceKind.mouse) {
                    // Record the mouse opener before its callback pushes a route.
                    _focusNode.requestFocus();
                  }
                  setState(() => _pressed = false);
                  _updateScale();
                }
              : null,
          onTapCancel: _enabled
              ? () {
                  setState(() => _pressed = false);
                  _updateScale();
                }
              : null,
          onTap: _enabled ? _activate : null,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final actualSize = renderedSizeOr(
                _surfaceKey,
                Size(
                  constraints.hasBoundedWidth ? constraints.maxWidth : 160,
                  height,
                ),
              );
              final surface = GlassSurface(
                key: _surfaceKey,
                tier: tier,
                blurSigma: widget.blurSigma ?? spec.blurSigma,
                tint: tint,
                borderColor: borderColor,
                borderRadius: widget.borderRadius,
                useBackdropGroup: widget.useBackdropGroup,
                hoverAlignment: _enabled
                    ? normalizedPointerAlignment(_pointerPos, actualSize)
                    : null,
                hoverIntensity: _hovered && _enabled ? 1.0 : 0.0,
                child: LiquidLens.wrap(
                  context,
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: height),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPad,
                        vertical: 6,
                      ),
                      child: IconTheme.merge(
                        data: IconThemeData(color: ink, size: 18),
                        child: DefaultTextStyle.merge(
                          style: labelStyle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          child: row,
                        ),
                      ),
                    ),
                  ),
                ),
              );

              if (theme.reducedMotion) {
                return surface;
              }
              return AnimatedBuilder(
                animation: _scaleController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleController.value,
                    child: child,
                  );
                },
                child: surface,
              );
            },
          ),
        ),
      ),
    );
  }
}
