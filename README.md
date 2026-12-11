# Flutter Frosted Glass

A pure-Flutter frosted glass component library and interactive 6-platform gallery implementing the neutral editorial & optical frosted-glass design language ([`docs/reference-fidelity-global-design.md`](./docs/reference-fidelity-global-design.md)). Built on Flutter's native bounded `BackdropFilter` (`ClipRRect` / `ClipOval` + `ui.ImageFilter.blur(..., tileMode: TileMode.clamp)`) and pure-Flutter vector/gradient optics, keeping foreground text and icons razor sharp across iOS, Android, macOS, Windows, Linux, and Web.

> **Honest Material Note:** All optical highlights, specular rims, dome fills, membrane bulges, and spring animations are implemented using native Flutter SDK primitives (`BackdropFilter` + `Canvas` / `Gradient` / `BoxShadow`) rather than WebGL2 refraction shaders.

## Package Exports (`package:frosted_glass/frosted_glass.dart`)

- **Theme & Motion:** `GlassTheme`, `GlassThemeData` (`ThemeExtension` with light/dark/high-contrast/reduced-motion support), `GlassMaterialTier`, `GlassControlSize`, `GlassTone`, `GlassRadii`, `GlassSpacing`, `GlassMotion`
- **Surfaces:** `GlassSurface`, `GlassCard`
- **Actions:** `GlassButton`, `GlassActionButton`, `GlassButtonGroup`, `GlassSlideToConfirm` (`GlassSlideSize`, `GlassSlideState`, `GlassSlideController`)
- **Selection:** `GlassSegmentedTabs`, `GlassSwitch`, `GlassCheckbox`, `GlassSelect`
- **Inputs:** `GlassTextField`, `GlassSlider`
- **Overlays & Feedback:** `GlassBadge`, `GlassDialog` (`showGlassDialog`), `GlassSheet` (`showGlassSheet`), `GlassToast` (`GlassToastController`, `GlassToastOverlay`)

## Gallery (`example/`)

Run the interactive gallery from `example/`:

```sh
cd example
flutter run
```

Every public visual component has a 1:1 gallery entry with live interactive previews (`Preview | States | Code`), secondary Inspector drawer controls, Light/Dark themes, optional backdrop presets (`Studio Neutral` default, `Coastal Mesh`, `Drift Aurora`, `Editorial Pattern`, `Studio Matte`), keyboard navigation (`Tab`, `Arrows`, `Enter`/`Space`, `Home`/`End`, `Escape`, `Cmd/Ctrl+K`), reduced-motion & high-contrast adaptation, and dynamically generated copyable Dart snippets.

## Verification

See the full verification matrix and side-by-side reference evidence in [`docs/verification-matrix.md`](./docs/verification-matrix.md).

```sh
flutter analyze
flutter test
cd example && flutter analyze && flutter test
```

## License & Third-Party Notices

Visual language, neutral color role mapping, typography hierarchy, and spring motion choreography are adapted from Bilal Abdullah Gürşen's MIT-licensed [`bilalgursen/liquid-glass`](https://github.com/bilalgursen/liquid-glass) (without copying reference brand assets or WebGL2 shaders). See [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md) for the full MIT license and copyright notice.
