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

  testWidgets('OverviewShowcase and States matrices omit enclosing BackdropGroup so local grids blur properly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Overview page has no enclosing BackdropGroup over the 16 mini-specimens.
    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(BackdropGroup), findsNothing);
    expect(tester.takeException(), isNull);

    // Every component's Preview + States matrix renders cleanly in Light and Dark themes
    // without an enclosing BackdropGroup blocking _StateCellGridPainter blur sampling.
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final spec in kComponentCatalog) {
        await tester.pumpWidget(
          GalleryApp(
            key: ValueKey('${mode.name}-${spec.id}'),
            initialThemeMode: mode,
            initialBackdrop: GalleryBackdropKind.coastalMesh,
            initialRouteId: spec.id,
          ),
        );
        await tester.pump();
        expect(find.byType(BackdropGroup), findsNothing);
        expect(
          tester.takeException(),
          isNull,
          reason: '${spec.id} Preview ($mode) failed',
        );

        await tester.tap(find.text('States'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.byType(BackdropGroup),
          findsNothing,
          reason: '${spec.id} States must not wrap local grids in BackdropGroup',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '${spec.id} States ($mode) failed',
        );
      }
    }
  });

  testWidgets('GlassSwitch States interactive samples toggle on tap and Space key while disabled ones stay locked', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const GalleryApp(
        key: ValueKey('switch-states-check'),
        initialThemeMode: ThemeMode.light,
        initialBackdrop: GalleryBackdropKind.studioNeutral,
        initialRouteId: 'switch',
      ),
    );
    await tester.pump();
    await tester.tap(find.text('States'));
    await tester.pumpAndSettle();

    expect(find.text('Off'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);

    // Tap "Off" sample -> toggles to "On" (so two switches now read "On")
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    expect(find.text('Off'), findsNothing);
    expect(find.text('On'), findsNWidgets(2));

    // Focus the first GlassSwitch (as keyboard Tab navigation does) and toggle back via Space
    final switchDetector = find.descendant(
      of: find.byType(GlassSwitch).first,
      matching: find.byType(FocusableActionDetector),
    );
    final switchInner = tester.element(
      find.descendant(
        of: switchDetector,
        matching: find.byType(ConstrainedBox),
      ).first,
    );
    Focus.of(switchInner).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);

    // Tapping disabled switch does nothing
    final disabledOff = find.byWidgetPredicate(
      (w) => w is GlassSwitch && !w.enabled && !w.value,
    );
    expect(disabledOff, findsOneWidget);
    await tester.tap(disabledOff);
    await tester.pumpAndSettle();
    expect(
      tester.widget<GlassSwitch>(disabledOff).value,
      isFalse,
    );
  });

  testWidgets('Narrow icon tabs reserve room for their labels', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const GalleryApp(initialRouteId: 'segmented-tabs'));
    await tester.tap(find.text('States'));
    await tester.pumpAndSettle();

    final specimen = find.byWidgetPredicate(
      (widget) => widget is GlassSegmentedTabs && widget.tabs.length == 3,
    );
    // Widget tests use Ahem. Check the width budget and verify actual glyphs
    // in the Release gallery.
    for (final label in ['Frost', 'Motion', 'Code']) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: specimen, matching: find.text(label)),
      );
      expect(paragraph.size.width, greaterThanOrEqualTo(44), reason: label);
    }
  });

  testWidgets('Narrow 390x844 header maintains uniform height and readable controls across short/long component names', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final scale in [1.0, 2.0]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final heights = <double>[];
        final bodyTops = <double>[];
        for (final route in [
          ('badge', 'GlassBadge'),
          ('segmented-tabs', 'GlassSegmentedTabs'),
          ('slide-to-confirm', 'GlassSlideToConfirm'),
        ]) {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: GalleryApp(
                key: ValueKey('narrow-${scale.toStringAsFixed(1)}-${mode.name}-${route.$1}'),
                initialThemeMode: mode,
                initialBackdrop: GalleryBackdropKind.editorialPattern,
                initialRouteId: route.$1,
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'scale=$scale mode=$mode route=${route.$1}',
          );

          final barRect = tester.getRect(
            find.byKey(const ValueKey('gallery-top-utility-bar')),
          );
          final scrollRect = tester.getRect(find.byType(SingleChildScrollView).first);
          heights.add(barRect.height);
          bodyTops.add(scrollRect.top);

          // Full title renders cleanly without ellipsis or line overflow.
          for (final textFinder in find.text(route.$2).evaluate()) {
            final render = textFinder.renderObject;
            if (render is RenderParagraph) {
              expect(render.didExceedMaxLines, isFalse);
            }
          }
          expect(find.bySemanticsLabel('Open inspector controls'), findsOneWidget);
          expect(
            find.bySemanticsLabel(
              mode == ThemeMode.dark
                  ? 'Switch to light theme'
                  : 'Switch to dark theme',
            ),
            findsOneWidget,
          );

          // Verify switching to States tab keeps the exact same header height.
          await tester.ensureVisible(find.text('States'));
          await tester.pump();
          await tester.tap(find.text('States'));
          await tester.pump(const Duration(milliseconds: 200));
          expect(
            tester.getRect(find.byKey(const ValueKey('gallery-top-utility-bar'))).height,
            closeTo(barRect.height, 0.5),
          );
        }

        // Across GlassBadge vs GlassSegmentedTabs vs GlassSlideToConfirm at same scale/theme:
        // zero header-height jump or downward body shift.
        expect(heights[1], closeTo(heights[0], 0.5));
        expect(heights[2], closeTo(heights[0], 0.5));
        expect(bodyTops[1], closeTo(bodyTops[0], 0.5));
        expect(bodyTops[2], closeTo(bodyTops[0], 0.5));
        if (scale == 1.0) {
          expect(heights[0], lessThanOrEqualTo(62.0));
        }
      }
    }
  });

  testWidgets('GlassSlideToConfirm keeps confirmed state across 560px Row/Column responsive breakpoint', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const GalleryApp(
        key: ValueKey('slide-breakpoint'),
        initialRouteId: 'slide-to-confirm',
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final sliderFinder = find.byType(GlassSlideToConfirm);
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

    // Resize below 560px stage breakpoint (Row -> Column switch)
    await tester.binding.setSurfaceSize(const Size(440, 844));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Unplugged'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
