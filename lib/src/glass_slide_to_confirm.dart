// Optical frosted-glass slide-to-confirm control with coupled spring physics,
// Gaussian track membrane bulge, lagging concave-neck fill, directional warm rim
// reflection, and contracted circular confirmation ring.
//
// Physics constants, spring choreography, and 3-point chevron-to-check morph
// geometry adapted from Bilal Abdullah Gürşen's MIT-licensed `liquid-glass`
// (`GlassSlideToConfirm`), re-engineered in 100% portable pure Flutter SDK
// primitives. A LiquidBackdrop can supply a shared texture for the thumb.
//
// Original MIT License Notice:
// Copyright (c) 2026 Bilal Abdullah Gürşen

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'liquid_backdrop.dart';
import 'glass_theme.dart';

/// Confirmation lifecycle state for [GlassSlideToConfirm].
enum GlassSlideState { idle, confirming, confirmed }

/// Track height and thumb diameter presets for [GlassSlideToConfirm].
enum GlassSlideSize {
  /// Compact 40px track with 32px thumb.
  sm,

  /// Standard 48px track with 40px thumb.
  md,

  /// Default 56px track with 48px thumb (preserves legacy layout height).
  lg,

  /// Hero track, 92px with an 84px thumb or 96/88px on a liquid backdrop.
  xl,
}

/// Controller allowing programmatic reset of an uncontrolled [GlassSlideToConfirm].
class GlassSlideController extends ChangeNotifier {
  VoidCallback? _resetCallback;

  /// Resets the slide thumb back to `idle` (`0.0`).
  void reset() {
    _resetCallback?.call();
    notifyListeners();
  }
}

class _SpringChannel {
  _SpringChannel();

  double value = 0.0;
  double velocity = 0.0;

  void step(double target, double omega, double zeta, double dt) {
    final accel =
        -omega * omega * (value - target) - 2.0 * zeta * omega * velocity;
    velocity += accel * dt;
    value += velocity * dt;
  }

  bool isSettled(double target, double posTol, double velTol) {
    return (value - target).abs() <= posTol && velocity.abs() <= velTol;
  }

  void snap(double target) {
    value = target;
    velocity = 0.0;
  }
}

/// A frosted-glass horizontal slide-to-confirm control with a recessed
/// borderless track, 6-layer pure-Flutter optical glass thumb, coupled damped
/// spring physics, Gaussian membrane bulge, lagging concave-neck fill, and
/// contracted circular confirmation ring.
class GlassSlideToConfirm extends StatefulWidget {
  const GlassSlideToConfirm({
    super.key,
    required this.label,
    this.confirmingLabel = 'Confirming…',
    this.confirmedLabel = 'Confirmed ✓',
    this.errorLabel,
    this.onConfirmed,
    this.onError,
    this.state,
    this.enabled = true,
    this.accentColor,
    this.confirmedColor,
    this.resettable = true,
    this.controller,
    this.semanticLabel,
    this.useBackdropGroup = false,
    this.size = GlassSlideSize.lg,
    this.showFill = true,
    this.shimmer = true,
    this.showIdleHint = false,
    this.threshold = 0.85,
    this.resetAfter,
    this.icon,
    this.ambientTintColor,
    this.ambientTintAlignment = Alignment.topCenter,
  }) : assert(threshold > 0.0 && threshold <= 1.0);

  /// Instruction displayed across the recessed track in `idle` state.
  final String label;

  /// Status label displayed beside the retracted ring while confirming.
  final String confirmingLabel;

  /// Status label displayed beside the retracted ring after confirmation.
  final String confirmedLabel;

  /// Optional error label shown after [onConfirmed] throws until next slide.
  final String? errorLabel;

  /// Async or synchronous callback invoked once the slider commits.
  final FutureOr<void> Function()? onConfirmed;

  /// Called if [onConfirmed] throws or rejects.
  final void Function(Object error, StackTrace stackTrace)? onError;

  /// Optional controlled state. When null, manages internal lifecycle state.
  final GlassSlideState? state;

  /// Whether user interaction is permitted.
  final bool enabled;

  /// Optional trailing-fill tint override (defaults to theme accent `#3291FF`).
  final Color? accentColor;

  /// Optional confirmed disc tint override (defaults to theme semantic success).
  final Color? confirmedColor;

  /// Whether [controller] or [resetAfter] can return the slider to `idle`.
  final bool resettable;

  /// Optional controller for programmatic resets.
  final GlassSlideController? controller;

  /// Optional accessibility label override.
  final String? semanticLabel;

  /// Retained for API compatibility with backdrop-grouped glass widgets.
  final bool useBackdropGroup;

  /// Size preset controlling track height, thumb diameter, font size, and icon.
  final GlassSlideSize size;

  /// Whether dragging pulls a colored lagging fill with a concave neck bridge.
  final bool showFill;

  /// Whether a repeating light band sweeps across the idle instruction label.
  final bool shimmer;

  /// Whether to periodically nudge the thumb when idle until first interaction.
  final bool showIdleHint;

  /// Normalized progress threshold (`0..1`) required on release to confirm.
  final double threshold;

  /// Optional delay after confirmation before automatically reopening to idle.
  final Duration? resetAfter;

  /// Optional custom glyph inside the thumb (cross-swaps with checkmark).
  final Widget? icon;

  /// Optional directional neighbor color mirrored onto the dragged thumb rim.
  final Color? ambientTintColor;

  /// Direction on the thumb rim facing the [ambientTintColor] source.
  final Alignment ambientTintAlignment;

  @override
  State<GlassSlideToConfirm> createState() => _GlassSlideToConfirmState();
}

class _GlassSlideToConfirmState extends State<GlassSlideToConfirm>
    with TickerProviderStateMixin {
  // Spring constants from §4.1 of the exemplar spec.
  static const double _dragOmega = 40.0;
  static const double _dragZeta = 0.999;
  static const double _slideOmega = 14.0;
  static const double _slideZeta = 0.75;
  static const double _homeOmega = 22.0;
  static const double _homeZeta = 0.75;
  static const double _tailOmega = 17.0;
  static const double _tailZeta = 0.80;
  static const double _pressOmega = 16.0;
  static const double _pressZeta = 0.60;
  static const double _membraneOmega = 24.0;
  static const double _membraneZeta = 0.32;
  static const double _drawOmega = 13.4;
  static const double _drawZeta = 1.00;
  static const double _spinOmega = 18.0;
  static const double _spinZeta = 1.00;
  static const double _dissolveOmega = 40.0;
  static const double _dissolveZeta = 1.00;
  static const double _morphOmega = 20.0;
  static const double _morphZeta = 1.00;
  static const double _popXOmega = 17.0;
  static const double _popXZeta = 0.42;
  static const double _popYOmega = 12.0;
  static const double _popYZeta = 0.34;
  static const double _flickVelocityThreshold = 600.0;
  static const double _flickProgressFloor = 0.50;

  late final Ticker _physicsTicker;
  late final AnimationController _shimmerController;
  late final AnimationController _spinnerController;

  final _SpringChannel _thumbPos = _SpringChannel();
  final _SpringChannel _tailPos = _SpringChannel();
  final _SpringChannel _pressClarity = _SpringChannel();
  final _SpringChannel _membraneSwell = _SpringChannel();
  final _SpringChannel _trackCollapse = _SpringChannel();
  final _SpringChannel _spinMix = _SpringChannel();
  final _SpringChannel _dissolveMix = _SpringChannel();
  final _SpringChannel _morphMix = _SpringChannel();
  final _SpringChannel _popX = _SpringChannel();
  final _SpringChannel _popY = _SpringChannel();

  // Notifier bumped every physics frame so only the animated subtree rebuilds.
  final ValueNotifier<int> _paintTick = ValueNotifier<int>(0);

  GlassSlideState _internalState = GlassSlideState.idle;
  bool _liquid = false;
  bool _inFlight = false;
  bool _dragging = false;
  bool _pointerDown = false;
  Offset _pointerAt = Offset.zero;
  bool _keyboardActive = false;
  bool _focused = false;
  bool _hovered = false;
  bool _hasError = false;
  bool _hasInteracted = false;
  bool _homing = false;
  bool _reopening = false;
  bool _celebrationTriggered = false;
  bool _pendingInitialTravelSnap = false;

  double _dragGoal = 0.0;
  double _keyboardProgress = 0.0;
  double _currentTravel = 240.0;
  Duration? _lastTickElapsed;
  Timer? _idleHintTimer;
  Timer? _resetAfterTimer;

  GlassSlideState get _effectiveState => widget.state ?? _internalState;

  bool get _canInteract =>
      widget.enabled &&
      !_inFlight &&
      !_reopening &&
      _effectiveState == GlassSlideState.idle;

  (double height, double thumb, double pad, double fontSize, double iconSize)
  get _metrics {
    final base = switch (widget.size) {
      GlassSlideSize.sm => (40.0, 32.0, 4.0, 13.0, 16.0),
      GlassSlideSize.md => (48.0, 40.0, 4.0, 14.0, 18.0),
      GlassSlideSize.lg => (56.0, 48.0, 4.0, 15.0, 20.0),
      GlassSlideSize.xl =>
        _liquid ? (96.0, 88.0, 4.0, 20.0, 32.0) : (92.0, 84.0, 4.0, 19.0, 30.0),
    };
    final textScale = mounted
        ? MediaQuery.textScalerOf(context).scale(1.0)
        : 1.0;
    if (textScale >= 1.35) {
      final (baseH, _, pad, fontSize, iconSize) = base;
      final neededH = math.max(
        baseH,
        (fontSize * textScale * 2.35).ceilToDouble(),
      );
      return (neededH, neededH - pad * 2.0, pad, fontSize, iconSize);
    }
    return base;
  }

  @override
  void initState() {
    super.initState();
    _physicsTicker = createTicker(_onTick);
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _spinnerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    if (_effectiveState != GlassSlideState.idle) {
      _trackCollapse.snap(1.0);
      _pressClarity.snap(1.0);
      _pendingInitialTravelSnap = true;
      if (_effectiveState == GlassSlideState.confirmed) {
        _dissolveMix.snap(1.0);
        _morphMix.snap(1.0);
        _celebrationTriggered = true;
      } else {
        _spinMix.snap(1.0);
      }
    }

    widget.controller?._resetCallback = _handleReset;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _liquid =
        LiquidLens.available(context) && !GlassTheme.of(context).highContrast;
    _syncAmbientAnimations();
    _syncIdleHintTimer();
  }

  @override
  void didUpdateWidget(GlassSlideToConfirm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._resetCallback = null;
      widget.controller?._resetCallback = _handleReset;
    }

    if (widget.state != null && widget.state != oldWidget.state) {
      final next = widget.state!;
      if (next == GlassSlideState.idle) {
        _beginTwoStageReopen(clearError: true);
      } else if (next == GlassSlideState.confirming) {
        _celebrationTriggered = false;
        _reopening = false;
        _homing = false;
        _dragging = false;
        _pointerDown = false;
        _wakePhysics();
      } else if (next == GlassSlideState.confirmed) {
        _reopening = false;
        _homing = false;
        _dragging = false;
        _pointerDown = false;
        _wakePhysics();
      }
    }

    if (oldWidget.resetAfter != widget.resetAfter) {
      _resetAfterTimer?.cancel();
      if (_effectiveState == GlassSlideState.confirmed &&
          widget.resetAfter != null &&
          widget.resettable &&
          widget.state == null) {
        _scheduleResetAfter();
      }
    }

    _syncAmbientAnimations();
    _syncIdleHintTimer();
  }

  @override
  void dispose() {
    widget.controller?._resetCallback = null;
    _idleHintTimer?.cancel();
    _resetAfterTimer?.cancel();
    _physicsTicker.dispose();
    _shimmerController.dispose();
    _spinnerController.dispose();
    _paintTick.dispose();
    super.dispose();
  }

  void _syncAmbientAnimations() {
    if (!mounted) {
      return;
    }
    final reduced = GlassTheme.of(context).reducedMotion;
    final state = _effectiveState;
    final shouldShimmer =
        widget.shimmer &&
        !reduced &&
        !GlassTheme.of(context).highContrast &&
        widget.enabled &&
        state == GlassSlideState.idle &&
        !_hasError &&
        _trackCollapse.value < 0.25;

    if (shouldShimmer) {
      if (!_shimmerController.isAnimating) {
        _shimmerController.repeat();
      }
    } else if (_shimmerController.isAnimating) {
      _shimmerController.stop();
    }

    final shouldSpin =
        !reduced &&
        (state == GlassSlideState.confirming || _spinMix.value > 0.02);
    if (shouldSpin) {
      if (!_spinnerController.isAnimating) {
        _spinnerController.repeat();
      }
    } else if (_spinnerController.isAnimating) {
      _spinnerController.stop();
    }
  }

  void _syncIdleHintTimer() {
    _idleHintTimer?.cancel();
    _idleHintTimer = null;
    if (!mounted) {
      return;
    }
    final reduced = GlassTheme.of(context).reducedMotion;
    if (!widget.showIdleHint ||
        reduced ||
        !_canInteract ||
        _hasInteracted ||
        _dragging) {
      return;
    }
    _idleHintTimer = Timer.periodic(const Duration(milliseconds: 4200), (_) {
      if (!mounted || !_canInteract || _hasInteracted || _dragging) {
        return;
      }
      final (_, d, _, _, _) = _metrics;
      _thumbPos.velocity += 8.0 * d;
      _wakePhysics();
    });
  }

  void _scheduleResetAfter() {
    _resetAfterTimer?.cancel();
    final delay = widget.resetAfter;
    if (delay == null || !widget.resettable || widget.state != null) {
      return;
    }
    _resetAfterTimer = Timer(delay, _handleReset);
  }

  void _wakePhysics() {
    if (!mounted) {
      return;
    }
    if (!_physicsTicker.isActive) {
      _lastTickElapsed = null;
      _physicsTicker.start();
    }
  }

  void _beginTwoStageReopen({bool clearError = false}) {
    _resetAfterTimer?.cancel();
    _celebrationTriggered = false;
    _dragging = false;
    _pointerDown = false;
    _keyboardActive = false;
    _keyboardProgress = 0.0;
    _dragGoal = 0.0;
    if (clearError) {
      _hasError = false;
    }
    if (_trackCollapse.value > 0.09) {
      _reopening = true;
      _homing = false;
    } else {
      _reopening = false;
      _homing = _thumbPos.value.abs() > 0.5;
    }
    _wakePhysics();
    _syncAmbientAnimations();
    _syncIdleHintTimer();
  }

  void _handleReset() {
    if (!mounted || _inFlight || !widget.resettable) {
      return;
    }
    setState(() {
      if (widget.state == null) {
        _internalState = GlassSlideState.idle;
      }
      _hasError = false;
    });
    _beginTwoStageReopen(clearError: true);
  }

  Future<void> _commitConfirmation() async {
    if (_inFlight ||
        !widget.enabled ||
        _effectiveState != GlassSlideState.idle) {
      return;
    }
    _inFlight = true;
    _hasInteracted = true;
    _idleHintTimer?.cancel();
    _resetAfterTimer?.cancel();
    _celebrationTriggered = false;
    _reopening = false;
    _homing = false;
    _keyboardActive = false;

    if (GlassTheme.isTouchPlatform(context)) {
      unawaited(HapticFeedback.mediumImpact());
    }

    setState(() {
      _dragging = false;
      _pointerDown = false;
      _hasError = false;
      if (widget.state == null) {
        _internalState = GlassSlideState.confirming;
      }
    });
    _dragGoal = _currentTravel;
    _wakePhysics();
    _syncAmbientAnimations();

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
      _wakePhysics();
      _syncAmbientAnimations();
      _scheduleResetAfter();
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
        _hasError = widget.errorLabel != null;
      });
      _beginTwoStageReopen(clearError: false);
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          widget.errorLabel ?? 'Confirmation failed',
          Directionality.of(context),
        ),
      );
    } finally {
      _inFlight = false;
    }
  }

  void _onTick(Duration elapsed) {
    if (!mounted) {
      _physicsTicker.stop();
      return;
    }
    final prev = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    final rawDt = prev == null
        ? (1.0 / 60.0)
        : (elapsed - prev).inMicroseconds / 1e6;
    final frameDt = rawDt.clamp(1.0 / 240.0, 1.0 / 30.0);

    final theme = GlassTheme.of(context);
    final reduced = theme.reducedMotion;
    final (_, d, pad, _, _) = _metrics;
    final travel = _currentTravel;
    final state = _effectiveState;

    // Sub-step physics to <= 1/120s for unconditional spring stability.
    const maxStep = 1.0 / 120.0;
    final steps = math.max(1, (frameDt / maxStep).ceil());
    final dt = frameDt / steps;

    bool settled = true;
    bool needsRebuild = false;

    for (var i = 0; i < steps; i++) {
      // Determine channel targets for current phase.
      double thumbTarget;
      double thumbOmega;
      double thumbZeta;

      if (_reopening) {
        // Stage 1 of reset: keep thumb near end while track opens.
        thumbTarget = travel;
        thumbOmega = _dragOmega;
        thumbZeta = _dragZeta;
      } else if (state != GlassSlideState.idle) {
        thumbTarget = travel;
        thumbOmega = _dragOmega;
        thumbZeta = _dragZeta;
      } else if (_dragging) {
        if (_dragGoal < 0) {
          // Hyperbolic start-wall resistance.
          thumbTarget = (pad * _dragGoal) / (d / 2.0 - _dragGoal);
        } else {
          thumbTarget = _dragGoal.clamp(0.0, travel);
        }
        thumbOmega = _dragOmega;
        thumbZeta = _dragZeta;
      } else if (_keyboardActive) {
        thumbTarget = (_keyboardProgress * travel).clamp(0.0, travel);
        thumbOmega = _dragOmega;
        thumbZeta = _dragZeta;
      } else if (_homing) {
        thumbTarget = 0.0;
        thumbOmega = _homeOmega;
        thumbZeta = _homeZeta;
      } else {
        thumbTarget = 0.0;
        thumbOmega = _slideOmega;
        thumbZeta = _slideZeta;
      }

      final tailTarget = _thumbPos.value.clamp(0.0, travel);

      final bool holdClarity =
          _pointerDown ||
          _dragging ||
          _keyboardActive ||
          (_liquid
              ? (_thumbPos.value - thumbTarget).abs() > .06 * d
              : state != GlassSlideState.idle ||
                    _reopening ||
                    _thumbPos.value > .06 * d);
      final pressTarget = holdClarity ? 1.0 : 0.0;

      final membraneTarget =
          (!reduced &&
              state == GlassSlideState.idle &&
              (_pointerDown || _dragging))
          ? 1.0
          : 0.0;

      final collapseTarget =
          (state == GlassSlideState.confirming ||
              state == GlassSlideState.confirmed)
          ? 1.0
          : 0.0;

      final bool readyForConfirmMarkers =
          reduced || _trackCollapse.value > 0.99;

      double spinTarget = 0.0;
      double dissolveTarget = 0.0;
      double morphTarget = 0.0;

      if (_reopening) {
        if (_trackCollapse.value < 0.75) {
          dissolveTarget = 0.0;
          morphTarget = 0.0;
          spinTarget = 0.0;
        } else {
          dissolveTarget = _dissolveMix.value;
          morphTarget = _morphMix.value;
        }
      } else if (state == GlassSlideState.confirming) {
        if (reduced || _trackCollapse.value > 0.60) {
          spinTarget = 1.0;
        }
      } else if (state == GlassSlideState.confirmed) {
        if (readyForConfirmMarkers) {
          if (!_celebrationTriggered) {
            _celebrationTriggered = true;
            if (!reduced) {
              _popX.velocity += 29.0;
              _popY.velocity += 18.7;
            }
          }
          spinTarget = 0.0;
          dissolveTarget = 1.0;
          morphTarget = 1.0;
        } else if (!_liquid && (reduced || _trackCollapse.value > 0.60)) {
          spinTarget = 1.0;
        }
      }

      if (reduced) {
        // Reduced motion: 120ms crisp easeOut convergence with zero overshoot/bulge.
        final alpha = (dt / 0.030).clamp(0.0, 1.0);
        _thumbPos.value =
            ui.lerpDouble(_thumbPos.value, thumbTarget, alpha) ?? thumbTarget;
        _thumbPos.velocity = 0.0;
        _tailPos.snap(_thumbPos.value);
        _pressClarity.value =
            ui.lerpDouble(_pressClarity.value, pressTarget, alpha) ??
            pressTarget;
        _pressClarity.velocity = 0.0;
        _membraneSwell.snap(0.0);
        _trackCollapse.value =
            ui.lerpDouble(_trackCollapse.value, collapseTarget, alpha) ??
            collapseTarget;
        _trackCollapse.velocity = 0.0;
        _spinMix.value =
            ui.lerpDouble(_spinMix.value, spinTarget, alpha) ?? spinTarget;
        _spinMix.velocity = 0.0;
        _dissolveMix.value =
            ui.lerpDouble(_dissolveMix.value, dissolveTarget, alpha) ??
            dissolveTarget;
        _dissolveMix.velocity = 0.0;
        _morphMix.value =
            ui.lerpDouble(_morphMix.value, morphTarget, alpha) ?? morphTarget;
        _morphMix.velocity = 0.0;
        _popX.snap(0.0);
        _popY.snap(0.0);
      } else {
        _thumbPos.step(thumbTarget, thumbOmega, thumbZeta, dt);
        _tailPos.step(tailTarget, _tailOmega, _tailZeta, dt);
        _pressClarity.step(pressTarget, _pressOmega, _pressZeta, dt);
        _membraneSwell.step(membraneTarget, _membraneOmega, _membraneZeta, dt);
        _trackCollapse.step(collapseTarget, _drawOmega, _drawZeta, dt);
        _spinMix.step(spinTarget, _spinOmega, _spinZeta, dt);
        _dissolveMix.step(dissolveTarget, _dissolveOmega, _dissolveZeta, dt);
        _morphMix.step(morphTarget, _morphOmega, _morphZeta, dt);
        _popX.step(0.0, _popXOmega, _popXZeta, dt);
        _popY.step(0.0, _popYOmega, _popYZeta, dt);
      }

      // Check stage-1 -> stage-2 handoff during reset reopen.
      if (_reopening && _trackCollapse.value <= 0.09) {
        _reopening = false;
        _homing = true;
        needsRebuild = true;
      }

      if (i == steps - 1) {
        final thumbSettled = _thumbPos.isSettled(thumbTarget, 0.02, 0.05);
        final tailSettled = _tailPos.isSettled(tailTarget, 0.02, 0.05);
        final pressSettled = _pressClarity.isSettled(pressTarget, 0.002, 0.005);
        final membraneSettled = _membraneSwell.isSettled(
          membraneTarget,
          0.002,
          0.005,
        );
        final collapseSettled = _trackCollapse.isSettled(
          collapseTarget,
          0.002,
          0.005,
        );
        final spinSettled = _spinMix.isSettled(spinTarget, 0.002, 0.005);
        final dissolveSettled = _dissolveMix.isSettled(
          dissolveTarget,
          0.002,
          0.005,
        );
        final morphSettled = _morphMix.isSettled(morphTarget, 0.002, 0.005);
        final popXSettled = _popX.isSettled(0.0, 0.002, 0.005);
        final popYSettled = _popY.isSettled(0.0, 0.002, 0.005);

        final waitingCelebrate =
            state == GlassSlideState.confirmed && !_celebrationTriggered;

        settled =
            !_dragging &&
            !_pointerDown &&
            !_reopening &&
            !waitingCelebrate &&
            thumbSettled &&
            tailSettled &&
            pressSettled &&
            membraneSettled &&
            collapseSettled &&
            spinSettled &&
            dissolveSettled &&
            morphSettled &&
            popXSettled &&
            popYSettled;

        if (settled) {
          _thumbPos.snap(thumbTarget);
          _tailPos.snap(tailTarget);
          _pressClarity.snap(pressTarget);
          _membraneSwell.snap(membraneTarget);
          _trackCollapse.snap(collapseTarget);
          _spinMix.snap(spinTarget);
          _dissolveMix.snap(dissolveTarget);
          _morphMix.snap(morphTarget);
          _popX.snap(0.0);
          _popY.snap(0.0);
          _homing = false;
        }
      }
    }

    _syncAmbientAnimations();
    _paintTick.value = _paintTick.value + 1;

    if (settled) {
      _physicsTicker.stop();
      needsRebuild = true;
    }
    if (needsRebuild && mounted) {
      setState(() {});
    }
  }

  void _onPointerDown() {
    if (!_canInteract) {
      return;
    }
    _hasInteracted = true;
    _idleHintTimer?.cancel();
    _pointerDown = true;
    if (_hasError) {
      setState(() => _hasError = false);
      _syncAmbientAnimations();
    }
    _wakePhysics();
  }

  void _onPointerUpOrCancel() {
    if (!_pointerDown) {
      return;
    }
    _pointerDown = false;
    if (!_dragging) {
      _wakePhysics();
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (!_canInteract) {
      return;
    }
    _hasInteracted = true;
    _idleHintTimer?.cancel();
    _keyboardActive = false;
    _homing = false;
    _reopening = false;
    setState(() {
      _dragging = true;
      _pointerDown = true;
      _hasError = false;
    });
    _dragGoal = _thumbPos.value;
    _syncAmbientAnimations();
    _wakePhysics();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging || !_canInteract) {
      return;
    }
    _dragGoal += details.delta.dx;
    if (_dragGoal >= _currentTravel && _currentTravel > 0) {
      // Immediate end-confirm without waiting for pointer up.
      unawaited(_commitConfirmation());
      return;
    }
    _wakePhysics();
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) {
      return;
    }
    setState(() {
      _dragging = false;
      _pointerDown = false;
    });
    final progress = (_thumbPos.value / _currentTravel).clamp(0.0, 1.0);
    final vx = details.velocity.pixelsPerSecond.dx;
    if (progress >= widget.threshold ||
        (vx >= _flickVelocityThreshold && progress >= _flickProgressFloor)) {
      unawaited(_commitConfirmation());
    } else {
      _dragGoal = 0.0;
      _wakePhysics();
    }
  }

  void _onDragCancel() {
    if (!_dragging) {
      return;
    }
    setState(() {
      _dragging = false;
      _pointerDown = false;
    });
    _dragGoal = 0.0;
    _wakePhysics();
  }

  void _stepKeyboard(double delta) {
    if (!_canInteract) {
      return;
    }
    _hasInteracted = true;
    _keyboardActive = true;
    _keyboardProgress = (_keyboardProgress + delta).clamp(0.0, 1.0);
    if (_keyboardProgress >= widget.threshold) {
      unawaited(_commitConfirmation());
    } else if (_keyboardProgress <= 0.0) {
      _keyboardActive = false;
      _dragGoal = 0.0;
      _wakePhysics();
    } else {
      _dragGoal = _keyboardProgress * _currentTravel;
      _wakePhysics();
    }
  }

  void _resetKeyboard() {
    if (!_canInteract) {
      return;
    }
    _keyboardActive = false;
    _keyboardProgress = 0.0;
    _dragGoal = 0.0;
    _wakePhysics();
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final (h, d, pad, fontSize, iconSize) = _metrics;
    final state = _effectiveState;
    final activeText = switch (state) {
      GlassSlideState.idle =>
        (_hasError && widget.errorLabel != null)
            ? widget.errorLabel!
            : widget.label,
      GlassSlideState.confirming => widget.confirmingLabel,
      GlassSlideState.confirmed => widget.confirmedLabel,
    };

    final fillAccent = widget.accentColor ?? theme.accent;
    // Use solid-fill contrast greens for the default confirmed disc while still
    // honoring custom GlassThemeData.success overrides from host themes.
    // Light #15803D paired with #FFFFFF achieves 5.02:1 WCAG contrast;
    // Dark #22C55E paired with #0B0B0C achieves 8.63:1 WCAG contrast.
    final bool hasDefaultSuccess =
        theme.success == const Color(0xFF007044) ||
        theme.success == const Color(0xFF4FD6A0);
    final Color defaultSolidSuccess = theme.isDark
        ? const Color(0xFF22C55E)
        : const Color(0xFF15803D);
    final confirmedTint =
        widget.confirmedColor ??
        (hasDefaultSuccess ? defaultSolidSuccess : theme.success);

    final shortcuts = <ShortcutActivator, Intent>{
      const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
      const SingleActivator(LogicalKeyboardKey.space): const ActivateIntent(),
      const SingleActivator(LogicalKeyboardKey.arrowRight):
          const _StepSlideIntent(0.10),
      const SingleActivator(LogicalKeyboardKey.arrowLeft):
          const _StepSlideIntent(-0.10),
      const SingleActivator(LogicalKeyboardKey.home): const _HomeSlideIntent(),
      const SingleActivator(LogicalKeyboardKey.end): const _EndSlideIntent(),
    };

    final actions = <Type, Action<Intent>>{
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) {
          if (_canInteract) {
            unawaited(_commitConfirmation());
          }
          return null;
        },
      ),
      _StepSlideIntent: CallbackAction<_StepSlideIntent>(
        onInvoke: (intent) {
          _stepKeyboard(intent.delta);
          return null;
        },
      ),
      _HomeSlideIntent: CallbackAction<_HomeSlideIntent>(
        onInvoke: (_) {
          _resetKeyboard();
          return null;
        },
      ),
      _EndSlideIntent: CallbackAction<_EndSlideIntent>(
        onInvoke: (_) {
          if (_canInteract) {
            unawaited(_commitConfirmation());
          }
          return null;
        },
      ),
    };

    final double minDefaultWidth = widget.size == GlassSlideSize.xl ? 288 : 320;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure the liquid track inside the focus ring. Leave the classic
        // control's existing drag distance and layout untouched.
        final trackWidth = constraints.hasBoundedWidth
            ? math.max(0.0, constraints.maxWidth - (_liquid ? 8 : 0))
            : minDefaultWidth;
        final travel = (trackWidth - d - pad * 2).clamp(1.0, 2000.0);
        _currentTravel = travel;
        if (_pendingInitialTravelSnap) {
          _pendingInitialTravelSnap = false;
          _thumbPos.snap(travel);
          _tailPos.snap(travel);
        }

        final progressNow = (_thumbPos.value / travel).clamp(0.0, 1.0);

        return Semantics(
          button: true,
          enabled: _canInteract,
          liveRegion: state != GlassSlideState.idle,
          label: widget.semanticLabel ?? activeText,
          value: '${(progressNow * 100).round()}%',
          hint: _canInteract ? 'Slide or press Enter to confirm' : null,
          child: FocusableActionDetector(
            enabled: widget.enabled,
            mouseCursor: _canInteract
                ? (_dragging
                      ? SystemMouseCursors.grabbing
                      : SystemMouseCursors.grab)
                : (state == GlassSlideState.confirming
                      ? SystemMouseCursors.wait
                      : SystemMouseCursors.basic),
            shortcuts: shortcuts,
            actions: actions,
            onShowFocusHighlight: (focused) {
              if (_focused != focused) {
                setState(() => _focused = focused);
              }
            },
            onShowHoverHighlight: (hovered) {
              if (_hovered != hovered) {
                setState(() => _hovered = hovered);
              }
            },
            child: GlassFocusRing(
              focused: widget.enabled && _focused,
              borderRadius: GlassRadii.pillRadius,
              borderWidth: theme.highContrast ? 2.5 : 2.0,
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: _canInteract
                    ? (event) {
                        _pointerAt = event.localPosition;
                        _onPointerDown();
                      }
                    : null,
                onPointerMove: (event) => _pointerAt = event.localPosition,
                onPointerUp: (_) => _onPointerUpOrCancel(),
                onPointerCancel: (_) => _onPointerUpOrCancel(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  dragStartBehavior: _liquid
                      ? DragStartBehavior.down
                      : DragStartBehavior.start,
                  onHorizontalDragStart: _canInteract ? _onDragStart : null,
                  onHorizontalDragUpdate: _canInteract ? _onDragUpdate : null,
                  onHorizontalDragEnd: _canInteract ? _onDragEnd : null,
                  onHorizontalDragCancel: _canInteract ? _onDragCancel : null,
                  child: SizedBox(
                    height: h,
                    width: trackWidth,
                    child: ValueListenableBuilder<int>(
                      valueListenable: _paintTick,
                      builder: (context, _, _) {
                        return _buildTrackVisuals(
                          context: context,
                          theme: theme,
                          state: state,
                          trackWidth: trackWidth,
                          height: h,
                          thumbDiameter: d,
                          pad: pad,
                          travel: travel,
                          fontSize: fontSize,
                          iconSize: iconSize,
                          fillAccent: fillAccent,
                          confirmedTint: confirmedTint,
                          activeText: activeText,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTrackVisuals({
    required BuildContext context,
    required GlassThemeData theme,
    required GlassSlideState state,
    required double trackWidth,
    required double height,
    required double thumbDiameter,
    required double pad,
    required double travel,
    required double fontSize,
    required double iconSize,
    required Color fillAccent,
    required Color confirmedTint,
    required String activeText,
  }) {
    final isDark = theme.isDark;
    final hc = theme.highContrast;
    final reduced = theme.reducedMotion;
    final thumbR = thumbDiameter / 2.0;

    final rawThumbPos = _thumbPos.value;
    final clampedVisPos = rawThumbPos.clamp(0.0, travel);
    final collapse = _trackCollapse.value.clamp(0.0, 1.0);
    final clarity = _pressClarity.value.clamp(0.0, 1.0);
    final dissolve = _dissolveMix.value.clamp(0.0, 1.0);
    final spin = _spinMix.value.clamp(0.0, 1.0);
    final morph = _morphMix.value.clamp(0.0, 1.0);

    // Start wall give & landing wall squash.
    final double leftLean = _dragging && rawThumbPos < 0
        ? rawThumbPos.clamp(-math.min(16.0, pad * 0.75), 0.0)
        : 0.0;
    final double push = (!_dragging && rawThumbPos < 0) ? -rawThumbPos : 0.0;
    final double squash = reduced
        ? 0.0
        : math.min(0.20, 1.15 * push / thumbDiameter);

    final double refSpeed = _liquid
        ? 22 * thumbDiameter
        : math.max(520.0, thumbDiameter * 10.0);
    final double speedNorm = reduced
        ? 0.0
        : (_thumbPos.velocity.abs() / refSpeed).clamp(0.0, 1.0);

    // Thumb geometry & scale transforms.
    final double swellFactor = reduced
        ? 1.0
        : (1.0 + 0.12 * clarity.clamp(-0.12, 1.15));
    final double scaleX =
        swellFactor *
        (1.0 + 0.20 * speedNorm) *
        (1.0 - squash) *
        (1.0 + 0.12 * _popX.value);
    final double scaleY =
        swellFactor *
        (1.0 - 0.12 * speedNorm) *
        (1.0 + 0.60 * squash) *
        (1.0 + 0.12 * _popY.value);

    // Track horizontal span (retracts rightward into circular ring on confirm).
    final double trackLeft = collapse * travel + leftLean;
    final double trackRight = trackWidth;

    final double thumbLeft = pad + clampedVisPos + leftLean;
    final double thumbCenterX = thumbLeft + thumbR;

    // Membrane bulge amplitude & reach.
    final double bulgeAmp = reduced
        ? 0.0
        : (_membraneSwell.value * 0.043 * height * (1.0 + 0.8 * speedNorm))
              .clamp(-height * 0.06, height * 0.09);
    final double bulgeReach = 1.35 * thumbR;

    // Track colors: bounded frosted capsule bed (Mosaic/Aurora softened behind it).
    final Color trackBedBase = _liquid
        ? (isDark ? const Color(0x1affffff) : const Color(0x0f000000))
        : hc
        ? (isDark ? const Color(0x26FFFFFF) : const Color(0x1A000000))
        : (isDark ? const Color(0x22FFFFFF) : const Color(0x42FFFFFF));
    final double trackOpacity =
        (widget.enabled ? 1.0 : 0.55) * (1.0 - dissolve);
    final double trackBlurSigma = hc || _liquid
        ? 0.0
        : theme.subtle.blurSigma.clamp(0.0, 12.0) * trackOpacity;
    final Color? trackSoftBorder = hc || _liquid
        ? null
        : (isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000))
              .withValues(alpha: (isDark ? 0.14 : 0.09) * trackOpacity);
    final Color? trackHcBorder = hc
        ? theme.primaryInk.withValues(alpha: 0.65 * (1.0 - dissolve))
        : null;

    // Label colors & typography (§1.2 --faint tokens, adjusted for Mosaic/Aurora contrast).
    final Color dimLabelColor = _hasError && widget.errorLabel != null
        ? theme.danger
        : (hc || !widget.enabled)
        ? (widget.enabled ? theme.primaryInk : theme.disabledInk)
        : _liquid
        ? (widget.shimmer && !reduced
              ? (isDark ? const Color(0xffababab) : const Color(0xff5c5c5c))
              : (isDark ? const Color(0xffd4d4d4) : const Color(0xff525252)))
        : (isDark ? const Color(0xFFA8AAB3) : const Color(0xFF45464D));
    final Color shimmerPeakColor = isDark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF0B0B0C);

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final int labelMaxLines = textScale >= 1.35 ? 2 : 1;
    final TextStyle idleStyle =
        (_liquid ? DefaultTextStyle.of(context).style : const TextStyle())
            .copyWith(
              color: dimLabelColor,
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              letterSpacing: _liquid ? 0 : -0.15,
              height: labelMaxLines > 1 ? 1.08 : null,
            );

    final Color onFillInk = fillAccent.computeLuminance() > 0.58
        ? const Color(0xFF0B0B0C)
        : const Color(0xFFFFFFFF);
    final Color onConfirmedInk = _bestContrastInk(confirmedTint);

    // Fill alpha & lag geometry.
    final double tailVisPos = _tailPos.value.clamp(0.0, travel);
    final double travelDist = math.max(clampedVisPos, tailVisPos);
    final double fillAlpha = widget.showFill
        ? (travelDist / 6.0).clamp(0.0, 1.0) *
              (1.0 - dissolve) *
              (widget.enabled ? 1.0 : 0.55)
        : 0.0;

    final progress = clampedVisPos / travel;
    final double textShift = _liquid && !reduced
        ? math.min(12.0, math.max(0.0, (trackWidth - height) / 16)) * progress
        : 0;
    final double textLeftPad = _liquid ? height : pad + thumbDiameter + 6.0;
    final double textRightPad = _liquid ? 0.0 : 14.0;
    final double textAvailW = math.max(
      1.0,
      trackWidth - textLeftPad - textRightPad,
    );

    // Idle text visibility fades smoothly when track collapses into ring.
    final double idleTextOpacity = state == GlassSlideState.idle
        ? (1.0 - collapse * 2.4).clamp(0.0, 1.0) *
              (_liquid ? 1 - .7 * progress : 1)
        : 0.0;
    final double statusTextOpacity =
        state == GlassSlideState.idle && !_reopening
        ? 0.0
        : ((collapse - 0.48) / 0.52).clamp(0.0, 1.0);

    final bool shouldUseShimmer =
        widget.shimmer &&
        !reduced &&
        !hc &&
        widget.enabled &&
        state == GlassSlideState.idle &&
        !_hasError;

    Shader shimmerShader(Rect bounds) {
      final center = (_shimmerController.value * 2 - 1) * (_liquid ? 1.5 : 1.6);
      final width = _liquid
          ? 4 * activeText.length / math.max(1.0, bounds.width)
          : .55;
      return LinearGradient(
        begin: Alignment(center - width, 0),
        end: Alignment(center + width, 0),
        colors: [dimLabelColor, shimmerPeakColor, dimLabelColor],
      ).createShader(bounds);
    }

    Widget? idleLabelWidget;
    if (state == GlassSlideState.idle && idleTextOpacity > 0.01) {
      final Widget rawText = Text(
        activeText,
        maxLines: labelMaxLines,
        overflow: TextOverflow.ellipsis,
        softWrap: labelMaxLines > 1,
        textAlign: TextAlign.center,
        style: shouldUseShimmer
            ? idleStyle.copyWith(color: Colors.white)
            : idleStyle,
      );

      final Widget shadedText = shouldUseShimmer
          ? AnimatedBuilder(
              animation: _shimmerController,
              builder: (context, child) {
                return ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: shimmerShader,
                  child: child,
                );
              },
              child: rawText,
            )
          : rawText;

      idleLabelWidget = Positioned(
        left: textLeftPad + textShift,
        width: textAvailW,
        top: 0,
        bottom: 0,
        child: Opacity(
          opacity: idleTextOpacity,
          child: Center(child: shadedText),
        ),
      );
    }

    // Status label beside the retracted circular ring.
    // Always keep in the tree during confirming/confirmed (at opacity 0 until
    // collapse passes 0.48) so Semantics and widget finders stay consistent.
    Widget? statusLabelWidget;
    if (state != GlassSlideState.idle || _reopening) {
      statusLabelWidget = Positioned(
        left: 0,
        width: math.max(0.0, trackLeft - 12.0),
        top: 0,
        bottom: 0,
        child: Opacity(
          opacity: statusTextOpacity,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              state == GlassSlideState.idle
                  ? widget.confirmedLabel
                  : activeText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: theme.primaryInk,
                fontSize: fontSize,
                fontWeight: hc
                    ? FontWeight.w700
                    : _liquid
                    ? FontWeight.w500
                    : FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
      );
    }

    // Layer 6 glyph inside thumb.
    const Color restGlyphColor = Color(0xFF171717);
    final Color dragGlyphColor = widget.showFill
        ? onFillInk
        : (isDark ? const Color(0xFFFFFFFF) : const Color(0xFF171717));
    final double glyphLerp = ((clarity - 0.35) / 0.55).clamp(0.0, 1.0);
    final Color activeGlyphColor = Color.lerp(
      Color.lerp(restGlyphColor, dragGlyphColor, glyphLerp)!,
      onConfirmedInk,
      dissolve,
    )!;
    final bool glyphGlow =
        !widget.showFill &&
        isDark &&
        widget.ambientTintColor != null &&
        clarity > 0.4 &&
        dissolve < 0.8;

    final bed = _SlideTrackPainter(
      trackLeft: trackLeft,
      trackRight: trackRight,
      height: height,
      thumbCenterX: thumbCenterX,
      bulgeAmp: bulgeAmp,
      bulgeReach: bulgeReach,
      bedColor: trackBedBase.withValues(alpha: trackBedBase.a * trackOpacity),
      innerTopShadowColor: hc || _liquid
          ? Colors.transparent
          : (isDark ? const Color(0x2E000000) : const Color(0x0A000000))
                .withValues(alpha: (isDark ? 0.18 : 0.04) * trackOpacity),
      softBorderColor: trackSoftBorder,
      hcBorderColor: trackHcBorder,
      hovered: !_liquid && _hovered && _canInteract,
      isDark: isDark,
    );
    final trackPaint = CustomPaint(painter: bed);

    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final fill = fillAlpha > .005
        ? _SlideFillPainter(
            trackLeft: trackLeft,
            height: height,
            pad: pad,
            thumbRadius: thumbR,
            headCenterX: pad + clampedVisPos + leftLean + thumbR,
            tailCenterX: pad + tailVisPos + leftLean + thumbR,
            bulgeAmp: bulgeAmp * 0.8,
            bulgeReach: bulgeReach,
            fillColor: fillAccent.withValues(alpha: fillAlpha),
            label: idleLabelWidget == null ? null : activeText,
            labelStyle: idleStyle.copyWith(
              color: onFillInk.withValues(alpha: idleTextOpacity),
            ),
            textRect: Rect.fromLTWH(
              textLeftPad + textShift,
              0,
              textAvailW,
              height,
            ),
            textDirection: direction,
            textScaler: scaler,
          )
        : null;

    // Draw only the content underneath this lens. The fill painter has the
    // same visibility gate as the idle text, including during collapse.
    void paintTrack(Canvas canvas) {
      final size = Size(trackWidth, height);
      canvas.scale(1 / scaleX, 1 / scaleY);
      canvas.translate(-thumbCenterX, -height / 2);
      bed.paint(canvas, size);
      if (idleLabelWidget != null) {
        final tp = TextPainter(
          text: TextSpan(text: activeText, style: idleStyle),
          textDirection: direction,
          textScaler: scaler,
          maxLines: labelMaxLines,
          ellipsis: '…',
          textAlign: TextAlign.center,
        )..layout(maxWidth: textAvailW);
        final pos = Offset(
          textLeftPad + textShift + (textAvailW - tp.width) / 2,
          (height - tp.height) / 2,
        );
        canvas.saveLayer(
          pos & tp.size,
          Paint()..color = Colors.white.withValues(alpha: idleTextOpacity),
        );
        tp.paint(canvas, pos);
        if (shouldUseShimmer) {
          canvas.drawRect(
            pos & tp.size,
            Paint()
              ..shader = shimmerShader(pos & tp.size)
              ..blendMode = BlendMode.srcIn,
          );
        }
        canvas.restore();
        tp.dispose();
      }
      fill?.paint(canvas, size);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Sample the retracting bed independently of the moving thumb.
        if (_liquid && trackOpacity > .001)
          Positioned(
            left: trackLeft,
            right: 0,
            top: 0,
            bottom: 0,
            child: LiquidLens.wrap(
              context,
              const SizedBox.expand(),
              LensLight(
                shell: .55,
                corners: GlassRadii.pillRadius,
                opacity: trackOpacity,
              ),
            ),
          ),
        Positioned.fill(
          child: trackBlurSigma > 0.1
              ? ClipPath(
                  clipper: _MembraneCapsuleClipper(
                    trackLeft: trackLeft,
                    trackRight: trackRight,
                    height: height,
                    thumbCenterX: thumbCenterX,
                    bulgeAmp: bulgeAmp,
                    bulgeReach: bulgeReach,
                  ),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: trackBlurSigma,
                      sigmaY: trackBlurSigma,
                      tileMode: ui.TileMode.clamp,
                    ),
                    child: trackPaint,
                  ),
                )
              : trackPaint,
        ),

        // 2. Idle instruction label (with single-Text ShaderMask shimmer).
        ?idleLabelWidget,

        // 3. Lagging fill + concave pinched neck bridge + clipped inverted label.
        if (fill != null) Positioned.fill(child: CustomPaint(painter: fill)),

        // 4. Status label emerging beside retracted confirmation ring.
        ?statusLabelWidget,

        // 5. The 6-Layer Pure-Flutter Optical Frosted-Glass Thumb.
        Positioned(
          left: thumbLeft,
          top: pad,
          width: thumbDiameter,
          height: thumbDiameter,
          child: Transform.scale(
            scaleX: scaleX,
            scaleY: scaleY,
            alignment: Alignment.center,
            child: _liquid
                ? LiquidLens.wrap(
                    context,
                    Transform.scale(
                      scaleX: 1 / scaleX,
                      scaleY: 1 / scaleY,
                      child: Center(
                        child: _ThumbGlyph(
                          iconSize: iconSize,
                          color: activeGlyphColor,
                          glow: glyphGlow,
                          spin: spin,
                          morph: morph,
                          dissolve: dissolve,
                          customIcon: widget.icon,
                          spinnerAnimation: _spinnerController,
                        ),
                      ),
                    ),
                    LensLight(
                      touch: _pointerAt - Offset(thumbCenterX, height / 2),
                      white:
                          (_pointerDown ? (isDark ? .16 : .30) : 0.0) * clarity,
                      thumb: true,
                      press: clarity,
                      done: dissolve,
                      success: confirmedTint,
                      ambient: widget.ambientTintColor,
                      toward: widget.ambientTintAlignment,
                      paintTrack: paintTrack,
                    ),
                  )
                : _GlassThumb(
                    diameter: thumbDiameter,
                    isDark: isDark,
                    highContrast: hc,
                    enabled: widget.enabled,
                    clarity: clarity,
                    dissolve: dissolve,
                    spin: spin,
                    morph: morph,
                    confirmedColor: confirmedTint,
                    ambientTintColor: widget.ambientTintColor,
                    ambientTintAlignment: widget.ambientTintAlignment,
                    iconSize: iconSize,
                    glyphColor: activeGlyphColor,
                    glyphGlow: glyphGlow,
                    customIcon: widget.icon,
                    spinnerAnimation: _spinnerController,
                  ),
          ),
        ),
      ],
    );
  }
}

/// Builds a C1-smooth capsule path with Gaussian membrane bulge around [thumbCenterX].
Path _buildMembraneCapsulePath({
  required double left,
  required double right,
  required double height,
  required double thumbCenterX,
  required double bulgeAmp,
  required double bulgeReach,
}) {
  final width = math.max(height, right - left);
  final r = height / 2.0;
  final effectiveRight = left + width;

  if (bulgeAmp.abs() < 0.05 || bulgeReach <= 1.0) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 0, width, height),
        Radius.circular(r),
      ),
    );
  }

  final leftCapEnd = left + r;
  final rightCapStart = effectiveRight - r;
  const int capSteps = 14;
  const int bodySteps = 32;

  double bulgeAt(double x) {
    final dx = (x - thumbCenterX) / bulgeReach;
    return bulgeAmp * math.exp(-dx * dx);
  }

  final path = Path();
  // Start at leftmost equator.
  path.moveTo(left, r);

  // Top-left semicircle (angle pi -> 3*pi/2).
  for (var i = 1; i <= capSteps; i++) {
    final t = i / capSteps;
    final theta = math.pi + t * (math.pi / 2.0);
    final x = leftCapEnd + r * math.cos(theta);
    final baseY = r + r * math.sin(theta);
    final taper = -math.sin(theta); // 0 at left pole, 1 at top pole
    path.lineTo(x, baseY - bulgeAt(x) * taper);
  }

  // Straight top body with Gaussian membrane bell.
  if (rightCapStart > leftCapEnd) {
    for (var i = 1; i <= bodySteps; i++) {
      final x = leftCapEnd + (rightCapStart - leftCapEnd) * (i / bodySteps);
      path.lineTo(x, -bulgeAt(x));
    }
  }

  // Top-right semicircle (angle -pi/2 -> 0 -> +pi/2).
  for (var i = 1; i <= capSteps * 2; i++) {
    final t = i / (capSteps * 2);
    final theta = -math.pi / 2.0 + t * math.pi;
    final x = rightCapStart + r * math.cos(theta);
    final baseY = r + r * math.sin(theta);
    final taper = math.cos(theta).abs() < 1e-6
        ? 1.0
        : math.sin(theta).abs(); // 1 at top/bottom poles, 0 at right pole
    final dy = theta < 0 ? -bulgeAt(x) * taper : bulgeAt(x) * taper;
    path.lineTo(x, baseY + dy);
  }

  // Straight bottom body.
  if (rightCapStart > leftCapEnd) {
    for (var i = 1; i <= bodySteps; i++) {
      final x = rightCapStart - (rightCapStart - leftCapEnd) * (i / bodySteps);
      path.lineTo(x, height + bulgeAt(x));
    }
  }

  // Bottom-left semicircle (angle pi/2 -> pi).
  for (var i = 1; i <= capSteps; i++) {
    final t = i / capSteps;
    final theta = math.pi / 2.0 + t * (math.pi / 2.0);
    final x = leftCapEnd + r * math.cos(theta);
    final baseY = r + r * math.sin(theta);
    final taper = math.sin(theta); // 1 at bottom pole, 0 at left pole
    path.lineTo(x, baseY + bulgeAt(x) * taper);
  }

  path.close();
  return path;
}

class _MembraneCapsuleClipper extends CustomClipper<Path> {
  const _MembraneCapsuleClipper({
    required this.trackLeft,
    required this.trackRight,
    required this.height,
    required this.thumbCenterX,
    required this.bulgeAmp,
    required this.bulgeReach,
  });

  final double trackLeft;
  final double trackRight;
  final double height;
  final double thumbCenterX;
  final double bulgeAmp;
  final double bulgeReach;

  @override
  Path getClip(Size size) {
    return _buildMembraneCapsulePath(
      left: trackLeft,
      right: trackRight,
      height: height,
      thumbCenterX: thumbCenterX,
      bulgeAmp: bulgeAmp,
      bulgeReach: bulgeReach,
    );
  }

  @override
  bool shouldReclip(_MembraneCapsuleClipper oldClipper) {
    return oldClipper.trackLeft != trackLeft ||
        oldClipper.trackRight != trackRight ||
        oldClipper.height != height ||
        oldClipper.thumbCenterX != thumbCenterX ||
        oldClipper.bulgeAmp != bulgeAmp ||
        oldClipper.bulgeReach != bulgeReach;
  }
}

class _SlideTrackPainter extends CustomPainter {
  const _SlideTrackPainter({
    required this.trackLeft,
    required this.trackRight,
    required this.height,
    required this.thumbCenterX,
    required this.bulgeAmp,
    required this.bulgeReach,
    required this.bedColor,
    required this.innerTopShadowColor,
    required this.softBorderColor,
    required this.hcBorderColor,
    required this.hovered,
    required this.isDark,
  });

  final double trackLeft;
  final double trackRight;
  final double height;
  final double thumbCenterX;
  final double bulgeAmp;
  final double bulgeReach;
  final Color bedColor;
  final Color innerTopShadowColor;
  final Color? softBorderColor;
  final Color? hcBorderColor;
  final bool hovered;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (bedColor.a <= 0.002 && hcBorderColor == null) {
      return;
    }
    final path = _buildMembraneCapsulePath(
      left: trackLeft,
      right: trackRight,
      height: height,
      thumbCenterX: thumbCenterX,
      bulgeAmp: bulgeAmp,
      bulgeReach: bulgeReach,
    );

    final effectiveBed = hovered
        ? Color.lerp(bedColor, isDark ? Colors.white : Colors.black, 0.03)!
        : bedColor;

    canvas.drawPath(path, Paint()..color = effectiveBed);

    if (innerTopShadowColor.a > 0.002) {
      canvas.save();
      canvas.clipPath(path);
      final innerPaint = Paint()
        ..color = innerTopShadowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawPath(path.shift(const Offset(0, 0.5)), innerPaint);
      canvas.restore();
    }

    if (softBorderColor != null && softBorderColor!.a > 0.002) {
      canvas.drawPath(
        path,
        Paint()
          ..color = softBorderColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    if (hcBorderColor != null && hcBorderColor!.a > 0.002) {
      canvas.drawPath(
        path,
        Paint()
          ..color = hcBorderColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_SlideTrackPainter oldDelegate) {
    return oldDelegate.trackLeft != trackLeft ||
        oldDelegate.trackRight != trackRight ||
        oldDelegate.height != height ||
        oldDelegate.thumbCenterX != thumbCenterX ||
        oldDelegate.bulgeAmp != bulgeAmp ||
        oldDelegate.bedColor != bedColor ||
        oldDelegate.softBorderColor != softBorderColor ||
        oldDelegate.hcBorderColor != hcBorderColor ||
        oldDelegate.hovered != hovered ||
        oldDelegate.isDark != isDark;
  }
}

class _SlideFillPainter extends CustomPainter {
  const _SlideFillPainter({
    required this.trackLeft,
    required this.height,
    required this.pad,
    required this.thumbRadius,
    required this.headCenterX,
    required this.tailCenterX,
    required this.bulgeAmp,
    required this.bulgeReach,
    required this.fillColor,
    required this.label,
    required this.labelStyle,
    required this.textRect,
    required this.textDirection,
    required this.textScaler,
  });

  final double trackLeft;
  final double height;
  final double pad;
  final double thumbRadius;
  final double headCenterX;
  final double tailCenterX;
  final double bulgeAmp;
  final double bulgeReach;
  final Color fillColor;
  final String? label;
  final TextStyle labelStyle;
  final Rect textRect;
  final TextDirection textDirection;
  final TextScaler textScaler;

  Path _buildFillPath() {
    final fr = thumbRadius;
    final cy = height / 2.0;
    final leftCx = trackLeft + pad + fr;
    final clampedTail = math.max(leftCx, tailCenterX);
    final clampedHead = math.max(leftCx, headCenterX);

    final double gap = clampedHead - clampedTail;
    final double topY = pad;
    final double botY = height - pad;

    if (gap <= 0.5) {
      final rightCx = math.max(clampedTail, clampedHead);
      return Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(leftCx - fr, topY, rightCx + fr, botY),
          Radius.circular(fr),
        ),
      );
    }

    // Concave pinched neck bridge connecting lagging tail to leading thumb.
    final double waist = math.min(0.26 * gap, 0.74 * fr);
    final double ctrlDelta = gap * 0.35;
    final double pinchOffset = waist * 1.333;

    final path = Path();
    // Left semicircular end cap around (leftCx, cy).
    path.moveTo(leftCx, topY);
    path.arcTo(
      Rect.fromCircle(center: Offset(leftCx, cy), radius: fr),
      -math.pi / 2.0,
      -math.pi,
      false,
    );
    // Bottom straight segment to tail.
    path.lineTo(clampedTail, botY);
    // Bottom concave neck bridge from tail to head.
    path.cubicTo(
      clampedTail + ctrlDelta,
      botY - pinchOffset,
      clampedHead - ctrlDelta,
      botY - pinchOffset,
      clampedHead,
      botY,
    );
    // Right semicircular cap around thumb center (clampedHead, cy).
    path.arcTo(
      Rect.fromCircle(center: Offset(clampedHead, cy), radius: fr),
      math.pi / 2.0,
      -math.pi,
      false,
    );
    // Top concave neck bridge back from head to tail.
    path.cubicTo(
      clampedHead - ctrlDelta,
      topY + pinchOffset,
      clampedTail + ctrlDelta,
      topY + pinchOffset,
      clampedTail,
      topY,
    );
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (fillColor.a <= 0.002) {
      return;
    }
    final fillPath = _buildFillPath();
    canvas.drawPath(fillPath, Paint()..color = fillColor);

    // Draw inverted contrast copy of label clipped strictly inside fillPath.
    if (label == null) return;
    canvas.save();
    canvas.clipPath(fillPath);
    final tp = TextPainter(
      text: TextSpan(text: label, style: labelStyle),
      maxLines: textScaler.scale(1.0) >= 1.35 ? 2 : 1,
      ellipsis: '…',
      textAlign: TextAlign.center,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(maxWidth: textRect.width);
    final dx = textRect.left + (textRect.width - tp.width) / 2.0;
    final dy = (height - tp.height) / 2.0;
    tp.paint(canvas, Offset(dx, dy));
    tp.dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SlideFillPainter oldDelegate) {
    return oldDelegate.trackLeft != trackLeft ||
        oldDelegate.headCenterX != headCenterX ||
        oldDelegate.tailCenterX != tailCenterX ||
        oldDelegate.bulgeAmp != bulgeAmp ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.label != label ||
        oldDelegate.labelStyle != labelStyle ||
        oldDelegate.textRect != textRect;
  }
}

class _GlassThumb extends StatelessWidget {
  const _GlassThumb({
    required this.diameter,
    required this.isDark,
    required this.highContrast,
    required this.enabled,
    required this.clarity,
    required this.dissolve,
    required this.spin,
    required this.morph,
    required this.confirmedColor,
    required this.ambientTintColor,
    required this.ambientTintAlignment,
    required this.iconSize,
    required this.glyphColor,
    required this.glyphGlow,
    required this.customIcon,
    required this.spinnerAnimation,
  });

  final double diameter;
  final bool isDark;
  final bool highContrast;
  final bool enabled;
  final double clarity;
  final double dissolve;
  final double spin;
  final double morph;
  final Color confirmedColor;
  final Color? ambientTintColor;
  final Alignment ambientTintAlignment;
  final double iconSize;
  final Color glyphColor;
  final bool glyphGlow;
  final Widget? customIcon;
  final Animation<double> spinnerAnimation;

  @override
  Widget build(BuildContext context) {
    // Layer 1: Multi-tier contact + elevated lift shadows + confirmed glow.
    final contactAlpha = isDark
        ? ui.lerpDouble(0.32, 0.44, clarity)!
        : ui.lerpDouble(0.14, 0.18, clarity)!;
    final contactBlur = isDark
        ? ui.lerpDouble(4.0, 9.0, clarity)!
        : ui.lerpDouble(3.0, 7.0, clarity)!;
    final contactDy = isDark
        ? ui.lerpDouble(2.0, 4.0, clarity)!
        : ui.lerpDouble(1.5, 3.0, clarity)!;

    final ambientAlpha = isDark
        ? ui.lerpDouble(0.28, 0.48, clarity)!
        : ui.lerpDouble(0.12, 0.20, clarity)!;
    final ambientBlur = isDark
        ? ui.lerpDouble(14.0, 28.0, clarity)!
        : ui.lerpDouble(12.0, 24.0, clarity)!;
    final ambientSpread = isDark
        ? ui.lerpDouble(-1.0, 2.0, clarity)!
        : ui.lerpDouble(-1.0, 1.0, clarity)!;
    final ambientDy = isDark
        ? ui.lerpDouble(6.0, 12.0, clarity)!
        : ui.lerpDouble(4.0, 10.0, clarity)!;

    final shadows = <BoxShadow>[
      if (enabled) ...[
        BoxShadow(
          color: Colors.black.withValues(alpha: contactAlpha),
          blurRadius: contactBlur,
          offset: Offset(0, contactDy),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: ambientAlpha),
          blurRadius: ambientBlur,
          spreadRadius: ambientSpread,
          offset: Offset(0, ambientDy),
        ),
      ],
      if (dissolve > 0.01)
        BoxShadow(
          color: confirmedColor.withValues(alpha: 0.30 * dissolve),
          blurRadius: 22,
          offset: Offset.zero,
        ),
    ];

    // Layer 3 + 4 + 5 painted inside the clipped oval.
    Widget lensInterior = CustomPaint(
      painter: _GlassThumbOpticalPainter(
        isDark: isDark,
        highContrast: highContrast,
        enabled: enabled,
        clarity: clarity,
        dissolve: dissolve,
        confirmedColor: confirmedColor,
        ambientTintColor: ambientTintColor,
        ambientTintAlignment: ambientTintAlignment,
      ),
      child: Center(
        // Layer 6: Sharp foreground glyph (never blurred).
        child: _ThumbGlyph(
          iconSize: iconSize,
          color: glyphColor,
          glow: glyphGlow,
          spin: spin,
          morph: morph,
          dissolve: dissolve,
          customIcon: customIcon,
          spinnerAnimation: spinnerAnimation,
        ),
      ),
    );

    // Layer 2: Bounded optical backdrop blur only while clear/dragging.
    final bool applyBlur = clarity > 0.02 && dissolve < 0.98;
    if (applyBlur) {
      final sigma = ui.lerpDouble(6.0, 2.6, clarity)!;
      lensInterior = BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: ui.TileMode.clamp,
        ),
        child: lensInterior,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: shadows),
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: ClipOval(child: lensInterior),
      ),
    );
  }
}

class _GlassThumbOpticalPainter extends CustomPainter {
  const _GlassThumbOpticalPainter({
    required this.isDark,
    required this.highContrast,
    required this.enabled,
    required this.clarity,
    required this.dissolve,
    required this.confirmedColor,
    required this.ambientTintColor,
    required this.ambientTintAlignment,
  });

  final bool isDark;
  final bool highContrast;
  final bool enabled;
  final double clarity;
  final double dissolve;
  final Color confirmedColor;
  final Color? ambientTintColor;
  final Alignment ambientTintAlignment;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final r = size.shortestSide / 2.0;

    // ── Layer 3: Ceramic-Frosted Dome -> Clear Optical Lens -> Confirmed Fill ──
    final domeStops = isDark ? const [0.0, 0.65, 1.0] : const [0.0, 0.68, 1.0];
    final domeColors = isDark
        ? const [Color(0xFFFCFDFF), Color(0xFFECEFF4), Color(0xFFD5DBE4)]
        : const [Color(0xFFFFFFFF), Color(0xFFF6F7F9), Color(0xFFE7EAEF)];

    final dragColorsBase = isDark
        ? const [Color(0x0DFFFFFF), Color(0x18FFFFFF), Color(0x38FFFFFF)]
        : const [Color(0x1CFFFFFF), Color(0x28FFFFFF), Color(0x52FFFFFF)];

    final dragColors = highContrast
        ? dragColorsBase.map((c) {
            final floor = isDark ? 0.68 : 0.78;
            return c.withValues(alpha: math.max(c.a, floor));
          }).toList()
        : dragColorsBase;

    final disabledFactor = enabled ? 1.0 : 0.62;
    final blendedCenter = Alignment.lerp(
      const Alignment(-0.20, -0.26),
      Alignment.center,
      clarity,
    )!;
    final blendedRadius = ui.lerpDouble(1.05, 0.56, clarity)!;

    final bodyColors = <Color>[
      for (var i = 0; i < 3; i++)
        Color.lerp(domeColors[i], dragColors[i], clarity)!.withValues(
          alpha:
              (Color.lerp(domeColors[i], dragColors[i], clarity)!.a) *
              disabledFactor,
        ),
    ];

    if (dissolve < 0.999) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: blendedCenter,
            radius: blendedRadius,
            colors: bodyColors,
            stops: domeStops,
          ).createShader(rect),
      );

      // Subtle smoky inner lens contrast in clear mode so glyph stays crisp.
      if (clarity > 0.05) {
        final innerShadeAlpha =
            (isDark ? 0.07 : 0.05) * clarity * (1 - dissolve);
        canvas.drawCircle(
          center,
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: innerShadeAlpha),
                Colors.transparent,
              ],
              stops: const [0.0, 0.48],
            ).createShader(rect),
        );
      }
    }

    if (dissolve > 0.005) {
      final topHighlight = Color.lerp(confirmedColor, Colors.white, 0.16)!;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              topHighlight.withValues(alpha: dissolve),
              confirmedColor.withValues(alpha: dissolve),
            ],
          ).createShader(rect),
      );
    }

    // ── Layer 4: Directional Warm Ambient Rim Bleed (only while clear) ──
    final bleedAlpha = clarity * (1.0 - dissolve);
    if (ambientTintColor != null && bleedAlpha > 0.01) {
      final tint = ambientTintColor!;
      final theta = math.atan2(ambientTintAlignment.y, ambientTintAlignment.x);
      final peakAlpha = (isDark ? 0.88 : 0.70) * bleedAlpha;
      final sideAlpha = (isDark ? 0.72 : 0.58) * bleedAlpha;

      // Soft inner chromatic feather anchored near ambient source edge.
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: ambientTintAlignment * 0.92,
            radius: 0.62,
            colors: [
              tint.withValues(alpha: 0.24 * bleedAlpha),
              tint.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );

      // Outer color-rim crescent (~±62 degrees around theta, seam-free via rotation).
      final rimStrokeW = math.max(2.2, size.shortestSide * 0.032);
      canvas.drawCircle(
        center,
        r - 0.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rimStrokeW
          ..shader = SweepGradient(
            colors: [
              Colors.transparent,
              tint.withValues(alpha: sideAlpha),
              tint.withValues(alpha: peakAlpha),
              tint.withValues(alpha: sideAlpha),
              Colors.transparent,
            ],
            stops: const [0.32, 0.42, 0.50, 0.58, 0.68],
            transform: GradientRotation(theta - math.pi),
          ).createShader(rect),
      );
    }

    // ── Layer 5: Three-Contour Specular Rim & Inner Bevel ──
    final dragRimBoost = 1.0 + 0.12 * clarity;
    // Contour A: Outer crisp hairline.
    final outerStops = isDark ? const [0.0, 0.50, 1.0] : const [0.0, 0.48, 1.0];
    final outerColors = highContrast
        ? [
            (isDark ? Colors.white : const Color(0xFF0B0B0C)).withValues(
              alpha: 0.85,
            ),
            (isDark ? Colors.white : const Color(0xFF0B0B0C)).withValues(
              alpha: 0.55,
            ),
            (isDark ? Colors.white : const Color(0xFF0B0B0C)).withValues(
              alpha: 0.85,
            ),
          ]
        : isDark
        ? [
            const Color(
              0xD8FFFFFF,
            ).withValues(alpha: (0.85 * dragRimBoost).clamp(0, 1)),
            const Color(
              0x30FFFFFF,
            ).withValues(alpha: (0.19 * dragRimBoost).clamp(0, 1)),
            const Color(
              0x68FFFFFF,
            ).withValues(alpha: (0.41 * dragRimBoost).clamp(0, 1)),
          ]
        : [
            const Color(
              0xF5FFFFFF,
            ).withValues(alpha: (0.96 * dragRimBoost).clamp(0, 1)),
            const Color(
              0x45FFFFFF,
            ).withValues(alpha: (0.27 * dragRimBoost).clamp(0, 1)),
            const Color(
              0x88FFFFFF,
            ).withValues(alpha: (0.53 * dragRimBoost).clamp(0, 1)),
          ];

    canvas.drawCircle(
      center,
      r - (highContrast ? 0.75 : 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = highContrast ? 1.5 : 1.0
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: outerColors,
          stops: outerStops,
        ).createShader(rect),
    );

    // Contour B: Narrow upper specular glint arc over top 24% of disc height.
    final glintAlpha = (isDark ? 0.78 : 0.88) * (1.0 - 0.35 * dissolve);
    if (r > 4.0) {
      canvas.drawCircle(
        center,
        r - 1.6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: const Alignment(0.0, -0.35),
            colors: [
              Colors.white.withValues(alpha: glintAlpha),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );
    }

    // Contour C: Micro inner depth ring (top refraction shadow -> bottom bounce).
    if (r > 6.0) {
      final topInnerAlpha = ui.lerpDouble(0.06, 0.14, clarity)!;
      final botInnerAlpha = ui.lerpDouble(0.22, 0.34, clarity)!;
      canvas.drawCircle(
        center,
        r - 2.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: topInnerAlpha),
              Colors.transparent,
              Colors.white.withValues(alpha: botInnerAlpha),
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_GlassThumbOpticalPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.highContrast != highContrast ||
        oldDelegate.enabled != enabled ||
        oldDelegate.clarity != clarity ||
        oldDelegate.dissolve != dissolve ||
        oldDelegate.confirmedColor != confirmedColor ||
        oldDelegate.ambientTintColor != ambientTintColor ||
        oldDelegate.ambientTintAlignment != ambientTintAlignment;
  }
}

class _ThumbGlyph extends StatelessWidget {
  const _ThumbGlyph({
    required this.iconSize,
    required this.color,
    required this.glow,
    required this.spin,
    required this.morph,
    required this.dissolve,
    required this.customIcon,
    required this.spinnerAnimation,
  });

  final double iconSize;
  final Color color;
  final bool glow;
  final double spin;
  final double morph;
  final double dissolve;
  final Widget? customIcon;
  final Animation<double> spinnerAnimation;

  @override
  Widget build(BuildContext context) {
    final double markOpacity = (1.0 - spin).clamp(0.0, 1.0);
    final double spinnerOpacity = spin.clamp(0.0, 1.0);

    Widget markChild;
    if (customIcon == null) {
      markChild = CustomPaint(
        size: Size.square(iconSize),
        painter: _ChevronToCheckPainter(morph: morph, color: color, glow: glow),
      );
    } else {
      // Cross-swap custom icon with checkmark on confirmation.
      final double swapOut = (1.0 - morph).clamp(0.0, 1.0);
      final double swapIn = morph.clamp(0.0, 1.0);
      markChild = Stack(
        alignment: Alignment.center,
        children: [
          if (swapOut > 0.01)
            Opacity(
              opacity: swapOut,
              child: Transform.scale(
                scale: ui.lerpDouble(0.25, 1.0, swapOut)!,
                child: IconTheme.merge(
                  data: IconThemeData(color: color, size: iconSize),
                  child: customIcon!,
                ),
              ),
            ),
          if (swapIn > 0.01)
            Opacity(
              opacity: swapIn,
              child: Transform.scale(
                scale: ui.lerpDouble(0.25, 1.0, swapIn)!,
                child: CustomPaint(
                  size: Size.square(iconSize),
                  painter: _ChevronToCheckPainter(
                    morph: 1.0,
                    color: color,
                    glow: false,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return SizedBox(
      width: iconSize,
      height: iconSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (markOpacity > 0.01)
            Opacity(opacity: markOpacity, child: markChild),
          if (spinnerOpacity > 0.01)
            Opacity(
              opacity: spinnerOpacity,
              child: AnimatedBuilder(
                animation: spinnerAnimation,
                builder: (context, _) {
                  return CustomPaint(
                    size: Size.square(iconSize),
                    painter: _ArcSpinnerPainter(
                      rotation: spinnerAnimation.value * math.pi * 2.0,
                      color: color,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ChevronToCheckPainter extends CustomPainter {
  const _ChevronToCheckPainter({
    required this.morph,
    required this.color,
    required this.glow,
  });

  final double morph;
  final Color color;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;

    // 3-point geometric morph in 24x24 space:
    // Chevron:  (9.5, 5.5) -> (16.0, 12.0) -> (9.5, 18.5)
    // Check:    (4.5, 12.75) -> (10.5, 18.75) -> (19.5, 5.25)
    final p0 = Offset(
      ui.lerpDouble(9.5, 4.5, morph)! * sx,
      ui.lerpDouble(5.5, 12.75, morph)! * sy,
    );
    final p1 = Offset(
      ui.lerpDouble(16.0, 10.5, morph)! * sx,
      ui.lerpDouble(12.0, 18.75, morph)! * sy,
    );
    final p2 = Offset(
      ui.lerpDouble(9.5, 19.5, morph)! * sx,
      ui.lerpDouble(18.5, 5.25, morph)! * sy,
    );

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy);

    final strokeW = 2.25 * math.min(sx, sy);

    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x59FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW + 3.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ChevronToCheckPainter oldDelegate) {
    return oldDelegate.morph != morph ||
        oldDelegate.color != color ||
        oldDelegate.glow != glow;
  }
}

class _ArcSpinnerPainter extends CustomPainter {
  const _ArcSpinnerPainter({required this.rotation, required this.color});

  final double rotation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = (Offset.zero & size).center;
    final r = size.shortestSide * 0.38;
    const strokeW = 2.5;

    // Subtle full track ring.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    // Sweeping 240-degree spinner arc.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      rotation - math.pi / 2.0,
      math.pi * 1.35,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArcSpinnerPainter oldDelegate) {
    return oldDelegate.rotation != rotation || oldDelegate.color != color;
  }
}

Color _bestContrastInk(Color background) {
  final bgLum = background.computeLuminance();
  const darkInk = Color(0xFF0B0B0C);
  const lightInk = Color(0xFFFFFFFF);
  final darkRatio =
      (math.max(bgLum, darkInk.computeLuminance()) + 0.05) /
      (math.min(bgLum, darkInk.computeLuminance()) + 0.05);
  final lightRatio =
      (math.max(bgLum, lightInk.computeLuminance()) + 0.05) /
      (math.min(bgLum, lightInk.computeLuminance()) + 0.05);
  return darkRatio >= lightRatio ? darkInk : lightInk;
}

class _StepSlideIntent extends Intent {
  const _StepSlideIntent(this.delta);
  final double delta;
}

class _HomeSlideIntent extends Intent {
  const _HomeSlideIntent();
}

class _EndSlideIntent extends Intent {
  const _EndSlideIntent();
}
