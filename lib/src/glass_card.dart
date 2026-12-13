import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

/// A frosted-glass card with optional header/footer slots, hover sheen,
/// spring press physics, and selection emphasis.
class GlassCard extends StatefulWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.header,
    this.footer,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = GlassRadii.lgRadius,
    this.tier = GlassMaterialTier.regular,
    this.blurSigma = 16,
    this.tint,
    this.onTap,
    this.selected = false,
    this.enabled = true,
    this.showSpecularRim = true,
    this.semanticLabel,
    this.useBackdropGroup = false,
  });

  final Widget child;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry borderRadius;
  final GlassMaterialTier tier;
  final double blurSigma;
  final Color? tint;
  final VoidCallback? onTap;
  final bool selected;
  final bool enabled;
  final bool showSpecularRim;
  final String? semanticLabel;
  final bool useBackdropGroup;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;
  Offset? _pointerPos;

  bool get _isInteractive => widget.onTap != null && widget.enabled;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.9,
      upperBound: 1.1,
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _animateScale() {
    final target = !_isInteractive
        ? 1.0
        : _pressed
        ? 0.985
        : _hovered
        ? 1.012
        : 1.0;
    GlassMotion.animateSpring(
      _scaleController,
      target: target,
      spring: GlassMotion.snappy,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  void _activate() {
    if (!_isInteractive) {
      return;
    }
    if (GlassTheme.isTouchPlatform(context)) {
      HapticFeedback.lightImpact();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final spec = theme.tierSpec(widget.tier);
    final borderColor = widget.selected
        ? theme.accent
        : _hovered && _isInteractive
        ? Color.lerp(spec.borderColor, Colors.white, 0.25)
        : null;

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header != null) ...[
          DefaultTextStyle.merge(
            style: TextStyle(
              color: widget.enabled ? theme.primaryInk : theme.disabledInk,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
            child: widget.header!,
          ),
          const SizedBox(height: GlassSpacing.sm),
        ],
        DefaultTextStyle.merge(
          style: TextStyle(
            color: widget.enabled ? theme.primaryInk : theme.disabledInk,
            fontSize: 14,
            height: 1.45,
          ),
          child: widget.child,
        ),
        if (widget.footer != null) ...[
          const SizedBox(height: GlassSpacing.md),
          DefaultTextStyle.merge(
            style: TextStyle(
              color: widget.enabled ? theme.secondaryInk : theme.disabledInk,
              fontSize: 13,
            ),
            child: widget.footer!,
          ),
        ],
      ],
    );

    Widget buildSurface(Size size) {
      final surface = GlassSurface(
        lensDepth: _hovered ? 1.05 : .8,
        borderRadius: widget.borderRadius,
        blurSigma: widget.blurSigma,
        tint: widget.tint,
        tier: widget.tier,
        padding: widget.padding,
        borderColor: borderColor,
        showSpecularRim: widget.showSpecularRim,
        useBackdropGroup: widget.useBackdropGroup,
        hoverAlignment: _isInteractive
            ? normalizedPointerAlignment(_pointerPos, size)
            : null,
        hoverIntensity: _hovered && _isInteractive ? 1.0 : 0.0,
        child: Opacity(opacity: widget.enabled ? 1.0 : 0.72, child: body),
      );

      if (theme.reducedMotion) {
        return surface;
      }

      return AnimatedBuilder(
        animation: _scaleController,
        builder: (context, child) {
          return Transform.scale(scale: _scaleController.value, child: child);
        },
        child: surface,
      );
    }

    if (widget.onTap == null) {
      return Semantics(
        container: true,
        selected: widget.selected,
        label: widget.semanticLabel,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return buildSurface(constraints.biggest);
          },
        ),
      );
    }

    return Semantics(
      button: true,
      enabled: widget.enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GlassInteractiveWrapper(
        enabled: widget.enabled,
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
            _animateScale();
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
          onTapDown: _isInteractive
              ? (_) {
                  setState(() => _pressed = true);
                  _animateScale();
                }
              : null,
          onTapUp: _isInteractive
              ? (_) {
                  setState(() => _pressed = false);
                  _animateScale();
                }
              : null,
          onTapCancel: _isInteractive
              ? () {
                  setState(() => _pressed = false);
                  _animateScale();
                }
              : null,
          onTap: _isInteractive ? _activate : null,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return buildSurface(constraints.biggest);
            },
          ),
        ),
      ),
    );
  }
}
