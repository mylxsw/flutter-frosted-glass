# Flutter Frosted Glass

A pure-Flutter frosted glass component library and interactive 6-platform gallery implementing the neutral editorial & optical frosted-glass design language ([`docs/reference-fidelity-global-design.md`](./docs/reference-fidelity-global-design.md)). Built on Flutter's native bounded `BackdropFilter` (`ClipRRect` / `ClipOval` + `ui.ImageFilter.blur(..., tileMode: TileMode.clamp)`) and pure-Flutter vector/gradient optics, keeping foreground text and icons razor sharp across iOS, Android, macOS, Windows, Linux, and Web.

> The Liquid Glass demo uses a Flutter fragment shader for refraction. The 16-component gallery uses Flutter blur, gradients and shadows.

## Package Exports (`package:frosted_glass/frosted_glass.dart`)

- **Theme & Motion:** `GlassTheme`, `GlassThemeData` (`ThemeExtension` with light/dark/high-contrast/reduced-motion support), `GlassMaterialTier`, `GlassControlSize`, `GlassTone`, `GlassRadii`, `GlassSpacing`, `GlassMotion`
- **Surfaces:** `GlassSurface`, `GlassCard`
- **Actions:** `GlassButton`, `GlassActionButton`, `GlassButtonGroup`, `GlassSlideToConfirm` (`GlassSlideSize`, `GlassSlideState`, `GlassSlideController`)
- **Selection:** `GlassSegmentedTabs`, `GlassSwitch`, `GlassCheckbox`, `GlassSelect`
- **Inputs:** `GlassTextField`, `GlassSlider`
- **Overlays & Feedback:** `GlassBadge`, `GlassDialog` (`showGlassDialog`), `GlassSheet` (`showGlassSheet`), `GlassToast` (`GlassToastController`, `GlassToastOverlay`)

## Gallery (`example/`)

Run the example from `example/`:

```sh
cd example
flutter run
```

The example opens on **Tabs, Switch and Select** with refraction enabled. Choose **Button · Slide to Confirm** at the top to try the other two controls. Choose **Tabs · Switch · Select** to switch back.

Open **Gallery (16)** for the full gallery and use the top-left back arrow to return. If the shader fails to load, the gallery opens directly. On the Web, `?textScale=2.0` opens the gallery with larger text. Unrelated parameters such as `?v=1` keep the Liquid Glass demo as the start page.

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
