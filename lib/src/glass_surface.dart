import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'glass_theme.dart';

/// A bounded frosted-glass surface that blurs Flutter content painted behind
/// it while keeping foreground widgets razor sharp.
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
  }) : assert(blurSigma >= 0 && blurSigma < double.infinity);

  /// The sharp foreground widget rendered on top of the blurred surface.
  final Widget child;

  /// Rounded boundary used to clip the backdrop blur and borders.
  final BorderRadiusGeometry borderRadius;

  /// Gaussian blur sigma. Defaults to `16`. Setting `0` skips [BackdropFilter].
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

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final spec = theme.tierSpec(tier);
    final radius = borderRadius.resolve(Directionality.of(context));

    // Preserve backward compatibility when a caller keeps the default sigma
    // (16) while selecting a different tier, unless blurSigma was explicitly
    // customized (including 0 to disable blur).
    final effectiveSigma = blurSigma == 16 && tier != GlassMaterialTier.regular
        ? spec.blurSigma
        : blurSigma;

    final baseFill = tint ?? spec.fillColor;
    final topLuminanceBoost = theme.isDark ? 0.06 : 0.08;
    final topFill = Color.lerp(
      baseFill,
      Colors.white.withValues(alpha: (baseFill.a + 0.14).clamp(0.0, 0.96)),
      topLuminanceBoost * 2.2,
    )!;

    final effectiveBorderColor = borderColor ?? spec.borderColor;
    final sheenAlpha = (theme.isDark ? 0.14 : 0.22) * hoverIntensity.clamp(0, 1);

    Widget content = padding == null
        ? child
        : Padding(padding: padding!, child: child);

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
          if (showSpecularRim)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SpecularRimPainter(
                    borderRadius: radius,
                    borderColor: effectiveBorderColor,
                    specularColor: spec.specularColor,
                  ),
                ),
              ),
            ),
          content,
        ],
      );
    }

    final panel = DecoratedBox(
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

    final Widget clipped = ClipRRect(
      borderRadius: radius,
      clipBehavior: clipBehavior,
      child: effectiveSigma == 0
          ? panel
          : _buildBackdropFilter(effectiveSigma, panel),
    );

    if (!showShadow) {
      return clipped;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor,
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
      bounded: true,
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
  });

  final BorderRadius borderRadius;
  final Color borderColor;
  final Color specularColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final rect = Offset.zero & size;
    final outerRRect = borderRadius.toRRect(rect).deflate(0.5);

    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = borderColor;
    canvas.drawRRect(outerRRect, outerPaint);

    // Subtle top-edge luminous specular highlight fading over top 28%.
    final highlightRect = rect.deflate(1.0);
    final innerRRect = borderRadius.toRRect(highlightRect);
    final specularPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = ui.Gradient.linear(
        Offset(0, highlightRect.top),
        Offset(0, highlightRect.top + highlightRect.height * 0.30),
        [specularColor, specularColor.withValues(alpha: 0)],
      );
    canvas.drawRRect(innerRRect, specularPaint);
  }

  @override
  bool shouldRepaint(_SpecularRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.specularColor != specularColor;
  }
}
