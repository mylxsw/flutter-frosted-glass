import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'gallery_state.dart';

/// Isolated [RepaintBoundary] backdrop canvas supporting both static and live
/// animated backdrops for inspecting glass refraction and text crispness.
class GalleryBackdrop extends StatefulWidget {
  const GalleryBackdrop({
    super.key,
    required this.kind,
    this.program,
    this.refraction = true,
    required this.child,
  });

  final GalleryBackdropKind kind;
  final ui.FragmentProgram? program;
  final bool refraction;
  final Widget child;

  @override
  State<GalleryBackdrop> createState() => _GalleryBackdropState();
}

class _GalleryBackdropState extends State<GalleryBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(GalleryBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduced = GlassTheme.of(context).reducedMotion;
    final shouldAnimate = widget.kind.isAnimated && !reduced;
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _texture?.dispose();
    _controller.dispose();
    super.dispose();
  }

  ui.Image? _texture;
  (GalleryBackdropKind, bool, Size)? _key;

  // A single authored texture below the Navigator, shared by all routes.
  // Drift changes only the image transform, never the raster or its contents.
  ui.Image _scene(Size size, bool dark) {
    final key = (widget.kind, dark, size);
    if (_key == key) return _texture!;
    final recorder = ui.PictureRecorder();
    final scale = math.min(2.0, 2400 / size.longestSide);
    final canvas = Canvas(recorder)..scale(scale);
    final rect = Offset.zero & size;
    final painter = switch (widget.kind) {
      GalleryBackdropKind.studioNeutral => _StudioMattePainter(isDark: dark),
      GalleryBackdropKind.studioMatte => _StudioMattePainter(isDark: dark),
      GalleryBackdropKind.coastalMesh => _CoastalMeshPainter(isDark: dark),
      GalleryBackdropKind.driftAurora => _DriftAuroraPainter(
        isDark: dark,
        phase: .25,
      ),
      GalleryBackdropKind.editorialPattern => _EditorialPatternPainter(
        isDark: dark,
      ),
    };
    painter.paint(canvas, size);
    final paper = dark ? const Color(0xff121315) : const Color(0xfff7f8fa);
    canvas.drawRect(
      rect,
      Paint()
        ..color = paper.withValues(
          alpha: widget.kind == GalleryBackdropKind.studioNeutral ? .76 : .5,
        ),
    );
    if (widget.kind != GalleryBackdropKind.studioMatte) {
      final ink = Paint()
        ..strokeWidth = 1.3
        ..color = (dark ? Colors.white : const Color(0xff132243)).withValues(
          alpha: .17,
        );
      for (double x = -size.height * .36; x < size.width; x += 34) {
        canvas.drawLine(
          Offset(x, 0),
          Offset(x + size.height * .36, size.height),
          ink,
        );
      }
      const colors = [Color(0xff438bff), Color(0xffee6834), Color(0xff0cb599)];
      for (int i = 0; i * 182 < size.width + size.height * .36; i++) {
        final x = i * 182.0 - size.height * .36;
        canvas.drawLine(
          Offset(x, 0),
          Offset(x + size.height * .36, size.height),
          Paint()
            ..strokeWidth = 28
            ..color = colors[i % 3].withValues(alpha: dark ? .34 : .28),
        );
      }
    }
    if (widget.kind == GalleryBackdropKind.studioNeutral) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              paper,
              paper.withValues(alpha: .96),
              paper.withValues(alpha: 0),
              paper.withValues(alpha: 0),
              paper,
            ],
            stops: const [0, .20, .40, .62, 1],
          ).createShader(rect),
      );
    }
    final pic = recorder.endRecording();
    _texture?.dispose();
    _texture = pic.toImageSync(
      (size.width * scale).ceil(),
      (size.height * scale).ceil(),
    );
    pic.dispose();
    _key = key;
    return _texture!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;

    if (widget.program case final program?) {
      return LayoutBuilder(
        builder: (context, box) {
          if (box.biggest.isEmpty) return widget.child;
          final image = _scene(box.biggest, isDark);
          return AnimatedBuilder(
            animation: _controller,
            child: widget.child,
            builder: (context, child) => LiquidBackdrop(
              image: image,
              program: program,
              refraction: widget.refraction,
              pan: widget.kind.isAnimated && !theme.reducedMotion
                  ? math.sin(_controller.value * 2 * math.pi) * 70
                  : 0,
              child: child!,
            ),
          );
        },
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: switch (widget.kind) {
              GalleryBackdropKind.studioNeutral => ColoredBox(
                color: isDark
                    ? const Color(0xFF08090A)
                    : const Color(0xFFFBFBFC),
              ),
              GalleryBackdropKind.coastalMesh => CustomPaint(
                painter: _CoastalMeshPainter(isDark: isDark),
              ),
              GalleryBackdropKind.driftAurora => AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _DriftAuroraPainter(
                      phase: _controller.value,
                      isDark: isDark,
                    ),
                  );
                },
              ),
              GalleryBackdropKind.editorialPattern => CustomPaint(
                painter: _EditorialPatternPainter(isDark: isDark),
              ),
              GalleryBackdropKind.studioMatte => CustomPaint(
                painter: _StudioMattePainter(isDark: isDark),
              ),
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _CoastalMeshPainter extends CustomPainter {
  const _CoastalMeshPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF0F2D33), Color(0xFF1E3554), Color(0xFF5E3E2E)]
            : const [Color(0xFF27857A), Color(0xFF7099DA), Color(0xFFF0BA88)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Soft radial orbs
    final orb1 = Paint()
      ..shader =
          RadialGradient(
            colors: [
              (isDark ? const Color(0xFF4EC4B6) : const Color(0xFFF6FAFA))
                  .withValues(alpha: isDark ? 0.34 : 0.42),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.25, size.height * 0.28),
              radius: size.shortestSide * 0.45,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.25, size.height * 0.28),
      size.shortestSide * 0.45,
      orb1,
    );

    final orb2 = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFFF0BA88).withValues(alpha: isDark ? 0.28 : 0.48),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.78, size.height * 0.72),
              radius: size.shortestSide * 0.42,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * 0.78, size.height * 0.72),
      size.shortestSide * 0.42,
      orb2,
    );

    // Crisp architectural geometry behind glass to make refraction evident
    final shapePaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF152623)).withValues(
        alpha: isDark ? 0.08 : 0.12,
      );
    canvas.save();
    canvas.translate(size.width * 0.45, size.height * 0.36);
    canvas.rotate(-0.22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-90, -90, 180, 180),
        const Radius.circular(32),
      ),
      shapePaint,
    );
    canvas.restore();

    final blockPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.10 : 0.22);
    canvas.save();
    canvas.translate(size.width * 0.65, size.height * 0.56);
    canvas.rotate(0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-110, -55, 220, 110),
        const Radius.circular(24),
      ),
      blockPaint,
    );
    canvas.restore();

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.05 : 0.10)
      ..strokeWidth = 1;
    const step = 64.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(_CoastalMeshPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _DriftAuroraPainter extends CustomPainter {
  const _DriftAuroraPainter({required this.phase, required this.isDark});
  final double phase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: isDark
            ? const [Color(0xFF0A171C), Color(0xFF15343D), Color(0xFF28243E)]
            : const [Color(0xFF1F7A70), Color(0xFF5386CE), Color(0xFFE7AD7A)],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final angle = phase * math.pi * 2;
    final orbs = [
      (
        Offset(
          size.width * (0.35 + 0.25 * math.cos(angle)),
          size.height * (0.35 + 0.20 * math.sin(angle)),
        ),
        size.shortestSide * 0.42,
        isDark ? const Color(0xFF4EC4B6) : const Color(0xFF9DF2E7),
      ),
      (
        Offset(
          size.width * (0.65 + 0.22 * math.sin(angle * 1.1)),
          size.height * (0.58 + 0.22 * math.cos(angle)),
        ),
        size.shortestSide * 0.46,
        const Color(0xFFF0B27A),
      ),
      (
        Offset(
          size.width * (0.50 + 0.28 * math.cos(angle + 2.1)),
          size.height * (0.45 + 0.24 * math.sin(angle * 0.8 + 1.2)),
        ),
        size.shortestSide * 0.36,
        const Color(0xFF7099DA),
      ),
    ];

    for (final (center, radius, color) in orbs) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: isDark ? 0.58 : 0.65),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    // Moving crisp geometric ribbon to clearly demonstrate live backdrop blur
    final ribbonX = size.width * (0.2 + 0.6 * (0.5 + 0.5 * math.sin(angle)));
    final ribbonPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.16 : 0.26)
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(ribbonX - 140, 0),
      Offset(ribbonX + 140, size.height),
      ribbonPaint,
    );

    final secondRibbonX =
        size.width * (0.8 - 0.6 * (0.5 + 0.5 * math.cos(angle)));
    final accentRibbon = Paint()
      ..color = const Color(0xFFF0BA88).withValues(alpha: isDark ? 0.22 : 0.34)
      ..strokeWidth = 10;
    canvas.drawLine(
      Offset(secondRibbonX + 110, 0),
      Offset(secondRibbonX - 110, size.height),
      accentRibbon,
    );
  }

  @override
  bool shouldRepaint(_DriftAuroraPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.isDark != isDark;
}

class _EditorialPatternPainter extends CustomPainter {
  const _EditorialPatternPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..color = isDark ? const Color(0xFF101D1B) : const Color(0xFFF0F4F3),
    );

    const tile = 96.0;
    final palette = isDark
        ? const [
            Color(0xFF1F7A70),
            Color(0xFF284359),
            Color(0xFF8C5630),
            Color(0xFF182A29),
          ]
        : const [
            Color(0xFF27857A),
            Color(0xFF7099DA),
            Color(0xFFE89E5A),
            Color(0xFF152623),
          ];

    var row = 0;
    for (double y = 0; y < size.height; y += tile) {
      var col = 0;
      for (double x = 0; x < size.width; x += tile) {
        final c = palette[(row + col * 2) % palette.length];
        final cellRect = Rect.fromLTWH(x + 6, y + 6, tile - 12, tile - 12);
        if ((row + col).isEven) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(cellRect, const Radius.circular(20)),
            Paint()..color = c.withValues(alpha: isDark ? 0.65 : 0.85),
          );
        } else {
          canvas.drawCircle(
            cellRect.center,
            (tile - 18) * 0.42,
            Paint()..color = c.withValues(alpha: isDark ? 0.52 : 0.72),
          );
        }
        col++;
      }
      row++;
    }
  }

  @override
  bool shouldRepaint(_EditorialPatternPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _StudioMattePainter extends CustomPainter {
  const _StudioMattePainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF121A1D), Color(0xFF182428)]
              : const [Color(0xFFE3ECEA), Color(0xFFD3E1DE)],
        ).createShader(rect),
    );

    final linePaint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF152623)).withValues(
        alpha: isDark ? 0.05 : 0.07,
      )
      ..strokeWidth = 1;

    const spacing = 48.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(_StudioMattePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
