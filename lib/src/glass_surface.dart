import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A bounded surface that blurs the Flutter content painted behind it.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blurSigma = 16,
    this.tint,
  }) : assert(blurSigma >= 0 && blurSigma < double.infinity);

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final double blurSigma;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius.resolve(Directionality.of(context));
    final fill = tint ??
        (dark ? const Color(0x66202430) : const Color(0x80FFFFFF));

    final panel = DecoratedBox(
      decoration: BoxDecoration(color: fill, borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: dark ? const Color(0x38FFFFFF) : const Color(0xB3FFFFFF),
        ),
      ),
      child: child,
    );

    return ClipRRect(
      borderRadius: radius,
      child: blurSigma == 0
          ? panel
          : BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: panel,
            ),
    );
  }
}
