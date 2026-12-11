# Flutter Frosted Glass — Component Quality Pass Report

- **Branch**: `t3/component-quality-pass`
- **Baseline**: `98cbaa0f45f7f66cb0b41c12784354bec3d58009` (`main`)
- **Audit Input Absorbed**: `design/component-quality-audit` (`28954d4`, thread `mcp:launch:6c1d8d5329fdb356501b5bca8e076f8c27ca7af962b72a3b3dc9f14b053e65aa`)
- **Reference Baseline**: `bilalgursen/liquid-glass` + `https://liquidglass.onemorethink.dev/docs`
- **Verified Runtime Environments (mac-mini)**:
  - **Web Chrome**: Release bundle (`flutter build web --release`), Chrome `158.0.8127.108` via headless CDP (`1280×800@2x` Light/Dark/Mosaic + `390×844@2x` Narrow + CDP screencast MP4 & `requestAnimationFrame` FPS telemetry)
  - **macOS Desktop**: Debug app (`flutter build macos --debug`, `frosted_glass_gallery.app`, `1180×760` initial window, Quartz `CGWindow` captures Light/Dark/Neutral/Coastal Mesh + live Inspector/component navigation)
  - **iOS Simulator (mobile representative)**: Debug app (`flutter build ios --simulator --debug`) on `GUL-754 final acceptance` (iOS 26.5) via `agent-device` (`Mosaic` Light Overview + Light/Dark `GlassSegmentedTabs`)

---

## 1. Root Causes Identified & Fixed

1. **`Opacity` / `FadeTransition` isolating `BackdropFilter` (`GlassSurface`, `GlassSelect`, `GlassDialog`, `GlassSheet`)**:
   - Empirically confirmed via pixel `toByteData()` sampling: wrapping `GlassSurface(blurSigma: 16)` in an outer `Opacity(0.5)` introduces a `saveLayer` that leaves underlying stripes unblurred (`redVariance = 0.16498` vs `0.00005`).
   - Added `surfaceOpacity` on `GlassSurface` (`lib/src/glass_surface.dart`), `GlassDialog`, `GlassSheet`, and `GlassSelect` so entrance/exit fades animate fill, border, specular rim, shadow, and inner child opacity inside `BackdropFilter` without an outer `Opacity` wrapper.
2. **Mis-scoped `BackdropGroup` & washout chrome in Showcase / States / Overview**:
   - `BackdropGroup` above `_MiniSpecimen` (`overview_showcase.dart`) and `_StateSpecimen` (`component_catalog.dart`) caused `BackdropFilter.grouped` to sample behind the group and ignore local `_colorPill`, `_miniGrid`, and `_StateCellGridPainter` patterns directly behind specimens; removed enclosing `BackdropGroup` / `useBackdropGroup: true` there and on overlapping moving lenses (`GlassSegmentedTabs`, `GlassSwitch`, `GlassSlider`, `GlassToast`).
   - Removed the `0xB8FBFBFC` solid washout behind the preview stage when `!isNeutral`, added frosted backdrop plates (`BackdropFilter`) on sidebar, top utility bar, component header card, and non-glass stage readouts (`_ReadoutPlate`), and kept `showGlassDialog`/`showGlassSheet` free of full-screen barrier `BackdropFilter`.
3. **Material alpha & control parity (`lib/src/glass_theme.dart` & control widgets)**:
   - Calibrated tier fill alphas (`subtle`, `regular`, `prominent`, `tinted`) + dual contact/ambient shadows and top specular + bottom caustic rim catchlights so widgets remain genuinely translucent over patterned backdrops while maintaining foreground contrast.
   - Fixed `GlassTextField` and `GlassCheckbox` Dark Disabled fills (`0x59171717` and `0x0DFFFFFF` instead of `tierSpec(regular).fillColor.withValues(alpha: 0.45)` which produced near-white fill in Dark theme).
   - Fixed `GlassSwitch` Light OFF track contrast (`0x38000000`), removed mint `#E6F4F2` thumb tint in favor of `32×26 -> 38×28` oval/frosted-lens morph, and removed `110ms` `AnimatedPositioned` lag inside `_positionController`.
   - Upgraded `GlassActionButton` to split circular droplet (`idle`/`error`) merging into main pill (`busy`/`success`), removed duplicate `'✓'` in States `successLabel`, upgraded `GlassButtonGroup` with inset frosted active pill, `GlassSlider` to `36×22 -> 48×28` refracting capsule + `math.max(0.0, width - 56)` bubble guard, `GlassBadge` Inspector `LG` size propagation, `GlassTextField` default pill radius & field label contrast, and `renderedSizeOr` (`GlobalKey`) pointer hover alignment across `GlassButton`, `GlassActionButton`, and `GlassButtonGroup`.
4. **Focus, Keyboard Dismissal, Scroll & Responsive Stability**:
   - Fixed `GlassSelect` overlay `Shortcuts -> Actions -> Focus(autofocus: true)` ordering, mouse-open focus capture, and focus restoration to `_triggerFocusNode` on `Escape` / selection.
   - Added `Focus(autofocus: true)` inside `Shortcuts -> Actions` on `showGlassDialog` and `showGlassSheet`, constrained desktop modal bottom sheet `maxWidth` to `560.0`, wired dismissible state + restore on inline `GlassSheet` demo, and moved `GlassToastOverlay` desktop top inset below the header bar (`68px`, `18px` stack offset).
   - Fixed `390×844` narrow top bar height jump (`~56px -> 105px` across short vs long component names) by keeping narrow utility actions compact icons with `Expanded(FittedBox)` full title readability (`1.0x`) and fixed-height Row 2 (`2.0x`), added synchronous `LayoutBuilder` in `GalleryShell`, `GlobalKey` state preservation across `SlideToConfirm` `560px` breakpoint switch, stage scroll reset (`ValueKey`) per route, and expanded sidebar width (`236px` medium / `1180×760` macOS window).

---

## 2. Automated Verification & Pixel / Interaction Telemetry

- **Root package analyzer & unit/regression tests**:
  - `flutter analyze`: **0 issues**
  - `flutter test` (`test/frosted_glass_test.dart` + `test/quality_regression_test.dart`): **22/22 passed**, including:
    - Pixel `toByteData()` blur sampling for `GlassSurface(blurSigma: 16)`, `surfaceOpacity: 0.5`, and overlapping nested `GlassSurface`s
    - `GlassSelect` `Escape` dismissal, `ArrowDown` + `Enter`, focus restoration, and zero `Opacity` ancestor over popup `BackdropFilter`
    - `showGlassDialog` & `showGlassSheet` `Escape` dismissal and `<= 560px` desktop bottom sheet width
    - `GlassActionButton` split-droplet vs merged state, `GlassSegmentedTabs` label-mutation re-measurement, dark-disabled luminance bounds (`GlassTextField`, `GlassCheckbox`), `< 56px` `GlassSlider` clamp safety, and `GlassToastOverlay` `>= 68px` top-bar clearance.
- **Example gallery analyzer & widget tests**:
  - `cd example && flutter analyze`: **0 issues**
  - `cd example && flutter test` (`example/test/widget_test.dart`): **9/9 passed**, including full 16-component Light/Dark Preview & States walkthrough without `BackdropGroup`, `GlassSwitch → States` tap + `Space` toggle + locked disabled check, `390×844` narrow header height & body Y-offset consistency (`< 0.5px` diff across `GlassBadge`, `GlassSegmentedTabs`, `GlassSlideToConfirm` at `1.0x` and `2.0x`), and `GlassSlideToConfirm` state retention across the `560px` `Row`/`Column` resize breakpoint.
- **Web Chrome CDP metrics** ([web-metrics.json](docs/screenshots/quality-pass/web-metrics.json), [web-interactions.mp4](docs/screenshots/quality-pass/web-interactions.mp4)):
  - `GlassSwitch → States`: `initialHasOffLabel: true`, `mouseToggledToOn: true`, `mouseToggledBackToOff: true`
  - Overlays & `Escape`: `GlassSelect`, `GlassDialog`, `GlassSheet` (Bottom & Side) all `true`
  - Narrow `390×844` header stability: `Preview` top `y = 221` identically across `GlassSegmentedTabs` Dark (`221`), `GlassSegmentedTabs` Light Preview (`221`), `GlassSegmentedTabs` Light States (`221`), and `GlassBadge` Light Preview (`221`)
  - `requestAnimationFrame` interaction loop telemetry (Dark Mosaic with CDP screencast active, 236 frames captured):
    - `GlassSegmentedTabs` (`Week → Month → Year → Week → Day`): **58.5 FPS** (`152 frames / 2583 ms`, `avg 17.11 ms`, `p95 16.7 ms`, `2` frames >24 ms)
    - `GlassSlideToConfirm` (48% snap-back + 95% unlock + auto-reset): **40.5 FPS** (`136 frames / 3333 ms`, `avg 24.69 ms`, **`p95 16.8 ms`**, `5` transition frames >24 ms)
    - `GlassActionButton` (Publish Build morph & spinner cycle): **60.0 FPS** (`120 frames / 1983 ms`, `avg 16.67 ms`, `p95 16.8 ms`, `max 16.8 ms`, `0` frames >24 ms)

---

## 3. Per-Component Verification Matrix (All 16 Components)

All 16 components passed live Web Chrome (`1280×800` Light/Dark/Mosaic) Preview + States visual captures and widget matrix checks:

| # | Component | Reference Route | Key Fixes Verified | Primary Evidence |
|---|---|---|---|---|
| 1 | `GlassSurface` | `/docs/card` + `/docs/button` (closest) | Calibrated translucent tier alphas, specular/caustic rim, `surfaceOpacity`, moving marquee pills stage | [Light Preview](docs/screenshots/quality-pass/web-surface-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-surface-states-light.png) · [Dark](docs/screenshots/quality-pass/web-surface-dark.png) · [macOS Dark](docs/screenshots/quality-pass/macos-surface-dark.png) |
| 2 | `GlassCard` | `/docs/card` | Dual contact/ambient shadow, hover sheen, Overview mini-card blur without `BackdropGroup` | [Light Preview](docs/screenshots/quality-pass/web-card-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-card-states-light.png) |
| 3 | `GlassButton` | `/docs/button` | Real `GlassButton` variants in bottom bar (replacing opaque pills), `tint`/`foregroundColor`, exact hover alignment | [Light Preview](docs/screenshots/quality-pass/web-button-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-button-states-light.png) · [Dark](docs/screenshots/quality-pass/web-button-dark.png) |
| 4 | `GlassActionButton` | `/docs/action-button` | True split circular droplet (`idle`/`error`) merging into main pill (`busy`/`success`), single checkmark in States | [Light Preview](docs/screenshots/quality-pass/web-action-button-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-action-button-states-light.png) · [Dark](docs/screenshots/quality-pass/web-action-button-dark.png) |
| 5 | `GlassButtonGroup` | `/docs/button-group` | Inset (`3px` margin) rounded frosted selection pill + `0.52h` dividers, exact hover size | [Light Preview](docs/screenshots/quality-pass/web-button-group-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-button-group-states-light.png) · [Dark](docs/screenshots/quality-pass/web-button-group-dark.png) |
| 6 | `GlassSlideToConfirm` | Flagship exemplar (no direct ref route) | `_ReadoutPlate` legibility over Mosaic/Dark, `_actionStackKey` preserves state across `560px` resize | [Light Preview](docs/screenshots/quality-pass/web-slide-to-confirm-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-slide-to-confirm-states-light.png) · [Dark](docs/screenshots/quality-pass/web-slide-to-confirm-dark.png) · [macOS Dark](docs/screenshots/quality-pass/macos-slide-dark.png) |
| 7 | `GlassSegmentedTabs` | `/docs/tabs` | Travelling `+3px×1.5px` frosted lens (`useBackdropGroup: false`), resize & label-mutation re-measurement, `Flexible` narrow fit, readout plate | [Light Preview](docs/screenshots/quality-pass/web-segmented-tabs-preview-light.png) · [Narrow Dark](docs/screenshots/quality-pass/web-narrow-tabs-dark.png) · [Narrow Light](docs/screenshots/quality-pass/web-narrow-tabs-light.png) · [iOS Dark](docs/screenshots/quality-pass/ios-tabs-mosaic-dark.png) |
| 8 | `GlassSwitch` | `/docs/switch` | Crisp Light OFF track (`0x38000000`), oval white-to-glass lens thumb, interactive mouse/Space States toggles, zero `AnimatedPositioned` lag | [Light Preview](docs/screenshots/quality-pass/web-switch-preview-light.png) · [Neutral States](docs/screenshots/quality-pass/web-switch-states-neutral-light.png) · [Mosaic States](docs/screenshots/quality-pass/web-switch-states-light.png) · [macOS Dark States](docs/screenshots/quality-pass/macos-switch-states-dark.png) |
| 9 | `GlassCheckbox` | `/docs/checkbox` | Muted Dark Disabled well (`0x0DFFFFFF`), interactive States matrix callbacks | [Light Preview](docs/screenshots/quality-pass/web-checkbox-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-checkbox-states-light.png) |
| 10 | `GlassSelect` | `/docs/select` | `surfaceOpacity` fade retaining popup blur, `Shortcuts -> Actions -> Focus` `Escape` dismissal + focus restoration, enabled Overview mini-specimen | [Light Preview](docs/screenshots/quality-pass/web-select-preview-light.png) · [Open Menu](docs/screenshots/quality-pass/web-overlay-select-open-light.png) · [Light States](docs/screenshots/quality-pass/web-select-states-light.png) |
| 11 | `GlassTextField` | `/docs/input` | Muted Dark Disabled well (`0x59171717`), pill default radius, stateful States controller, high-contrast label ink | [Light Preview](docs/screenshots/quality-pass/web-text-field-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-text-field-states-light.png) · [Dark States](docs/screenshots/quality-pass/web-text-field-states-dark.png) |
| 12 | `GlassSlider` | `/docs/range-slider` | `36×22 -> 48×28` refracting capsule thumb, `width < 56` clamp guard, `_ReadoutPlate` header | [Light Preview](docs/screenshots/quality-pass/web-slider-preview-light.png) · [Dark](docs/screenshots/quality-pass/web-slider-dark.png) · [macOS Light](docs/screenshots/quality-pass/macos-slider-light.png) |
| 13 | `GlassBadge` | `/docs/badge` | Vivid `#EA580C` orange Overview & Demo badges using real `GlassBadge`, `LG` Inspector size fixed | [Light Preview](docs/screenshots/quality-pass/web-badge-preview-light.png) · [Light States](docs/screenshots/quality-pass/web-badge-states-light.png) · [Narrow Light](docs/screenshots/quality-pass/web-narrow-badge-light.png) |
| 14 | `GlassDialog` | `/docs/dialog` | Removed outer barrier `BackdropFilter` & `FadeTransition`, `Focus(autofocus: true)` `Escape` dismissal in Light & Dark | [Light Modal](docs/screenshots/quality-pass/web-overlay-dialog-modal-light.png) · [Dark Modal](docs/screenshots/quality-pass/web-dialog-modal-dark.png) · [Light States](docs/screenshots/quality-pass/web-dialog-states-light.png) |
| 15 | `GlassSheet` | `/docs/dialog` + `/docs/popover` (closest) | Desktop bottom sheet `<= 560px` constraint, `Escape` dismissal, dismissible/restorable inline sheet demo | [Light Bottom](docs/screenshots/quality-pass/web-overlay-sheet-bottom-light.png) · [Light Side](docs/screenshots/quality-pass/web-overlay-sheet-trailing-light.png) · [Light States](docs/screenshots/quality-pass/web-sheet-states-light.png) |
| 16 | `GlassToast` | `/docs/toast` | Positioned below header (`68px` top inset), `18px` stack offset, real `GlassToast` in Overview specimen, independent per-toast blur | [Light Stack](docs/screenshots/quality-pass/web-overlay-toast-stack-light.png) · [Light States](docs/screenshots/quality-pass/web-toast-states-light.png) · [Dark](docs/screenshots/quality-pass/web-toast-mosaic-dark.png) |

---

## 4. Remaining Unverified Items / Explicit Scope Boundaries

- **Platforms not built/run in this pass**: Android (emulator/device), Windows desktop, and Linux desktop were not compiled or executed here (this pass verified mac-mini unit/widget tests + Web Chrome + macOS desktop + iOS Simulator representative screens; six-platform parity is **not** inferred).
- **Platform interaction gaps not tested via automation**: Physical touch haptics, 120Hz ProMotion frame pacing on hardware iOS/macOS, native VoiceOver/TalkBack screen-reader announcements, and CJK IME composition in `GlassTextField`.
- **Rendering engine boundary**: `bilalgursen/liquid-glass` uses WebGL2 refractive dispersion shaders, whereas this package intentionally uses pure-Flutter `BackdropFilter` + specular/caustic rim painting without native shaders.
