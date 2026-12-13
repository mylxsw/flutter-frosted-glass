import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Displays the same texture that descendant liquid controls sample.
class LiquidBackdrop extends StatelessWidget {
  const LiquidBackdrop({
    super.key,
    required this.image,
    required this.program,
    required this.child,
    this.refraction = true,
    this.pan = 0,
  });

  final ui.Image image;
  final ui.FragmentProgram program;
  final Widget child;

  /// False keeps the same scene visible and uses conventional control materials.
  final bool refraction;

  /// Horizontal texture travel, in logical pixels within a fixed overscan.
  final double pan;

  static bool present(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scene>() != null;

  @override
  Widget build(BuildContext context) => _Scene(
    source: this,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          left: -pan.abs() + pan,
          right: -pan.abs() - pan,
          child: RawImage(image: image, fit: BoxFit.fill),
        ),
        child,
      ],
    ),
  );
}

class _Scene extends InheritedWidget {
  const _Scene({required this.source, required super.child});
  final LiquidBackdrop source;
  @override
  bool updateShouldNotify(_Scene oldWidget) => oldWidget.source != source;
}

// Apply the same light cover to the visible well and its local thumb sample.
Color liquidTint(Color fill) {
  final chromatic = (fill.r - fill.g).abs() + (fill.g - fill.b).abs() > .15;
  return fill.withValues(alpha: fill.a * (chromatic ? .42 : .16));
}

// These are paint inputs, internal to liquid controls. Offsets are relative
// to the centre of the glass, independent of stage size and pixel density.
class LensLight {
  const LensLight({
    this.press = 0,
    this.thumb = false,
    this.done = 0,
    this.success = const Color(0xffffffff),
    this.aim = Offset.zero,
    this.growth = Offset.zero,
    this.touch = Offset.zero,
    this.glow = 0,
    this.spread = 0,
    this.white = 0,
    this.ambient,
    this.toward = Alignment.topCenter,
    this.paintTrack,
    this.radius = 0,
    this.neck = 0,
    this.shell = 0,
    this.corners = BorderRadius.zero,
    this.clippedByParent = false,
    this.tint = const Color(0),
    this.rim = true,
    this.opacity = 1,
    this.menuAnchor,
    this.upward = false,
  });
  final double radius;
  final double neck;
  final double shell;
  final BorderRadius corners;
  final bool clippedByParent;
  final Color tint;
  final bool rim;
  final double opacity;
  final GlobalKey? menuAnchor;
  final bool upward;
  final double press;
  final bool thumb;
  final double done;
  final Color success;
  final Offset aim;
  final Offset growth;
  final Offset touch;
  final double glow;
  final double spread;
  final double white;
  final Color? ambient;
  final Alignment toward;
  final void Function(Canvas)? paintTrack;
}

class LiquidLens extends SingleChildRenderObjectWidget {
  const LiquidLens._(
    this.scene,
    this.anchor,
    this.light,
    this.dpr, {
    required super.child,
  });
  final LiquidBackdrop scene;
  final BuildContext anchor;
  final LensLight light;
  final double dpr;

  static bool available(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scene>()?.source.refraction ??
      false;

  static Widget wrap(BuildContext context, Widget child, LensLight light) {
    if (!available(context)) return child;
    final anchor = context.getElementForInheritedWidgetOfExactType<_Scene>()!;
    return LiquidLens._(
      (anchor.widget as _Scene).source,
      anchor,
      light,
      MediaQuery.devicePixelRatioOf(context),
      child: child,
    );
  }

  @override
  RenderObject createRenderObject(BuildContext context) => _LensBox(this);
  @override
  void updateRenderObject(BuildContext context, covariant _LensBox box) =>
      box.update(this);
}

class _LensBox extends RenderProxyBox {
  _LensBox(this.lens) : shader = lens.scene.program.fragmentShader();
  LiquidLens lens;
  ui.FragmentShader shader;
  void update(LiquidLens next) {
    if (lens.scene.program != next.scene.program) {
      shader.dispose();
      shader = next.scene.program.fragmentShader();
    }
    lens = next;
    markNeedsPaint();
  }

  @override
  Rect get paintBounds =>
      (Offset.zero & size).inflate(lens.light.shell > 0 ? 0 : size.height);

  @override
  void paint(PaintingContext context, Offset offset) {
    final stage = lens.anchor.findRenderObject()! as RenderBox;
    if (size.isEmpty || stage.size.isEmpty) return;
    // A follower's composited transform may still describe the previous frame.
    // Sample relative to its leader, using the current menu height.
    final leader =
        lens.light.menuAnchor?.currentContext?.findRenderObject() as RenderBox?;
    final matrix = leader == null
        ? getTransformTo(stage)
        : (leader.getTransformTo(stage)..translateByDouble(
            (leader.size.width - size.width) / 2,
            lens.light.upward ? -size.height - 6 : leader.size.height + 6,
            0,
            1,
          ));
    final origin = MatrixUtils.transformPoint(matrix, size.center(Offset.zero));
    final x =
        MatrixUtils.transformPoint(matrix, size.center(const Offset(1, 0))) -
        origin;
    final y =
        MatrixUtils.transformPoint(matrix, size.center(const Offset(0, 1))) -
        origin;
    final l = lens.light;
    final ambient = l.ambient ?? const Color(0x00000000);
    final bearing = Offset(l.toward.x, l.toward.y);
    final toward = bearing.distance == 0
        ? Offset.zero
        : bearing / bearing.distance * ambient.a;

    // Only the moving thumb needs a second sampler. Rasterise a local patch
    // under it, never the screen or a previous frame of the thumb itself.
    final layerSize = size + const Offset(16, 16);
    ui.Image? layer;
    final draw = l.paintTrack;
    if (draw != null && l.press > .001 && l.done < .999) {
      final recorder = ui.PictureRecorder();
      final scale = lens.dpr.clamp(1.0, 2.0);
      final width = (layerSize.width * scale).ceil();
      final height = (layerSize.height * scale).ceil();
      final canvas = Canvas(recorder)
        ..scale(width / layerSize.width, height / layerSize.height)
        ..translate(layerSize.width / 2, layerSize.height / 2);
      draw(canvas);
      final picture = recorder.endRecording();
      layer = picture.toImageSync(width, height);
      picture.dispose();
    }

    final pan = lens.scene.pan;
    final width = stage.size.width + 2 * pan.abs();
    // Use Flutter's common scale factor for all eight resolved radii. A
    // single asymmetric corner may legitimately extend past the midpoint.
    final shape = l.shell > 0
        ? l.corners.toRRect(Offset.zero & size).scaleRadii()
        : RRect.zero;
    final values = [
      size.width + 2 * l.growth.dx,
      size.height + 2 * l.growth.dy,
      l.radius > 0 ? size.height.clamp(1.0, 52.0) : size.height,
      (origin.dx + pan.abs() - pan) / width,
      origin.dy / stage.size.height,
      x.dx / width,
      x.dy / stage.size.height,
      y.dx / width,
      y.dy / stage.size.height,
      lens.scene.refraction ? 1.0 : 0.0,
      1 / lens.dpr,
      l.thumb ? 1.0 : 0.0,
      l.press,
      l.done,
      l.success.r,
      l.success.g,
      l.success.b,
      l.aim.dx,
      l.aim.dy,
      l.touch.dx,
      l.touch.dy,
      l.glow,
      l.spread,
      l.white,
      ambient.r,
      ambient.g,
      ambient.b,
      toward.dx,
      toward.dy,
      layer == null ? 0.0 : 1.0,
      layerSize.width,
      layerSize.height,
      l.radius,
      l.neck,
      l.shell,
      l.opacity,
      shape.tlRadiusX,
      shape.tlRadiusY,
      shape.trRadiusX,
      shape.trRadiusY,
      shape.blRadiusX,
      shape.blRadiusY,
      shape.brRadiusX,
      shape.brRadiusY,
      l.tint.r,
      l.tint.g,
      l.tint.b,
      l.tint.a,
      l.rim ? 1.0 : 0.0,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    shader.setImageSampler(0, lens.scene.image);
    shader.setImageSampler(1, layer ?? lens.scene.image);
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx - l.growth.dx, offset.dy - l.growth.dy);
    final paint = Paint()..shader = shader;
    // Clip once. Unclipped controls let their thumbs grow beyond the track,
    // so only the track paint itself must follow the rounded outline.
    if (l.shell > 0 && !l.clippedByParent) {
      canvas.drawRRect(shape, paint);
    } else {
      canvas.drawRect(paintBounds.shift(l.growth), paint);
    }
    canvas.restore();
    layer?.dispose();
    super.paint(context, offset);
  }

  @override
  void dispose() {
    shader.dispose();
    super.dispose();
  }
}
