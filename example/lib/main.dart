import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'liquid_pilot.dart' show LiquidPilot, loadLiquidProgram;
import 'src/gallery_backdrop.dart';
import 'src/gallery_shell.dart';
import 'src/gallery_state.dart';

void main(List<String> args) {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final uri = Uri.base;
  // Keep explicit launches on the original gallery path.
  final direct =
      args.isNotEmpty ||
      uri.queryParameters.containsKey('textScale') ||
      uri.fragment.isNotEmpty && uri.fragment != '/' ||
      binding.platformDispatcher.defaultRouteName != '/';

  runApp(
    FutureBuilder(
      future: loadLiquidProgram(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const GalleryApp();
        if (snapshot.hasData) {
          if (direct) return GalleryApp(program: snapshot.requireData);
          return LiquidPilot(
            snapshot.requireData,
            galleryBuilder: (context) => GalleryApp(
              program: snapshot.requireData,
              initialRouteId: 'surface',
              onBack: () => Navigator.of(context).pop(),
            ),
          );
        }
        return const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: Center(child: CircularProgressIndicator())),
        );
      },
    ),
  );
}

/// Interactive gallery application showcasing all 16 frosted glass components.
class GalleryApp extends StatefulWidget {
  const GalleryApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
    this.initialBackdrop = GalleryBackdropKind.studioNeutral,
    this.initialRouteId,
    this.textScaleOverride,
    this.onBack,
    this.program,
  });

  final ThemeMode initialThemeMode;
  final GalleryBackdropKind initialBackdrop;
  final String? initialRouteId;
  final double? textScaleOverride;
  final VoidCallback? onBack;
  final ui.FragmentProgram? program;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late final GalleryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GalleryController(
      initialThemeMode: widget.initialThemeMode,
      initialBackdrop: widget.initialBackdrop,
      initialRouteId: widget.initialRouteId,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final lightGlass = GlassThemeData.light(
          reducedMotion: _controller.reducedMotion,
          highContrast: _controller.highContrast,
        );
        final darkGlass = GlassThemeData.dark(
          reducedMotion: _controller.reducedMotion,
          highContrast: _controller.highContrast,
        );

        final queryScale = double.tryParse(
          Uri.base.queryParameters['textScale'] ?? '',
        );
        final rawScale = widget.textScaleOverride ?? queryScale;
        final double? clampedScale =
            (rawScale != null && rawScale.isFinite && rawScale > 0)
            ? rawScale.clamp(0.8, 3.0)
            : null;

        Widget home = GalleryShell(controller: _controller);
        if (clampedScale != null) {
          home = MediaQuery.withClampedTextScaling(
            minScaleFactor: clampedScale,
            maxScaleFactor: clampedScale,
            child: home,
          );
        }

        if (widget.onBack case final back?) {
          home = Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              leading: BackButton(onPressed: back),
              title: const Text('Liquid Glass'),
              toolbarHeight: 48,
            ),
            body: home,
          );
        }

        return MaterialApp(
          title: 'Frosted Glass Gallery',
          debugShowCheckedModeBanner: false,
          themeMode: _controller.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF3291FF),
            scaffoldBackgroundColor: const Color(0xFFFBFBFC),
            brightness: Brightness.light,
            extensions: [lightGlass],
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: const Color(0xFF3291FF),
            scaffoldBackgroundColor: const Color(0xFF08090A),
            brightness: Brightness.dark,
            extensions: [darkGlass],
          ),
          builder: widget.program == null
              ? null
              : (context, child) => GalleryBackdrop(
                  kind: _controller.backdrop,
                  program: widget.program,
                  refraction: _controller.refraction,
                  child: child!,
                ),
          home: home,
        );
      },
    );
  }
}
