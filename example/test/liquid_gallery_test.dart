import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_glass/frosted_glass.dart';
import 'package:frosted_glass/src/liquid_backdrop.dart' show LiquidLens;
import 'package:frosted_glass_gallery/liquid_pilot.dart';
import 'package:frosted_glass_gallery/main.dart';
import 'package:frosted_glass_gallery/src/component_catalog.dart';
import 'package:frosted_glass_gallery/src/gallery_state.dart';

void main() {
  test('Gallery snippets omit the example-only OverflowBoxFit import', () {
    for (final spec in kComponentCatalog) {
      expect(
        spec.buildSnippet(InspectorState()),
        isNot(contains('OverflowBoxFit')),
        reason: spec.id,
      );
    }
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('Gallery Preview loads the scene on all 16 pages at $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final program = await loadLiquidProgram();
      for (final spec in kComponentCatalog) {
        await tester.pumpWidget(
          GalleryApp(
            key: ValueKey(spec.id),
            program: program,
            initialRouteId: spec.id,
            initialThemeMode: width == 390 ? ThemeMode.dark : ThemeMode.light,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: spec.id);
        expect(find.text('Liquid glass'), findsOneWidget, reason: spec.id);
        expect(find.byType(BackdropFilter), findsNothing, reason: spec.id);
        expect(find.byType(ImageFiltered), findsNothing, reason: spec.id);
        final component = find.byWidgetPredicate(
          (widget) =>
              widget.runtimeType.toString().split('<').first == spec.name,
        );
        expect(
          find.descendant(of: component, matching: find.byType(LiquidLens)),
          findsWidgets,
          reason: spec.id,
        );
        await tester.tap(find.text('Liquid glass'));
        await tester.pump();
        expect(find.text('Frosted fallback'), findsOneWidget);
        expect(find.byType(LiquidLens), findsNothing, reason: spec.id);
        if (spec.id == 'surface')
          expect(find.byType(BackdropFilter), findsWidgets);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Missing shader uses frost and all scene presets keep the lens', (
    tester,
  ) async {
    await tester.pumpWidget(const GalleryApp(initialRouteId: 'surface'));
    await tester.pump();
    expect(find.byType(BackdropFilter), findsWidgets);
    expect(find.byType(LiquidLens), findsNothing);
    final program = await loadLiquidProgram();
    for (final kind in GalleryBackdropKind.values) {
      await tester.pumpWidget(
        GalleryApp(
          key: ValueKey(kind),
          initialBackdrop: kind,
          initialRouteId: 'surface',
          program: program,
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(LiquidLens), findsWidgets, reason: kind.name);
      expect(find.byType(BackdropFilter), findsNothing, reason: kind.name);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Nested gallery modal keeps its own scene and closes locally', (
    tester,
  ) async {
    final program = await loadLiquidProgram();
    await tester.pumpWidget(
      MaterialApp(
        home: GalleryApp(
          program: program,
          initialRouteId: 'dialog',
          onBack: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Launch Modal Dialog'));
    await tester.tap(find.text('Launch Modal Dialog'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(GlassDialog).last,
        matching: find.byType(LiquidLens),
      ),
      findsWidgets,
    );
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Modal Dialog'), findsNothing);
    expect(find.text('Launch Modal Dialog'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
