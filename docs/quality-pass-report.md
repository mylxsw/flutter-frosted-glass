# Flutter Frosted Glass — Component Quality Pass Report

- **Branch**: `t3/component-quality-pass`
- **Baseline**: `98cbaa0f45f7f66cb0b41c12784354bec3d58009` (`main`)
- **Audit Input Absorbed**: `design/component-quality-audit` (`28954d4`, [audit report](https://github.com/mylxsw/flutter-frosted-glass/blob/28954d4ac033a598484f0ffa9fe60762c185befe/docs/component-quality-audit.md))
- **Reference Baseline**: `bilalgursen/liquid-glass` + `https://liquidglass.onemorethink.dev/docs`
- **Historical Runtime Environments (`mac-mini` only; Hostinger / CI excluded)**:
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
   - *Fix*: Measured actual rendered panel extent via `_panelKey` (`RenderBox.size.height` for bottom / `.width` for trailing), broadened the pill drag handle hit zone + title header drag recognizer on dismissible bottom sheets, and confirmed keyboard-focus restoration on modal dismissal. Section 14 covers the later compact-size clamp and cancel fix.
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

The grids use the row order below, left to right and top to bottom. The [current macOS 390×844 Dark Aurora States grid](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/mac-dark-aurora-states.jpg) is from the section 14 Release. Earlier grids retain their original build attribution.

- **Web** — All 16 pages opened via Components, with fresh [1280×800 Light Mosaic Preview](screenshots/quality-pass/render-recheck/web-desktop-preview.jpg) and [States](screenshots/quality-pass/render-recheck/web-desktop-states.jpg) on the rebuilt bundle. The byte-identical bundle also has [390×844 Light Mosaic Preview](screenshots/quality-pass/web-matrix-narrow-mosaic-preview.jpg), [Dark Aurora Preview](screenshots/quality-pass/web-matrix-narrow-aurora-preview.jpg), and [Dark Aurora States](screenshots/quality-pass/web-matrix-narrow-aurora-states.jpg) captures from the preceding pass. Current [Overview Aurora](screenshots/quality-pass/render-recheck/web-overview-aurora.png) and [Inspector Mosaic](screenshots/quality-pass/render-recheck/web-inspector-mosaic.png) use the actual gallery.
- **macOS Release** — The current [390×844 Light Mosaic Preview grid](screenshots/quality-pass/render-recheck/macos-narrow-preview.jpg) contains all 16 real detail pages. Each page was selected in the desktop sidebar, then the live window was resized. The previous desktop grids remain pre-fix references for [Mosaic Preview](screenshots/quality-pass/macos-matrix-mosaic-preview.jpg), [Mosaic States](screenshots/quality-pass/macos-matrix-mosaic-states.jpg) and [Dark Aurora Preview](screenshots/quality-pass/macos-matrix-aurora-dark-preview.jpg). The current Release Mosaic/Aurora Surface comparison above and the native interaction checks below used the corrected filter.
- Each input claim below is based on a named runtime action. See [Web action data](screenshots/quality-pass/render-recheck/web-interaction-checks.json), [macOS action assertions](screenshots/quality-pass/render-recheck/macos-interaction-checks.txt), [macOS pointer/Overview/Inspector grid](screenshots/quality-pass/render-recheck/macos-native-more.jpg), and [macOS keyboard grid](screenshots/quality-pass/render-recheck/macos-native-keys.jpg).

| # | Component | Web operation | macOS Release operation | Open coverage |
|---|---|---|---|---|
| 1 | GlassSurface | Preview/States, actual Overview and Inspector, and pointer drag in Preview. Mosaic/Aurora frame checks | Preview and Overview, Inspector backdrop switches, moving pills and real pointer drag | Keyboard movement of draggable demo |
| 2 | GlassCard | Preview/States, hover and drag in Preview, and visible Overview specimen | Preview hover and pointer drag across moving pills | Keyboard activation of the Overview Card specimen |
| 3 | GlassButton | Click Play and use Space with Play focused | Pointer and keyboard Play, both produced Play activated notification | Every styled variant under both input methods |
| 4 | GlassActionButton | Preview Publish success and keyboard activation. At 390×844 with Live and Simulated Success off, Failed · Retry started a second publishing cycle (section 14) | Pointer Publish and keyboard Publish both reached Published | The States specimens use fixed display states. No backend publish occurs in the demo |
| 5 | GlassButtonGroup | Share selected by mouse, then ArrowLeft moved focus to Stack | Share by pointer, Tab into the group then ArrowRight | Narrow Preview keyboard selection, drag-out cancellation on both runtimes, and Web States focus traversal verified (sections 10–12) |
| 6 | GlassSlideToConfirm | Prior same-Web-build foreground Mosaic/Aurora pointer runs. Current Preview and States | Short drag snapped back, long drag reached Unplugged, Reset worked in Mosaic and Aurora. End key and narrow drag confirmed | Narrow Preview keyboard, live States Idle keyboard, and High Contrast pointer and keyboard confirmation verified on both runtimes (sections 10–12) |
| 7 | GlassSegmentedTabs | Current Release Preview at 1180×905 and 390×844 in Light/Dark × Neutral/Mosaic/Aurora. Light Mosaic drag and Left/Right, Dark Mosaic/Aurora States icons and input (section 13) | Same current Release matrix and input rechecks. Local Light Mosaic text/background samples improved at both sizes (section 13) | Disabled specimen is visual only. Earlier keyboard and drag evidence is identified by build in sections 11–12 |
| 8 | GlassSwitch | Preview pointer and Tab/Space. Narrow States Off→On by pointer, disabled Off stayed Off (section 14) | Preview pointer and Space. Narrow States Off→On by pointer (section 10) | Other enabled States input combinations |
| 9 | GlassCheckbox | Preview pointer and Tab/Space. Narrow States Mixed cycled dash→empty→check→dash by pointer (section 14) | Preview pointer and Space. Narrow States Mixed pointer cycle (section 10) | Keyboard activation of every enabled States specimen |
| 10 | GlassSelect | Desktop pointer open → ArrowDown → Enter committed Web CanvasKit and returned active focus. Space reopened, ArrowUp → Enter committed Impeller and returned active focus | Pointer open, arrow/Enter commit, then Space reopened the same trigger. Up/Enter returned the initial value | Other narrow viewport heights |
| 11 | GlassTextField | Pointer focus, type `review` into Workspace Alias | Tab to Workspace Alias, select and type `review` | IME composition |
| 12 | GlassSlider | Preview pointer and End. Narrow States Discrete 60→80→60 with Tab and arrows (section 14) | Preview drag and Home/Right. Narrow States Discrete 60→80→60 with Tab and arrows (section 10) | Disabled specimen is visual only |
| 13 | GlassBadge | Desktop LG. Narrow Preview Inspector applied Success, LG and Status Dot (section 14) | Desktop Inspector LG. Narrow States visual (section 14) | Pulse timing and native narrow Inspector input. The badge itself is passive |
| 14 | GlassDialog | Preview/States, earlier same-Web-build mouse open / Escape close | Narrow Preview. Tab/Space opened the modal, Escape closed it, and the next Space reopened it | Other modal entry points |
| 15 | GlassSheet | At 390×844 inline long drag and Restore, side and bottom short rebound, long close, first Space reopened, Escape closed (section 14) | Same 390×844 Release paths, including a captured held bottom drag (section 14) | Compact direct construction and pointer cancel covered by targeted widget tests. Compact extents are unavailable in the stock Preview |
| 16 | GlassToast | Pointer click and Escape; single swipe retained two of three. Narrow Tab→Space→Escape passed | Real swipe removed one of three, narrow Tab→Space→Escape passed, wide keyboard path passed | Additional swipe directions and screen reader input |

High-priority replay evidence on the corrected build:

- **Preview and Overview** — [Web Surface drag](screenshots/quality-pass/render-recheck/web-surface-drag.png), [Web Card drag](screenshots/quality-pass/render-recheck/web-card-drag.png), [Overview keyboard reached Component Directory](screenshots/quality-pass/render-recheck/web-overview-hero-key.png), [macOS Dialog keyboard open](screenshots/quality-pass/render-recheck/macos-dialog-key-open.png) and [focus after Escape](screenshots/quality-pass/render-recheck/macos-dialog-esc-focus.png).
- **Select desktop** — [Web assertions and console errors](screenshots/quality-pass/render-recheck/web-select-desktop.json), [highlight before commit](screenshots/quality-pass/render-recheck/web-select-highlight.png), [value and focus after commit](screenshots/quality-pass/render-recheck/web-select-focus.png), [macOS commit](screenshots/quality-pass/render-recheck/macos-select-commit.png).
- **Slide** — [Mosaic success](screenshots/quality-pass/render-recheck/macos-slide-mosaic-confirmed.png), [Mosaic Reset](screenshots/quality-pass/render-recheck/macos-slide-mosaic-reset.png), [Aurora success](screenshots/quality-pass/render-recheck/macos-slide-aurora-confirmed.png), [Aurora Reset](screenshots/quality-pass/render-recheck/macos-slide-aurora-reset.png), [End confirmed](screenshots/quality-pass/render-recheck/macos-slide-key-confirmed.png), [narrow drag confirmed](screenshots/quality-pass/render-recheck/macos-slide-narrow-confirmed.png).
- **Sheet** — [Side modal](screenshots/quality-pass/render-recheck/macos-sheet-trailing-open.png), [after Escape](screenshots/quality-pass/render-recheck/macos-sheet-trailing-escape.png), [after a short drag](screenshots/quality-pass/render-recheck/macos-sheet-short-drag.png), [focus returned after long drag](screenshots/quality-pass/render-recheck/macos-replay-sheet-drag-focus-returned.png), [next Space reopened](screenshots/quality-pass/render-recheck/macos-replay-sheet-space-reopened.png), [Web short drag rebound](screenshots/quality-pass/render-recheck/web-sheet-short-rebound.png), [macOS side drag dismissed](screenshots/quality-pass/render-recheck/macos-side-drag-dismissed.png).
- **Toast** — [Web swipe result](screenshots/quality-pass/render-recheck/web-toast-swipe.png), [macOS swipe result](screenshots/quality-pass/render-recheck/macos-toast-after-swipe.png), [Web narrow keyboard focus](screenshots/quality-pass/render-recheck/web-toast-narrow-focus.png), [Web narrow Escape result](screenshots/quality-pass/render-recheck/web-toast-narrow-escape.png), [macOS narrow keyboard focus](screenshots/quality-pass/render-recheck/macos-toast-narrow-focused.png), [macOS narrow Escape result](screenshots/quality-pass/render-recheck/macos-toast-narrow-escaped.png).
- **Slider and tabs** — [Web drag result](screenshots/quality-pass/render-recheck/web-slider-drag.png), [Web keyboard result](screenshots/quality-pass/render-recheck/web-slider-key.png), [macOS slider drag](screenshots/quality-pass/render-recheck/macos-slider-drag.png), [macOS tabs drag](screenshots/quality-pass/render-recheck/macos-tabs-drag.png).

## 6. Runtime-only follow-up for `f4f9b9d`

**Tested application source:** `f4f9b9d973cd0b5dde907e164cd9395224fcb1b9`. This follow-up changes the report and evidence files. It uses the same application binaries as the tested source.

- **Web `main.dart.js` SHA-256:** `3287fe5aa727e14c502c23f36211afabe9708623ae5e572c8c364e2f2271143c`. The loopback bundle and the file fetched from Hostinger through the private forwarding endpoint had this hash.
- **macOS Release Dart AOT SHA-256:** `bb2b9b8dae298620f07f4ad45755a0358ac4656cdad5a61d4533099adc0fd6fd`. The corrected Release app ran in the signed-in mac-mini foreground session. This follow-up reused both builds and performed runtime verification on mac-mini. The Hostinger action was a read-only HTTP fetch.
- **Runtime input** — Chrome used a sequenced pointer event stream delivered to the gallery and real browser keyboard actions. The native app used macOS mouse and keyboard events with accessibility-tree and focus-ring checks.

### Follow-up assertions

| Scenario | Observed result | Evidence |
|---|---|---|
| Web side Sheet, 1280×800 | Short drag moved the panel edge from x=920 to x=960 while held, then it returned to x=920. After the long drag the panel disappeared, `Open Side Sheet` was active, and the next Space reopened it. | [Held](screenshots/quality-pass/runtime-coverage/web-side-short-held.png), [settled](screenshots/quality-pass/runtime-coverage/web-side-short-settled.png), [focus returned](screenshots/quality-pass/runtime-coverage/web-side-returned-focus.png), [assertions](screenshots/quality-pass/runtime-coverage/web-assertions.json) |
| Web Toast, 390×844 | Swiped away `3. Stack ready`. The other two remained. Escape collapsed them, Tab reached `Show all (2)`, and Space reopened those two. | [Three](screenshots/quality-pass/runtime-coverage/web-toast-three.png), [two](screenshots/quality-pass/runtime-coverage/web-toast-two.png), [collapsed](screenshots/quality-pass/runtime-coverage/web-toast-esc.png), [focused button and assertions](screenshots/quality-pass/runtime-coverage/web-assertions.json) |
| macOS Toast, 390×844 | Same three-to-two swipe. Escape collapsed the surviving two. The next Tab reached `Show all (2)`, and Space reopened those two. | [Three](screenshots/quality-pass/runtime-coverage/macos-toast-narrow-three.png), [two](screenshots/quality-pass/runtime-coverage/macos-toast-narrow-two.png), [collapsed](screenshots/quality-pass/runtime-coverage/macos-toast-narrow-escaped.png), [Tab focus](screenshots/quality-pass/runtime-coverage/macos-toast-focus-focus.png), [reopened](screenshots/quality-pass/runtime-coverage/macos-toast-narrow-reopened-two.png) |
| macOS Select, 390×820 | The enabled error-state trigger is low enough to exercise reverse placement. The popup opened above it. ArrowDown → Enter committed `Option B`; Space reopened. Escape closed the popup, and another Space reopened the same trigger again. | [Upward popup](screenshots/quality-pass/runtime-coverage/macos-select-reverse-open.png), [committed value](screenshots/quality-pass/runtime-coverage/macos-select-reverse-committed.png), [Escape](screenshots/quality-pass/runtime-coverage/macos-select-reverse-escaped.png), [assertions](screenshots/quality-pass/runtime-coverage/macos-assertions.txt) |
| macOS Dialog, 390×844 | Tab reached `Launch Modal Dialog`, Space opened it, Escape closed it, and the next Space reopened it from the same control. | [Tab focus](screenshots/quality-pass/runtime-coverage/macos-dialog-focus-focus.png), [opened](screenshots/quality-pass/runtime-coverage/macos-dialog-narrow-open.png), [Escape](screenshots/quality-pass/runtime-coverage/macos-dialog-narrow-escaped.png), [reopened](screenshots/quality-pass/runtime-coverage/macos-dialog-narrow-reopened.png) |

### macOS Release visual matrix

The desktop grids were captured in the same Release session at 1180×920. Each contains the 16 actual pages in the order below. Directory images contain successive scroll positions in their real layout. The screenshots linked here are the corrected Release view. Earlier links in this report document historical runs.

| Appearance | Overview hero | Directory | Preview | States |
|---|---|---|---|---|
| Light Mosaic | [Hero](screenshots/quality-pass/runtime-coverage/macos-light-mosaic-overview.png) | [Cards](screenshots/quality-pass/runtime-coverage/macos-light-mosaic-directory.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-light-mosaic-preview.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-light-mosaic-states.jpg) |
| Dark Mosaic | [Hero](screenshots/quality-pass/runtime-coverage/macos-dark-mosaic-overview.png) | [Cards](screenshots/quality-pass/runtime-coverage/macos-dark-mosaic-directory.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-dark-mosaic-preview.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-dark-mosaic-states.jpg) |
| Light Aurora | [Hero](screenshots/quality-pass/runtime-coverage/macos-light-aurora-overview.png) | [Cards](screenshots/quality-pass/runtime-coverage/macos-light-aurora-directory.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-light-aurora-preview.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-light-aurora-states.jpg) |
| Dark Aurora | [Hero](screenshots/quality-pass/runtime-coverage/macos-dark-aurora-overview.png) | [Cards](screenshots/quality-pass/runtime-coverage/macos-dark-aurora-directory.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-dark-aurora-preview.jpg) | [16 pages](screenshots/quality-pass/runtime-coverage/macos-dark-aurora-states.jpg) |

The row number maps to the corresponding tile in each Preview/States grid. In the Directory, use the card name. The Overview column refers to the hero section above the directory. The Overlay column refers to a floating presentation of that specimen. N/A marks a path absent from the example.

| # | Component | Overview hero | Directory specimen | Preview / States foreground and edges | Overlay evidence |
|---|---|---|---|---|---|
| 1 | GlassSurface | Hero heading panel | Frosted Pane label stays clear over softened color pills | Pane blurs inside rounded edge. The zero-blur specimen provides the visible comparison | N/A as a standalone popup |
| 2 | GlassCard | N/A | Temperature and weather text over softened pills | Card text remains distinct from moving color pills. Selected rim stays inside shape | N/A |
| 3 | GlassButton | N/A | Play icon and label | Pill outlines, enabled foreground and muted disabled state | Present as Select, Dialog, Sheet and Toast actions in the corresponding overlay captures |
| 4 | GlassActionButton | N/A | Deploy and separate arrow | Idle/working/success/error labels stay legible at changing pill widths | N/A |
| 5 | GlassButtonGroup | N/A | Three icon segments | Active lens follows segmented rim; icon and dividers remain distinct | N/A |
| 6 | GlassSlideToConfirm | Slide to explore track | Slide to unplug | Track edge remains separate from the sharp label, icon and thumb; States shows the confirming and confirmed shapes | N/A |
| 7 | GlassSegmentedTabs | N/A | Day/Week/Month | Selected lens and unselected Preview labels checked on the current build in section 13 | N/A |
| 8 | GlassSwitch | N/A | Notifications | Track and thumb remain distinct, including muted disabled states | Inspector switches are controls in the Inspector panel |
| 9 | GlassCheckbox | N/A | Remember device | Check mark, mixed line and disabled border can be distinguished | N/A |
| 10 | GlassSelect | N/A | Express and chevron | Selection text and error outline are distinct from the background | [Upward popup](screenshots/quality-pass/runtime-coverage/macos-select-reverse-open.png) with legible options and rounded bounds |
| 11 | GlassTextField | N/A | Alias/email placeholder | Text and trailing icons stay within the pill. Error and disabled edges remain distinct | Sidebar filter is shell UI; no floating field specimen |
| 12 | GlassSlider | N/A | Track, fill and thumb | Rounded thumb and track endpoints are distinguishable; disabled sample muted | N/A |
| 13 | GlassBadge | N/A | New and v0.1 | Labels and outlines remain contained in compact pills | N/A |
| 14 | GlassDialog | N/A | Rename Board launcher | Inline dialog title and actions stay legible inside rounded pane | [Narrow modal](screenshots/quality-pass/runtime-coverage/macos-dialog-narrow-open.png) |
| 15 | GlassSheet | N/A | Trailing & Bottom launcher | Handle, panel rim and heading are distinguishable | [Side sheet](screenshots/quality-pass/render-recheck/macos-sheet-trailing-open.png) and [bottom sheet](screenshots/quality-pass/render-recheck/macos-replay-sheet-space-reopened.png), from the previous corrected Release pass |
| 16 | GlassToast | N/A | Event created specimen | Status icon, message and rounded card edge stay visible | [Narrow expanded stack after swipe](screenshots/quality-pass/runtime-coverage/macos-toast-narrow-two.png) |

**Metal diagnostics.** The prior comparison recorded the XR→BGRA8 warning independently of successful glass sampling. This follow-up did not produce a user-visible issue tied to that log and did not change the renderer.

## 7. Independent replay on mac-mini

The private Tailscale URL now serves the follow-up in section 9. The earlier bundle in section 6 remains available at `http://localhost:8090/` in the mac-mini T3 Browser panel.

To reproduce the exact source from the pushed commit in a separate checkout on mac-mini, use the tested application SHA from section 6.

```bash
git worktree add --detach /tmp/frosted-glass-acceptance f4f9b9d973cd0b5dde907e164cd9395224fcb1b9
cd /tmp/frosted-glass-acceptance/example
flutter build web --release
python3 -m http.server 8091 --bind 127.0.0.1 --directory build/web
```

Open `http://localhost:8091/` in Chrome on mac-mini or forward port 8091 through the T3 Browser panel. The worked examples use Inspector → Mosaic or Aurora, and the Light/Dark switch. Set the browser viewport to 390×844 for the narrow cases.

For native acceptance, open this repository’s T3 worktree on the linked mac-mini environment and run the command below in its terminal while signed in to the mac-mini graphical desktop. The app opens on that desktop for keyboard and mouse operation. See section 9 for the current Screen Sharing endpoint and its authentication requirement. For a clean replay, run `flutter build macos --release` in the exact-SHA checkout's `example` directory first.

```bash
open example/build/macos/Build/Products/Release/frosted_glass_gallery.app
```

Use the sidebar to select Toast, Sheet or SlideToConfirm. Keep the pointer over the Toast stack while tabbing so its timers pause. For Sheet, use Tab to reach Open Bottom Sheet, press Space, drag the handle or top region past the threshold, then press Space again. For SlideToConfirm choose Mosaic and then Aurora via Inspector. Short-drag and release, long-drag and wait for Unplugged, then press Reset.

## 8. Scope still open

- Both runtimes cover all 16 Preview pages at 390×844. The unexecuted control paths are listed in the coverage table.
- The six platform entry points remain in the example. This pass ran Chrome and macOS on mac-mini. The earlier iOS simulator evidence is representative. Android, Windows, Linux, physical haptics, screen readers, 120Hz, and CJK IME still need runtime coverage.

## 9. Side Sheet focus after a mouse-opened route

The application code tested in this follow-up is `e74d35155a078b4106fbea1aeae419afd7b7d21d`. The previous comparisons and visual grids refer to the historical application SHAs identified in their sections. The updated Web bundle SHA-256 is `2c8e59e9faa2bbbc5e1e182ed4657703724fa5076111458c6315b6735ebb29b9`. The updated macOS Release AOT SHA-256 is `3555fc0c411a7bab0a9a2bc9a177edc533696d0b755aec77761dc2692b6239d7`.

In a fresh Chrome gallery at Light, Studio Neutral and 1×, we typed `GlassSheet` in the sidebar, clicked the matching page, then clicked `Open Side Sheet` without tabbing. The comparison route used Tab to reach `Open Side Sheet` and Space to open it. The left handle center was x=927 at 1265×800 and x=942 at 1280×800. We dragged right 260 CSS pixels, waited for the exit transition, then pressed Space once. Chrome DevTools Protocol drove real browser mouse press/move/release and keyboard events.

| Path, at both viewport widths | Focus before drag | Focus after drag closed the sheet | Next Space |
|---|---|---|---|
| Previous bundle, mouse, Flutter accessibility off | Side Sheet route | Gallery route focus, outside the opener | Sheet stayed closed |
| Previous bundle, keyboard, accessibility off | Side Sheet route | `Open Side Sheet` | Reopened |
| Previous bundle, mouse, Flutter accessibility on | Side Sheet route | `Open Side Sheet` | Reopened |
| Updated bundle, mouse, accessibility off or on | Side Sheet route | `Open Side Sheet` | Reopened |
| Updated bundle, keyboard, accessibility off or on | Side Sheet route | `Open Side Sheet` | Reopened |

The previous review had Flutter accessibility enabled. The browser clicked a focusable semantics element, which established opener focus before the dialog pushed its own route. The plain canvas click skipped that step. `GlassButton` now requests focus for a mouse tap before invoking the callback, so Flutter's normal route focus history includes the clicked opener. Touch and keyboard activation still use their existing paths.

- **Stock Release evidence:** [original, accessibility off](screenshots/quality-pass/side-sheet-focus/before-plain.json), [original, accessibility on](screenshots/quality-pass/side-sheet-focus/before.json), [updated, accessibility off](screenshots/quality-pass/side-sheet-focus/after-plain.json), [updated, accessibility on](screenshots/quality-pass/side-sheet-focus/after.json).
- **Screens after pressing Space** (original left, updated right): [1265 mouse](screenshots/quality-pass/side-sheet-focus/1265-mouse-space.jpg), [1265 keyboard](screenshots/quality-pass/side-sheet-focus/1265-keyboard-space.jpg), [1280 mouse](screenshots/quality-pass/side-sheet-focus/1280-mouse-space.jpg), [1280 keyboard](screenshots/quality-pass/side-sheet-focus/1280-keyboard-space.jpg).
- **Flutter focus traces:** Without browser accessibility, DOM focus remains on the Flutter view. A separate instrumented build recorded Flutter's logical focus. The probe compares mouse focus registration disabled and enabled. With registration disabled, dragging away the mouse-opened sheet returned focus to the Gallery route scope. With registration enabled, `Open Side Sheet` gained focus before the modal push and regained it at pop. In the keyboard run the opener was focused in both cases. [Registration disabled](screenshots/quality-pass/side-sheet-focus/probe-old.json) · [Registration enabled](screenshots/quality-pass/side-sheet-focus/probe-new.json).
- **Targeted regression:** A focused text input, mouse click on a separate Sheet opener, drag past the dismiss threshold, opener focus assertion, then Space reopen. This failed before the change and passed afterward. The targeted regression file passed 15/15 and targeted analysis was clean on mac-mini.

The [private Web preview](http://mac-mini.tailaaa6be.ts.net:18090/) now serves this updated bundle. A read-only fetch from Hostinger returned the updated SHA-256. Port 8090 on mac-mini still serves the historical bundle used in section 6.

The updated macOS app is open on the mac-mini console. The existing Screen Sharing endpoint at `vnc://mac-mini.tailaaa6be.ts.net:5900` responded to the RFB handshake and advertised authenticated security modes. Open it with macOS Screen Sharing on an authorized tailnet Mac and use an already-authorized mac-mini account or session. No authentication was attempted during this check. No preauthenticated remote GUI channel for OpenBot was verified.

## 10. Native Release input recheck

The mac-mini foreground runs used application source `e74d35155a078b4106fbea1aeae419afd7b7d21d`. The tested app's AOT SHA-256 was `3555fc0c411a7bab0a9a2bc9a177edc533696d0b755aec77761dc2692b6239d7`. This follow-up reuses the existing Release and adds runtime evidence. Native mouse and keyboard events went through the macOS window.

| Desktop path | Result |
|---|---|
| Side Sheet, 1180×760 | Focused the sidebar search and typed `glasssheet`. Clicked **Open Side Sheet**, then dragged its left handle 205 px right. The sheet closed, the opener showed a blue focus ring, and the first Space reopened it. [Four frames](screenshots/quality-pass/native-button-recheck/sheet.jpg) |
| Dialog | Started in the sidebar search and clicked **Launch Modal Dialog**. Esc dismissed the dialog and left a visible focus ring on its launcher. The first Space reopened the dialog. [Four frames](screenshots/quality-pass/native-button-recheck/dialog.jpg) |
| GlassButton | Tab reached **Play** and showed its focus ring. Space produced **Play activated**. [Before and after](screenshots/quality-pass/native-button-recheck/button.jpg) |

| 390×844 native path | Result |
|---|---|
| Button Group Preview and States | With Inspector set to **Vertical Axis**, focus was on Stack. Down moved to Share and Space selected it. Up and Enter selected Stack. In States, Down moved focus from Light to Dark. Space left the original selection in place, as the States sample uses fixed selections. [Frames](screenshots/quality-pass/native-button-recheck/group.jpg) |
| Slide to Confirm Preview | Tab focused the Bare control. Right moved the thumb, Home returned it to the start, and End reached **Unplugged**. Reset restored **Slide to unplug**. In **Trailing Fill + Async**, Tab and Enter showed **Unlocking**, then **Unplugged**; Reset restored **Slide to release**. [Bare](screenshots/quality-pass/native-button-recheck/slide-preview.jpg), [Async](screenshots/quality-pass/native-button-recheck/slide-alternate.jpg) |
| Slide to Confirm States | The live Idle specimen took Tab, Right, Home and End and displayed **Confirmed ✓**. The pre-set Confirming and Confirmed specimens show their respective states on entry. Disabled is noninteractive. The enabled High Contrast specimen was outside this run. [Frames](screenshots/quality-pass/native-button-recheck/slide-states.jpg) |
| Segmented Tabs States | Drag changed Preview→Specs and Motion→Code. Left returned to Preview and Motion respectively. Clicking the disabled State segment left Locked selected. Motion was truncated on this historical build. See section 11 for the corrected specimen. [Frames](screenshots/quality-pass/native-button-recheck/tabs.jpg) |
| Switch, Checkbox and Slider States | Click toggled Off→On. The Mixed checkbox cycled dash→empty→checked→dash. Tab, Right and Left changed the Discrete slider 60→80→60. Disabled samples are excluded from activation coverage. [Frames](screenshots/quality-pass/native-button-recheck/toggles.jpg) |

The [native assertion log](screenshots/quality-pass/native-button-recheck/native-assertions.txt) records the observed route, focus and confirmation results. No input failure reproduced in these paths. The mac-mini Screen Sharing access described in section 9 was left as configured.

## 11. Narrow icon tab labels and live interactions

Application source `ba9b735c2b4890b409423b75e7dae5a50fca535e` was built on mac-mini. The Release Web `main.dart.js` SHA-256 is `c9ea3db9813087f70948b6695503d74278bce359e67a7efc6082cefbf8a5bbed` and the macOS Release AOT SHA-256 is `44092b6d27e5d97bc72bd3403bfae547a8fef0f9f8ccc16c180866bb8cbcdfd6`. Earlier sections retain their original build attribution.

At 390×844, the States card and track insets limit the horizontal space available to the three tabs. The row gives each segment the same maximum width. The default medium padding, icon and gap left the label only 41.3 logical pixels in the targeted widget test. The icon specimen now uses the existing small size, which reduces horizontal padding by 4 px per side and changes the label size from 13.5 to 12.5. The component's selection, animation and input code are unchanged. The targeted 390×844 width-budget test failed on the old specimen and passed on the updated specimen. The release frames below verify the rendered text with the actual platform fonts.

| 390×844 path | Observed result | Frames |
|---|---|---|
| Segmented Tabs States, Web and macOS Release | Frost, Motion and Code and their icons are fully visible. Drag from Motion to Code moves the selection lens. Left returns the focus and selection lens to Motion, which still fits with its focus ring. | [Web](screenshots/quality-pass/narrow-icon-tabs/web-tabs.jpg), [macOS](screenshots/quality-pass/narrow-icon-tabs/native-tabs.jpg) |
| Segmented Tabs States, Web, two segments | Drag selects Specs. The Left arrow returns to Preview. The disabled Locked/State example has no interaction. | [Web](screenshots/quality-pass/narrow-icon-tabs/web-two-segments.jpg) |
| Button Group Preview, Web | Enabled Vertical Axis in Inspector. Tab focused Align. Down moved focus to Stack and Space selected it. Up and Enter selected Align. The native path is in section 10. | [Web](screenshots/quality-pass/narrow-icon-tabs/web-vertical-group.jpg) |
| Slide to Confirm Preview, Web | Tab focused the Bare track. Right nudged the thumb, Home returned it, End reached **Unplugged**, and Reset restored **Slide to unplug**. In Trailing Fill + Async, Tab and Enter showed **Unlocking**, then **Unplugged**. Reset restored **Slide to release**. | [Bare](screenshots/quality-pass/narrow-icon-tabs/web-slide-keyboard.jpg), [Async](screenshots/quality-pass/narrow-icon-tabs/web-slide-async.jpg) |
| Slide to Confirm States, High Contrast, Web and macOS Release | Long pointer drag changed the live bottom specimen from **Slide to unplug** to **Confirmed ✓**. The Confirming and Confirmed rows above it are fixed display examples. Disabled cannot be activated. Idle is a separate live specimen. | [Web](screenshots/quality-pass/narrow-icon-tabs/web-high-contrast.jpg), [macOS](screenshots/quality-pass/narrow-icon-tabs/native-high-contrast.jpg) |

At the end of this run, Web vertical States focus traversal, Web States Idle keyboard confirmation, narrow Button Group drag-out, and High Contrast keyboard confirmation were still pending. Section 12 records those checks. The Button Group States selections are fixed, so focus traversal is the applicable keyboard check there. The icon-width rerun used Light, the default backdrop and normal text scale.

The [existing private Web preview](http://mac-mini.tailaaa6be.ts.net:18090/?narrow-tabs=1) serves the verified Web SHA. For native review the Release app is at `/tmp/frosted-render-ab/narrow-tabs-release.app` on mac-mini. Use the [existing mac-mini Screen Sharing endpoint](vnc://mac-mini.tailaaa6be.ts.net:5900) with an already-authorized account, then open that app and set the window to 390×844. The T3 environment list provides no verified preauthenticated native desktop control for the reviewer. Screen Sharing and access settings were left as configured.

## 12. Remaining narrow input paths and dark icon tabs

The mac-mini recheck used the existing Release builds of application source `ba9b735c2b4890b409423b75e7dae5a50fca535e`. The served Web bundle and native AOT hashes matched section 11. These checks add evidence without rebuilding or changing the app. The Chrome viewport measured 390×844 CSS px at DPR 1. The native window measured 390×844 points. The traces use Chrome DevTools Protocol input events and foreground macOS mouse and keyboard events.

| Path | Result | Evidence |
|---|---|---|
| Web Button Group States focus | In the specimens, Tab focused Tune → Layers → Light → Dark. Locked was disabled and skipped. Up from Dark returned focus to Light. Down moved it to Dark and Space kept the specimen's preset Light selection. Dynamic Preview selection by arrow keys and Space or Enter is independently covered in section 11. | [Focus and selection frames](screenshots/quality-pass/narrow-completion/web-group-states.jpg) |
| Button Group Preview drag-out, Web and macOS | With Align selected, press Stack, drag through Share, and release outside the group. Align stayed selected. A subsequent regular click on Stack selected it, confirming the live sample could change. After moving the pointer off the control, the full before/after frames decoded to identical pixels in both orientations on each runtime. | [Web vertical](screenshots/quality-pass/narrow-completion/web-group-vertical-drag.jpg), [macOS vertical](screenshots/quality-pass/narrow-completion/mac-group-vertical-drag.jpg), [Web horizontal](screenshots/quality-pass/narrow-completion/web-group-horizontal-drag.jpg), [macOS horizontal](screenshots/quality-pass/narrow-completion/mac-group-horizontal-drag.jpg) |
| Web Slide to Confirm States Idle | Tab reached the live Idle track. End changed that first track to **Confirmed ✓** while the fixed Confirming and Confirmed samples retained their own labels. | [Focus and confirmed](screenshots/quality-pass/narrow-completion/web-slide-idle.jpg) |
| Slide to Confirm States High Contrast, Web and macOS | Tab reached the live High Contrast track and showed its focus ring. Enter changed that track to **Confirmed ✓** with the green check. In the Web trace the preset Confirming and Confirmed examples can take focus without changing their preset states. Disabled was skipped. | [Web](screenshots/quality-pass/narrow-completion/web-high-keyboard.jpg), [macOS](screenshots/quality-pass/narrow-completion/mac-high-keyboard.jpg) |
| Icon Tabs States, Dark + Mosaic and Dark + Aurora, Web and macOS | Frost, Motion and Code and their icons were complete in all four runs. From the initial Motion lens, dragging moved the selected lens to Code and Left returned it to Motion. The selected lens and blue focus outline stayed visibly bounded by the pill track at rest. Mosaic's fixed pattern and Aurora's moving bands are visible in the full frames. | [Web Mosaic](screenshots/quality-pass/narrow-completion/web-dark-mosaic.jpg), [Web Aurora](screenshots/quality-pass/narrow-completion/web-dark-aurora.jpg), [macOS Mosaic](screenshots/quality-pass/narrow-completion/mac-dark-mosaic.jpg), [macOS Aurora](screenshots/quality-pass/narrow-completion/mac-dark-aurora.jpg) |

The reference Button Group is an action toolbar. Its documented item activation is click, Space or Enter, and its arrow keys move focus. The local `GlassButtonGroupItem` exposes `onPressed`; the implementation handles tap and keyboard activation. Drag-to-select belongs to Tabs in the reference, so the Button Group acceptance check is cancellation on release outside. [Reference Button Group](https://liquidglass.onemorethink.dev/docs/button-group) · [Reference Tabs](https://liquidglass.onemorethink.dev/docs/tabs)

Targeted commands on mac-mini all passed, one test per command.

```sh
(cd example && flutter test --no-pub test/widget_test.dart --plain-name 'Narrow icon tabs reserve room for their labels')
flutter test --no-pub test/frosted_glass_test.dart --plain-name 'GlassSlideToConfirm supports keyboard End activation'
flutter test --no-pub test/frosted_glass_test.dart --plain-name 'GlassSegmentedTabs updates selection on tap and arrow keys'
```

Independent native replay uses the same Release app and authenticated Screen Sharing entry in section 11. No preauthenticated reviewer desktop entry was verified.

## 13. Segmented Tabs legibility over Mosaic

Application source `787ba68bca2bfa553a0d18ea740af92da07c2673`. Both Release builds ran on mac-mini. Chrome CanvasKit `main.dart.js` SHA-256 is `e65f87428560618999916700c092ae3ff6a0d1aaeae167fd7e15b42cd68d06ff`; macOS AOT SHA-256 is `13533f6b66f8efe5edfdb29475ddb943abe345829fda3c39a9d86b7b3118989c`. The before frames use the preceding application source `ba9b735c2b4890b409423b75e7dae5a50fca535e`, as documented in section 11.

The old recessed track passed nearly all of the patterned background through. An enabled but unselected tab used secondary ink, which was close in luminance to the dark tile. The fix gives the clipped track a translucent theme-dependent tint and uses primary ink for enabled labels and icons. The selected lens still differentiates selection through its fill and weight; the lens backdrop filter, clipping geometry and input handling are unchanged. The focus outline is drawn over the tab without using layout space. In the intermediate macOS build, the border consumed 4 px and truncated Month when keyboard focus landed on it at 390×844. The track itself has no Gaussian filter; the moving lens and dark resting lens retain their existing filters.

| Light Mosaic Preview, Week selected | Local contrast before → after | Uncompressed originals |
|---|---:|---|
| Chrome 1180×905, Month | 1.60 → 6.78 | [Before](screenshots/quality-pass/segmented-tabs-contrast/web-before-Light-Mosaic-1180.png), [after](screenshots/quality-pass/segmented-tabs-contrast/web-after-Light-Mosaic-1180.png) |
| Chrome 390×844, Year | 1.87 → 9.63 | [Before](screenshots/quality-pass/segmented-tabs-contrast/web-before-Light-Mosaic-390.png), [after](screenshots/quality-pass/segmented-tabs-contrast/web-after-Light-Mosaic-390.png) |
| macOS 1180×905, Month | 1.85 → 8.77 | [Before](screenshots/quality-pass/segmented-tabs-contrast/mac-before-Light-Mosaic-1180.png), [after](screenshots/quality-pass/segmented-tabs-contrast/mac-after-Light-Mosaic-1180.png) |
| macOS 390×844, Year | 1.85 → 9.71 | [Before](screenshots/quality-pass/segmented-tabs-contrast/mac-before-Light-Mosaic-390.png), [after](screenshots/quality-pass/segmented-tabs-contrast/mac-after-Light-Mosaic-390.png) |

For each pair, decode the original PNG to RGB and identify one full-ink glyph pixel and a nearby background pixel over the dark tile. Use the same coordinates before and after within each runtime and size. Linearize the sRGB channels, compute relative luminance and divide `(lighter + 0.05)` by `(darker + 0.05)`. The native samples use the independent review's exact coordinates. This measures the local issue and does not claim that every rendered pixel has the same ratio. The text-free dark tile and light gap remain distinct inside the fixed track. Their two corresponding outside pixels are individually identical before and after, providing a separate check on translucency and the clipped edge. [Coordinates, RGB data and results](screenshots/quality-pass/segmented-tabs-contrast/pixel-samples.txt) · [Independent report](https://github.com/mylxsw/flutter-frosted-glass/blob/ab4038bd53af3b7c65bd130b1678cafb10b71c4c/docs/native-verification/README.md)

| Runtime check | Result and evidence |
|---|---|
| Preview visual matrix | Both sizes and runtimes cover Light and Dark over Neutral, fixed Mosaic, and moving Aurora. In each grid, top row is Light and bottom is Dark; columns are Neutral, Mosaic and Aurora. [Web wide](screenshots/quality-pass/segmented-tabs-contrast/web-matrix-1180.jpg), [Web narrow](screenshots/quality-pass/segmented-tabs-contrast/web-matrix-390.jpg), [macOS wide](screenshots/quality-pass/segmented-tabs-contrast/mac-matrix-1180.jpg), [macOS narrow](screenshots/quality-pass/segmented-tabs-contrast/mac-matrix-390.jpg) |
| Light Mosaic Preview input | At both sizes, on both runtimes, drag selected Year, Left selected Month, and Right selected Year again. The readout, selected lens and bounded focus ring followed each change, and the focused Month label stayed complete. [Web](screenshots/quality-pass/segmented-tabs-contrast/web-preview-input.jpg), [macOS](screenshots/quality-pass/segmented-tabs-contrast/mac-preview-input.jpg) |
| Dark Mosaic/Aurora icon States | Frost, Motion and Code and their icons were complete at both sizes. The 390×844 runs on both runtimes dragged to Code, used Left to return to Motion, then Right to select Code. [Web Mosaic](screenshots/quality-pass/segmented-tabs-contrast/web-icons-Mosaic.jpg), [Web Aurora](screenshots/quality-pass/segmented-tabs-contrast/web-icons-Aurora.jpg), [macOS Mosaic](screenshots/quality-pass/segmented-tabs-contrast/mac-icons-Mosaic.jpg), [macOS Aurora](screenshots/quality-pass/segmented-tabs-contrast/mac-icons-Aurora.jpg) |

**Impeller investigation.** On mac-mini at 390×844, both the preceding and updated Releases used Impeller MetalSDF. Each run opened the vertical Button Group, released a drag outside it, used Tab/Down/Space, then short-dragged Slide to Confirm, long-dragged to **Unplugged**, reset it, and used Tab/Enter to confirm the High Contrast specimen. Phase-delimited stderr contained zero XR→BGRA8 messages in both runs. Output remained visible and controls reached the expected states in the captured steps. The independent warning comes from Impeller rejecting a blit when source and destination texture formats differ. Flutter's macOS surface chooses XR for wide-gamut surfaces and BGRA8 otherwise. This explains the two format names, but the warning alone does not identify the render pass, component, or the condition that triggered the mismatch in the independent run. Earlier section 4 also recorded this message independently of a correct blur result. The renderer configuration is unchanged. [Previous Release log](screenshots/quality-pass/segmented-tabs-contrast/xr-before.log), [updated Release log](screenshots/quality-pass/segmented-tabs-contrast/xr-after.log), [output frames](screenshots/quality-pass/segmented-tabs-contrast/xr-output.jpg), [Impeller source](https://github.com/flutter/flutter/blob/d3b14c876900e553bc736ca19295fc09e3853e8e/engine/src/flutter/impeller/renderer/blit_pass.cc), [macOS surface source](https://github.com/flutter/flutter/blob/d3b14c876900e553bc736ca19295fc09e3853e8e/engine/src/flutter/shell/platform/darwin/macos/framework/Source/FlutterSurface.mm)

**Targeted verification on mac-mini.** The new rendered-background regression failed on the baseline (3.65:1 against the 4.5 check) and passed after the fix over both black and white in each theme. It also verifies that changing the backing color still changes the rendered track. The focus-width regression also failed with the intermediate code (34 px unfocused, 30 px focused) and passed with the foreground outline. The following runs passed 3, 2 and 1 tests respectively, and targeted analysis was clean. [Test output and build hashes](screenshots/quality-pass/segmented-tabs-contrast/verification.txt)

```sh
flutter test --no-pub test/quality_regression_test.dart --name 'Unselected glass tabs|GlassSegmentedTabs re-measures|A focused segmented tab'
flutter test --no-pub test/frosted_glass_test.dart --name 'GlassSegmentedTabs updates selection|GlassSlideToConfirm supports keyboard End'
(cd example && flutter test --no-pub test/widget_test.dart --plain-name 'Narrow icon tabs reserve room for their labels')
dart analyze lib/src/glass_segmented_tabs.dart test/quality_regression_test.dart
```

**Independent replay.** The [versioned private Web preview](http://mac-mini.tailaaa6be.ts.net:18090/tabs-contrast/) serves the verified JS via the existing tailnet-only forward. It uses a separate path without a service worker so the previous preview cache does not mask the change. On mac-mini, open `/tmp/frosted-render-ab/tab-contrast-final.app` in the foreground, select **GlassSegmentedTabs → Preview**, leave Week selected, and choose **Light → Inspector → Mosaic**. Use the [existing authenticated Screen Sharing service](vnc://mac-mini.tailaaa6be.ts.net:5900) with an authorized account. No shared access settings were changed and no preauthenticated reviewer GUI channel was verified.

## 14. Compact Sheet dismissal and narrow coverage

Application source [`f8d85c3e6376730a0dce5a3bb98e4e74e237678d`](https://github.com/mylxsw/flutter-frosted-glass/commit/f8d85c3e6376730a0dce5a3bb98e4e74e237678d) was built and used on mac-mini. Chrome Release bundle SHA-256 is `5c5d7f17d8b47d557ab8db2349cbf5dc49761de2ef8c0a9fdb44c2bea56e06b9`. macOS Release AOT SHA-256 is `f31cb287eb4e19171aa1ad805b96a7f8bfb22bf31968dd6910ec175d213d8e7a`. Section 13 remains the independent Segmented Tabs contrast evidence for its stated build.

The old clamp put an 80 px lower bound above the maximum for a compact Sheet. Release then threw `ArgumentError` even after a short drag. Dismissal now uses 35% of the rendered height or width. The existing outward flick threshold remains 600 px/s. Without a measured positive extent, the Sheet rebounds. An accepted Flutter drag can report a pointer cancel through drag end. The shared drag region records the pointer cancellation, suppresses dismissal and rebounds whether the recognizer reports cancel or end.

| 390×844 Light Neutral Preview | Chrome and macOS Release result | Evidence |
|---|---|---|
| Inline Bottom Sheet | A long drag removed the embedded sheet. Clicking **Restore Inline Sheet** brought it back. The inline specimen has no modal Escape path. | [Web](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-inline.jpg), [macOS](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/mac-inline.jpg) |
| Side modal | A 28 px short pull restored the opening position. A 200 px long pull closed it. The first Space reopened it from the returned opener focus. Escape closed the reopened route. | [Web](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-side.jpg), [macOS](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/mac-side.jpg) |
| Bottom modal | A 22 px short pull rebounded. On macOS, the visible top edge at the center moved 648→670→648 px in the open, held and released frames. A 120 px long pull closed it. The first Space reopened it. Escape closed the reopened route. | [Web](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-bottom.jpg), [macOS](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/mac-bottom.jpg) |

The Chrome results use 390×844 CSS px at DPR 1 and real pointer and key events through Chrome DevTools Protocol. The native 390×844 window was driven with foreground macOS pointer and keyboard events. The stock page does not expose 52/64 px Sheet sizing. The targeted tests construct those instances directly and send pointer cancel to the handle and bottom title.

| Additional Web checks at 390×844 | Result and available actions |
|---|---|
| Switch States | Clicked Off and observed On. Clicking the disabled Off specimen left it unchanged. [Frames](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-switch.jpg) |
| Checkbox States | Clicked Mixed three times and observed dash→empty→check→dash. The disabled specimen is visual only. [Frames](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-checkbox.jpg) |
| Slider States | Tab reached Discrete. Right changed the value 60→80 and Left returned it to 60. The disabled specimen is visual only. [Frames](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-slider.jpg) |
| ActionButton Preview | Inspector left Forced State at Live and set Simulated Success off. Publish → Publishing → Failed · Retry. Clicking Retry started a second Publishing cycle, which failed again with the same setting. The fixed States specimens do not simulate the cycle. [Frames](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-action-retry.jpg) |
| Badge Preview | Inspector changed Accent/MD/no dot to Success/LG/Status Dot. Closed Inspector and verified the green large badge with its dot. The badge is passive. Pulse timing and native narrow Inspector input were outside this run. [Frames](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/web-badge.jpg) |

The [macOS Dark Aurora States overview](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/mac-dark-aurora-states.jpg) captures all 16 actual component pages at 390×844 on the same Release, in section 5 row order. It shows the first viewport of each States page; deeper scrolled content was outside this visual sweep. Earlier runtimes and the accepted contrast measurements remain attributed to their original SHAs.

The baseline failed on three compact releases with `ArgumentError` and incorrectly requested dismissal after bottom title cancellation. All seven targeted tests passed after the fix, including 64 px direct bottom and trailing limits and a 52 px parent, short and above-threshold release, above-threshold cancellation, normal modal width, focus return and Escape. [Baseline, final test output and runtime assertions](https://github.com/mylxsw/flutter-frosted-glass/blob/a25f27568b7f7fc60725e49fa15f4896f68d1431/docs/screenshots/quality-pass/compact-sheet/runtime-and-tests.txt)

```sh
flutter test --no-pub test/quality_regression_test.dart --name 'Compact GlassSheet|GlassSheet title drag|Bottom GlassSheet dismisses|Side sheet returns|showGlassSheet constrains'
dart analyze lib/src/glass_sheet.dart test/quality_regression_test.dart
```

The [private Web preview](http://mac-mini.tailaaa6be.ts.net:18090/sheet-compact/) serves the verified bundle through the existing tailnet forward. macOS review uses `/tmp/frosted-render-ab/sheet-compact-release.app` and an authorized account on the [existing mac-mini Screen Sharing service](vnc://mac-mini.tailaaa6be.ts.net:5900). No preauthenticated reviewer desktop channel was verified. Screen Sharing and access settings were unchanged.
