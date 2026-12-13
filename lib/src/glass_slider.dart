import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// A frosted-glass slider whose circular thumb expands into a glass lens pill
/// during drag with an optional floating tabular value bubble and discrete ticks.
class GlassSlider extends StatefulWidget {
  const GlassSlider({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.labelFormatter,
    this.showValueBubble = true,
    this.enabled = true,
    this.semanticLabel,
    this.useBackdropGroup = false,
  }) : assert(max > min),
       assert(divisions == null || divisions > 0);

  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final String Function(double value)? labelFormatter;
  final bool showValueBubble;
  final bool enabled;
  final String? semanticLabel;
  final bool useBackdropGroup;

  @override
  State<GlassSlider> createState() => _GlassSliderState();
}

class _GlassSliderState extends State<GlassSlider> {
  static const double _trackHeight = 10;
  static const double _thumbIdleWidth = 36;
  static const double _thumbIdleHeight = 22;
  static const double _thumbDragWidth = 48;
  static const double _thumbDragHeight = 28;

  final _focus = FocusNode(debugLabel: 'GlassSlider');
  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool _dragging = false;
  bool _focused = false;
  bool _hovered = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  double get _normalizedValue {
    final span = widget.max - widget.min;
    return ((widget.value - widget.min) / span).clamp(0.0, 1.0);
  }

  double _snapValue(double raw) {
    final clamped = raw.clamp(widget.min, widget.max);
    if (widget.divisions == null) {
      return clamped;
    }
    final step = (widget.max - widget.min) / widget.divisions!;
    final snappedIndex = ((clamped - widget.min) / step).round();
    return (widget.min + snappedIndex * step).clamp(widget.min, widget.max);
  }

  String _formatValue(double v) {
    if (widget.labelFormatter != null) {
      return widget.labelFormatter!(v);
    }
    if (widget.min == 0.0 && widget.max == 1.0) {
      return '${(v * 100).round()}%';
    }
    return v.toStringAsFixed(widget.divisions != null ? 0 : 1);
  }

  void _updateFromLocalX(double localX, double width) {
    if (!_isInteractive || width <= 0) {
      return;
    }
    const padding = _thumbDragWidth / 2;
    final usable = (width - padding * 2).clamp(1.0, 4000.0);
    final ratio = ((localX - padding) / usable).clamp(0.0, 1.0);
    final next = _snapValue(widget.min + ratio * (widget.max - widget.min));
    if (next != widget.value) {
      if (widget.divisions != null && GlassTheme.isTouchPlatform(context)) {
        HapticFeedback.selectionClick();
      }
      widget.onChanged?.call(next);
    }
  }

  void _stepBy(double direction, {bool large = false}) {
    if (!_isInteractive) {
      return;
    }
    final span = widget.max - widget.min;
    final delta = widget.divisions != null
        ? (span / widget.divisions!) * (large ? 2 : 1)
        : span * (large ? 0.10 : 0.05);
    final next = _snapValue(widget.value + delta * direction);
    if (next != widget.value) {
      widget.onChanged?.call(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final reduced = theme.reducedMotion;
    final t = _normalizedValue;
    final liquid =
        _isInteractive && !theme.highContrast && LiquidLens.available(context);
    final expanded = !reduced && _dragging;
    final thumbW = expanded ? _thumbDragWidth : _thumbIdleWidth;
    final thumbH = expanded ? _thumbDragHeight : _thumbIdleHeight;
    const pad = _thumbDragWidth / 2;
    final formatted = _formatValue(widget.value);
    final stepDelta = widget.divisions != null
        ? (widget.max - widget.min) / widget.divisions!
        : (widget.max - widget.min) * 0.05;

    return Semantics(
      slider: true,
      enabled: _isInteractive,
      label: widget.semanticLabel,
      value: formatted,
      increasedValue: _formatValue(_snapValue(widget.value + stepDelta)),
      decreasedValue: _formatValue(_snapValue(widget.value - stepDelta)),
      onIncrease: _isInteractive ? () => _stepBy(1) : null,
      onDecrease: _isInteractive ? () => _stepBy(-1) : null,
      child: GlassInteractiveWrapper(
        focusNode: _focus,
        enabled: _isInteractive,
        focused: _focused,
        borderRadius: GlassRadii.pillRadius,
        cursor: _isInteractive
            ? (_dragging
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab)
            : SystemMouseCursors.forbidden,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowRight): _SliderStepIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _SliderStepIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowRight, shift: true):
              _SliderStepIntent(1, large: true),
          SingleActivator(LogicalKeyboardKey.arrowLeft, shift: true):
              _SliderStepIntent(-1, large: true),
          SingleActivator(LogicalKeyboardKey.home): _SliderBoundaryIntent(
            toMax: false,
          ),
          SingleActivator(LogicalKeyboardKey.end): _SliderBoundaryIntent(
            toMax: true,
          ),
        },
        actions: <Type, Action<Intent>>{
          _SliderStepIntent: CallbackAction<_SliderStepIntent>(
            onInvoke: (intent) {
              _stepBy(intent.direction, large: intent.large);
              return null;
            },
          ),
          _SliderBoundaryIntent: CallbackAction<_SliderBoundaryIntent>(
            onInvoke: (intent) {
              if (_isInteractive) {
                widget.onChanged?.call(intent.toMax ? widget.max : widget.min);
              }
              return null;
            },
          ),
        },
        onFocusChange: (focused) {
          if (_focused != focused) {
            setState(() => _focused = focused);
          }
        },
        onHoverChange: (hovered) {
          if (_hovered != hovered) {
            setState(() => _hovered = hovered);
          }
        },
        onPointerMove: (_) {},
        onActivate: null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : 260.0;
            final usable = (width - pad * 2).clamp(1.0, 4000.0);
            final thumbCenterX = pad + t * usable;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _isInteractive
                  ? (details) {
                      _focus.requestFocus();
                      widget.onChangeStart?.call(widget.value);
                      _updateFromLocalX(details.localPosition.dx, width);
                      widget.onChangeEnd?.call(widget.value);
                    }
                  : null,
              onHorizontalDragStart: _isInteractive
                  ? (details) {
                      _focus.requestFocus();
                      setState(() => _dragging = true);
                      widget.onChangeStart?.call(widget.value);
                      _updateFromLocalX(details.localPosition.dx, width);
                    }
                  : null,
              onHorizontalDragUpdate: _isInteractive
                  ? (details) =>
                        _updateFromLocalX(details.localPosition.dx, width)
                  : null,
              onHorizontalDragEnd: _isInteractive
                  ? (_) {
                      setState(() => _dragging = false);
                      widget.onChangeEnd?.call(widget.value);
                    }
                  : null,
              onHorizontalDragCancel: _isInteractive
                  ? () {
                      setState(() => _dragging = false);
                      widget.onChangeEnd?.call(widget.value);
                    }
                  : null,
              child: SizedBox(
                width: width,
                height: 48,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    Positioned(
                      left: pad,
                      right: pad,
                      child: GlassSurface(
                        tier: GlassMaterialTier.subtle,
                        blurSigma: 8,
                        borderRadius: GlassRadii.pillRadius,
                        showShadow: false,
                        useBackdropGroup: widget.useBackdropGroup,
                        child: SizedBox(
                          height: _trackHeight,
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              FractionallySizedBox(
                                widthFactor: t,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: GlassRadii.pillRadius,
                                    color: liquid
                                        ? theme.accent.withValues(alpha: .52)
                                        : _isInteractive
                                        ? theme.accent
                                        : theme.disabledInk,
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                              if (widget.divisions != null &&
                                  widget.divisions! <= 20)
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    for (var i = 0; i <= widget.divisions!; i++)
                                      Container(
                                        width: 3,
                                        height: 3,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white.withValues(
                                            alpha: 0.65,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (widget.showValueBubble && (_dragging || _focused))
                      Positioned(
                        left: (thumbCenterX - 28).clamp(
                          0.0,
                          math.max(0.0, width - 56),
                        ),
                        top: -26,
                        child: GlassSurface(
                          tier: GlassMaterialTier.prominent,
                          blurSigma: 12,
                          borderRadius: GlassRadii.pillRadius,
                          useBackdropGroup: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            formatted,
                            style: TextStyle(
                              color: theme.primaryInk,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: thumbCenterX - _thumbDragWidth / 2,
                      width: _thumbDragWidth,
                      child: Center(
                        child: AnimatedContainer(
                          duration: reduced
                              ? GlassMotion.reducedDuration
                              : const Duration(milliseconds: 140),
                          curve: Curves.easeOutBack,
                          width: thumbW,
                          height: thumbH,
                          child: liquid
                              ? LiquidLens.wrap(
                                  context,
                                  const SizedBox.expand(),
                                  LensLight(
                                    thumb: true,
                                    press: expanded
                                        ? 1
                                        : (_focused || _hovered ? .84 : .68),
                                    paintTrack: (canvas) {
                                      final rail = Rect.fromLTWH(
                                        -t * usable,
                                        -_trackHeight / 2,
                                        usable,
                                        _trackHeight,
                                      );
                                      final rounded = RRect.fromRectAndRadius(
                                        rail,
                                        const Radius.circular(5),
                                      );
                                      canvas.clipRRect(rounded);
                                      canvas.drawColor(
                                        liquidTint(theme.subtle.fillColor),
                                        BlendMode.srcOver,
                                      );
                                      canvas.drawRect(
                                        Rect.fromLTRB(
                                          rail.left,
                                          rail.top,
                                          0,
                                          rail.bottom,
                                        ),
                                        Paint()
                                          ..color = theme.accent.withValues(
                                            alpha: .52,
                                          ),
                                      );
                                      final count = widget.divisions;
                                      if (count != null && count <= 20) {
                                        final tick = Paint()
                                          ..color = Colors.white.withValues(
                                            alpha: .65,
                                          );
                                        for (var i = 0; i <= count; i++) {
                                          canvas.drawCircle(
                                            Offset(
                                              rail.left +
                                                  3.5 +
                                                  (usable - 7) * i / count,
                                              0,
                                            ),
                                            1.5,
                                            tick,
                                          );
                                        }
                                      }
                                    },
                                  ),
                                )
                              : GlassSurface(
                                  tier: GlassMaterialTier.prominent,
                                  blurSigma: expanded ? 10 : 0,
                                  tint: !_isInteractive
                                      ? theme.disabledInk
                                      : expanded
                                      ? (theme.isDark
                                            ? const Color(0x3DFFFFFF)
                                            : const Color(0x4DFFFFFF))
                                      : const Color(0xFFFFFFFF),
                                  borderRadius: GlassRadii.pillRadius,
                                  useBackdropGroup: false,
                                  borderColor: _isInteractive
                                      ? (expanded
                                            ? Colors.white.withValues(
                                                alpha: 0.85,
                                              )
                                            : _hovered
                                            ? theme.accent.withValues(
                                                alpha: 0.65,
                                              )
                                            : (theme.isDark
                                                  ? const Color(0x4DFFFFFF)
                                                  : const Color(0x1A000000)))
                                      : theme.disabledInk,
                                  child: const SizedBox.expand(),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SliderStepIntent extends Intent {
  const _SliderStepIntent(this.direction, {this.large = false});
  final double direction;
  final bool large;
}

class _SliderBoundaryIntent extends Intent {
  const _SliderBoundaryIntent({required this.toMax});
  final bool toMax;
}
