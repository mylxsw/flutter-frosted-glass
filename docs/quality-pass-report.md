# Flutter Frosted Glass — Component Quality Pass Report

- **Branch**: `t3/component-quality-pass`
- **Baseline**: `98cbaa0f45f7f66cb0b41c12784354bec3d58009` (`main`)
- **Audit Input Absorbed**: `design/component-quality-audit` (`28954d4`, [audit report](https://github.com/mylxsw/flutter-frosted-glass/blob/28954d4ac033a598484f0ffa9fe60762c185befe/docs/component-quality-audit.md))
- **Reference Baseline**: `bilalgursen/liquid-glass` + `https://liquidglass.onemorethink.dev/docs`
- **Verified Runtime Environments (`mac-mini` only; Hostinger / CI excluded)**:
  - **Web Chrome (Foreground Window)**: Release bundle (`example/build/web` via `flutter build web --release`), visible foreground Google Chrome via CDP (`1280×800@2x` Light/Dark/Neutral/Mosaic/Aurora + `390×844@2x` Narrow + Screencast-OFF & Screencast-ON `requestAnimationFrame` FPS + MP4)
  - **macOS Desktop (Live Interactive Window)**: Debug app (`example/build/macos/Build/Products/Debug/frosted_glass_gallery.app` via `flutter build macos --debug`, `1180×760` Metal Impeller) driven interactively via macOS Accessibility + `CGEvent` drags/clicks ([macos-interactions.mp4](screenshots/quality-pass/macos-interactions.mp4), [macos-metrics.json](screenshots/quality-pass/macos-metrics.json))
  - **iOS Simulator (Mobile Representative)**: Debug build (`GUL-754 final acceptance`, iOS 26.5) via `agent-device` ([Overview](screenshots/quality-pass/ios-overview-mosaic-light.png), [Light Tabs](screenshots/quality-pass/ios-tabs-mosaic-light.png), [Dark Tabs](screenshots/quality-pass/ios-tabs-mosaic-dark.png))

---

## 1. Root Causes Identified & Fixed (Including Rejection Re-Check Items)

1. **`GlassToast` Unobstructed Placement, Expandable Pile & Timer Control (`lib/src/glass_toast.dart`)**:
   - *Previous defect*: Desktop `GlassToastOverlay` anchored top-center (`top: 68`) over component title/summary cards, collapsed back toasts (`18px` offset) with no expand/collapse/clear UI, hid `Dismiss` (`×`) when `actionLabel != null`, and lacked countdown pause while inspecting stacked notifications. Also an unwrapped `_buildHeaderBar` initially rendered Flutter's yellow fallback `Text` underline on Overlay.
   - *Fix*: Anchored wide (`>= 720px`) `GlassToastOverlay` to **bottom-right** (`right: 20, bottom: 20`, leaving top bar, component title/description card, `Preview | States | Code`, and center preview controls completely clear) and narrow (`< 720px`) to **bottom-center** (`bottom: 16`) via `LayoutBuilder`. Added frosted `ToastHead` bar (`Material(type: MaterialType.transparency)`) with `Show all (N)` / `Show less` / `Clear` buttons, `10px` expanded list spacing with individual horizontal swipe + independent `Dismiss` (`MergeSemantics`), countdown timer pause/resume while expanded or hovered (`GlassToastController.pause()` / `resume()`), `Visibility(visible: index == 0)` on collapsed back cards (avoiding `Opacity` over `BackdropFilter` and eliminating macOS back-card text ghosting), and `Escape` handling to collapse or dismiss. The follow-up moves keyboard focus into the overlay on card-body expansion so Escape reaches it, and restores the previous focus on collapse.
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
- **Previous Candidate Measurements (`mac-mini`, Visible Foreground Chrome Window)**:
  - **Foreground Screencast-OFF** (clean user experience, [web-metrics.json](screenshots/quality-pass/web-metrics.json)):
    - `GlassSegmentedTabs` (`Week → Month → Year → Week → Day`): **60.0 FPS** (`138 frames / 2283 ms`, `avg 16.67 ms`, `p95 16.8 ms`, `max 17.7 ms`, **0 frames > 24 ms**)
    - `GlassSlideToConfirm` (Static Mosaic; 48% snap-back + 95% confirm): **59.5 FPS** (`127 frames / 2117 ms`, `avg 16.80 ms`, `p95 17.4 ms`, `max 33.2 ms`, `1` frame > 24 ms during pointer/blur ramp)
    - `GlassSlideToConfirm` (Dynamic **Aurora** animated backdrop; 50% snap-back + 95% confirm): **60.0 FPS** (`117 frames / 1933 ms`, `avg 16.67 ms`, `p95 17.4 ms`, `max 17.6 ms`, **0 frames > 24 ms**)
  - **Foreground Screencast-ON** (separate `Page.startScreencast` 24fps recording into [web-interactions.mp4](screenshots/quality-pass/web-interactions.mp4), `164 frames` captured):
    - `GlassSlideToConfirm` (Mosaic): **60.0 FPS** (`114 frames / 1883 ms`, `avg 16.67 ms`, `p95 17.6 ms`, `max 17.7 ms`, **0 frames > 24 ms**)

---

## 3. Previous acceptance checks on mac-mini

- **Targeted Flutter checks** — 13/13 passed in `test/quality_regression_test.dart`. Targeted analysis of the implementation and regression test passed. The Toast test covers card-body expansion, Escape, and return to the previously focused widget. The Sheet test covers the rendered-height threshold and focus return. Earlier package, example and performance results belong to the previous pass.
- **Web Toast and Sheet** — In Chrome, mouse-clicking the card and activating `Show all` by keyboard each expanded the stack. Escape collapsed it in both cases. Tab → Space opened the bottom Sheet, a pointer drag closed it, and the next Space reopened the same Sheet. The recorded focus was `Open Bottom Sheet`. See [assertions](screenshots/quality-pass/web-gap-checks.json) and [card-body expansion](screenshots/quality-pass/web-toast-cardtap-expanded-light.png).
- **macOS SlideToConfirm** — Both Light Mosaic and Dark Aurora snapped back after a short drag. A long drag reached the live `Unplugged` label and green check in each environment, followed by Reset to `Slide to unplug`. See [Mosaic success](screenshots/quality-pass/macos-slide-mosaic-confirmed-light.png), [Mosaic reset](screenshots/quality-pass/macos-slide-mosaic-reset-light.png), [Aurora success](screenshots/quality-pass/macos-slide-aurora-confirmed-dark.png), and [Aurora reset](screenshots/quality-pass/macos-slide-aurora-reset-dark.png). The [recording](screenshots/quality-pass/macos-interactions.mp4) shows the sequences at about 00:03–00:08 and 00:10–00:15. The success assertions use the visible label and Released state.
- **macOS Toast** — Clicking the [card body](screenshots/quality-pass/macos-toast-cardtap-expanded-light.png) and pressing Escape collapsed the stack. In the keyboard run, Tab reached [Show all](screenshots/quality-pass/macos-gap-toast-show-all-focused.png), Space [expanded all three](screenshots/quality-pass/macos-gap-toast-keyboard-expanded.png), and Escape [collapsed the stack](screenshots/quality-pass/macos-gap-toast-keyboard-escape-collapsed.png).
- **macOS Sheet** — With the sidebar filtered to `sheet`, six Tabs from the filter reached [Open Bottom Sheet](screenshots/quality-pass/macos-gap-sheet-opener-focused.png). Space [opened it](screenshots/quality-pass/macos-gap-sheet-keyboard-open.png). A downward mouse drag closed it and the [focus ring returned to the opener](screenshots/quality-pass/macos-gap-sheet-drag-focus-returned.png). The next Space, without an intervening click or Tab, [reopened it](screenshots/quality-pass/macos-gap-sheet-space-reopened.png). See the [native assertions](screenshots/quality-pass/macos-metrics.json).
- **Web Select** — The inherited desktop keyboard-selection check did not pass. On the 390×844 Dark Aurora Preview retest, ArrowDown [highlighted Web CanvasKit](screenshots/quality-pass/web-select-keyboard-highlight-narrow-dark.png), Enter [committed it](screenshots/quality-pass/web-select-keyboard-committed-narrow-dark.png), and focus returned to Target Runtime.

## 4. Native rendering recheck

`GlassSurface` passed explicit sample bounds to Flutter's Gaussian blur. The macOS Impeller Release build left hard edges inside that surface. Changing just the sample-bounds option restored blur while keeping the same Metal backend, palette, foreground, corner radius and outer `ClipRRect`. The ordinary Gaussian filter can sample just outside the rounded shape. Its visible output is clipped to that shape. Web and the other platform entries retain the original filter configuration.

### A/B on mac-mini

The two Metal builds used Flutter 3.47.2 and the same 1180×760 window. For Mosaic, Reduced Motion was selected before entering Surface Preview so the pills and backdrop had the same positions. Aurora was animated with the same window and panel positions. The row below measures the largest Euclidean RGB difference between adjacent pixels. Pixel coordinates are in the window screenshot, including its title bar.

| Sample on fixed Mosaic | Before | After |
|---|---:|---:|
| Background inside the glass at y=432, x=610–812 | 115.13 | 4.24 |
| Background outside the glass at y=432, x=435–572 | 214.04 | 214.04 |
| Background below the glass at y=533, x=610–812 | 200.98 | 200.98 |
| Foreground heading at y=450, x=602–724 | 309.93 | 283.52 |

- [Mosaic before](screenshots/quality-pass/render-recheck/macos-mosaic-before.png) · [Mosaic after](screenshots/quality-pass/render-recheck/macos-mosaic-after.png) · [Aurora before, five frames](screenshots/quality-pass/render-recheck/macos-aurora-original-frames.jpg) · [Aurora after, five frames](screenshots/quality-pass/render-recheck/macos-aurora-clipped-frames.jpg)
- [Web fixed Mosaic](screenshots/quality-pass/render-recheck/web-mosaic-fixed.png) · [Web moving Aurora, five frames](screenshots/quality-pass/render-recheck/web-aurora-frames.jpg)
- The [original Metal run](screenshots/quality-pass/render-recheck/macos-log-original.txt) and the [corrected Metal run](screenshots/quality-pass/render-recheck/macos-log-clipped.txt) each logged 115 XR→BGRA8 blit errors during the same walkthrough. The [Skia control](screenshots/quality-pass/render-recheck/macos-log-skia.txt) blurred the backdrop and logged zero such errors. The controlled Metal comparison isolates the explicit sample-bounds path as the trigger for the sharp glass in this gallery. The remaining Metal warning does not track whether this surface successfully blurs. Its separate cause remains open.
- The final macOS Release build was reopened and reproduced the same Mosaic measurements. Its Dart AOT binary SHA-256 is `bb2b9b8dae298620f07f4ad45755a0358ac4656cdad5a61d4533099adc0fd6fd`.
- The targeted suite passed **14/14** with Android and macOS target variations for the Surface pixel assertion. It asserts the filter choice, inside blur, fade behavior, and equal stripe variance outside the clip. Targeted analysis passed. The rebuilt Web bundle and the served/tested bundle have the same JavaScript SHA-256, `3287fe5aa727e14c502c23f36211afabe9708623ae5e572c8c364e2f2271143c`.

## 5. Current candidate coverage by component

The grids use the row order below, left to right and top to bottom.

- **Web** — All 16 pages opened via Components, with fresh [1280×800 Light Mosaic Preview](screenshots/quality-pass/render-recheck/web-desktop-preview.jpg) and [States](screenshots/quality-pass/render-recheck/web-desktop-states.jpg) on the rebuilt bundle. The byte-identical bundle also has [390×844 Light Mosaic Preview](screenshots/quality-pass/web-matrix-narrow-mosaic-preview.jpg), [Dark Aurora Preview](screenshots/quality-pass/web-matrix-narrow-aurora-preview.jpg), and [Dark Aurora States](screenshots/quality-pass/web-matrix-narrow-aurora-states.jpg) captures from the preceding pass. Current [Overview Aurora](screenshots/quality-pass/render-recheck/web-overview-aurora.png) and [Inspector Mosaic](screenshots/quality-pass/render-recheck/web-inspector-mosaic.png) use the actual gallery.
- **macOS Release** — The current [390×844 Light Mosaic Preview grid](screenshots/quality-pass/render-recheck/macos-narrow-preview.jpg) contains all 16 real detail pages. Each page was selected in the desktop sidebar, then the live window was resized. The previous desktop grids remain pre-fix references for [Mosaic Preview](screenshots/quality-pass/macos-matrix-mosaic-preview.jpg), [Mosaic States](screenshots/quality-pass/macos-matrix-mosaic-states.jpg) and [Dark Aurora Preview](screenshots/quality-pass/macos-matrix-aurora-dark-preview.jpg). The current Release Mosaic/Aurora Surface comparison above and the native interaction checks below used the corrected filter.
- Each input claim below is based on a named runtime action. See [Web action data](screenshots/quality-pass/render-recheck/web-interaction-checks.json), [macOS action assertions](screenshots/quality-pass/render-recheck/macos-interaction-checks.txt), [macOS pointer/Overview/Inspector grid](screenshots/quality-pass/render-recheck/macos-native-more.jpg), and [macOS keyboard grid](screenshots/quality-pass/render-recheck/macos-native-keys.jpg).

| # | Component | Web operation | macOS Release operation | Open coverage |
|---|---|---|---|---|
| 1 | GlassSurface | Preview/States, actual Overview and Inspector, and pointer drag in Preview. Mosaic/Aurora frame checks | Preview and Overview, Inspector backdrop switches, moving pills and real pointer drag | Keyboard movement of draggable demo |
| 2 | GlassCard | Preview/States, hover and drag in Preview, and visible Overview specimen | Preview hover and pointer drag across moving pills | Keyboard activation of the Overview Card specimen |
| 3 | GlassButton | Click Play and use Space with Play focused | Pointer and keyboard Play, both produced Play activated notification | Every styled variant under both input methods |
| 4 | GlassActionButton | Mouse Publish reaches Published, keyboard activates the Publish control | Pointer Publish and keyboard Publish both reached Published | Retry/failed cycle in live Preview |
| 5 | GlassButtonGroup | Share selected by mouse, then ArrowLeft moved focus to Stack | Share by pointer, Tab into the group then ArrowRight | Narrow drag and vertical group keyboard path |
| 6 | GlassSlideToConfirm | Prior same-Web-build foreground Mosaic/Aurora pointer runs. Current Preview and States | Short drag snapped back, long drag reached Unplugged, Reset worked in Mosaic and Aurora. End key and narrow drag confirmed | Narrow keyboard and alternate-mode replay |
| 7 | GlassSegmentedTabs | Drag Week→Year, ArrowLeft→Month | ArrowRight moved Week→Month, drag moved Month→Year | Drag in narrow States |
| 8 | GlassSwitch | Pointer toggled checked state. Tab + Space changed it in Preview | Pointer and repeated Space toggled Preview | Gesture and keyboard on every States specimen |
| 9 | GlassCheckbox | Pointer and Tab + Space changed checked state in Preview | Pointer and repeated Space toggled Preview | Mixed-state cycling on both runtimes |
| 10 | GlassSelect | Desktop pointer open → ArrowDown → Enter committed Web CanvasKit and returned active focus. Space reopened, ArrowUp → Enter committed Impeller and returned active focus | Pointer open, arrow/Enter commit, then Space reopened the same trigger. Up/Enter returned the initial value | Native narrow overlay keyboard and viewport flip |
| 11 | GlassTextField | Pointer focus, type `review` into Workspace Alias | Tab to Workspace Alias, select and type `review` | IME composition |
| 12 | GlassSlider | Pointer drag changed Brightness 68→0. Tab into control and End set 100 | Drag changed 68→100. Tab, Home then Right changed value 0→5 | Keyboard steps in discrete States |
| 13 | GlassBadge | Inspector LG selected on desktop | Inspector LG selected on desktop | Pulse timing and Inspector changes on a narrow window |
| 14 | GlassDialog | Preview/States, earlier same-Web-build mouse open / Escape close | Narrow Preview. Tab/Space opened the modal, Escape closed it, and the next Space reopened it | Narrow modal keyboard path |
| 15 | GlassSheet | Side-panel pointer open / Escape and short bottom drag restored the same bounds. Earlier same-Web-build bottom keyboard → drag → reopen | Side panel pointer open, short drag retained it, long drag closed it. Short bottom drag returned to the same top. Bottom Tab/Space → drag close → next Space reopened | Web side drag gesture |
| 16 | GlassToast | Pointer click and Escape; single swipe retained two of three. Narrow Tab→Space→Escape passed | Real swipe removed one of three, narrow Tab→Space→Escape passed, wide keyboard path passed | Narrow individual swipe on both runtimes |

High-priority replay evidence on the corrected build:

- **Preview and Overview** — [Web Surface drag](screenshots/quality-pass/render-recheck/web-surface-drag.png), [Web Card drag](screenshots/quality-pass/render-recheck/web-card-drag.png), [Overview keyboard reached Component Directory](screenshots/quality-pass/render-recheck/web-overview-hero-key.png), [macOS Dialog keyboard open](screenshots/quality-pass/render-recheck/macos-dialog-key-open.png) and [focus after Escape](screenshots/quality-pass/render-recheck/macos-dialog-esc-focus.png).
- **Select desktop** — [Web assertions and console errors](screenshots/quality-pass/render-recheck/web-select-desktop.json), [highlight before commit](screenshots/quality-pass/render-recheck/web-select-highlight.png), [value and focus after commit](screenshots/quality-pass/render-recheck/web-select-focus.png), [macOS commit](screenshots/quality-pass/render-recheck/macos-select-commit.png).
- **Slide** — [Mosaic success](screenshots/quality-pass/render-recheck/macos-slide-mosaic-confirmed.png), [Mosaic Reset](screenshots/quality-pass/render-recheck/macos-slide-mosaic-reset.png), [Aurora success](screenshots/quality-pass/render-recheck/macos-slide-aurora-confirmed.png), [Aurora Reset](screenshots/quality-pass/render-recheck/macos-slide-aurora-reset.png), [End confirmed](screenshots/quality-pass/render-recheck/macos-slide-key-confirmed.png), [narrow drag confirmed](screenshots/quality-pass/render-recheck/macos-slide-narrow-confirmed.png).
- **Sheet** — [Side modal](screenshots/quality-pass/render-recheck/macos-sheet-trailing-open.png), [after Escape](screenshots/quality-pass/render-recheck/macos-sheet-trailing-escape.png), [after a short drag](screenshots/quality-pass/render-recheck/macos-sheet-short-drag.png), [focus returned after long drag](screenshots/quality-pass/render-recheck/macos-replay-sheet-drag-focus-returned.png), [next Space reopened](screenshots/quality-pass/render-recheck/macos-replay-sheet-space-reopened.png), [Web short drag rebound](screenshots/quality-pass/render-recheck/web-sheet-short-rebound.png), [macOS side drag dismissed](screenshots/quality-pass/render-recheck/macos-side-drag-dismissed.png).
- **Toast** — [Web swipe result](screenshots/quality-pass/render-recheck/web-toast-swipe.png), [macOS swipe result](screenshots/quality-pass/render-recheck/macos-toast-after-swipe.png), [Web narrow keyboard focus](screenshots/quality-pass/render-recheck/web-toast-narrow-focus.png), [Web narrow Escape result](screenshots/quality-pass/render-recheck/web-toast-narrow-escape.png), [macOS narrow keyboard focus](screenshots/quality-pass/render-recheck/macos-toast-narrow-focused.png), [macOS narrow Escape result](screenshots/quality-pass/render-recheck/macos-toast-narrow-escaped.png).
- **Slider and tabs** — [Web drag result](screenshots/quality-pass/render-recheck/web-slider-drag.png), [Web keyboard result](screenshots/quality-pass/render-recheck/web-slider-key.png), [macOS slider drag](screenshots/quality-pass/render-recheck/macos-slider-drag.png), [macOS tabs drag](screenshots/quality-pass/render-recheck/macos-tabs-drag.png).

## 6. Independent replay on mac-mini

Open this T3 thread's Browser panel at [loopback preview](http://localhost:8090/). The HTTP service serves the Release build from this worktree. A fresh Release rebuild produced the same `main.dart.js` SHA-256 as the served, tested bundle (`3287fe5aa727e14c502c23f36211afabe9708623ae5e572c8c364e2f2271143c`). It is bound to the mac-mini loopback interface. The Browser panel can display the forwarded local port.

To reproduce the exact source from the pushed commit in a separate checkout on mac-mini, use the full candidate SHA reported at handoff.

```bash
git worktree add --detach /tmp/frosted-glass-acceptance <candidate-sha>
cd /tmp/frosted-glass-acceptance/example
flutter build web --release
python3 -m http.server 8091 --bind 127.0.0.1 --directory build/web
```

Open `http://localhost:8091/` in Chrome on mac-mini or forward port 8091 through the T3 Browser panel. The worked examples use Inspector → Mosaic or Aurora, and the Light/Dark switch. Set the browser viewport to 390×844 for the narrow cases.

For native acceptance, use the foreground mac-mini desktop session and launch the app from this worktree. For a clean replay, run `flutter build macos --release` in the exact-SHA checkout's `example` directory first.

```bash
open example/build/macos/Build/Products/Release/frosted_glass_gallery.app
```

Use the sidebar to select Toast, Sheet or SlideToConfirm. Keep the pointer over the Toast stack while tabbing so its timers pause. For Sheet, use Tab to reach Open Bottom Sheet, press Space, drag the handle or top region past the threshold, then press Space again. For SlideToConfirm choose Mosaic and then Aurora via Inspector. Short-drag and release, long-drag and wait for Unplugged, then press Reset.

## 7. Scope still open

- Both runtimes cover all 16 Preview pages at 390×844. The unexecuted control paths are listed in the coverage table.
- The six platform entry points remain in the example. This pass ran Chrome and macOS on mac-mini. The earlier iOS simulator evidence is representative. Android, Windows, Linux, physical haptics, screen readers, 120Hz, and CJK IME still need runtime coverage.
