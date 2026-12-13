import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// A frosted-glass toggle switch whose glass thumb stretches softly during
/// press and horizontal drag before snapping into position.
class GlassSwitch extends StatefulWidget {
  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.semanticLabel,
    this.accentColor,
    this.enabled = true,
    this.useBackdropGroup = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final String? semanticLabel;
  final Color? accentColor;
  final bool enabled;
  final bool useBackdropGroup;

  @override
  State<GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<GlassSwitch>
    with SingleTickerProviderStateMixin {
  static const double _trackWidth = 56;
  static const double _trackHeight = 32;
  static const double _thumbBase = 26;
  static const double _thumbBaseWidth = 32;
  static const double _thumbStretched = 38;
  static const double _inset = 3;

  final _focusNode = FocusNode();
  late final AnimationController _positionController;
  bool _pressed = false;
  bool _dragging = false;
  bool _focused = false;
  bool _hovered = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _positionController = AnimationController(
      vsync: this,
      value: widget.value ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(GlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_dragging) {
      GlassMotion.animateSpring(
        _positionController,
        target: widget.value ? 1.0 : 0.0,
        spring: GlassMotion.snappy,
        reducedMotion: GlassMotion.shouldReduceMotion(context),
      );
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _positionController.dispose();
    super.dispose();
  }

  void _toggle([bool? nextValue]) {
    if (!_isInteractive) {
      return;
    }
    if (LiquidLens.available(context)) _focusNode.requestFocus();
    final target = nextValue ?? !widget.value;
    if (GlassTheme.isTouchPlatform(context)) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged?.call(target);
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final liquid =
        LiquidLens.available(context) && !theme.highContrast && _isInteractive;
    final accent = widget.accentColor ?? theme.accent;
    final reduced = theme.reducedMotion;

    final track = AnimatedBuilder(
      animation: _positionController,
      builder: (context, _) {
        final t = _positionController.value.clamp(0.0, 1.0);
        final activeLens = !reduced && (_pressed || _dragging);
        final thumbWidth = activeLens ? _thumbStretched : _thumbBaseWidth;
        final thumbHeight = activeLens ? _thumbBase + 2 : _thumbBase;
        final maxTravel = _trackWidth - thumbWidth - _inset * 2;
        final thumbLeft = _inset + t * maxTravel;

        final offFill = theme.isDark
            ? const Color(0x2EFFFFFF)
            : const Color(0x38000000);
        final onFill = accent.withValues(alpha: theme.isDark ? 0.85 : 0.92);
        final trackFill = Color.lerp(offFill, onFill, t)!;
        final effectiveFill = _isInteractive
            ? trackFill
            : trackFill.withValues(alpha: trackFill.a * 0.62);

        final borderColor = t > 0.5
            ? Color.lerp(
                accent,
                Colors.white,
                _hovered && _isInteractive ? 0.45 : 0.25,
              )!
            : (_hovered && _isInteractive
                  ? (theme.isDark
                        ? const Color(0x45FFFFFF)
                        : const Color(0x30000000))
                  : (theme.isDark
                        ? const Color(0x2BFFFFFF)
                        : const Color(0x22000000)));

        return SizedBox(
          width: _trackWidth,
          height: _trackHeight,
          child: GlassSurface(
            lensDepth: 0,
            tier: t > 0.5 ? GlassMaterialTier.tinted : GlassMaterialTier.subtle,
            clipBehavior: liquid ? Clip.none : Clip.antiAlias,
            blurSigma: liquid ? 0 : 10,
            tint: effectiveFill,
            borderColor: borderColor,
            borderRadius: GlassRadii.pillRadius,
            useBackdropGroup: widget.useBackdropGroup,
            showShadow: false,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (liquid)
                  Positioned(
                    left:
                        _inset +
                        t * (_trackWidth - _thumbBaseWidth - 2 * _inset),
                    top: _inset,
                    width: _thumbBaseWidth,
                    height: _thumbBase,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: activeLens ? 1.0 : 0.0),
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      builder: (context, held, child) {
                        final mix = reduced
                            ? 0.0
                            : 1 - (1 - held) * (1 - 4 * t * (1 - t));
                        return LiquidLens.wrap(
                          context,
                          const SizedBox.expand(),
                          LensLight(
                            thumb: true,
                            press: mix,
                            growth: Offset(7 * mix, 5 * mix),
                            paintTrack: (canvas) {
                              final center = Offset(
                                (.5 - t) *
                                    (_trackWidth -
                                        _thumbBaseWidth -
                                        2 * _inset),
                                0,
                              );
                              canvas.drawRRect(
                                RRect.fromRectAndRadius(
                                  Rect.fromCenter(
                                    center: center,
                                    width: _trackWidth,
                                    height: _trackHeight,
                                  ),
                                  const Radius.circular(16),
                                ),
                                Paint()
                                  ..color = effectiveFill.withValues(
                                    alpha: effectiveFill.a * .76,
                                  ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  )
                else
                  AnimatedPositioned(
                    duration: Duration.zero,
                    left: thumbLeft,
                    top: (_trackHeight - thumbHeight) / 2 - 1,
                    child: AnimatedContainer(
                      duration: reduced
                          ? GlassMotion.reducedDuration
                          : const Duration(milliseconds: 120),
                      curve: Curves.easeOutBack,
                      width: thumbWidth,
                      height: thumbHeight,
                      child: activeLens
                          ? GlassSurface(
                              lensDepth: 0,
                              tier: GlassMaterialTier.regular,
                              blurSigma: 6,
                              tint: Colors.white.withValues(alpha: 0.42),
                              borderColor: Colors.white.withValues(alpha: 0.85),
                              borderRadius: GlassRadii.pillRadius,
                              useBackdropGroup: false,
                              child: const SizedBox.expand(),
                            )
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: GlassRadii.pillRadius,
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withValues(
                                      alpha: _isInteractive ? 0.99 : 0.65,
                                    ),
                                    const Color(0xFFECEEF2).withValues(
                                      alpha: _isInteractive ? 0.96 : 0.55,
                                    ),
                                  ],
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(
                                    alpha: _isInteractive ? 0.95 : 0.5,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.16),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    final control = GlassInteractiveWrapper(
      focusNode: _focusNode,
      enabled: _isInteractive,
      focused: _focused,
      borderRadius: GlassRadii.pillRadius,
      minHitWidth: _trackWidth,
      minHitHeight: GlassTheme.minHitExtent(context),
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
      onActivate: () => _toggle(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _isInteractive
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: _isInteractive
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: _isInteractive
            ? () => setState(() => _pressed = false)
            : null,
        onTap: _isInteractive ? () => _toggle() : null,
        onHorizontalDragStart: _isInteractive
            ? (_) {
                _positionController.stop();
                setState(() => _dragging = true);
              }
            : null,
        onHorizontalDragUpdate: _isInteractive
            ? (details) {
                const maxTravel = _trackWidth - _thumbStretched - _inset * 2;
                final next =
                    (_positionController.value + details.delta.dx / maxTravel)
                        .clamp(0.0, 1.0);
                _positionController.value = next;
              }
            : null,
        onHorizontalDragEnd: _isInteractive
            ? (details) {
                final target = _positionController.value >= 0.5;
                setState(() => _dragging = false);
                if (target != widget.value) {
                  _toggle(target);
                } else {
                  GlassMotion.animateSpring(
                    _positionController,
                    target: widget.value ? 1.0 : 0.0,
                    spring: GlassMotion.snappy,
                    reducedMotion: reduced,
                  );
                }
              }
            : null,
        onHorizontalDragCancel: _isInteractive
            ? () {
                setState(() => _dragging = false);
                GlassMotion.animateSpring(
                  _positionController,
                  target: widget.value ? 1.0 : 0.0,
                  spring: GlassMotion.snappy,
                  reducedMotion: reduced,
                );
              }
            : null,
        child: Center(widthFactor: 1, heightFactor: 1, child: track),
      ),
    );

    return Semantics(
      toggled: widget.value,
      enabled: _isInteractive,
      label: widget.semanticLabel ?? widget.label,
      child: widget.label == null
          ? control
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _isInteractive ? () => _toggle() : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  control,
                  const SizedBox(width: GlassSpacing.sm),
                  Flexible(
                    child: Text(
                      widget.label!,
                      style: TextStyle(
                        color: _isInteractive
                            ? theme.primaryInk
                            : theme.disabledInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
