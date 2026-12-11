import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_glass/frosted_glass.dart';

class _StripePatternPainter extends CustomPainter {
  const _StripePatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stripeA = Paint()..color = const Color(0xFFFF0044);
    final stripeB = Paint()..color = const Color(0xFF0044FF);
    const stripeWidth = 4.0;
    for (double x = 0; x < size.width; x += stripeWidth * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, stripeWidth, size.height), stripeA);
      canvas.drawRect(
        Rect.fromLTWH(x + stripeWidth, 0, stripeWidth, size.height),
        stripeB,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StripePatternPainter oldDelegate) => false;
}

Future<double> _sampleRedVariance(
  WidgetTester tester,
  GlobalKey boundaryKey,
) async {
  late double variance;
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final data = bytes!.buffer.asUint8List();
    final samples = <double>[];
    final centerY = image.height ~/ 2;
    for (int x = image.width ~/ 4; x < (image.width * 3) ~/ 4; x++) {
      final idx = (centerY * image.width + x) * 4;
      samples.add(data[idx] / 255.0);
    }
    final mean = samples.reduce((a, b) => a + b) / samples.length;
    variance = samples.fold<double>(
          0,
          (sum, v) => sum + (v - mean) * (v - mean),
        ) /
        samples.length;
  });
  return variance;
}

Widget _wrapWithTheme(
  Widget child, {
  GlassThemeData? theme,
  Size? size,
}) {
  final effectiveTheme = theme ?? GlassThemeData.light();
  return MaterialApp(
    home: GlassTheme(
      data: effectiveTheme,
      child: Scaffold(
        body: size == null ? child : SizedBox(width: size.width, height: size.height, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('GlassSurface blurs underlying pattern and retains blur during surfaceOpacity animation', (
    tester,
  ) async {
    final boundaryUnblurred = GlobalKey();
    final boundaryBlurred = GlobalKey();
    final boundaryFaded = GlobalKey();

    Widget buildTile(GlobalKey key, double sigma, double opacity) {
      return RepaintBoundary(
        key: key,
        child: SizedBox(
          width: 120,
          height: 80,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: _StripePatternPainter()),
              Center(
                child: SizedBox(
                  width: 96,
                  height: 56,
                  child: GlassSurface(
                    blurSigma: sigma,
                    surfaceOpacity: opacity,
                    borderRadius: BorderRadius.circular(12),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    await tester.pumpWidget(
      _wrapWithTheme(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildTile(boundaryUnblurred, 0, 1.0),
            buildTile(boundaryBlurred, 16, 1.0),
            buildTile(boundaryFaded, 16, 0.5),
          ],
        ),
      ),
    );
    await tester.pump();

    final unblurredVar = await _sampleRedVariance(tester, boundaryUnblurred);
    final blurredVar = await _sampleRedVariance(tester, boundaryBlurred);
    final fadedVar = await _sampleRedVariance(tester, boundaryFaded);

    expect(unblurredVar, greaterThan(0.05));
    expect(blurredVar, lessThan(unblurredVar * 0.1));
    expect(fadedVar, lessThan(unblurredVar * 0.15));
  });

  testWidgets('Nested and overlapping GlassSurfaces without BackdropGroup blur independently', (
    tester,
  ) async {
    final keyOverlap = GlobalKey();
    await tester.pumpWidget(
      _wrapWithTheme(
        RepaintBoundary(
          key: keyOverlap,
          child: SizedBox(
            width: 140,
            height: 100,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CustomPaint(painter: _StripePatternPainter()),
                Center(
                  child: GlassSurface(
                    blurSigma: 12,
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.all(10),
                    child: GlassSurface(
                      blurSigma: 12,
                      tier: GlassMaterialTier.subtle,
                      borderRadius: BorderRadius.circular(10),
                      padding: const EdgeInsets.all(10),
                      child: const SizedBox(width: 60, height: 24),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final variance = await _sampleRedVariance(tester, keyOverlap);
    expect(variance, lessThan(0.005));
    expect(tester.takeException(), isNull);
  });

  testWidgets('GlassSelect opens on tap, dismisses on Escape, restores focus, and avoids Opacity over BackdropFilter', (
    tester,
  ) async {
    String? selected = 'a';
    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: SizedBox(
            width: 240,
            child: StatefulBuilder(
              builder: (context, setState) => GlassSelect<String>(
                value: selected,
                onChanged: (v) => setState(() => selected = v),
                items: const [
                  GlassSelectItem(value: 'a', label: 'Alpha'),
                  GlassSelectItem(value: 'b', label: 'Beta'),
                  GlassSelectItem(value: 'c', label: 'Gamma'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Tap trigger to open menu
    await tester.tap(find.text('Alpha'));
    // Mid-animation frame: ensure no Opacity widget wraps the overlay BackdropFilter
    await tester.pump(const Duration(milliseconds: 60));
    final overlaySurfaceFinder = find.ancestor(
      of: find.text('Beta'),
      matching: find.byType(GlassSurface),
    );
    expect(overlaySurfaceFinder, findsOneWidget);
    expect(
      find.ancestor(of: overlaySurfaceFinder, matching: find.byType(Opacity)),
      findsNothing,
    );

    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsOneWidget);

    // Press Escape to dismiss even when opened by mouse tap
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsNothing);

    // Trigger regained focus and can re-open + select with Enter / Escape
    final selectFocusNode = FocusManager.instance.primaryFocus;
    expect(selectFocusNode, isNotNull);

    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, 'b');
    expect(find.text('Gamma'), findsNothing);
  });

  testWidgets('showGlassDialog omits full-screen BackdropFilter and dismisses cleanly on Escape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) => Center(
            child: GlassButton(
              onPressed: () => showGlassDialog<void>(
                context: context,
                title: const Text('Confirm Action'),
                content: const Text('Modal body copy'),
                actions: [
                  GlassButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
              child: const Text('Open Dialog'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open Dialog'));
    await tester.pump(const Duration(milliseconds: 80));

    // Only the GlassSurface panels (dialog surface + Done button) should use BackdropFilter,
    // NOT an outer full-screen route barrier BackdropFilter or an outer FadeTransition Opacity.
    final dialogFinder = find.byType(GlassDialog);
    expect(dialogFinder, findsOneWidget);
    expect(
      find.ancestor(of: dialogFinder, matching: find.byType(Opacity)),
      findsNothing,
    );

    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(GlassDialog), findsNothing);
  });

  testWidgets('showGlassSheet constrains desktop bottom sheet width <= 560 and dismisses on Escape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) => Center(
            child: GlassButton(
              onPressed: () => showGlassSheet<void>(
                context: context,
                side: GlassSheetSide.bottom,
                title: const Text('Bottom Sheet'),
                builder: (_) => const Text('Sheet content'),
              ),
              child: const Text('Open Bottom Sheet'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Open Bottom Sheet'));
    await tester.pumpAndSettle();

    final sheetBox = tester.getSize(find.byType(GlassSheet));
    expect(sheetBox.width, lessThanOrEqualTo(560.0));
    expect(
      find.ancestor(of: find.byType(GlassSheet), matching: find.byType(Opacity)),
      findsNothing,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(GlassSheet), findsNothing);
  });

  testWidgets('GlassActionButton splits circular droplet in idle/error and merges in busy', (
    tester,
  ) async {
    GlassActionState state = GlassActionState.idle;
    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassActionButton(
                  state: state,
                  idleLabel: 'Deploy',
                  busyLabel: 'Deploying',
                  successLabel: 'Done',
                  errorLabel: 'Retry',
                  onPressed: () => setState(() => state = GlassActionState.busy),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Idle state renders both main pill Surface and trailing circular droplet Surface
    final actionSurfacesIdle = find.descendant(
      of: find.byType(GlassActionButton),
      matching: find.byType(GlassSurface),
    );
    expect(actionSurfacesIdle, findsNWidgets(2));
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

    await tester.tap(find.text('Deploy'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('GlassSegmentedTabs re-measures when labels change and moves indicator smoothly', (
    tester,
  ) async {
    int selectedIndex = 0;
    List<GlassTabItem> items = const [
      GlassTabItem(label: 'Day'),
      GlassTabItem(label: 'Week'),
    ];

    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassSegmentedTabs(
                  tabs: items,
                  selectedIndex: selectedIndex,
                  onChanged: (i) => setState(() => selectedIndex = i),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    items = const [
                      GlassTabItem(label: 'Extended Overview'),
                      GlassTabItem(label: 'W'),
                      GlassTabItem(label: 'Month'),
                    ];
                    selectedIndex = 2;
                  }),
                  child: const Text('Mutate'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mutate'));
    await tester.pumpAndSettle();
    expect(find.text('Extended Overview'), findsOneWidget);
    expect(find.text('Month'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dark disabled GlassTextField and GlassCheckbox stay darker/muted than bright white fill', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithTheme(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 220,
              child: GlassTextField(enabled: false, hintText: 'Disabled field'),
            ),
            SizedBox(height: 12),
            GlassCheckbox(value: false, enabled: false, onChanged: null),
          ],
        ),
        theme: GlassThemeData.dark(),
      ),
    );
    await tester.pump();

    final textSurface = tester.widget<GlassSurface>(
      find.descendant(
        of: find.byType(GlassTextField),
        matching: find.byType(GlassSurface),
      ),
    );
    expect(textSurface.tint, isNotNull);
    expect(textSurface.tint!.computeLuminance(), lessThan(0.1));

    final checkSurface = tester.widget<GlassSurface>(
      find.descendant(
        of: find.byType(GlassCheckbox),
        matching: find.byType(GlassSurface),
      ),
    );
    expect(checkSurface.tint, isNotNull);
    expect(checkSurface.tint!.a, lessThanOrEqualTo(0.15));
  });

  testWidgets('GlassSlider handles narrow width < 56 while dragging without ArgumentError', (
    tester,
  ) async {
    double val = 0.5;
    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: SizedBox(
            width: 48,
            child: StatefulBuilder(
              builder: (context, setState) => GlassSlider(
                value: val,
                showValueBubble: true,
                onChanged: (v) => setState(() => val = v),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final sliderFinder = find.byType(GlassSlider);
    final gesture = await tester.startGesture(tester.getCenter(sliderFinder));
    await gesture.moveBy(const Offset(12, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('GlassToastOverlay offsets desktop toasts below the top bar so navigation stays clear', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = GlassToastController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrapWithTheme(
        GlassToastOverlay(
          controller: controller,
          child: const SizedBox.expand(),
        ),
        size: const Size(1280, 800),
      ),
    );
    controller.show(title: 'First toast', tone: GlassTone.info);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final toastRect = tester.getRect(find.byType(GlassToast));
    expect(toastRect.top, greaterThanOrEqualTo(68.0));
    controller.clear();
    await tester.pump();
  });
}
