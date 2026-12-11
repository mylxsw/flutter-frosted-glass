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

## 3. Acceptance checks on mac-mini

- **Targeted Flutter checks** — 13/13 passed in `test/quality_regression_test.dart`. Targeted analysis of the implementation and regression test passed. The Toast test covers card-body expansion, Escape, and return to the previously focused widget. The Sheet test covers the rendered-height threshold and focus return. Earlier package, example and performance results belong to the previous pass.
- **Web Toast and Sheet** — In Chrome, mouse-clicking the card and activating `Show all` by keyboard each expanded the stack. Escape collapsed it in both cases. Tab → Space opened the bottom Sheet, a pointer drag closed it, and the next Space reopened the same Sheet. The recorded focus was `Open Bottom Sheet`. See [assertions](screenshots/quality-pass/web-gap-checks.json) and [card-body expansion](screenshots/quality-pass/web-toast-cardtap-expanded-light.png).
- **macOS SlideToConfirm** — Both Light Mosaic and Dark Aurora snapped back after a short drag. A long drag reached the live `Unplugged` label and green check in each environment, followed by Reset to `Slide to unplug`. See [Mosaic success](screenshots/quality-pass/macos-slide-mosaic-confirmed-light.png), [Mosaic reset](screenshots/quality-pass/macos-slide-mosaic-reset-light.png), [Aurora success](screenshots/quality-pass/macos-slide-aurora-confirmed-dark.png), and [Aurora reset](screenshots/quality-pass/macos-slide-aurora-reset-dark.png). The [recording](screenshots/quality-pass/macos-interactions.mp4) shows the sequences at about 00:03–00:08 and 00:10–00:15. The success assertions use the visible label and Released state.
- **macOS Toast** — Clicking the [card body](screenshots/quality-pass/macos-toast-cardtap-expanded-light.png) and pressing Escape collapsed the stack. In the keyboard run, Tab reached [Show all](screenshots/quality-pass/macos-gap-toast-show-all-focused.png), Space [expanded all three](screenshots/quality-pass/macos-gap-toast-keyboard-expanded.png), and Escape [collapsed the stack](screenshots/quality-pass/macos-gap-toast-keyboard-escape-collapsed.png).
- **macOS Sheet** — With the sidebar filtered to `sheet`, six Tabs from the filter reached [Open Bottom Sheet](screenshots/quality-pass/macos-gap-sheet-opener-focused.png). Space [opened it](screenshots/quality-pass/macos-gap-sheet-keyboard-open.png). A downward mouse drag closed it and the [focus ring returned to the opener](screenshots/quality-pass/macos-gap-sheet-drag-focus-returned.png). The next Space, without an intervening click or Tab, [reopened it](screenshots/quality-pass/macos-gap-sheet-space-reopened.png). See the [native assertions](screenshots/quality-pass/macos-metrics.json).
- **Web Select** — The inherited desktop keyboard-selection check did not pass. On the 390×844 Dark Aurora Preview retest, ArrowDown [highlighted Web CanvasKit](screenshots/quality-pass/web-select-keyboard-highlight-narrow-dark.png), Enter [committed it](screenshots/quality-pass/web-select-keyboard-committed-narrow-dark.png), and focus returned to Target Runtime.

## 4. Actual coverage by component

The screenshots in each grid are ordered by the row numbers below, left to right and top to bottom. Each cell shows the normal gallery UI reached through navigation. Interaction claims are listed individually. A screenshot documents the visual state at capture time.

- **Web desktop, 1280×800** — The previous candidate recorded Light Mosaic Preview and States and Dark Mosaic Preview for all 16 components. See its [desktop screenshots and action log](https://github.com/mylxsw/flutter-frosted-glass/blob/236e68c36d83926675dc72c2b8913ab0c4045d62/docs/quality-pass-report.md#4-per-component-traceability-matrix-all-16-components). Overview and Inspector are separate paths with [Mosaic Overview](screenshots/quality-pass/web-overview-mosaic-light.png) and [Aurora motion samples](screenshots/quality-pass/web-aurora-overview-t0-light.png) / [after 1.2 s](screenshots/quality-pass/web-aurora-overview-t1-light.png).
- **Web narrow, 390×844** — This pass opened all 16 detail pages via the component drawer in [Light Mosaic Preview](screenshots/quality-pass/web-matrix-narrow-mosaic-preview.jpg), [Dark Aurora Preview](screenshots/quality-pass/web-matrix-narrow-aurora-preview.jpg), and [Dark Aurora States](screenshots/quality-pass/web-matrix-narrow-aurora-states.jpg). Controls and overlay paths actually operated are in the table.
- **macOS desktop, 1180×760** — Native sidebar and detail tabs in [Light Mosaic Preview](screenshots/quality-pass/macos-matrix-mosaic-preview.jpg), [Light Mosaic States](screenshots/quality-pass/macos-matrix-mosaic-states.jpg), and [Dark Aurora Preview](screenshots/quality-pass/macos-matrix-aurora-dark-preview.jpg). The native grids retain the preview and state samples captured on the machine. The narrow native exceptions are listed in their rows.
- **Visual result** — Foreground labels and state markers are visible in the captured views. Blur on macOS remains uneven. The `GlassSurface` moving-pill edges remain sharp inside the frosted panel in [macOS Release](screenshots/quality-pass/macos-release-surface-mosaic.png), and the engine logs a [Metal blit pixel-format mismatch](screenshots/quality-pass/macos-release-render-excerpt.txt). The Web Surface sample visibly softens the same moving pills. The macOS Slide track shows localized softening on Mosaic. This pass leaves the macOS rendering discrepancy open.

| # | Component | Web detail and actual input | macOS detail and actual input | Remaining paths |
|---|---|---|---|---|
| 1 | GlassSurface | Preview/States; bounded frost and moving pills in Preview | Preview/States; Release reproduces sharp edges inside pane | Dragging the pane on both ends; macOS blur defect |
| 2 | GlassCard | Preview/States; Overview specimen in Aurora | Preview/States; [narrow Light Neutral Preview](screenshots/quality-pass/macos-narrow-card-preview.png) | Hover/lift and keyboard navigation to Overview specimen |
| 3 | GlassButton | Preview/States; standard and action styles visible | Preview/States; Sheet opener exercised with Space | Standalone Preview variants by mouse and keyboard |
| 4 | GlassActionButton | Preview/States; pointer Publish triggered successfully | Preview/States; idle and busy designs captured as specimens | macOS live Publish and keyboard activation |
| 5 | GlassButtonGroup | Preview/States; pointer switched selections | Preview/States; active pill visible | Arrow-key movement and native switching |
| 6 | GlassSlideToConfirm | Preview/States; Mosaic and Aurora short/long pointer drags timed in prior foreground runs | Preview/States; short/long drag to Unplugged and Reset on Light Mosaic and Dark Aurora | Native keyboard and narrow drag (visual [Dark Neutral Preview](screenshots/quality-pass/macos-narrow-slide-preview.png) captured); breakpoint is covered by a widget test |
| 7 | GlassSegmentedTabs | Preview/States; pointer tab switches timed; narrow Preview/States header measurement | Preview/States; selected lens visible | Arrow keys and drag-scrubbing on macOS |
| 8 | GlassSwitch | Preview/States; [prior Web States assertions](screenshots/quality-pass/web-metrics.json) and Flutter mouse/Space test | Preview/States, including [Dark States](screenshots/quality-pass/macos-switch-states-dark.png) | macOS pointer and keyboard toggle |
| 9 | GlassCheckbox | Preview/States; checked, mixed and disabled specimens | Preview/States; checked, mixed and disabled specimens | Live state cycling using pointer and keyboard |
| 10 | GlassSelect | Preview/States; mouse popup, Escape and ArrowDown/Enter commit with focus return | Preview/States; placeholder, selected, error and disabled specimens | macOS popup and keyboard operation |
| 11 | GlassTextField | Preview/States; pointer focus and keyboard typing | Sidebar search typed and cleared during the visual sweep; Preview/States captured | macOS detail-field editing and IME |
| 12 | GlassSlider | Preview/States; thumb and track visible | Preview/States; thumb and track visible | Native pointer drag and keyboard adjustment; narrow clamp has a regression test |
| 13 | GlassBadge | Preview/States; narrow title stability measured against Tabs | Preview/States; named badge tones visible | Inspector size changes and pulse timing on macOS |
| 14 | GlassDialog | Preview/States; click to open and Escape to dismiss, including earlier Light/Dark modal samples | Preview/States; [Light Neutral click open](screenshots/quality-pass/macos-dialog-modal-light.png) then Escape closes | macOS keyboard-open and focus-return path |
| 15 | GlassSheet | Preview/States; bottom keyboard open → mouse drag → Space reopen; side Escape in earlier desktop run | Preview/States; bottom keyboard open → mouse drag → Space reopen | macOS side panel and incomplete drag rebound |
| 16 | GlassToast | Preview/States; card mouse / Show all keyboard expansion → Escape; prior 3→2→clear and narrow stack | Preview/States; card mouse / Show all keyboard → Escape and prior 3→2→clear | Independent swipe and keyboard return on narrow viewports |

## 5. Independent replay on mac-mini

Open this T3 thread's Browser panel at [loopback preview](http://localhost:8090/). The HTTP service serves the Release build from this worktree. A fresh Release rebuild produced the same `main.dart.js` SHA-256 as the served, tested bundle (`3287fe5aa727e14c502c23f36211afabe9708623ae5e572c8c364e2f2271143c`). It is bound to the mac-mini loopback interface. The Browser panel can display the forwarded local port.

To reproduce the exact source from the pushed commit in a separate checkout on mac-mini, use the full candidate SHA reported at handoff.

```bash
git worktree add --detach /tmp/frosted-glass-acceptance <candidate-sha>
cd /tmp/frosted-glass-acceptance/example
flutter build web --release
python3 -m http.server 8091 --bind 127.0.0.1 --directory build/web
```

Open `http://localhost:8091/` in Chrome on mac-mini or forward port 8091 through the T3 Browser panel. The worked examples use Inspector → Mosaic or Aurora, and the Light/Dark switch. Set the browser viewport to 390×844 for the narrow cases.

For native acceptance, use the foreground mac-mini desktop session and launch the app from this worktree. For a clean replay, run `flutter build macos --debug` in the exact-SHA checkout's `example` directory first.

```bash
open example/build/macos/Build/Products/Debug/frosted_glass_gallery.app
```

Use the sidebar to select Toast, Sheet or SlideToConfirm. Keep the pointer over the Toast stack while tabbing so its timers pause. For Sheet, use Tab to reach Open Bottom Sheet, press Space, drag the handle or top region past the threshold, then press Space again. For SlideToConfirm choose Mosaic and then Aurora via Inspector. Short-drag and release, long-drag and wait for Unplugged, then press Reset.

## 6. Scope still open

- Web covers all 16 pages at 390×844. Native 390×844 coverage is limited to the Card and SlideToConfirm Preview captures above. The other narrow paths and the unexecuted input paths remain open.
- The six platform entry points remain in the example. This pass ran Chrome and macOS on mac-mini. The earlier iOS simulator evidence is representative. Android, Windows, Linux, physical haptics, screen readers, 120Hz, and CJK IME still need runtime coverage.
