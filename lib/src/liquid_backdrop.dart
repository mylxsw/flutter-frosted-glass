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
  });

  final ui.Image image;
  final ui.FragmentProgram program;
  final Widget child;
  final bool refraction;

  @override
  Widget build(BuildContext context) => _Scene(
    source: this,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RawImage(image: image, fit: BoxFit.fill),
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

class LiquidLens extends SingleChildRenderObjectWidget {
  const LiquidLens._(this.scene, this.anchor, {required super.child});
  final LiquidBackdrop scene;
  final BuildContext anchor;

  static Widget wrap(BuildContext context, Widget child) {
    final anchor = context.getElementForInheritedWidgetOfExactType<_Scene>();
    if (anchor == null) return child;
    context.dependOnInheritedElement(anchor);
    return LiquidLens._((anchor.widget as _Scene).source, anchor, child: child);
  }

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _LensBox(scene, anchor);
  @override
  void updateRenderObject(BuildContext context, covariant _LensBox box) =>
      box.update(scene, anchor);
}

class _LensBox extends RenderProxyBox {
  _LensBox(this.scene, this.anchor) : shader = scene.program.fragmentShader();
  LiquidBackdrop scene;
  BuildContext anchor;
  ui.FragmentShader shader;
  void update(LiquidBackdrop next, BuildContext nextAnchor) {
    if (scene.program != next.program) {
      shader.dispose();
      shader = next.program.fragmentShader();
    }
    scene = next;
    anchor = nextAnchor;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final stage = anchor.findRenderObject()! as RenderBox;
    final matrix = getTransformTo(stage);
    final origin = MatrixUtils.transformPoint(matrix, Offset.zero);
    final x = MatrixUtils.transformPoint(matrix, const Offset(1, 0)) - origin;
    final y = MatrixUtils.transformPoint(matrix, const Offset(0, 1)) - origin;
    final values = [
      size.width,
      size.height,
      origin.dx / stage.size.width,
      origin.dy / stage.size.height,
      x.dx / stage.size.width,
      x.dy / stage.size.height,
      y.dx / stage.size.width,
      y.dy / stage.size.height,
      scene.refraction ? 1.0 : 0.0,
    ];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    shader.setImageSampler(0, scene.image);
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    canvas.restore();
    super.paint(context, offset);
  }

  @override
  void dispose() {
    shader.dispose();
    super.dispose();
  }
}
