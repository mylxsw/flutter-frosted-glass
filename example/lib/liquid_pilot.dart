import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final program = await ui.FragmentProgram.fromAsset(
    'packages/frosted_glass/shaders/liquid_lens.frag',
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const bounds = Rect.fromLTWH(0, 0, 900, 680);
  canvas.drawRect(
    bounds,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff17353e), Color(0xff5b9191), Color(0xffefa56e)],
      ).createShader(bounds),
  );
  for (int index = -22; index < 50; index++) {
    final path = Path();
    for (int y = 0; y <= 680; y += 4) {
      final x = index * 29 + 125 * math.sin(y / 195 + index * .052);
      if (y == 0) {
        path.moveTo(x, 0);
      } else {
        path.lineTo(x, y.toDouble());
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x99f3e8cc)
        ..style = PaintingStyle.stroke
        ..strokeWidth = index.isEven ? 4 : 1.5,
    );
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(900, 680);
  picture.dispose();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _Pilot(image, program),
    ),
  );
}

class _Pilot extends StatefulWidget {
  const _Pilot(this.image, this.program);
  final ui.Image image;
  final ui.FragmentProgram program;
  @override
  State<_Pilot> createState() => _PilotState();
}

class _PilotState extends State<_Pilot> {
  bool refract = true;
  bool reduced = false;
  int presses = 0;
  final controller = GlassSlideController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: const Text('Refraction'),
                selected: refract,
                onSelected: (v) => setState(() => refract = v),
              ),
              FilterChip(
                label: const Text('Reduce motion'),
                selected: reduced,
                onSelected: (v) => setState(() => reduced = v),
              ),
              TextButton(
                onPressed: controller.reset,
                child: const Text('Reset slide'),
              ),
            ],
          ),
          Expanded(
            child: LiquidBackdrop(
              image: widget.image,
              program: widget.program,
              refraction: refract,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations:
                      reduced || MediaQuery.disableAnimationsOf(context),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GlassButton(
                            onPressed: () => setState(() => presses++),
                            child: Text(
                              presses == 0 ? 'Press me' : 'Pressed $presses',
                            ),
                          ),
                          const SizedBox(height: 56),
                          GlassSlideToConfirm(
                            label: 'Slide to confirm',
                            confirmedLabel: 'Stopped',
                            size: GlassSlideSize.xl,
                            controller: controller,
                            onConfirmed: () async {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
