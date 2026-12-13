import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
    final liquid =
        LiquidLens.available(context) &&
        widget.variant == GlassButtonVariant.regular &&
        widget.tint == null &&
        widget.borderRadius == GlassRadii.pillRadius &&
        !theme.highContrast;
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
              (widget.variant == GlassButtonVariant.tinted &&
                      (theme.highContrast || !LiquidLens.available(context))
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
            if (!liquid) _updateScale();
          }
        },
        onPointerMove: (pos) {
          if (!liquid && _pointerPos != pos) {
            setState(() => _pointerPos = pos);
          }
        },
        onActivate: _activate,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled
              ? (_) {
                  setState(() => _pressed = true);
                  if (!liquid) _updateScale();
                }
              : null,
          onTapUp: _enabled
              ? (details) {
                  if (details.kind == PointerDeviceKind.mouse) {
                    // Record the mouse opener before its callback pushes a route.
                    _focusNode.requestFocus();
                  }
                  setState(() => _pressed = false);
                  if (!liquid) _updateScale();
                }
              : null,
          onTapCancel: _enabled
              ? () {
                  setState(() => _pressed = false);
                  if (!liquid) _updateScale();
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
              final content = ConstrainedBox(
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
              );
              if (liquid) {
                return _LiquidButtonFace(
                  key: _surfaceKey,
                  size: actualSize,
                  hovered: _enabled && _hovered,
                  enabled: _enabled,
                  reduced: theme.reducedMotion,
                  dark: theme.isDark,
                  child: content,
                );
              }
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
                child: content,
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

// Button springs, bounded pull and press light adapted from bilalgursen/liquid-glass.
// Copyright (c) 2026 Bilal Abdullah Gürşen. MIT, docs/licenses/liquid-glass-MIT.txt.
class _Spring {
  double value = 0;
  double velocity = 0;

  void step(double goal, double omega, double damping, double dt) {
    velocity +=
        (omega * omega * (goal - value) - 2 * damping * omega * velocity) * dt;
    value += velocity * dt;
    if ((value - goal).abs() < .0005 && velocity.abs() < .005) {
      value = goal;
      velocity = 0;
    }
  }
}

class _LiquidButtonFace extends StatefulWidget {
  const _LiquidButtonFace({
    super.key,
    required this.size,
    required this.hovered,
    required this.enabled,
    required this.reduced,
    required this.dark,
    required this.child,
  });
  final Size size;
  final bool hovered;
  final bool enabled;
  final bool reduced;
  final bool dark;
  final Widget child;

  @override
  State<_LiquidButtonFace> createState() => _LiquidButtonFaceState();
}

class _LiquidButtonFaceState extends State<_LiquidButtonFace>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _spread = _Spring();
  final _press = _Spring(), _hoverX = _Spring(), _hoverY = _Spring();
  final _pullX = _Spring(), _pullY = _Spring(), _glow = _Spring();
  Duration _last = Duration.zero;
  int? _pointer;
  Offset _position = Offset.zero, _down = Offset.zero;
  double _hold = 0;

  void _wake() {
    if (!_ticker.isActive && !widget.reduced) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(_LiquidButtonFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || widget.reduced) {
      _pointer = null;
      _hold = 0;
      _ticker.stop();
      for (final s in [
        _press,
        _hoverX,
        _hoverY,
        _pullX,
        _pullY,
        _glow,
        _spread,
      ]) {
        s.value = s.velocity = 0;
      }
    } else if (oldWidget.hovered != widget.hovered) {
      _wake();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // Observe pointer travel independently of the tap recognizer. Leaving the
  // target cancels activation but the pull continues until release/cancel.
  void _start(PointerDownEvent event) {
    if (_pointer != null ||
        !widget.enabled ||
        widget.reduced ||
        event.buttons != 1) {
      return;
    }
    _pointer = event.pointer;
    _down = _position = event.localPosition - context.size!.center(Offset.zero);
    if (_glow.value < .08) _spread.value = _spread.velocity = 0;
    _hold = .20;
    _wake();
  }

  void _end(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _wake();
  }

  Offset _pull(Size size) {
    final long = size.longestSide;
    final small = long <= 72;
    final reach = small ? 4 + .15 * long : math.min(10.0, 3 + .04 * long);
    double band(double value, double initial, double length) {
      final delta = small
          ? value - initial
          : value - value.clamp(-length / 2, length / 2);
      return delta * .55 / (1 + .55 * delta.abs() / reach);
    }

    return Offset(
      band(_position.dx, _down.dx, size.width),
      band(_position.dy, _down.dy, size.height),
    );
  }

  void _tick(Duration now) {
    final seconds = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 30);
    _last = now;
    final held = _pointer != null;
    final size = context.size!;
    final pull = held ? _pull(size) : Offset.zero;
    final hover = widget.hovered ? 1.0 : 0.0;
    final steps = math.max(1, (seconds * 120).ceil());
    final dt = seconds / steps;
    final omega = held ? 6.28 / (.18 + .0005 * size.longestSide) : 12.56;
    for (var i = 0; i < steps; i++) {
      _hold = math.max(0, _hold - dt);
      _press.step(held ? 1 : 0, 16, .60, dt);
      _hoverX.step(hover, 17, .42, dt);
      _hoverY.step(hover, 12, .34, dt);
      _pullX.step(pull.dx, omega, held ? 1 : .58, dt);
      _pullY.step(pull.dy, omega, held ? 1 : .58, dt);
      final lit = held || _hold > 0;
      _glow.step(lit ? 1 : 0, lit ? 26 : 5.5, 1, dt);
      _spread.step(lit || _glow.value > .004 ? 1 : 0, 5, 1, dt);
    }
    if (seconds > 0 &&
        _hold == 0 &&
        _glow.value == (held ? 1 : 0) &&
        _spread.value == (held ? 1 : 0) &&
        _press.value == (held ? 1 : 0) &&
        _hoverX.value == hover &&
        _hoverY.value == hover &&
        _pullX.value == pull.dx &&
        _pullY.value == pull.dy) {
      _ticker.stop();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final press = _press.value.clamp(0.0, 1.0);
    final aim = _position.distance > .5 && (widget.hovered || _pointer != null)
        ? _position / _position.distance
        : Offset.zero;
    final maxGrow = 12 / math.max(1.0, size.width);
    final body = 1 + math.min(.08, maxGrow) * _press.value;
    final label = body + math.min(.04, maxGrow) * _hoverX.value * (1 - press);
    double stretch(_Spring axis, double length) =>
        (axis.value.abs() * .5 / math.max(1.0, length) +
                axis.velocity.abs() * .00007)
            .clamp(0.0, size.longestSide <= 72 ? .2 : .12);
    final sx = 1 + stretch(_pullX, size.width);
    final sy = 1 + stretch(_pullY, size.height);
    final light = LensLight(
      press: press,
      aim: aim,
      touch: _down,
      glow: _glow.value,
      spread: _spread.value,
      white: (widget.dark ? .16 : .30) * press,
      growth: Offset(
        (size.width * (body - 1) + .16 * size.height * _hoverX.value) / 2,
        (size.height * (body - 1) + .16 * size.height * _hoverY.value) / 2,
      ),
    );
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _start,
      onPointerMove: (event) {
        if (event.pointer != _pointer) return;
        _position = event.localPosition - context.size!.center(Offset.zero);
        _wake();
      },
      onPointerHover: (event) {
        if (!widget.reduced && widget.enabled) {
          setState(
            () => _position =
                event.localPosition - context.size!.center(Offset.zero),
          );
        }
      },
      onPointerUp: _end,
      onPointerCancel: _end,
      child: Transform.translate(
        offset: Offset(_pullX.value, _pullY.value),
        child: Transform.scale(
          scaleX: sx / math.sqrt(sy),
          scaleY: sy / math.sqrt(sx),
          child: LiquidLens.wrap(
            context,
            Transform.scale(scale: label, child: widget.child),
            light,
          ),
        ),
      ),
    );
  }
}
