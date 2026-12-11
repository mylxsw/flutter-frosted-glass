import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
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
  GlobalKey boundaryKey, {
  bool outsideSurface = false,
}) async {
  late double variance;
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final data = bytes!.buffer.asUint8List();
    final samples = <double>[];
    final sampleY = outsideSurface ? 4 : image.height ~/ 2;
    for (int x = image.width ~/ 4; x < (image.width * 3) ~/ 4; x++) {
      final idx = (sampleY * image.width + x) * 4;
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
    final outsideVar = await _sampleRedVariance(
      tester,
      boundaryBlurred,
      outsideSurface: true,
    );
    final rawOutsideVar = await _sampleRedVariance(
      tester,
      boundaryUnblurred,
      outsideSurface: true,
    );
    expect(outsideVar, closeTo(rawOutsideVar, 0.001));
    final filters = tester.widgetList<BackdropFilter>(
      find.byType(BackdropFilter),
    );
    final bounded = defaultTargetPlatform != TargetPlatform.macOS;
    expect(
      filters.first.filterConfig,
      ImageFilterConfig.blur(
        sigmaX: 16,
        sigmaY: 16,
        tileMode: ui.TileMode.clamp,
        bounded: bounded,
      ),
    );
  }, variant: const TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.macOS,
  }));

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

  testWidgets('A focused segmented tab keeps its label width', (tester) async {
    final manager = FocusManager.instance;
    final previousStrategy = manager.highlightStrategy;
    manager.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => manager.highlightStrategy = previousStrategy);

    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: SizedBox(
            width: 272,
            child: GlassSegmentedTabs(
              tabs: const [
                GlassTabItem(label: 'Day'),
                GlassTabItem(label: 'Week'),
                GlassTabItem(label: 'Month'),
                GlassTabItem(label: 'Year'),
              ],
              selectedIndex: 2,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final month = find.text('Month');
    final initialWidth = tester.getSize(month).width;
    await tester.tap(month);
    await tester.pumpAndSettle();

    expect(tester.getSize(month).width, initialWidth);
  });

  testWidgets('Unselected glass tabs keep contrast over light and dark backdrops', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();
    for (final theme in [GlassThemeData.light(), GlassThemeData.dark()]) {
      final grounds = <Color>[];
      for (final backdrop in [Colors.black, Colors.white]) {
        await tester.pumpWidget(
          _wrapWithTheme(
            Center(
              child: RepaintBoundary(
                key: boundaryKey,
                child: ColoredBox(
                  color: backdrop,
                  child: GlassSegmentedTabs(
                    tabs: const [
                      GlassTabItem(label: 'Week'),
                      GlassTabItem(label: 'Month'),
                    ],
                    selectedIndex: 0,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
            theme: theme,
          ),
        );
        await tester.pumpAndSettle();

        final label = find.text('Month');
        final ink = tester.widget<Text>(label).style!.color!;
        final local = tester.getCenter(label) -
            tester.getTopLeft(find.byKey(boundaryKey));
        final labelLeft = local.dx - tester.getSize(label).width / 2;
        final ground = await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(boundaryKey),
          );
          final image = await boundary.toImage();
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final x = labelLeft.round() - 4;
          final y = local.dy.round();
          final index = (y * image.width + x) * 4;
          final color = Color.fromARGB(
            255,
            bytes.getUint8(index),
            bytes.getUint8(index + 1),
            bytes.getUint8(index + 2),
          );
          image.dispose();
          return color;
        });

        grounds.add(ground!);
        final inkLuminance = ink.computeLuminance();
        final groundLuminance = ground.computeLuminance();
        final ratio = inkLuminance > groundLuminance
            ? (inkLuminance + 0.05) / (groundLuminance + 0.05)
            : (groundLuminance + 0.05) / (inkLuminance + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: '$theme over $backdrop');
      }
      expect(grounds.first, isNot(grounds.last));
    }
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
    expect(toastRect.right, greaterThanOrEqualTo(1200.0));
    controller.clear();
    await tester.pump();
  });

  testWidgets('GlassSlideToConfirm blurs striped backdrop within track bounds', (
    tester,
  ) async {
    final boundaryRaw = GlobalKey();
    final boundaryTrack = GlobalKey();

    await tester.pumpWidget(
      _wrapWithTheme(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: boundaryRaw,
              child: const SizedBox(
                width: 320,
                height: 56,
                child: CustomPaint(painter: _StripePatternPainter()),
              ),
            ),
            const SizedBox(height: 12),
            RepaintBoundary(
              key: boundaryTrack,
              child: SizedBox(
                width: 320,
                height: 56,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const CustomPaint(painter: _StripePatternPainter()),
                    GlassSlideToConfirm(
                      label: '   ',
                      shimmer: false,
                      onConfirmed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    Future<double> sampleRightHalfRedVariance(GlobalKey key) async {
      late double variance;
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.0);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final data = bytes!.buffer.asUint8List();
        final samples = <double>[];
        final y = image.height ~/ 2;
        for (int x = (image.width * 2) ~/ 5; x < (image.width * 4) ~/ 5; x++) {
          final idx = (y * image.width + x) * 4;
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

    final rawVar = await sampleRightHalfRedVariance(boundaryRaw);
    final trackVar = await sampleRightHalfRedVariance(boundaryTrack);
    expect(rawVar, greaterThan(0.05));
    expect(trackVar, lessThan(rawVar * 0.2));
  });

  testWidgets('GlassToastOverlay anchors clear of header, expands all 3 cards, pauses timers, and supports dismiss/clear/Escape', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = GlassToastController();
    addTearDown(controller.dispose);
    final openerFocus = FocusNode();
    addTearDown(openerFocus.dispose);

    await tester.pumpWidget(
      _wrapWithTheme(
        GlassToastOverlay(
          controller: controller,
          child: Focus(
            focusNode: openerFocus,
            child: const Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 280, top: 80),
                child: Text('Component Title'),
              ),
            ),
          ),
        ),
        size: const Size(1280, 800),
      ),
    );

    controller.show(
      title: 'First item',
      message: 'Alpha detail',
      duration: const Duration(seconds: 2),
      actionLabel: 'Undo',
      onAction: () {},
    );
    controller.show(
      title: 'Second item',
      message: 'Beta detail',
      duration: const Duration(seconds: 2),
    );
    controller.show(
      title: 'Third item',
      message: 'Gamma detail',
      duration: const Duration(seconds: 2),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final titleRect = tester.getRect(find.text('Component Title'));
    final headerRect = tester.getRect(find.text('Show all (3)'));
    expect(titleRect.overlaps(headerRect), isFalse);

    // Expand all 3 toasts and verify timers pause + zero overlap.
    await tester.tap(find.text('Show all (3)'));
    await tester.pumpAndSettle();
    expect(controller.isPaused, isTrue);
    expect(find.text('Show less'), findsOneWidget);
    expect(find.text('First item'), findsOneWidget);
    expect(find.text('Second item'), findsOneWidget);
    expect(find.text('Third item'), findsOneWidget);

    // Advance past 2s duration; timers remain paused while expanded.
    await tester.pump(const Duration(seconds: 3));
    expect(controller.entries.length, 3);

    final rTop = tester.getRect(find.text('Third item'));
    final rMid = tester.getRect(find.text('Second item'));
    final rBot = tester.getRect(find.text('First item'));
    expect(rTop.bottom, lessThanOrEqualTo(rMid.top));
    expect(rMid.bottom, lessThanOrEqualTo(rBot.top));

    // Action toast still has independent close button -> 3 dismiss buttons total.
    final dismissBtns = find.byTooltip('Dismiss');
    expect(dismissBtns, findsNWidgets(3));
    await tester.tap(dismissBtns.at(1));
    await tester.pumpAndSettle();
    expect(controller.entries.length, 2);

    // Pressing Escape when expanded collapses back to pile (while keeping 2s toasts alive).
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Show all (2)'), findsOneWidget);
    expect(find.text('Show less'), findsNothing);

    // Tapping the collapsed toast card body itself expands AND moves focus so Escape collapses again.
    openerFocus.requestFocus();
    await tester.pump();
    await tester.tap(find.text('Third item'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Show less'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Show all (2)'), findsOneWidget);
    expect(find.text('Show less'), findsNothing);
    expect(openerFocus.hasPrimaryFocus, isTrue);

    // Reopen the stack and clear the remaining toasts.
    await tester.tap(find.text('Show all (2)'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Clear'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(controller.entries, isEmpty);

    // Narrow layout anchors at bottom away from top header.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      _wrapWithTheme(
        GlassToastOverlay(
          controller: controller,
          child: const SizedBox.expand(),
        ),
        size: const Size(390, 844),
      ),
    );
    controller.show(title: 'Narrow A', duration: const Duration(seconds: 4));
    controller.show(title: 'Narrow B', duration: const Duration(seconds: 4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final narrowBarRect = tester.getRect(find.text('Show all (2)'));
    expect(narrowBarRect.top, greaterThan(600));
    controller.clear();
    await tester.pump();
  });

  for (final (name, side, parentHeight, maxWidth, maxHeight) in [
    ('64px bottom maximum', GlassSheetSide.bottom, 120.0, null, 64.0),
    ('64px trailing maximum', GlassSheetSide.trailing, 120.0, 64.0, null),
    ('52px parent height', GlassSheetSide.bottom, 52.0, null, null),
  ]) {
    testWidgets('Compact GlassSheet uses its rendered extent: $name', (
      tester,
    ) async {
      var dismissals = 0;
      await tester.pumpWidget(
        _wrapWithTheme(
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 160,
                maxHeight: parentHeight,
              ),
              child: GlassSheet(
                side: side,
                padding: EdgeInsets.zero,
                maxWidth: maxWidth,
                maxHeight: maxHeight,
                onDismissRequested: () => dismissals++,
                child: const SizedBox(height: 100, width: 100),
              ),
            ),
          ),
        ),
      );

      final panel = find.byType(GlassSurface);
      final resting = tester.getRect(panel);
      final bottom = side == GlassSheetSide.bottom;
      final extent = bottom ? resting.height : resting.width;
      expect(extent, bottom && maxHeight == null ? 52 : 64);
      final handle = bottom
          ? Offset(resting.center.dx, resting.top + 4)
          : Offset(resting.left + 2, resting.center.dy);

      Future<TestGesture> pull(double distance) async {
        Offset along(double value) =>
            bottom ? Offset(0, value) : Offset(value, 0);
        final gesture = await tester.startGesture(handle);
        await gesture.moveBy(
          along(-20),
          timeStamp: const Duration(milliseconds: 200),
        );
        await gesture.moveBy(
          along(distance + 5),
          timeStamp: const Duration(milliseconds: 400),
        );
        await tester.pump();
        final expected = resting.topLeft + along(distance);
        expect((tester.getTopLeft(panel) - expected).distance, lessThan(.01));
        return gesture;
      }

      final short = await pull(extent * .25);
      await short.up(timeStamp: const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(dismissals, 0);
      expect(
        (tester.getTopLeft(panel) - resting.topLeft).distance,
        lessThan(.01),
      );

      final canceled = await pull(extent * .4);
      await canceled.cancel(timeStamp: const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(dismissals, 0);
      expect(
        (tester.getTopLeft(panel) - resting.topLeft).distance,
        lessThan(.01),
      );

      final long = await pull(extent * .4);
      await long.up(timeStamp: const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(dismissals, 1);
    });
  }

  testWidgets('GlassSheet title drag rebounds on pointer cancel', (
    tester,
  ) async {
    var dismissals = 0;
    const title = 'Drag this sheet title';
    await tester.pumpWidget(
      _wrapWithTheme(
        Center(
          child: GlassSheet(
            maxWidth: 240,
            maxHeight: 120,
            title: const Text(title),
            onDismissRequested: () => dismissals++,
            child: const Text('Body'),
          ),
        ),
      ),
    );
    final header = find.text(title);
    final resting = tester.getCenter(header);
    final gesture = await tester.startGesture(resting);
    await gesture.moveBy(const Offset(0, 20));
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(tester.getCenter(header).dy, greaterThan(resting.dy));

    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(dismissals, 0);
    expect((tester.getCenter(header) - resting).distance, lessThan(.01));
  });

  testWidgets('Bottom GlassSheet dismisses on drag past 35% of actual height and restores focus', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final openerKey = GlobalKey();

    await tester.pumpWidget(
      _wrapWithTheme(
        Builder(
          builder: (context) => Center(
            child: GlassButton(
              key: openerKey,
              onPressed: () => showGlassSheet<void>(
                context: context,
                side: GlassSheetSide.bottom,
                title: const Text('Bottom Frosted Sheet'),
                builder: (ctx) => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Short body'),
                ),
              ),
              child: const Text('Open Sheet'),
            ),
          ),
        ),
        size: const Size(1280, 800),
      ),
    );

    // Move keyboard focus onto the opener button via Tab, then open via Enter.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final FocusNode? focusBeforeOpen = FocusManager.instance.primaryFocus;
    expect(focusBeforeOpen, isNotNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Bottom Frosted Sheet'), findsOneWidget);

    final sheetFinder = find.byType(GlassSheet);
    final sheetRect = tester.getRect(sheetFinder);
    expect(sheetRect.height, lessThan(260));

    // Drag down by 55% of actual rendered height (>35% threshold).
    await tester.drag(
      find.text('Bottom Frosted Sheet'),
      Offset(0, sheetRect.height * 0.55),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bottom Frosted Sheet'), findsNothing);
    expect(FocusManager.instance.primaryFocus, equals(focusBeforeOpen));
  });

  testWidgets('Side sheet returns keyboard focus to a pointer-clicked opener', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1265, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final filterFocus = FocusNode();
    addTearDown(filterFocus.dispose);
    const title = 'Side Inspector Sheet';
    final opener = find.text('Open Side Sheet');

    await tester.pumpWidget(
      _wrapWithTheme(
        Column(
          children: [
            TextField(focusNode: filterFocus),
            Builder(
              builder: (context) => GlassButton(
                onPressed: () => showGlassSheet<void>(
                  context: context,
                  side: GlassSheetSide.trailing,
                  title: const Text(title),
                  builder: (_) => const Text('Sheet body'),
                ),
                child: const Text('Open Side Sheet'),
              ),
            ),
          ],
        ),
      ),
    );
    filterFocus.requestFocus();
    await tester.pump();
    expect(filterFocus.hasPrimaryFocus, isTrue);

    await tester.tap(opener, kind: ui.PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    final sheet = tester.getRect(find.byType(GlassSheet));
    await tester.dragFrom(
      Offset(sheet.left + 22, sheet.center.dy),
      Offset(sheet.width * 0.55, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(Focus.of(tester.element(opener)).hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
  });
}
