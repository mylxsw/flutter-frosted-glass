import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

/// Confirmation lifecycle state for [GlassSlideToConfirm].
enum GlassSlideState { idle, confirming, confirmed }

/// Controller allowing programmatic reset of an uncontrolled [GlassSlideToConfirm].
class GlassSlideController extends ChangeNotifier {
  VoidCallback? _resetCallback;

  /// Resets the slide thumb back to `idle` (`0.0`).
  void reset() {
    _resetCallback?.call();
  }
}

/// A frosted-glass horizontal slide-to-confirm control with progressive tinted
/// fill, rubber-band snap-back, async error handling, and re-entry protection.
class GlassSlideToConfirm extends StatefulWidget {
  const GlassSlideToConfirm({
    super.key,
    required this.label,
    this.confirmingLabel = 'Confirming…',
    this.confirmedLabel = 'Confirmed ✓',
    this.onConfirmed,
    this.onError,
    this.state,
    this.enabled = true,
    this.accentColor,
    this.resettable = true,
    this.controller,
    this.semanticLabel,
    this.useBackdropGroup = false,
  });

  final String label;
  final String confirmingLabel;
  final String confirmedLabel;
  final FutureOr<void> Function()? onConfirmed;
  final void Function(Object error, StackTrace stackTrace)? onError;
  final GlassSlideState? state;
  final bool enabled;
  final Color? accentColor;
  final bool resettable;
  final GlassSlideController? controller;
  final String? semanticLabel;
  final bool useBackdropGroup;

  @override
  State<GlassSlideToConfirm> createState() => _GlassSlideToConfirmState();
}

class _GlassSlideToConfirmState extends State<GlassSlideToConfirm>
    with SingleTickerProviderStateMixin {
  static const double _trackHeight = 56;
  static const double _thumbSize = 48;
  static const double _trackInset = 4;

  late final AnimationController _progressController;
  GlassSlideState _internalState = GlassSlideState.idle;
  bool _inFlight = false;
  bool _dragging = false;
  bool _focused = false;
  bool _hovered = false;

  GlassSlideState get _effectiveState => widget.state ?? _internalState;

  bool get _canInteract =>
      widget.enabled &&
      !_inFlight &&
      _effectiveState == GlassSlideState.idle;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      value: _effectiveState == GlassSlideState.idle ? 0.0 : 1.0,
    );
    widget.controller?._resetCallback = _handleReset;
  }

  @override
  void didUpdateWidget(GlassSlideToConfirm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._resetCallback = null;
      widget.controller?._resetCallback = _handleReset;
    }
    if (widget.state != null && widget.state != oldWidget.state) {
      final target = widget.state == GlassSlideState.idle ? 0.0 : 1.0;
      GlassMotion.animateSpring(
        _progressController,
        target: target,
        spring: GlassMotion.rubberBand,
        reducedMotion: GlassMotion.shouldReduceMotion(context),
      );
    }
  }

  @override
  void dispose() {
    widget.controller?._resetCallback = null;
    _progressController.dispose();
    super.dispose();
  }

  void _handleReset() {
    if (!mounted || _inFlight || !widget.resettable) {
      return;
    }
    setState(() {
      _internalState = GlassSlideState.idle;
      _dragging = false;
    });
    GlassMotion.animateSpring(
      _progressController,
      target: 0.0,
      spring: GlassMotion.rubberBand,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  Future<void> _commitConfirmation() async {
    if (_inFlight || !widget.enabled || _effectiveState != GlassSlideState.idle) {
      return;
    }
    _inFlight = true;
    final reduced = GlassMotion.shouldReduceMotion(context);
    if (GlassTheme.isTouchPlatform(context)) {
      unawaited(HapticFeedback.mediumImpact());
    }
    setState(() {
      _dragging = false;
      if (widget.state == null) {
        _internalState = GlassSlideState.confirming;
      }
    });
    unawaited(
      GlassMotion.animateSpring(
        _progressController,
        target: 1.0,
        spring: GlassMotion.snappy,
        reducedMotion: reduced,
      ),
    );

    try {
      await widget.onConfirmed?.call();
      if (!mounted) {
        return;
      }
      setState(() {
        if (widget.state == null) {
          _internalState = GlassSlideState.confirmed;
        }
      });
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          widget.confirmedLabel,
          Directionality.of(context),
        ),
      );
    } catch (error, stackTrace) {
      if (!mounted) {
        return;
      }
      widget.onError?.call(error, stackTrace);
      setState(() {
        if (widget.state == null) {
          _internalState = GlassSlideState.idle;
        }
      });
      unawaited(
        GlassMotion.animateSpring(
          _progressController,
          target: 0.0,
          spring: GlassMotion.rubberBand,
          reducedMotion: GlassMotion.shouldReduceMotion(context),
        ),
      );
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          'Confirmation failed',
          Directionality.of(context),
        ),
      );
    } finally {
      _inFlight = false;
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) {
      return;
    }
    setState(() => _dragging = false);
    final progress = _progressController.value;
    final vx = details.velocity.pixelsPerSecond.dx;
    if (progress >= 0.85 || (vx > 700 && progress >= 0.55)) {
      unawaited(_commitConfirmation());
    } else {
      GlassMotion.animateSpring(
        _progressController,
        target: 0.0,
        spring: GlassMotion.rubberBand,
        reducedMotion: GlassMotion.shouldReduceMotion(context),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final accent = widget.accentColor ?? theme.accent;
    final state = _effectiveState;
    final activeText = switch (state) {
      GlassSlideState.idle => widget.label,
      GlassSlideState.confirming => widget.confirmingLabel,
      GlassSlideState.confirmed => widget.confirmedLabel,
    };

    return Semantics(
      button: true,
      enabled: _canInteract,
      liveRegion: state != GlassSlideState.idle,
      label: widget.semanticLabel ?? activeText,
      hint: _canInteract ? 'Double tap or press Enter to confirm' : null,
      child: GlassInteractiveWrapper(
        enabled: widget.enabled,
        focused: _focused,
        borderRadius: GlassRadii.pillRadius,
        cursor: _canInteract
            ? (_dragging
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab)
            : (state == GlassSlideState.confirming
                  ? SystemMouseCursors.wait
                  : SystemMouseCursors.basic),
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
        onActivate: _canInteract ? () => unawaited(_commitConfirmation()) : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final trackWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : 320.0;
            final maxTravel =
                (trackWidth - _thumbSize - _trackInset * 2).clamp(1.0, 2000.0);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: _canInteract
                  ? (_) {
                      _progressController.stop();
                      setState(() => _dragging = true);
                    }
                  : null,
              onHorizontalDragUpdate: _canInteract
                  ? (details) {
                      final delta = details.delta.dx / maxTravel;
                      _progressController.value =
                          (_progressController.value + delta).clamp(0.0, 1.0);
                    }
                  : null,
              onHorizontalDragEnd: _canInteract ? _onDragEnd : null,
              onHorizontalDragCancel: _canInteract
                  ? () {
                      setState(() => _dragging = false);
                      GlassMotion.animateSpring(
                        _progressController,
                        target: 0.0,
                        spring: GlassMotion.rubberBand,
                        reducedMotion: theme.reducedMotion,
                      );
                    }
                  : null,
              child: SizedBox(
                height: _trackHeight,
                width: constraints.hasBoundedWidth ? double.infinity : 320,
                child: AnimatedBuilder(
                  animation: _progressController,
                  builder: (context, _) {
                    final progress = state == GlassSlideState.idle
                        ? _progressController.value
                        : 1.0;
                    final thumbLeft = _trackInset + progress * maxTravel;
                    final trailWidth = _thumbSize + progress * maxTravel;
                    final idleOpacity = (1.0 - progress * 1.6).clamp(0.0, 1.0);

                    final trailColor = state == GlassSlideState.confirmed
                        ? theme.success.withValues(
                            alpha: theme.isDark ? 0.34 : 0.24,
                          )
                        : accent.withValues(
                            alpha:
                                (theme.isDark ? 0.32 : 0.24) *
                                (widget.enabled ? 1.0 : 0.45),
                          );

                    final thumbTint = state == GlassSlideState.confirmed
                        ? theme.success
                        : accent.withValues(
                            alpha: widget.enabled ? 0.88 : 0.42,
                          );

                    return GlassSurface(
                      tier: GlassMaterialTier.subtle,
                      borderRadius: GlassRadii.pillRadius,
                      useBackdropGroup: widget.useBackdropGroup,
                      showShadow: true,
                      borderColor: state == GlassSlideState.confirmed
                          ? theme.success
                          : (_hovered && _canInteract
                                ? Color.lerp(
                                    theme.tierSpec(GlassMaterialTier.subtle).borderColor,
                                    Colors.white,
                                    0.25,
                                  )
                                : null),
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          if (progress > 0.01)
                            Positioned(
                              left: _trackInset,
                              top: _trackInset,
                              bottom: _trackInset,
                              width: trailWidth,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: GlassRadii.pillRadius,
                                  color: trailColor,
                                ),
                              ),
                            ),
                          Positioned.fill(
                            child: Center(
                              child: Padding(
                                padding: state == GlassSlideState.idle
                                    ? const EdgeInsets.only(
                                        left: _thumbSize + 14,
                                        right: 16,
                                      )
                                    : const EdgeInsets.only(
                                        left: 16,
                                        right: _thumbSize + 14,
                                      ),
                                child: state == GlassSlideState.idle
                                    ? Opacity(
                                        opacity: idleOpacity,
                                        child: Text(
                                          widget.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: widget.enabled
                                                ? theme.primaryInk
                                                : theme.disabledInk,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        activeText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color:
                                              state == GlassSlideState.confirmed
                                              ? theme.success
                                              : theme.primaryInk,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: thumbLeft,
                            top: _trackInset,
                            child: GlassSurface(
                              tier: GlassMaterialTier.tinted,
                              blurSigma: 12,
                              tint: thumbTint,
                              borderRadius: GlassRadii.pillRadius,
                              showShadow: false,
                              child: SizedBox(
                                width: _thumbSize,
                                height: _thumbSize,
                                child: Center(
                                  child: switch (state) {
                                    GlassSlideState.idle => Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 20,
                                      color: widget.enabled
                                          ? theme.onAccent
                                          : theme.disabledInk,
                                    ),
                                    GlassSlideState.confirming => SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              theme.onAccent,
                                            ),
                                      ),
                                    ),
                                    GlassSlideState.confirmed => const Icon(
                                      Icons.check_rounded,
                                      size: 20,
                                      color: Color(0xFFF7FCFB),
                                    ),
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
