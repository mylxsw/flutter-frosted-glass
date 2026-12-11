# Flutter Frosted Glass — Component Quality Pass Report

- **Branch**: `t3/component-quality-pass`
- **Baseline**: `98cbaa0f45f7f66cb0b41c12784354bec3d58009` (`main`)
- **Audit Input Absorbed**: `design/component-quality-audit` (`28954d4`, thread `mcp:launch:6c1d8d5329fdb356501b5bca8e076f8c27ca7af962b72a3b3dc9f14b053e65aa`)
- **Reference Baseline**: `bilalgursen/liquid-glass` + `https://liquidglass.onemorethink.dev/docs`
- **Verified Runtime Environments (`mac-mini` only; Hostinger / CI excluded)**:
  - **Web Chrome (Foreground Window)**: Release bundle (`example/build/web` via `flutter build web --release`), visible foreground Google Chrome via CDP (`1280×800@2x` Light/Dark/Neutral/Mosaic/Aurora + `390×844@2x` Narrow + Screencast-OFF & Screencast-ON `requestAnimationFrame` FPS + MP4)
  - **macOS Desktop (Live Interactive Window)**: Debug app (`example/build/macos/Build/Products/Debug/frosted_glass_gallery.app` via `flutter build macos --debug`, `1180×760` Metal Impeller) driven interactively via macOS Accessibility + `CGEvent` drags/clicks ([macos-interactions.mp4](screenshots/quality-pass/macos-interactions.mp4), [macos-metrics.json](screenshots/quality-pass/macos-metrics.json))
  - **iOS Simulator (Mobile Representative)**: Debug build (`GUL-754 final acceptance`, iOS 26.5) via `agent-device` ([Overview](screenshots/quality-pass/ios-overview-mosaic-light.png), [Light Tabs](screenshots/quality-pass/ios-tabs-mosaic-light.png), [Dark Tabs](screenshots/quality-pass/ios-tabs-mosaic-dark.png))

---

## 1. Root Causes Identified & Fixed (Including Rejection Re-Check Items)

1. **`GlassToast` Unobstructed Placement, Expandable Pile & Timer Control (`lib/src/glass_toast.dart`)**:
   - *Previous defect*: Desktop `GlassToastOverlay` anchored top-center (`top: 68`) over component title/summary cards, collapsed back toasts (`18px` offset) with no expand/collapse/clear UI, hid `Dismiss` (`×`) when `actionLabel != null`, and lacked countdown pause while inspecting stacked notifications. Also an unwrapped `_buildHeaderBar` initially rendered Flutter's yellow fallback `Text` underline on Overlay.
   - *Fix*: Anchored wide (`>= 720px`) `GlassToastOverlay` to **bottom-right** (`right: 20, bottom: 20`, leaving top bar, component title/description card, `Preview | States | Code`, and center preview controls completely clear) and narrow (`< 720px`) to **bottom-center** (`bottom: 16`) via `LayoutBuilder`. Added frosted `ToastHead` bar (`Material(type: MaterialType.transparency)`) with `Show all (N)` / `Show less` / `Clear` buttons, `10px` expanded list spacing with individual horizontal swipe + independent `Dismiss` (`MergeSemantics`), countdown timer pause/resume while expanded or hovered (`GlassToastController.pause()` / `resume()`), `Visibility(visible: index == 0)` on collapsed back cards (avoiding `Opacity` over `BackdropFilter` and eliminating macOS back-card text ghosting), and `Escape` handling to collapse or dismiss.
   - *Reference parity*: Matches [`/docs/toast`](https://liquidglass.onemorethink.dev/docs/toast) pile-to-list interaction, `Show less` + `Clear` header actions, per-card dismiss, and timer pause.
2. **`GlassSlideToConfirm` Bounded Track Softening & Contrast (`lib/src/glass_slide_to_confirm.dart`)**:
   - *Previous defect*: Layer 1 (`_SlideTrackPainter`) filled a bare color with no `BackdropFilter`, letting sharp Mosaic tile borders and moving Aurora rays pass unsoftened through both Overview Hero and component Preview tracks.
   - *Fix*: Added `_MembraneCapsuleClipper` reusing `_buildMembraneCapsulePath(...)` around Layer 1 `BackdropFilter` (`sigma = theme.subtle.blurSigma.clamp(0, 12) * trackOpacity`, `TileMode.clamp`, disabled cleanly in `highContrast` and dissolved during ring collapse), independent of `_GlassThumb`'s Layer 5 `BackdropFilter` (`useBackdropGroup: false`), calibrated translucent frosted track fill (`0x42FFFFFF` Light / `0x22FFFFFF` Dark) + hairline rim (`softBorderColor`) + `dimLabelColor` (`0xFF45464D` Light / `0xFFA8AAB3` Dark), keeping foreground label/fill crisp and retaining `560px` breakpoint state via `_actionStackKey`.
   - *Reference route correction*: Reference site provides [`/docs/slide-to-confirm`](https://liquidglass.onemorethink.dev/docs/slide-to-confirm) directly (previous report incorrectly stated no direct route existed).
3. **`GlassSheet` Bottom Drag Threshold & Actual Rendered Extent (`lib/src/glass_sheet.dart`)**:
   - *Previous defect*: `showGlassSheet` set `maxHeight: mediaSize.height * 0.86`, so `_handleDragEnd` computed the 35% dismiss threshold against `688px` instead of the sheet's actual ~`160px` rendered height.
   - *Fix*: Measured actual rendered panel extent via `_panelKey` (`RenderBox.size.height` for bottom / `.width` for trailing), broadened the pill drag handle hit zone + title header drag recognizer on dismissible bottom sheets, and confirmed keyboard-focus restoration on modal dismissal.
4. **Core `BackdropFilter`, `BackdropGroup`, Material Alpha & Responsive Fixes (Carried & Re-verified)**:
   - Eliminated outer `Opacity`/`FadeTransition` isolation over `BackdropFilter` via `surfaceOpacity` on `GlassSurface`, `GlassDialog`, `GlassSheet`, and `GlassSelect`; removed mis-scoped `BackdropGroup` wrappers in `OverviewShowcase` and `_StateGrid`; fixed `GlassTextField`/`GlassCheckbox` Dark disabled luminance, `GlassSwitch` Light/Dark track/oval thumb and instant `_positionController`, `GlassActionButton` split-droplet morph, `GlassButtonGroup` inset pill, `GlassSegmentedTabs` label-mutation re-measurement, `GlassSlider` `< 56px` clamp, and `390×844` uniform narrow header height (`y = 221` across short/long component titles and `1.0x`/`2.0x` text scales).

---

## 2. Performance Investigation (Foreground Screencast-OFF vs Screencast-ON)

- **Why the prior pass (`52bebcab`) reported `583.3ms` max frame interval (`40.5 FPS`) on `GlassSlideToConfirm`**:
  - The prior script launched Chromium in **`--headless=new`** software/headless mode and simultaneously activated **`Page.startScreencast`** (24fps full-viewport JPEG frame readback + encoding on the main compositor loop) during the FPS measurement window.
- **Current Build Measurements (`mac-mini`, Visible Foreground Chrome Window)**:
  - **Foreground Screencast-OFF** (clean user experience, [web-metrics.json](screenshots/quality-pass/web-metrics.json)):
    - `GlassSegmentedTabs` (`Week → Month → Year → Week → Day`): **60.0 FPS** (`138 frames / 2283 ms`, `avg 16.67 ms`, `p95 16.8 ms`, `max 17.7 ms`, **0 frames > 24 ms**)
    - `GlassSlideToConfirm` (Static Mosaic; 48% snap-back + 95% confirm): **59.5 FPS** (`127 frames / 2117 ms`, `avg 16.80 ms`, `p95 17.4 ms`, `max 33.2 ms`, `1` frame > 24 ms during pointer/blur ramp)
    - `GlassSlideToConfirm` (Dynamic **Aurora** animated backdrop; 50% snap-back + 95% confirm): **60.0 FPS** (`117 frames / 1933 ms`, `avg 16.67 ms`, `p95 17.4 ms`, `max 17.6 ms`, **0 frames > 24 ms**)
  - **Foreground Screencast-ON** (separate `Page.startScreencast` 24fps recording into [web-interactions.mp4](screenshots/quality-pass/web-interactions.mp4), `164 frames` captured):
    - `GlassSlideToConfirm` (Mosaic): **60.0 FPS** (`114 frames / 1883 ms`, `avg 16.67 ms`, `p95 17.6 ms`, `max 17.7 ms`, **0 frames > 24 ms**)

---

## 3. Automated & Platform Verification Data

### A. Static Analysis & Unit / Regression / Widget Tests (`mac-mini`)
- `flutter analyze`: **0 issues**
- `flutter test` (`test/frosted_glass_test.dart` + `test/quality_regression_test.dart`): **25/25 passed**, including:
  - Pixel `toByteData()` blur sampling for `GlassSurface`, `surfaceOpacity: 0.5`, nested overlapping surfaces, and **`GlassSlideToConfirm blurs striped backdrop within track bounds`** (track blur variance < 20% of raw stripes; active track + thumb `BackdropFilter` layers = 2).
  - **`GlassToastOverlay anchors clear of header, expands all 3 cards, pauses timers, and supports dismiss/clear/Escape`** (`Show all (3)` pauses 2s timers past 3s, 3 independent dismiss buttons even with action button, non-overlapping expanded cards, `Clear`, narrow `390×844` bottom placement).
  - **`Bottom GlassSheet dismisses on drag past 35% of actual height and restores focus`** (rendered height < `260px` on `1280×800`, 55% downward drag dismisses modal and restores `FocusManager.instance.primaryFocus` to opener `GlassButton`).
- `cd example && flutter analyze && flutter test`: **0 issues**, **9/9 passed** (all 16 Preview/States workbenches Light & Dark, dynamic Aurora preset, `GlassSwitch` mouse + `Space` States toggle, `390×844` uniform header height at `1.0x`/`2.0x` text scale, `GlassSlideToConfirm` `560px` breakpoint state persistence).

### B. Web Chrome Live Interactive Assertions ([web-metrics.json](screenshots/quality-pass/web-metrics.json))
- `runtimeErrors`: `[]`
- `overlayChecks`: `selectOpenHasItem: true`, `selectDismissedOnEscape: true`, `dialogOpenHasTitle: true`, `dialogDismissedOnEscape: true`, `toastTitleClearOfStack: true`, `toastExpandedAll3Readable: true`, `toastExpandedDismissCount: 3`, `toastDismissedOneCount: 2`, `toastCollapsedToShowAll2: true`, `toastClearedAll: true`, `bottomSheetDismissedByDrag: true`, `sideSheetDismissedOnEscape: true`
- `narrowHeaderMetrics` (`390×844`): `Preview` tab top `y = 221` across `GlassSegmentedTabs` Preview (`221`), `GlassSegmentedTabs` States (`221`), and `GlassBadge` Preview (`221`).

### C. macOS Desktop Metal Impeller Live Interactive Assertions ([macos-metrics.json](screenshots/quality-pass/macos-metrics.json), [macos-interactions.mp4](screenshots/quality-pass/macos-interactions.mp4))
- `windowFrame`: `1180×760` (`x: 370, y: 175`, `axNodeCount: 35`, `macosMp4Created: true` at 51–60fps / 21.98s).
- `GlassSlideToConfirm`: `partialSnapBackStillIdle: true`, drag-past-threshold visually captured mid-transition in `"Unlocking"` spinner ([macos-slide-confirmed-light.png](screenshots/quality-pass/macos-slide-confirmed-light.png)) (`confirmed` AX poll at `850ms` preceded completion of the `1000ms` simulated confirm future), `resetToIdle: true`.
- `GlassToast`: `hasShowAll3: true`, `expanded1/2/3: true`, `dismissCountBefore: 3` -> `dismissCountAfter: 2`, `collapsedTo2: true`, `clearedAll: true`.
- `GlassSheet`: `opened: true`, `dismissedByDrag: true` (pointer drag downward past >35% of sheet height; macOS pointer click left AX window focus on `frosted_glass_gallery`, while keyboard focus restoration is covered by the Flutter regression test).

---

## 4. Per-Component Traceability Matrix (All 16 Components)

All 16 components were verified in Web Chrome (`1280×800` Light Mosaic Preview, Light Mosaic States, and Dark Mosaic Preview) plus shared shell coverage in Neutral, dynamic Aurora, `390×844` Narrow, Overlays, and targeted macOS / iOS scenarios.

| # | Component | Entry Points Tested | Reference Route | Themes / Backdrops / Sizes | Foreground, Edge & Interaction Checks | Traceable Evidence (`docs/screenshots/...` relative to `docs/`) |
|---|---|---|---|---|---|---|
| 1 | `GlassSurface` | Overview, Preview, States, Showcase chrome | `/docs/card` | Light & Dark; Neutral, Mosaic, Aurora; `1280×800` + `1180×760` | Calibrated tier alpha, crisp specular/caustic rim, moving marquee behind frost without clip/overflow; `surfaceOpacity` pixel test | [Web Light](screenshots/quality-pass/web-surface-preview-light.png) · [Light States](screenshots/quality-pass/web-surface-states-light.png) · [Dark](screenshots/quality-pass/web-surface-dark.png) · [macOS Light](screenshots/quality-pass/macos-surface-light.png) · [macOS Dark](screenshots/quality-pass/macos-surface-dark.png) |
| 2 | `GlassCard` | Overview Tile, Preview, States | `/docs/card` | Light & Dark Mosaic, Light/Dark Aurora; `1280×800` + `390×844` | Dual shadows, hover sheen, Overview grid local cell blur without `BackdropGroup` | [Web Light](screenshots/quality-pass/web-card-preview-light.png) · [Light States](screenshots/quality-pass/web-card-states-light.png) · [Dark](screenshots/quality-pass/web-card-dark.png) · [Aurora Overview](screenshots/quality-pass/web-aurora-overview-t0-light.png) |
| 3 | `GlassButton` | Preview, States, Top bar, Toast header, Overlays | `/docs/button` | Light & Dark Mosaic, Aurora, Narrow | Real frosted pills, high-contrast tint/foreground ink, hover alignment, keyboard `Enter`/`Space` focus restoration | [Web Light](screenshots/quality-pass/web-button-preview-light.png) · [Light States](screenshots/quality-pass/web-button-states-light.png) · [Dark](screenshots/quality-pass/web-button-dark.png) |
| 4 | `GlassActionButton` | Preview, States | `/docs/action-button` | Light & Dark Mosaic | Split circular droplet (`idle`/`error`) merging on `busy`/`success`, single States checkmark, publish cycle | [Web Light](screenshots/quality-pass/web-action-button-preview-light.png) · [Light States](screenshots/quality-pass/web-action-button-states-light.png) · [Dark](screenshots/quality-pass/web-action-button-dark.png) |
| 5 | `GlassButtonGroup` | Preview, States | `/docs/button-group` | Light & Dark Mosaic | Inset (`3px`) rounded frosted active pill + `0.52h` dividers, hover alignment, click switching | [Web Light](screenshots/quality-pass/web-button-group-preview-light.png) · [Light States](screenshots/quality-pass/web-button-group-states-light.png) · [Dark](screenshots/quality-pass/web-button-group-dark.png) |
| 6 | `GlassSlideToConfirm` | Overview Hero, Preview, States | `/docs/slide-to-confirm` | Light & Dark; Neutral, **Mosaic**, moving **Aurora**; Desktop + Narrow `390×844` + `560px` breakpoint | Bounded Layer-1 capsule `BackdropFilter` softens sharp Mosaic edges & Aurora beams across full track; drag snap-back + confirm + `Reset` verified on Web (`59.5–60.0 FPS`) & macOS Impeller; `End`/`Arrow` keyboard & `560px` state tests | [Web Mosaic](screenshots/quality-pass/web-slide-to-confirm-mosaic-light.png) · [Light States](screenshots/quality-pass/web-slide-to-confirm-states-light.png) · [Dark Preview](screenshots/quality-pass/web-slide-to-confirm-dark.png) · [Dark States](screenshots/quality-pass/web-slide-to-confirm-states-dark.png) · [Aurora Light](screenshots/quality-pass/web-aurora-slide-to-confirm-light.png) · [Aurora Dark](screenshots/quality-pass/web-aurora-slide-to-confirm-dark.png) · [Narrow](screenshots/quality-pass/web-narrow-slide-to-confirm-light.png) · [macOS Mosaic](screenshots/quality-pass/macos-slide-mosaic-light.png) · [macOS Confirming](screenshots/quality-pass/macos-slide-confirmed-light.png) · [macOS Aurora Dark](screenshots/quality-pass/macos-slide-aurora-dark.png) · [macOS MP4](screenshots/quality-pass/macos-interactions.mp4) |
| 7 | `GlassSegmentedTabs` | Preview, States, Top Nav Switch, Detail Tabs | `/docs/tabs` | Light & Dark; Neutral, Mosaic; `1280×800`, `390×844`, `1180×760`, iOS | Travelling frosted lens (`60.0 FPS` / 0 jank), dynamic label re-measurement, narrow `y = 221` fixed header stability across Light/Dark & Preview/States | [Web Light](screenshots/quality-pass/web-segmented-tabs-preview-light.png) · [Light States](screenshots/quality-pass/web-segmented-tabs-states-light.png) · [Dark](screenshots/quality-pass/web-segmented-tabs-dark.png) · [Narrow Light](screenshots/quality-pass/web-narrow-tabs-light.png) · [Narrow States](screenshots/quality-pass/web-narrow-tabs-states-light.png) · [Narrow Dark](screenshots/quality-pass/web-narrow-tabs-dark.png) · [iOS Dark](screenshots/quality-pass/ios-tabs-mosaic-dark.png) |
| 8 | `GlassSwitch` | Overview Tile, Preview, States | `/docs/switch` | Light & Dark; Neutral, Mosaic | Clear Light OFF contrast (`0x38000000`), oval white-to-glass lens, interactive States tap & `Space` toggle (`mouseToggledToOn` / `BackToOff`) | [Web Light](screenshots/quality-pass/web-switch-preview-light.png) · [Neutral States](screenshots/quality-pass/web-switch-states-neutral-light.png) · [Mosaic States](screenshots/quality-pass/web-switch-states-light.png) · [Dark](screenshots/quality-pass/web-switch-dark.png) · [Dark States](screenshots/quality-pass/web-switch-states-dark.png) · [macOS Dark States](screenshots/quality-pass/macos-switch-states-dark.png) |
| 9 | `GlassCheckbox` | Overview Tile, Preview, States | `/docs/checkbox` | Light & Dark Mosaic | Dark Disabled muted well (`0x0DFFFFFF`), interactive tristate toggles | [Web Light](screenshots/quality-pass/web-checkbox-preview-light.png) · [Light States](screenshots/quality-pass/web-checkbox-states-light.png) · [Dark](screenshots/quality-pass/web-checkbox-dark.png) |
| 10 | `GlassSelect` | Overview Tile, Preview, States, Inspector, Popup Overlay | `/docs/select` | Light & Dark Mosaic | `surfaceOpacity` popup blur retention, mouse/keyboard `ArrowDown`+`Enter`/`Escape` dismissal (`selectDismissedOnEscape: true`) & focus return | [Web Light](screenshots/quality-pass/web-select-preview-light.png) · [Open Menu](screenshots/quality-pass/web-overlay-select-open-light.png) · [Light States](screenshots/quality-pass/web-select-states-light.png) · [Dark](screenshots/quality-pass/web-select-dark.png) |
| 11 | `GlassTextField` | Sidebar search, Preview, States | `/docs/input` | Light & Dark Mosaic | Dark Disabled muted fill (`0x59171717`), pill radius, clear button & high-contrast ink | [Web Light](screenshots/quality-pass/web-text-field-preview-light.png) · [Light States](screenshots/quality-pass/web-text-field-states-light.png) · [Dark](screenshots/quality-pass/web-text-field-dark.png) · [Dark States](screenshots/quality-pass/web-text-field-states-dark.png) |
| 12 | `GlassSlider` | Preview, States | `/docs/range-slider` | Light & Dark Mosaic; `1280×800`, `1180×760` | Refracting `36×22 -> 48×28` thumb, `width < 56` clamp guard, horizontal drag scrubbing | [Web Light](screenshots/quality-pass/web-slider-preview-light.png) · [Light States](screenshots/quality-pass/web-slider-states-light.png) · [Dark](screenshots/quality-pass/web-slider-dark.png) · [macOS Light](screenshots/quality-pass/macos-slider-light.png) |
| 13 | `GlassBadge` | Overview Tile, Preview, States, Top Breadcrumb | `/docs/badge` | Light & Dark Mosaic; Desktop + Narrow `390×844` | Vivid orange `#EA580C` real `GlassBadge` pills, `LG` Inspector scale, `y = 221` narrow stability | [Web Light](screenshots/quality-pass/web-badge-preview-light.png) · [Light States](screenshots/quality-pass/web-badge-states-light.png) · [Dark](screenshots/quality-pass/web-badge-dark.png) · [Narrow Light](screenshots/quality-pass/web-narrow-badge-light.png) |
| 14 | `GlassDialog` | Preview, States, Modal Overlay | `/docs/dialog` | Light & Dark Mosaic | Outer barrier `BackdropFilter`/`FadeTransition` removed, `Escape` dismissal (`dialogDismissedOnEscape: true`), focus restoration | [Web Light](screenshots/quality-pass/web-dialog-preview-light.png) · [Light Modal](screenshots/quality-pass/web-overlay-dialog-modal-light.png) · [Dark Modal](screenshots/quality-pass/web-dialog-modal-dark.png) · [Light States](screenshots/quality-pass/web-dialog-states-light.png) · [Dark](screenshots/quality-pass/web-dialog-dark.png) |
| 15 | `GlassSheet` | Preview (inline + modal), States, Bottom & Trailing Overlays | `/docs/dialog` + `/docs/popover` | Light & Dark Mosaic; Desktop + macOS | `<= 560px` desktop bottom width, `_panelKey` 35% height threshold downward drag dismissal (`bottomSheetDismissedByDrag: true` on Web & macOS), side `Escape` dismissal, keyboard focus restoration verified in regression tests | [Web Light](screenshots/quality-pass/web-sheet-preview-light.png) · [Light Bottom](screenshots/quality-pass/web-overlay-sheet-bottom-light.png) · [Drag Dismissed](screenshots/quality-pass/web-overlay-sheet-drag-dismissed-light.png) · [Light Side](screenshots/quality-pass/web-overlay-sheet-trailing-light.png) · [Light States](screenshots/quality-pass/web-sheet-states-light.png) · [Dark](screenshots/quality-pass/web-sheet-dark.png) · [macOS Bottom Open](screenshots/quality-pass/macos-sheet-bottom-open-light.png) · [macOS Drag Dismissed](screenshots/quality-pass/macos-sheet-bottom-dismissed-light.png) |
| 16 | `GlassToast` | Overview Specimen, Preview, States, Stack Overlay | `/docs/toast` | Light & Dark; Mosaic + Aurora; Desktop + Narrow `390×844` + macOS | Unobstructed bottom-right desktop & bottom-center narrow stack, `Show all (3)` / `Show less` / `Clear`, all 3 cards expanded & readable, timer pause while open/hovered, independent `Dismiss` & swipe, `Escape` collapse/dismiss | [Web Light](screenshots/quality-pass/web-toast-preview-light.png) · [Collapsed Stack](screenshots/quality-pass/web-overlay-toast-stack-light.png) · [Expanded All 3](screenshots/quality-pass/web-overlay-toast-expanded-light.png) · [Light States](screenshots/quality-pass/web-toast-states-light.png) · [Dark Preview](screenshots/quality-pass/web-toast-dark.png) · [Dark Stack](screenshots/quality-pass/web-toast-mosaic-dark.png) · [Aurora Expanded Dark](screenshots/quality-pass/web-aurora-toast-expanded-dark.png) · [Narrow Stack](screenshots/quality-pass/web-narrow-toast-stack-light.png) · [Narrow Expanded](screenshots/quality-pass/web-narrow-toast-expanded-light.png) · [macOS Stack](screenshots/quality-pass/macos-toast-stack-light.png) · [macOS Expanded](screenshots/quality-pass/macos-toast-expanded-light.png) |

### Global Shell, Inspector & Dynamic Aurora Evidence
- **Web Desktop & Inspector**: [Neutral Overview](screenshots/quality-pass/web-overview-neutral-light.png) · [Mosaic Overview](screenshots/quality-pass/web-overview-mosaic-light.png) · [Component Directory](screenshots/quality-pass/web-overview-dir-mosaic-light.png) · [Inspector Open](screenshots/quality-pass/web-inspector-open-light.png) · [Web Interactions MP4](screenshots/quality-pass/web-interactions.mp4)
- **Dynamic Aurora Motion Samples**: [Aurora t0](screenshots/quality-pass/web-aurora-overview-t0-light.png) → [Aurora t1 (+1.2s)](screenshots/quality-pass/web-aurora-overview-t1-light.png) · [Aurora Overview Dark](screenshots/quality-pass/web-aurora-overview-dark.png)
- **Narrow `390×844` Shell**: [Narrow Overview Light](screenshots/quality-pass/web-narrow-overview-light.png) · [Narrow Overview Dark](screenshots/quality-pass/web-narrow-overview-dark.png)
- **macOS Desktop Overview & Inspector**: [macOS Neutral Overview](screenshots/quality-pass/macos-overview-light.png) · [macOS Mosaic Overview](screenshots/quality-pass/macos-overview-mosaic-light.png) · [macOS Inspector](screenshots/quality-pass/macos-inspector-light.png) · [macOS Interactions MP4](screenshots/quality-pass/macos-interactions.mp4)

---

## 5. Independent Re-Verification Commands & Entry Paths (`mac-mini`)

From worktree root (`/Users/mylxsw/.t3/worktrees/flutter-frosted-glass/t3-component-quality-pa-fbf4294a46147d93`):

1. **Package + Example Static & Widget Regression Suites**:
   ```bash
   flutter analyze && flutter test && (cd example && flutter analyze && flutter test)
   ```
2. **Accessible Web Preview Bundle (`example/build/web`)**:
   ```bash
   # Pre-built release bundle ready at example/build/web (rebuild if needed: cd example && flutter build web --release)
   python3 -m http.server 8090 --bind 127.0.0.1 --directory example/build/web
   # Open http://127.0.0.1:8090 in foreground Chrome
   ```
3. **Runnable macOS Desktop App (`frosted_glass_gallery.app`)**:
   ```bash
   # Pre-built app at example/build/macos/Build/Products/Debug/frosted_glass_gallery.app
   open example/build/macos/Build/Products/Debug/frosted_glass_gallery.app
   ```

---

## 6. Remaining Unverified Items / Explicit Scope Boundaries

- **Platforms not compiled/executed in this pass**: Android (emulator/device), Windows desktop, and Linux desktop (six-platform parity is **not** inferred).
- **Capabilities not verified via hardware automation**: Physical haptic feedback, 120Hz hardware ProMotion cadence, native VoiceOver / TalkBack announcements, and CJK IME composition in `GlassTextField`.
- **macOS AX timing nuances**: On `GlassSlideToConfirm`, automated AX polling (`850ms`) ran during the `1000ms` confirming animation (`macos-slide-confirmed-light.png` captures the live `"Unlocking"` spinner state before `"Unplugged"`), and pointer-click sheet opening did not establish prior keyboard focus before drag dismissal (keyboard focus restoration on drag >35% dismissal is covered by Flutter regression tests).
- **Rendering engine scope**: Uses pure-Flutter `BackdropFilter` + Canvas rim/specular painting rather than WebGL2 GLSL dispersion shaders (`bilalgursen/liquid-glass`).
