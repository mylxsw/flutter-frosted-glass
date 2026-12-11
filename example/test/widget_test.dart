import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_glass/frosted_glass.dart';
import 'package:frosted_glass_gallery/main.dart';
import 'package:frosted_glass_gallery/src/component_catalog.dart';
import 'package:frosted_glass_gallery/src/gallery_state.dart';

void _expectTextNotTruncated(WidgetTester tester, String label) {
  final finder = find.text(label);
  expect(finder, findsOneWidget, reason: 'Expected visible text "$label"');
  final renderObject = tester.renderObject(finder);
  expect(
    renderObject,
    isA<RenderParagraph>(),
    reason: 'Expected RenderParagraph for "$label"',
  );
  final paragraph = renderObject as RenderParagraph;
  expect(
    paragraph.didExceedMaxLines,
    isFalse,
    reason: 'Expected "$label" not to truncate or ellipsize',
  );
}

void main() {
  testWidgets('GalleryApp renders Overview hero, top Overview/Components switch, and all 16 component workbenches without errors', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Frosted Glass'), findsWidgets);
    expect(find.text('Showcase'), findsOneWidget);
    expect(find.text('Frosted glass for Flutter.'), findsOneWidget);
    expect(find.text('Slide to explore'), findsOneWidget);
    expect(find.text('Component Directory'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Components'), findsOneWidget);

    // Quick-switch pill navigates Overview -> Components -> Overview
    await tester.tap(find.text('Components'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('GlassSurface'), findsWidgets);
    await tester.tap(find.text('Overview'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Frosted glass for Flutter.'), findsOneWidget);

    for (final spec in kComponentCatalog) {
      await tester.pumpWidget(GalleryApp(initialRouteId: spec.id));
      await tester.pump();
      expect(
        find.text(spec.name),
        findsWidgets,
        reason: 'Expected ${spec.name} workbench to render',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('GalleryApp switches Light/Dark theme, Inspector drawer, Backdrop, Reduced Motion, High Contrast, and copies Dart snippet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      const GalleryApp(initialRouteId: 'button'),
    );
    await tester.pumpAndSettle();

    // Switch to Code tab in unified showcase frame
    await tester.tap(find.text('Code'));
    await tester.pumpAndSettle();

    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(find.text('Copied ✓'), findsOneWidget);
    expect(copiedText, contains("import 'package:frosted_glass/frosted_glass.dart';"));
    expect(copiedText, contains('GlassButton('));

    // Switch to States tab
    await tester.tap(find.text('States'));
    await tester.pumpAndSettle();
    expect(find.text('REGULAR (CLEAR)'), findsOneWidget);

    // Toggle Dark theme
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(find.text('Dark'), findsOneWidget);

    // Open secondary Inspector drawer and switch Backdrop + Reduced Motion + High Contrast
    await tester.tap(find.text('Inspector'));
    await tester.pumpAndSettle();
    expect(find.text('Backdrop Environment'), findsOneWidget);

    await tester.ensureVisible(find.text('Aurora'));
    await tester.tap(find.text('Aurora'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Reduced Motion'));
    await tester.tap(find.text('Reduced Motion'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('High Contrast'));
    await tester.tap(find.text('High Contrast'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Advance past copy reset timer cleanly
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('GalleryApp GlassSlideToConfirm contextual preview toggles Pause/Resume and Trailing Fill mode', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const GalleryApp(initialRouteId: 'slide-to-confirm'),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('84%'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Slide to unplug'), findsOneWidget);

    await tester.tap(find.text('Pause'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);

    await tester.tap(find.text('Trailing Fill + Async'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Slide to release'), findsOneWidget);
  });

  testWidgets('GalleryApp adapts cleanly to Narrow, Medium, Wide, and 2.0x text scale without truncation or overflow', (
    tester,
  ) async {
    final sizes = [
      const Size(834, 1194),
      const Size(1280, 800),
      const Size(390, 844),
    ];

    for (final size in sizes) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: GalleryApp(initialRouteId: 'slide-to-confirm'),
        ),
      );
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Unexpected layout/overflow exception at $size with 2.0x text',
      );
    }

    // Tight verification at 390x844 @ 2.0x: critical labels remain readable
    // (no ellipsis truncation) and the slider remains draggable to confirm.
    await tester.ensureVisible(find.text('Bare Track + Rim Reflection'));
    await tester.pump();
    _expectTextNotTruncated(tester, 'Pause');
    _expectTextNotTruncated(tester, 'Slide to unplug');
    _expectTextNotTruncated(tester, 'Bare Track + Rim Reflection');
    _expectTextNotTruncated(tester, 'Trailing Fill + Async');

    final sliderFinder = find.byType(GlassSlideToConfirm);
    expect(sliderFinder, findsOneWidget);
    await tester.ensureVisible(sliderFinder);
    await tester.pump();
    final box = tester.getRect(sliderFinder);
    final gesture = await tester.startGesture(
      box.centerLeft + Offset(box.height * 0.5, 0),
    );
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(Offset(box.width / 6.0, 0));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await gesture.up();
    for (var i = 0; i < 36; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Unplugged'), findsOneWidget);
    expect(find.text('Released'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('GalleryBackdrop switches all five presets', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final kind in GalleryBackdropKind.values) {
      await tester.pumpWidget(
        GalleryApp(
          initialBackdrop: kind,
          initialRouteId: 'surface',
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
