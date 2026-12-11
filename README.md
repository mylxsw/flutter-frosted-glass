# Flutter Frosted Glass

A pure-Flutter frosted glass component library and interactive 6-platform gallery implementing the Coastal Frost Studio design language (`docs/design.md`). Built on Flutter's native bounded `BackdropFilter` (`ClipRRect` + `ImageFilterConfig.blur(..., tileMode: TileMode.clamp, bounded: true)`), keeping foreground text and icons razor sharp across iOS, Android, macOS, Windows, Linux, and Web.

## Package Exports (`package:frosted_glass/frosted_glass.dart`)

- **Theme & Motion:** `GlassTheme`, `GlassThemeData` (`ThemeExtension` with light/dark/high-contrast/reduced-motion support), `GlassMaterialTier`, `GlassControlSize`, `GlassTone`, `GlassRadii`, `GlassSpacing`, `GlassMotion`
- **Surfaces:** `GlassSurface`, `GlassCard`
- **Actions:** `GlassButton`, `GlassActionButton`, `GlassButtonGroup`, `GlassSlideToConfirm`
- **Selection:** `GlassSegmentedTabs`, `GlassSwitch`, `GlassCheckbox`, `GlassSelect`
- **Inputs:** `GlassTextField`, `GlassSlider`
- **Overlays & Feedback:** `GlassBadge`, `GlassDialog` (`showGlassDialog`), `GlassSheet` (`showGlassSheet`), `GlassToast` (`GlassToastController`, `GlassToastOverlay`)

## Gallery (`example/`)

Run the interactive gallery from `example/`:

```sh
cd example
flutter run
```

Every public visual component has a 1:1 gallery entry with live interactive previews, multi-state specimen matrices, inspector controls, Light/Dark themes, static & animated backdrops (`Coastal Mesh`, `Drift Aurora`, `Editorial Pattern`, `Studio Matte`), keyboard navigation (`Tab`, `Arrows`, `Enter`/`Space`, `Escape`, `Cmd/Ctrl+K`), reduced-motion adaptation, and dynamically generated copyable Dart snippets.

## Verification

```sh
flutter analyze
flutter test
cd example && flutter analyze && flutter test
```
