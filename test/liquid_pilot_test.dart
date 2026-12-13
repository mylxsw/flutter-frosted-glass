import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_glass/frosted_glass.dart';
import 'package:frosted_glass/src/liquid_backdrop.dart' show LiquidLens;

void main() {
  late ui.FragmentProgram program;
  late ui.Image background;
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    program = await ui.FragmentProgram.fromAsset('shaders/liquid_lens.frag');
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xffececee), BlendMode.src);
    final picture = recorder.endRecording();
    background = picture.toImageSync(2, 2);
    picture.dispose();
  });
  tearDownAll(() => background.dispose());

  Widget stage(Widget child, {bool reduced = false}) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: LiquidBackdrop(
          image: background,
          program: program,
          child: Center(child: child),
        ),
      ),
    ),
  );

  Future<void> frames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets(
    'Surface samples without rim or sigma and falls back without a usable scene',
    (tester) async {
      const surface = GlassSurface(
        showSpecularRim: false,
        child: SizedBox.square(dimension: 64),
      );
      await tester.pumpWidget(stage(surface));
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(LiquidLens), findsOneWidget);
      await tester.pumpWidget(
        stage(
          const GlassSurface(
            blurSigma: 0,
            child: SizedBox.square(dimension: 64),
          ),
        ),
      );
      expect(find.byType(LiquidLens), findsOneWidget);
      await tester.pumpWidget(
        stage(
          const MediaQuery(
            data: MediaQueryData(highContrast: true),
            child: surface,
          ),
        ),
      );
      expect(find.byType(LiquidLens), findsNothing);
      expect(find.byType(BackdropFilter), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(home: surface));
      expect(find.byType(BackdropFilter), findsOneWidget);
    },
  );

  testWidgets(
    'Liquid focus rim keeps the editable mounted through typing and clear',
    (tester) async {
      final controller = TextEditingController(text: 'abc');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        stage(GlassTextField(controller: controller, showClearButton: true)),
      );
      await tester.pumpAndSettle();
      final field = find.byType(EditableText);
      final original = tester.element(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.element(field), same(original));
      expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
      tester.testTextInput.enterText('abc12');
      await tester.pump();
      expect(controller.text, 'abc12');
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(controller.text, isEmpty);
    },
  );

  testWidgets('GlassSegmentedTabs scrub and keyboard move the sampled lens', (
    tester,
  ) async {
    int index = 0;
    await tester.pumpWidget(
      stage(
        SizedBox(
          width: 300,
          child: StatefulBuilder(
            builder: (context, set) => GlassSegmentedTabs(
              expanded: true,
              selectedIndex: index,
              onChanged: (i) => set(() => index = i),
              tabs: const [
                GlassTabItem(label: 'Day'),
                GlassTabItem(label: 'Week'),
                GlassTabItem(label: 'Year'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final lens = find.byWidgetPredicate(
      (w) => w is LiquidLens && w.light.shell == 0,
    );
    final start = tester.getCenter(lens);
    final drag = await tester.startGesture(start);
    await drag.moveBy(const Offset(38, 0));
    await drag.moveTo(tester.getCenter(find.text('Year')));
    await frames(tester, 30);
    expect(index, 2);
    expect(tester.widget<LiquidLens>(lens).light.press, 1);
    expect(tester.getCenter(lens).dx, greaterThan(start.dx + 160));
    await drag.up();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(index, 1);
    expect(tester.widget<LiquidLens>(lens).light.press, 0);
  });

  testWidgets('GlassSwitch pointer and space release back to white', (
    tester,
  ) async {
    bool value = false;
    await tester.pumpWidget(
      stage(
        StatefulBuilder(
          builder: (context, set) =>
              GlassSwitch(value: value, onChanged: (v) => set(() => value = v)),
        ),
      ),
    );
    final lens = find.byWidgetPredicate(
      (w) => w is LiquidLens && w.light.shell == 0,
    );
    final tap = await tester.startGesture(tester.getCenter(lens));
    await frames(tester, 24);
    expect(tester.widget<LiquidLens>(lens).light.press, 1);
    await tap.up();
    await tester.pumpAndSettle();
    expect(value, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(value, isFalse);
    expect(tester.widget<LiquidLens>(lens).light.press, 0);
  });

  testWidgets('GlassSelect sampled portal grows, escapes and commits', (
    tester,
  ) async {
    int? value;
    await tester.pumpWidget(
      stage(
        SizedBox(
          width: 256,
          child: StatefulBuilder(
            builder: (context, set) => GlassSelect<int>(
              items: const [
                GlassSelectItem(value: 1, label: 'One'),
                GlassSelectItem(value: 2, label: 'Two'),
              ],
              value: value,
              onChanged: (v) => set(() => value = v),
            ),
          ),
        ),
      ),
    );
    final lenses = find.byType(LiquidLens);
    await tester.tap(find.text('Select an option'));
    await frames(tester, 5);
    expect(lenses, findsNWidgets(2));
    final height = tester.getSize(lenses.last).height;
    await tester.pumpAndSettle();
    expect(tester.getSize(lenses.last).height, greaterThan(height));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(value, isNull);
    expect(lenses, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(value, 2);
  });
  testWidgets('GlassButton liquid pull, release, cancellation and keyboard', (
    tester,
  ) async {
    int hits = 0;
    // The widget-test host defaults to touch. Exercise desktop mouse highlights.
    final focus = FocusManager.instance;
    final previous = focus.highlightStrategy;
    focus.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => focus.highlightStrategy = previous);
    final button = SizedBox(
      width: 141.43,
      height: 72,
      child: GlassButton(onPressed: () => hits++, child: const Text('Play')),
    );
    await tester.pumpWidget(stage(button));
    final lens = find.byWidgetPredicate(
      (w) => w is LiquidLens && w.light.shell == 0,
    );
    final start = tester.getCenter(lens);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(start);
    await frames(tester, 45);
    expect(tester.widget<LiquidLens>(lens).light.growth.dx, greaterThan(4));
    await mouse.down(start);
    await frames(tester, 18);
    expect(tester.widget<LiquidLens>(lens).light.glow, greaterThan(.8));
    await mouse.moveTo(start + const Offset(148, -36));
    await frames(tester, 35);
    expect(tester.getCenter(lens).dx - start.dx, inInclusiveRange(5, 9));
    await mouse.up();
    await frames(tester, 82);
    expect((tester.getCenter(lens) - start).distance, lessThan(.2));
    expect(hits, 0);
    await mouse.removePointer();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(hits, 1);
    await tester.pumpWidget(stage(button, reduced: true));
    final touch = await tester.startGesture(start);
    await touch.moveBy(const Offset(140, 0));
    await frames(tester, 14);
    expect(tester.getCenter(lens), start);
    expect(tester.widget<LiquidLens>(lens).light.growth, Offset.zero);
    await touch.cancel();
    await tester.pumpAndSettle();
    expect(hits, 1);
  });

  testWidgets(
    'GlassSlideToConfirm liquid half travel, return, success and narrow reset',
    (tester) async {
      int count = 0;
      final controller = GlassSlideController();
      addTearDown(controller.dispose);
      final slide = SizedBox(
        width: 296,
        child: GlassSlideToConfirm(
          label: 'Slide to stop',
          confirmedLabel: 'Stopped',
          controller: controller,
          showFill: false,
          shimmer: false,
          size: GlassSlideSize.xl,
          onConfirmed: () {
            count++;
          },
        ),
      );
      await tester.pumpWidget(stage(slide));
      final lens = find.byWidgetPredicate(
        (w) => w is LiquidLens && w.light.shell == 0,
      );
      expect(tester.getSize(lens), const Size.square(88));
      final origin = tester.getCenter(lens);
      final drag = await tester.startGesture(origin);
      await drag.moveBy(const Offset(96, 0));
      await frames(tester, 40);
      expect(tester.getCenter(lens).dx - origin.dx, closeTo(96, .3));
      expect(tester.widget<LiquidLens>(lens).light.press, greaterThan(.98));
      await drag.up();
      await frames(tester, 90);
      expect(count, 0);
      expect(tester.getCenter(lens).dx, closeTo(origin.dx, .2));
      await tester.dragFrom(origin, const Offset(200, 0));
      await frames(tester, 80);
      expect(count, 1);
      expect(find.text('Stopped'), findsOneWidget);
      expect(find.text('Slide to stop'), findsNothing);
      expect(tester.widget<LiquidLens>(lens).light.done, closeTo(1, .002));
      controller.reset();
      await frames(tester, 105);
      expect(tester.getCenter(lens).dx, closeTo(origin.dx, .2));
      await tester.pumpWidget(
        stage(SizedBox(width: 250, child: slide), reduced: true),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await frames(tester, 25);
      expect(find.text('Stopped'), findsOneWidget);
      expect(count, 2);
      expect(tester.takeException(), isNull);
    },
  );
}
