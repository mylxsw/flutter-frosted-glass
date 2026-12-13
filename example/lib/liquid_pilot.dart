// Demo layout and fading grid adapted from bilalgursen/liquid-glass (MIT).
// Copyright (c) 2026 Bilal Abdullah Gürşen. See docs/licenses/liquid-glass-MIT.txt.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LiquidPilot(await loadLiquidProgram()));
}

Future<ui.FragmentProgram> loadLiquidProgram() => ui.FragmentProgram.fromAsset(
  'packages/frosted_glass/shaders/liquid_lens.frag',
);

const _paper = Color(0xffececee);
const _night = Color(0xff121315);
const _orange = Color(0xffff6900);
const _ink = Color(0xff171717);

class LiquidPilot extends StatefulWidget {
  const LiquidPilot(this.program, {super.key, this.galleryBuilder});
  final WidgetBuilder? galleryBuilder;
  final ui.FragmentProgram program;
  @override
  State<LiquidPilot> createState() => _PilotState();
}

class _PilotState extends State<LiquidPilot> {
  bool dark = false;
  bool grid = false;
  bool refract = true;
  bool reduced = false;
  bool original = false;
  bool showingGallery = false;
  int period = 1;
  bool notifications = true;
  String? delivery;
  int presses = 0;
  final controller = GlassSlideController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = dark ? _night : _paper;
    final ink = dark ? Colors.white : _ink;
    final theme = ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      fontFamily: 'Geist',
      scaffoldBackgroundColor: surface,
      colorSchemeSeed: const Color(0xff737580),
    );
    return MaterialApp(
      title: showingGallery ? 'Frosted Glass Gallery' : 'Liquid Glass',
      debugShowCheckedModeBanner: false,
      theme: theme,
      themeAnimationDuration: Duration.zero,
      home: Scaffold(
        body: SafeArea(
          child: Builder(
            builder: (context) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  disableAnimations: reduced || media.disableAnimations,
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final scale = media.textScaler.scale(1);
                    final compact = box.maxWidth < 576 || scale > 1.15;
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.galleryBuilder case final gallery?)
                              Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                                  _switchDemo(),
                                  TextButton(
                                    onPressed: () async {
                                      setState(() => showingGallery = true);
                                      await Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: gallery,
                                        ),
                                      );
                                      if (mounted)
                                        setState(() => showingGallery = false);
                                    },
                                    child: const Text('Gallery (16)'),
                                  ),
                                ],
                              ),
                            if (!original)
                              _nextStage(ink)
                            else ...[
                              _PlayStage(
                                program: widget.program,
                                dark: dark,
                                grid: grid,
                                refract: refract,
                                onPressed: () => setState(() => presses++),
                              ),
                              SizedBox(
                                height: compact ? 296 + 112 * scale : 260,
                                child: _Backdrop(
                                  program: widget.program,
                                  dark: dark,
                                  refract: refract,
                                  grid: grid ? true : null,
                                  child: _alarm(compact, theme, ink),
                                ),
                              ),
                            ],
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(
                                children: [
                                  _controls(theme, ink),
                                  if (widget.galleryBuilder == null)
                                    _switchDemo(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _switchDemo() => TextButton(
    onPressed: () => setState(() => original = !original),
    child: Text(
      original ? 'Tabs · Switch · Select' : 'Button · Slide to Confirm',
    ),
  );

  Widget _nextStage(Color ink) {
    const periods = ['Day', 'Week', 'Month', 'Year'];
    return Center(
      child: SizedBox(
        width: 520,
        height: 600,
        child: _Backdrop(
          program: widget.program,
          dark: dark,
          refract: refract,
          grid: grid,
          tall: true,
          child: Column(
            children: [
              const SizedBox(height: 24),
              Text.rich(
                TextSpan(
                  text: const ['7.4', '52.1', '218.6', '2450'][period],
                  children: [
                    TextSpan(
                      text: ' km',
                      style: TextStyle(
                        fontSize: 22,
                        color: ink.withValues(alpha: .55),
                      ),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontSize: 54,
                  height: 1.12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -2,
                  color: ink,
                ),
              ),
              Text(
                'Distance this ${periods[period].toLowerCase()}',
                style: TextStyle(color: ink.withValues(alpha: .7)),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: 324,
                child: GlassSegmentedTabs(
                  expanded: true,
                  tabs: [
                    for (final label in periods) GlassTabItem(label: label),
                  ],
                  selectedIndex: period,
                  onChanged: (i) => setState(() => period = i),
                ),
              ),
              const SizedBox(height: 42),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassSwitch(
                    value: notifications,
                    semanticLabel: 'Notifications',
                    accentColor: const Color(0xff318cff),
                    onChanged: (v) => setState(() => notifications = v),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Notifications',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Banners and sounds',
                        style: TextStyle(
                          color: ink.withValues(alpha: .58),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 42),
              SizedBox(
                width: 256,
                child: GlassSelect<String>(
                  label: 'Delivery',
                  placeholder: 'Choose a speed',
                  value: delivery,
                  items: const [
                    GlassSelectItem(value: 'standard', label: 'Standard'),
                    GlassSelectItem(value: 'express', label: 'Express'),
                    GlassSelectItem(value: 'today', label: 'Same day'),
                    GlassSelectItem(
                      value: 'pickup',
                      label: 'Pickup (closed today)',
                      enabled: false,
                    ),
                  ],
                  onChanged: (v) => setState(() => delivery = v),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _alarm(bool compact, ThemeData theme, Color ink) {
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextButton(
            onPressed: controller.reset,
            style: TextButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.standard,
              minimumSize: const Size(double.infinity, 96),
              textStyle: theme.textTheme.titleLarge!.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Snooze'),
          ),
        ),
        const SizedBox(height: 8),
        GlassSlideToConfirm(
          label: 'Slide to stop',
          confirmedLabel: 'Stopped',
          size: GlassSlideSize.xl,
          controller: controller,
          showFill: false,
          ambientTintColor: _orange,
          confirmedColor: ink,
          resetAfter: const Duration(milliseconds: 2600),
          icon: const _Stop(),
          onConfirmed: () {},
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 562),
          child: Flex(
            direction: compact ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Clock(compact: compact, dark: dark),
              if (compact) const SizedBox(height: 32),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 296),
                child: controls,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls(ThemeData theme, Color ink) {
    final muted = ink.withValues(alpha: .62);
    final style = IconButton.styleFrom(foregroundColor: muted, iconSize: 19)
        .copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? ink.withValues(alpha: .09)
                : Colors.transparent,
          ),
        );
    return IconButtonTheme(
      data: IconButtonThemeData(style: style),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          IconButton(
            tooltip: dark ? 'Light' : 'Dark',
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () => setState(() => dark = !dark),
          ),
          IconButton(
            tooltip: 'Test grid',
            icon: const Icon(Icons.grid_4x4),
            isSelected: grid,
            onPressed: () => setState(() => grid = !grid),
          ),
          IconButton(
            tooltip: refract
                ? 'Switch to frosted fallback'
                : 'Enable liquid glass',
            icon: const Icon(Icons.lens_blur),
            isSelected: refract,
            onPressed: () => setState(() => refract = !refract),
          ),
          IconButton(
            tooltip: 'Reduce motion',
            icon: const Icon(Icons.motion_photos_off_outlined),
            isSelected: reduced,
            onPressed: () => setState(() => reduced = !reduced),
          ),
          IconButton(
            tooltip: 'Reset slide',
            icon: const Icon(Icons.refresh),
            onPressed: controller.reset,
          ),
          if (original)
            Text(
              'Play × $presses',
              style: theme.textTheme.labelMedium?.copyWith(
                color: muted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

// The grid is painted in logical pixels and shared with the lens at 2×.
// The alarm has a uniform backing, so a single texel covers it at every size.
class _Backdrop extends StatefulWidget {
  const _Backdrop({
    required this.program,
    required this.dark,
    required this.refract,
    required this.child,
    this.grid,
    this.tall = false,
  });
  final ui.FragmentProgram program;
  final bool dark;
  final bool refract;
  final bool tall;
  final bool? grid;
  final Widget child;
  @override
  State<_Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<_Backdrop> {
  late ui.Image image;
  @override
  void initState() {
    super.initState();
    image = _paint();
  }

  @override
  void didUpdateWidget(_Backdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dark != widget.dark ||
        oldWidget.grid != widget.grid ||
        oldWidget.tall != widget.tall) {
      image.dispose();
      image = _paint();
    }
  }

  ui.Image _paint() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(2);
    canvas.drawColor(widget.dark ? _night : _paper, BlendMode.src);
    if (widget.grid != null) {
      final test = widget.grid!;
      final line = Paint();
      for (int row = 0; row < (widget.tall ? 15 : 7); row++) {
        for (int col = 0; col < 13; col++) {
          final d = Offset(
            (col - 6) / 6.5,
            widget.tall ? (row - 7) / 9 : (row - 3) / 3.5,
          ).distance;
          final alpha = ((1 - d) / .45).clamp(0.0, 1.0) * .1;
          line.color = test
              ? (widget.dark
                    ? const Color(0xffdae5ff)
                    : const Color(0xff263955))
              : (widget.dark ? Colors.white : Colors.black).withValues(
                  alpha: alpha,
                );
          final x = col * 40.0;
          final y = row * 40.0 + (widget.tall ? 12 : 4);
          if (test && widget.tall)
            line.color = line.color.withValues(alpha: .29);
          final stroke = test ? 2.0 : 1.0;
          canvas.drawRect(Rect.fromLTWH(x, y, 40, stroke), line);
          canvas.drawRect(Rect.fromLTWH(x, y, stroke, 40), line);
        }
      }
    }
    final picture = recorder.endRecording();
    final result = widget.grid == null
        ? picture.toImageSync(1, 1)
        : picture.toImageSync(1040, widget.tall ? 1200 : 576);
    picture.dispose();
    return result;
  }

  @override
  void dispose() {
    image.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LiquidBackdrop(
    image: image,
    program: widget.program,
    refraction: widget.refract,
    child: widget.child,
  );
}

class _PlayStage extends StatelessWidget {
  const _PlayStage({
    required this.program,
    required this.dark,
    required this.grid,
    required this.refract,
    required this.onPressed,
  });
  final ui.FragmentProgram program;
  final bool dark;
  final bool grid;
  final bool refract;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 288,
    child: ClipRect(
      child: OverflowBox(
        minWidth: 520,
        maxWidth: 520,
        child: _Backdrop(
          program: program,
          dark: dark,
          grid: grid,
          refract: refract,
          child: Center(
            child: SizedBox(
              width: 141.43,
              height: 72,
              child: GlassButton(
                onPressed: onPressed,
                foregroundColor: dark ? Colors.white : _ink,
                leading: const _Play(),
                child: const Text(
                  'Play',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Play extends StatelessWidget {
  const _Play();
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(22, 20),
    painter: _PlayPainter(IconTheme.of(context).color!),
  );
}

class _PlayPainter extends CustomPainter {
  const _PlayPainter(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(4, 7)
      ..cubicTo(4, 3.3, 5.8, 2.6, 8.7, 4.25)
      ..lineTo(14.1, 7.4)
      ..cubicTo(17.2, 9.15, 17.2, 10.85, 14.1, 12.6)
      ..lineTo(8.7, 15.75)
      ..cubicTo(5.8, 17.4, 4, 16.7, 4, 13)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
  }

  @override
  bool shouldRepaint(_PlayPainter oldDelegate) => ink != oldDelegate.ink;
}

class _Stop extends StatelessWidget {
  const _Stop();
  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color!;
    return Center(
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          boxShadow: color == Colors.white
              ? const [BoxShadow(color: Color(0x59ffffff), blurRadius: 10)]
              : null,
        ),
      ),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock({required this.compact, required this.dark});
  final bool compact;
  final bool dark;
  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer timer;
  DateTime time = DateTime.now();
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      if (time.minute != now.minute) setState(() => time = now);
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dim = widget.dark ? const Color(0xffa1a1a1) : const Color(0xff525252);
    String two(int n) => n.toString().padLeft(2, '0');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.alarm_outlined, size: 20, color: dim),
            const SizedBox(width: 8),
            Text.rich(
              const TextSpan(
                text: 'Time to ',
                children: [
                  TextSpan(
                    text: 'wake up',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              style: TextStyle(
                color: dim,
                fontSize: 18,
                fontWeight: FontWeight.w300,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${two(time.hour)}:${two(time.minute)}',
          style: TextStyle(
            color: widget.dark ? Colors.white : _ink,
            fontSize: 72,
            height: 1,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.8,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
