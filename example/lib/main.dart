import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'src/gallery_shell.dart';
import 'src/gallery_state.dart';

void main() {
  runApp(const GalleryApp());
}

/// Interactive gallery application showcasing all 16 frosted glass components.
class GalleryApp extends StatefulWidget {
  const GalleryApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
    this.initialBackdrop = GalleryBackdropKind.studioNeutral,
    this.initialRouteId,
    this.textScaleOverride,
  });

  final ThemeMode initialThemeMode;
  final GalleryBackdropKind initialBackdrop;
  final String? initialRouteId;
  final double? textScaleOverride;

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
        final effectiveScale = widget.textScaleOverride ?? queryScale;

        Widget home = GalleryShell(controller: _controller);
        if (effectiveScale != null && effectiveScale > 0) {
          home = Builder(
            builder: (ctx) => MediaQuery(
              data: MediaQuery.of(ctx).copyWith(
                textScaler: TextScaler.linear(effectiveScale),
              ),
              child: GalleryShell(controller: _controller),
            ),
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
          home: home,
        );
      },
    );
  }
}
