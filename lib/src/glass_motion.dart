import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'glass_theme.dart';

/// Spring physics presets and reduced-motion utilities for frosted glass controls.
abstract final class GlassMotion {
  /// Snappy spring for press/release, checkbox tick, switch flip, and focus.
  static const SpringDescription snappy = SpringDescription(
    mass: 1.0,
    stiffness: 520,
    damping: 32,
  );

  /// Tactile spring for segmented tab lens travel, action morph, and slider lens.
  static const SpringDescription tactile = SpringDescription(
    mass: 1.0,
    stiffness: 380,
    damping: 26,
  );

  /// Gentle spring for dialogs, sheets, select menus, and toast arrivals.
  static const SpringDescription gentle = SpringDescription(
    mass: 1.0,
    stiffness: 260,
    damping: 28,
  );

  /// Rubber-band spring for slide-to-confirm snap-back and sheet rebound.
  static const SpringDescription rubberBand = SpringDescription(
    mass: 1.0,
    stiffness: 320,
    damping: 22,
  );

  /// Reduced motion cross-fade duration.
  static const Duration reducedDuration = Duration(milliseconds: 120);

  /// Duration for horizontal error shake feedback.
  static const Duration errorShakeDuration = Duration(milliseconds: 320);

  /// Returns whether animations/springs should be reduced for [context].
  static bool shouldReduceMotion(BuildContext context) {
    return GlassTheme.of(context).reducedMotion;
  }

  /// Runs a spring simulation toward [target] on [controller], or snaps cleanly
  /// with a 120ms easeOut transition when [reducedMotion] is true.
  static TickerFuture animateSpring(
    AnimationController controller, {
    required double target,
    required SpringDescription spring,
    required bool reducedMotion,
    double velocity = 0.0,
  }) {
    if (reducedMotion) {
      return controller.animateTo(
        target,
        duration: reducedDuration,
        curve: Curves.easeOut,
      );
    }
    final simulation = SpringSimulation(
      spring,
      controller.value,
      target,
      velocity,
    );
    return controller.animateWith(simulation);
  }

  /// Evaluates a 3-cycle damped horizontal error shake offset in logical pixels
  /// (`±6px`) for normalized progress [t] in `0..1`.
  static double errorShakeOffset(double t) {
    if (t <= 0 || t >= 1) {
      return 0;
    }
    final decay = 1.0 - t;
    return math.sin(t * math.pi * 6) * 6.0 * decay;
  }
}
