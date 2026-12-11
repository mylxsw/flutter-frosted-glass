import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frosted_glass/frosted_glass.dart';

Widget _wrap(
  Widget child, {
  Brightness brightness = Brightness.light,
  bool reducedMotion = false,
}) {
  return MaterialApp(
    theme: ThemeData(
      brightness: brightness,
      extensions: [
        brightness == Brightness.dark
            ? GlassThemeData.dark(reducedMotion: reducedMotion)
            : GlassThemeData.light(reducedMotion: reducedMotion),
      ],
    ),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('GlassSurface preserves defaults and skips BackdropFilter at sigma 0', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const GlassSurface(child: Text('Sharp text'))),
    );
    expect(find.text('Sharp text'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(ClipRRect), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const GlassSurface(blurSigma: 0, child: Text('No blur'))),
    );
    expect(find.text('No blur'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('All 16 visual components render cleanly in Light and Dark themes', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      final toastController = GlassToastController();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: GlassToastOverlay(
              controller: toastController,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const GlassSurface(child: Text('Surface')),
                    const GlassCard(
                      header: Text('Header'),
                      footer: Text('Footer'),
                      child: Text('Card'),
                    ),
                    GlassButton(
                      onPressed: () {},
                      child: const Text('Button'),
                    ),
                    GlassActionButton(
                      state: GlassActionState.idle,
                      idleLabel: 'Action',
                      onPressed: () {},
                    ),
                    GlassButtonGroup(
                      items: [
                        GlassButtonGroupItem(label: 'One', onPressed: () {}),
                        GlassButtonGroupItem(label: 'Two', onPressed: () {}),
                      ],
                    ),
                    GlassSlideToConfirm(
                      label: 'Slide',
                      shimmer: false,
                      onConfirmed: () {},
                    ),
                    GlassSegmentedTabs(
                      selectedIndex: 0,
                      onChanged: (_) {},
                      tabs: const [
                        GlassTabItem(label: 'A'),
                        GlassTabItem(label: 'B'),
                      ],
                    ),
                    GlassSwitch(
                      value: true,
                      label: 'Switch',
                      onChanged: (_) {},
                    ),
                    GlassCheckbox(
                      value: true,
                      label: 'Checkbox',
                      onChanged: (_) {},
                    ),
                    GlassSelect<String>(
                      value: 'a',
                      onChanged: (_) {},
                      items: const [
                        GlassSelectItem(value: 'a', label: 'Option A'),
                      ],
                    ),
                    const GlassTextField(hintText: 'Input'),
                    GlassSlider(value: 0.5, onChanged: (_) {}),
                    const GlassBadge(label: 'Badge', showDot: true),
                    const GlassDialog(
                      title: Text('Dialog'),
                      content: Text('Body'),
                    ),
                    const GlassSheet(child: Text('Sheet')),
                    const GlassToast(title: 'Toast', message: 'Ready'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      toastController.dispose();
    }
  });

  testWidgets('GlassSlideToConfirm snaps back on short drag, commits past 85%, and prevents re-entry', (
    tester,
  ) async {
    var confirmCalls = 0;
    final completer = Completer<void>();

    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 320,
          child: GlassSlideToConfirm(
            label: 'Slide to deploy',
            confirmingLabel: 'Deploying…',
            confirmedLabel: 'Deployed ✓',
            shimmer: false,
            onConfirmed: () {
              confirmCalls++;
              return completer.future;
            },
          ),
        ),
      ),
    );

    final track = find.byType(GlassSlideToConfirm);
    // Short drag (~30%) should snap back without committing.
    await tester.drag(track, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(confirmCalls, 0);
    expect(find.text('Slide to deploy'), findsOneWidget);

    // Full drag (>85%) commits once and blocks re-entry while confirming.
    await tester.drag(track, const Offset(280, 0));
    await tester.pump();
    expect(confirmCalls, 1);
    expect(find.text('Deploying…'), findsOneWidget);

    // Attempt second drag / tap while in-flight.
    await tester.drag(track, const Offset(280, 0));
    await tester.pump();
    expect(confirmCalls, 1);

    completer.complete();
    await tester.pumpAndSettle();
    expect(find.text('Deployed ✓'), findsOneWidget);
  });

  testWidgets('GlassSlideToConfirm hides both instruction copies during confirmation', (tester) async {
    final pending = Completer<void>();
    await tester.pumpWidget(_wrap(SizedBox(
      width: 342,
      child: GlassSlideToConfirm(
        label: 'Slide to confirm',
        shimmer: false,
        size: GlassSlideSize.xl,
        onConfirmed: () => pending.future,
      ),
    )));
    final fill = find.byWidgetPredicate((widget) =>
        widget is CustomPaint && widget.painter.runtimeType.toString() == '_SlideFillPainter');
    final slider = find.byType(GlassSlideToConfirm);
    final drag = await tester.startGesture(tester.getTopLeft(slider) + const Offset(48, 50));
    await drag.moveBy(const Offset(24, 0));
    await tester.pump();
    await drag.moveBy(const Offset(120, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(fill, paints..paragraph());
    await drag.moveBy(const Offset(126, 0));
    await tester.pump(const Duration(milliseconds: 120));
    await drag.up();
    await tester.pump();
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('Confirming…'), findsOneWidget);
    expect(find.text('Slide to confirm'), findsNothing);
    expect(fill, paints..path());
    expect(fill, isNot(paints..paragraph()));
    pending.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('GlassSlideToConfirm recovers cleanly when onConfirmed throws', (
    tester,
  ) async {
    Object? caughtError;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 320,
          child: GlassSlideToConfirm(
            label: 'Slide to fail',
            shimmer: false,
            onConfirmed: () async {
              throw StateError('Boom');
            },
            onError: (err, _) => caughtError = err,
          ),
        ),
      ),
    );

    await tester.drag(find.byType(GlassSlideToConfirm), const Offset(290, 0));
    await tester.pumpAndSettle();

    expect(caughtError, isA<StateError>());
    expect(find.text('Slide to fail'), findsOneWidget);
  });

  testWidgets('GlassActionButton ignores taps when busy or disabled', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        GlassActionButton(
          state: GlassActionState.busy,
          idleLabel: 'Run',
          busyLabel: 'Running…',
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(GlassActionButton));
    await tester.pump();
    expect(taps, 0);

    await tester.pumpWidget(
      _wrap(
        GlassActionButton(
          state: GlassActionState.idle,
          enabled: false,
          idleLabel: 'Disabled',
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(GlassActionButton));
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('GlassSegmentedTabs updates selection on tap and arrow keys', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            return GlassSegmentedTabs(
              selectedIndex: selected,
              onChanged: (idx) => setState(() => selected = idx),
              tabs: const [
                GlassTabItem(label: 'First'),
                GlassTabItem(label: 'Second'),
                GlassTabItem(label: 'Disabled', enabled: false),
              ],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Disabled'));
    await tester.pumpAndSettle();
    expect(selected, 0);

    await tester.tap(find.text('Second'));
    await tester.pumpAndSettle();
    expect(selected, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(selected, 0);
  });

  testWidgets('GlassTextField supports clear button and error text', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'frost');
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 280,
          child: GlassTextField(
            controller: controller,
            errorText: 'Invalid token',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Invalid token'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    controller.dispose();
  });

  testWidgets('GlassCheckbox tristate cycles false -> true -> null -> false', (
    tester,
  ) async {
    bool? value = false;
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            return GlassCheckbox(
              tristate: true,
              value: value,
              label: 'Tristate',
              onChanged: (next) => setState(() => value = next),
            );
          },
        ),
      ),
    );

    await tester.tap(find.byType(GlassCheckbox));
    await tester.pumpAndSettle();
    expect(value, isTrue);

    await tester.tap(find.byType(GlassCheckbox));
    await tester.pumpAndSettle();
    expect(value, isNull);

    await tester.tap(find.byType(GlassCheckbox));
    await tester.pumpAndSettle();
    expect(value, isFalse);
  });

  testWidgets('GlassSelect opens menu and commits chosen option', (
    tester,
  ) async {
    var current = 'a';
    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (context, setState) {
            return SizedBox(
              width: 240,
              child: GlassSelect<String>(
                value: current,
                onChanged: (v) => setState(() => current = v),
                items: const [
                  GlassSelectItem(value: 'a', label: 'Alpha'),
                  GlassSelectItem(value: 'b', label: 'Beta'),
                ],
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();
    expect(find.text('Beta'), findsOneWidget);

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(current, 'b');
  });

  testWidgets('GlassToastController stacks and dismisses toasts', (
    tester,
  ) async {
    final controller = GlassToastController();
    await tester.pumpWidget(
      _wrap(
        GlassToastOverlay(
          controller: controller,
          child: const SizedBox(width: 400, height: 400),
        ),
      ),
    );

    final id = controller.show(
      title: 'Toast 1',
      duration: Duration.zero,
    );
    await tester.pumpAndSettle();
    expect(find.text('Toast 1'), findsOneWidget);

    controller.dismiss(id);
    await tester.pumpAndSettle();
    expect(find.text('Toast 1'), findsNothing);
    controller.dispose();
  });

  testWidgets('GlassSlideToConfirm supports shimmer, reducedMotion, highContrast, sizes, and two-stage reset', (
    tester,
  ) async {
    // Verify size presets (sm=40, md=48, lg=56, xl=92).
    for (final (size, expectedH) in const [
      (GlassSlideSize.sm, 40.0),
      (GlassSlideSize.md, 48.0),
      (GlassSlideSize.lg, 56.0),
      (GlassSlideSize.xl, 92.0),
    ]) {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 288,
            child: GlassSlideToConfirm(
              size: size,
              shimmer: false,
              label: 'Slide',
              onConfirmed: () {},
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(GlassSlideToConfirm),
          matching: find.byWidgetPredicate(
            (w) => w is SizedBox && w.height == expectedH,
          ),
        ),
        findsOneWidget,
      );
    }

    // Shimmer-on renders ShaderMask and pumps bounded frames cleanly.
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 288,
          child: GlassSlideToConfirm(
            label: 'Slide to unplug',
            shimmer: true,
            onConfirmed: () {},
          ),
        ),
      ),
    );
    expect(find.byType(ShaderMask), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    // ReducedMotion disables ShaderMask shimmer and settles cleanly.
    await tester.pumpWidget(
      _wrap(
        reducedMotion: true,
        SizedBox(
          width: 288,
          child: GlassSlideToConfirm(
            label: 'Slide to unplug',
            shimmer: true,
            onConfirmed: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsNothing);

    // High Contrast + Trailing Fill drag + contracted confirmation + controller reset.
    final slideController = GlassSlideController();
    var confirmed = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          brightness: Brightness.dark,
          extensions: [GlassThemeData.dark(highContrast: true)],
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 288,
              child: GlassSlideToConfirm(
                controller: slideController,
                size: GlassSlideSize.xl,
                shimmer: false,
                showFill: true,
                label: 'Slide to release',
                confirmingLabel: 'Unlocking',
                confirmedLabel: 'Unplugged',
                onConfirmed: () => confirmed++,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(ShaderMask), findsNothing);

    // Drag mid-way: track + thumb BackdropFilters are both active while dragged.
    final gesture = await tester.startGesture(
      tester.getTopLeft(find.byType(GlassSlideToConfirm)) +
          const Offset(46, 46),
    );
    await gesture.moveBy(const Offset(110, 0));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(BackdropFilter), findsNWidgets(2));

    // Finish drag past threshold -> commit -> contracted ring + confirmedLabel.
    await gesture.moveBy(const Offset(140, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(confirmed, 1);
    expect(find.text('Unplugged'), findsOneWidget);

    // Programmatic reset returns via two-stage reopen -> fly home and re-enables drag.
    slideController.reset();
    await tester.pumpAndSettle();
    expect(find.text('Slide to release'), findsOneWidget);

    // Drag a second time immediately after reset without external rebuilds.
    final secondGesture = await tester.startGesture(
      tester.getTopLeft(find.byType(GlassSlideToConfirm)) +
          const Offset(46, 46),
    );
    await secondGesture.moveBy(const Offset(240, 0));
    await secondGesture.up();
    await tester.pumpAndSettle();
    expect(confirmed, 2);
    expect(find.text('Unplugged'), findsOneWidget);

    slideController.dispose();
  });

  testWidgets('GlassSlideToConfirm supports keyboard End activation', (
    tester,
  ) async {
    var confirmed = 0;
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 300,
          child: GlassSlideToConfirm(
            shimmer: false,
            label: 'Slide keyboard',
            confirmedLabel: 'Done',
            onConfirmed: () => confirmed++,
          ),
        ),
      ),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(confirmed, 1);
    expect(find.text('Done'), findsOneWidget);
  });
}
