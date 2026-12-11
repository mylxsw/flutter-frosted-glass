import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_glass_gallery/main.dart';
import 'package:frosted_glass_gallery/src/component_catalog.dart';
import 'package:frosted_glass_gallery/src/gallery_state.dart';

void main() {
  testWidgets('GalleryApp renders Overview and all 16 component workbenches without errors', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Coastal Frost Studio'), findsOneWidget);
    expect(find.text('Showcase'), findsOneWidget);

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

  testWidgets('GalleryApp switches Light/Dark theme, Backdrop, Reduced Motion, and copies real Dart snippet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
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

    // Switch to Dart Code tab in bottom dock
    await tester.tap(find.text('Dart Code'));
    await tester.pumpAndSettle();

    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(find.text('Copied ✓'), findsOneWidget);
    expect(copiedText, contains("import 'package:frosted_glass/frosted_glass.dart';"));
    expect(copiedText, contains('GlassButton('));

    // Toggle Dark theme
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(find.text('Dark'), findsOneWidget);

    // Switch to Drift Aurora backdrop
    await tester.tap(find.text('Aurora'));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Toggle Reduced Motion
    await tester.tap(find.text('Motion').first);
    await tester.pump();
    expect(find.text('Reduced'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Advance past copy reset timer cleanly
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('GalleryApp adapts cleanly to Narrow, Medium, Wide, and 2.0x text scale without overflow', (
    tester,
  ) async {
    final sizes = [
      const Size(390, 844),
      const Size(834, 1194),
      const Size(1440, 900),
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
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('GalleryBackdrop switches all four presets', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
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
