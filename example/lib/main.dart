import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

void main() {
  runApp(const GalleryApp());
}

class GalleryApp extends StatelessWidget {
  const GalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Frosted Glass Gallery',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF27857A), Color(0xFF7099DA), Color(0xFFF0BA88)],
            ),
          ),
          child: Center(
            child: GlassSurface(
              tint: const Color(0xDDF6FAFA),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  'Frosted Glass Gallery',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFF152623),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
