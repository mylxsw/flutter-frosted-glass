import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// Samples an enabled [LiquidBackdrop] across the entire surface. Without a
/// scene, or in high contrast, uses a bounded frosted fallback.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blurSigma = 16,
    this.tint,
    this.tier = GlassMaterialTier.regular,
    this.padding,
    this.borderColor,
    this.showSpecularRim = true,
    this.showShadow = true,
    this.clipBehavior = Clip.antiAlias,
    this.hoverAlignment,
    this.hoverIntensity = 0,
    this.useBackdropGroup = false,
    this.backdropGroupKey,
    this.surfaceOpacity = 1.0,
    this.lensDepth = 1.0,
  }) : assert(blurSigma >= 0 && blurSigma < double.infinity),
       assert(surfaceOpacity >= 0 && surfaceOpacity <= 1.0);

  /// The sharp foreground widget rendered on top of the blurred surface.
  final Widget child;

  /// Rounded boundary used to clip the backdrop blur and borders.
  final BorderRadiusGeometry borderRadius;

  /// Fallback Gaussian blur sigma. Defaults to `16`. Setting `0` skips [BackdropFilter].
  final double blurSigma;

  /// Optional explicit fill color override. When null, derives from [tier].
  final Color? tint;

  /// Visual tier token controlling default fill, border, and specular colors.
  final GlassMaterialTier tier;

  /// Optional inner padding applied around [child].
  final EdgeInsetsGeometry? padding;

  /// Optional outer hairline border color override.
  final Color? borderColor;

  /// Whether to render the outer hairline and top specular rim highlight.
  final bool showSpecularRim;

  /// Whether to cast a soft outer drop shadow behind the clipped glass panel.
  final bool showShadow;

  /// Clip behavior applied to the bounding [ClipRRect].
  final Clip clipBehavior;

  /// Optional normalized alignment (`-1..1`) for interactive pointer sheen.
  final Alignment? hoverAlignment;

  /// Intensity (`0..1`) of the radial pointer hover sheen.
  final double hoverIntensity;

  /// Whether to share backdrop capture with an ancestor [BackdropGroup].
  final bool useBackdropGroup;

  /// Optional explicit [BackdropKey] for batched backdrop filtering.
  final BackdropKey? backdropGroupKey;

  /// Opacity (`0..1`) applied to glass fill, rim, shadow, and foreground
  /// without wrapping [BackdropFilter] in an isolating [Opacity] layer.
  final double surfaceOpacity;

  /// Optical depth on a [LiquidBackdrop]. Zero opts into the conventional fallback.
  final double lensDepth;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final spec = theme.tierSpec(tier);
    final radius = borderRadius.resolve(Directionality.of(context));
    final opacity = surfaceOpacity.clamp(0.0, 1.0);

    // Preserve backward compatibility when a caller keeps the default sigma
    // (16) while selecting a different tier, unless blurSigma was explicitly
    // customized (including 0 to disable blur).
    final effectiveSigma = blurSigma == 16 && tier != GlassMaterialTier.regular
        ? spec.blurSigma
        : blurSigma;

    final rawFill = tint ?? spec.fillColor;
    final liquid =
        lensDepth > 0 && !theme.highContrast && LiquidLens.available(context);
    final paintRim = showSpecularRim && (!liquid || borderColor != null);
    final rawBorder = borderColor ?? spec.borderColor;
    final effectiveBorderColor = rawBorder.withValues(
      alpha: rawBorder.a * opacity,
    );
    final effectiveSpecular = spec.specularColor.withValues(
      alpha: spec.specularColor.a * opacity,
    );
    final sheenAlpha =
        (theme.isDark ? 0.14 : 0.22) * hoverIntensity.clamp(0, 1) * opacity;

    Widget content = padding == null
        ? child
        : Padding(padding: padding!, child: child);

    if (opacity < 0.999) {
      content = Opacity(opacity: opacity, child: content);
    }

    // A focus border may appear after pointer down. Keep the content under
    // the same parent so the editor and active gesture survive that change.
    if (showSpecularRim || sheenAlpha > 0.001) {
      content = Stack(
        fit: StackFit.passthrough,
        children: [
          if (sheenAlpha > 0.001 && hoverAlignment != null)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: RadialGradient(
                      center: hoverAlignment!,
                      radius: 0.95,
                      colors: [
                        Colors.white.withValues(alpha: sheenAlpha),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (paintRim)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SpecularRimPainter(
                    borderRadius: radius,
                    borderColor: effectiveBorderColor,
                    specularColor: liquid
                        ? Colors.transparent
                        : effectiveSpecular,
                    isDark: theme.isDark,
                  ),
                ),
              ),
            ),
          content,
        ],
      );
    }

    Widget panel;
    if (liquid) {
      panel = LiquidLens.wrap(
        context,
        content,
        LensLight(
          corners: radius,
          clippedByParent: clipBehavior != Clip.none,
          shell: lensDepth.clamp(.1, 1.6),
          opacity: opacity,
          rim: showSpecularRim,
          tint: liquidTint(rawFill),
        ),
      );
    } else {
      final baseFill = rawFill.withValues(alpha: rawFill.a * opacity);
      final topBoostAlpha = (rawFill.a + (theme.isDark ? 0.08 : 0.12)).clamp(
        0.0,
        0.94,
      );
      final topFill = Color.lerp(
        baseFill,
        Colors.white.withValues(alpha: topBoostAlpha * opacity),
        theme.isDark ? 0.14 : 0.18,
      )!;

      panel = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topFill, baseFill],
          ),
        ),
        child: content,
      );
      final scaledSigma = effectiveSigma * opacity;
      if (scaledSigma > .05) panel = _buildBackdropFilter(scaledSigma, panel);
    }
    final clipped = ClipRRect(
      borderRadius: radius,
      clipBehavior: clipBehavior,
      child: panel,
    );

    if (!showShadow || opacity <= 0.01) {
      return clipped;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color:
                (theme.isDark
                        ? const Color(0x3D000000)
                        : const Color(0x0F000000))
                    .withValues(alpha: (theme.isDark ? 0.24 : 0.06) * opacity),
            blurRadius: theme.isDark ? 4 : 3,
            offset: Offset(0, theme.isDark ? 2 : 1),
          ),
          BoxShadow(
            color: theme.shadowColor.withValues(
              alpha: theme.shadowColor.a * opacity,
            ),
            blurRadius: theme.shadowBlurRadius,
            offset: theme.shadowOffset,
          ),
        ],
      ),
      child: clipped,
    );
  }

  Widget _buildBackdropFilter(double sigma, Widget panel) {
    final config = ImageFilterConfig.blur(
      sigmaX: sigma,
      sigmaY: sigma,
      tileMode: ui.TileMode.clamp,
      // macOS Impeller can lose the backdrop with explicit blur bounds.
      // The rounded clip above still limits the painted result.
      bounded: kIsWeb || defaultTargetPlatform != TargetPlatform.macOS,
    );

    if (useBackdropGroup) {
      return BackdropFilter.grouped(filterConfig: config, child: panel);
    }
    return BackdropFilter(
      filterConfig: config,
      backdropGroupKey: backdropGroupKey,
      child: panel,
    );
  }
}

class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({
    required this.borderRadius,
    required this.borderColor,
    required this.specularColor,
    required this.isDark,
  });

  final BorderRadius borderRadius;
  final Color borderColor;
  final Color specularColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final rect = Offset.zero & size;
    final shape = borderRadius.toRRect(rect).scaleRadii();
    final outerRRect = shape.deflate(0.5);

    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = borderColor;
    canvas.drawRRect(outerRRect, outerPaint);

    // Subtle top-edge luminous specular highlight + faint bottom caustic bounce.
    final highlightRect = rect.deflate(1.0);
    final innerRRect = shape.deflate(1.0);
    final bottomAlpha = (specularColor.a * (isDark ? 0.28 : 0.42)).clamp(
      0.0,
      1.0,
    );
    final specularPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = ui.Gradient.linear(
        Offset(0, highlightRect.top),
        Offset(0, highlightRect.bottom),
        [
          specularColor,
          specularColor.withValues(alpha: 0),
          specularColor.withValues(alpha: 0),
          specularColor.withValues(alpha: bottomAlpha),
        ],
        const [0.0, 0.34, 0.76, 1.0],
      );
    canvas.drawRRect(innerRRect, specularPaint);
  }

  @override
  bool shouldRepaint(_SpecularRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.specularColor != specularColor ||
        oldDelegate.isDark != isDark;
  }
}
