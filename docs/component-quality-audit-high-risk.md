# High-Risk Reproducible Visual & Interaction Findings (Early Handoff)

> **Baseline Audited:** `main` @ `98cbaa0f45f7f66cb0b41c12784354bec3d58009` (Flutter Web CanvasKit release build served locally on `mac-mini`)  
> **Reference Baseline:** `bilalgursen/liquid-glass` (MIT) / `https://liquidglass.onemorethink.dev/docs`  
> **Audit Branch:** `design/component-quality-audit` (audit-only; zero implementation edits)  
> **Purpose:** Early reproducible P0/P1 handoff so Hydrogen can reproduce and validate root causes in parallel while the full 16-component matrix (`docs/component-quality-audit.md`) is finalized.

---

## P0 — Critical Functional, State-Loss & Optical-Blur Failures

### HR-01 · `GlassSheet` Inline Drag Past 35% Permanently Strands & Clips the Sheet
- **Starting Page:** `GlassSheet` → `Preview` (`1280×800`, Light & Dark)
- **Repro:** Grab the top pill handle of `"Inline Bottom Sheet"`, drag downward > 35% of sheet height (or flick > `600 px/s`), and release.
- **Actual:** Toast `"Sheet drag threshold reached"` fires, **but the sheet stays permanently displaced downward and sliced in half at the bottom stage clip** (no way to restore except switching routes).
- **Root Cause:** `lib/src/glass_sheet.dart:90-95` calls `widget.onDismissRequested!(); return;` without rebounding `_dragController` to `0` when the host does not unmount the widget.
- **Evidence:** `docs/screenshots/audit/main-sheet-drag-stuck-dark.png`

### HR-02 · `GlassTextField` & `GlassCheckbox` Dark Disabled Surfaces Become 4.5× Brighter Than Enabled
- **Starting Page:** `GlassTextField` → `States` (`1280×800`, Dark); code-confirmed same pattern in `GlassCheckbox` (`value: false, enabled: false`, Dark).
- **Repro:** Switch theme to Dark → open `GlassTextField` → click `States` → compare `DISABLED` card against `EMPTY` / `FILLED + CLEAR`.
- **Actual:** `DISABLED` renders as a bright opaque grey slab (`white @ 45% alpha`), **4.5× brighter** than the enabled dark glass well (`white @ 10% alpha`).
- **Root Cause:** `lib/src/glass_text_field.dart:156` and `lib/src/glass_checkbox.dart:144` call `regular.fillColor.withValues(alpha: 0.45)` instead of scaling existing alpha (`fillColor.a * 0.55`).
- **Evidence:** `docs/screenshots/audit/main-text-field-states-dark.png`

### HR-03 · `GlassSlideToConfirm` Loses Confirmed State & Desyncs Demo Telemetry on Viewport Resize
- **Starting Page:** `GlassSlideToConfirm` → `Preview` (`1280×800` Light/Dark → resize to `390×844`)
- **Repro:** Slide `"Slide to unplug"` to full confirmation (telemetry updates to `Bay 04 · Released`, slider contracts to green checkmark `Unplugged`). Resize viewport below `560px` stage width (e.g., `390×844`).
- **Actual:** Telemetry stays `Bay 04 · Released` / `Connector unlocked · Safe to remove`, while `GlassSlideToConfirm` resets to idle `> Slide to unplug`.
- **Root Cause:** `example/lib/src/component_catalog.dart:2726-2748` switches parent container between `Row` and `Column` without a `GlobalKey` on `GlassSlideToConfirm`, causing Flutter to unmount and recreate `_GlassSlideToConfirmState`.
- **Evidence:** `docs/screenshots/audit/main-slide-confirmed-light.png` → `docs/screenshots/audit/main-narrow-slide-light.png`

### HR-04 · Backdrop Blur Suffocated Across `States`, Overview Directory, Non-Neutral Stage Frame, and Missing on `GlassSegmentedTabs` / `GlassSlideToConfirm`
- **Starting Page:** Any component → Inspector → Backdrop `Mosaic` or `Aurora` → inspect `Preview`, `States`, and `Overview` (`1280×800`, Light & Dark).
- **Repro:**
  1. Open `GlassToast` (or any component) → `States` → switch Backdrop to `Mosaic` (Dark).
  2. Open `Overview` → inspect Hero `GlassSlideToConfirm` (`Slide to explore`) and Catalog Cards on `Mosaic` (Dark).
  3. Open `GlassSegmentedTabs` → `Preview` on `Mosaic` (Dark).
- **Actual:**
  - Every `States` cell paints a **100% opaque** container (`0xFF121315` / `0xFFECECEE`) behind the specimen (`component_catalog.dart:3175-3180`), completely blocking backdrop blur (`"Backdrop blur active."` shows zero blur).
  - Non-neutral `Preview` frame paints a **72% opaque veil** (`frameBg = 0xB808090A` / `0xB8FBFBFC`, `gallery_shell.dart:876`), smothering `Mosaic`/`Aurora` behind glass.
  - Overview catalog cards stack `0xCC` shell + `0x99` inner well (`~92%` opaque, `overview_showcase.dart:53-56`).
  - `GlassSegmentedTabs` track passes `blurSigma: 0` and its active lens uses **100% opaque** `0xFF404040` / `0xFFFFFFFF` (`lib/src/glass_segmented_tabs.dart:230,311-314`).
  - `GlassSlideToConfirm` track has **zero `BackdropFilter`**, so crisp `Mosaic` tile edges pass through unblurred.
- **Evidence:** `docs/screenshots/audit/main-toast-states-mosaic-dark.png`, `docs/screenshots/audit/main-tabs-mosaic-dark.png`, `docs/screenshots/audit/main-overview-mosaic-dark.png`, `docs/screenshots/audit/main-overview-dir-mosaic-dark.png`, `docs/screenshots/audit/main-slide-mosaic-dark.png`, `docs/screenshots/audit/surface-aurora-drag-dark.mp4`

### HR-05 · `GlassDialog` & Inspector `GlassSheet` Full-Screen Barrier Blur Obscures Live Preview and Kills Glass Contrast
- **Starting Page:** `GlassDialog` → `Launch Modal Dialog`; any component → `Inspector` (`1280×800` & `390×844`, Light & Dark).
- **Repro:** Launch Modal Dialog or open Inspector to tweak sliders/backdrops.
- **Actual:** `showGlassDialog` (`blurSigma: 6`) and `showGlassSheet` (`blurSigma: 4`) wrap the entire viewport in a full-screen `BackdropFilter` + dark scrim (`glass_dialog.dart:155`, `glass_sheet.dart:272`). Meanwhile the dialog/sheet itself uses `prominent` (`88%` white / `82%` obsidian). Result: (a) modal dialog looks opaque over blurry mush (unlike reference `/docs/dialog` where background stays crisp & dimmed so dialog frost is visible), and (b) **opening Inspector blurs out the very component you are adjusting**.
- **Evidence:** `docs/screenshots/audit/main-dialog-modal-light.png` vs `docs/screenshots/audit/ref-dialog-open-light.png`; `docs/screenshots/audit/main-inspector-sheet-dark.png`; `docs/screenshots/audit/main-narrow-inspector-sheet-light.png`

---

## P1 — High-Visibility Visual, Layout & Interaction Defects

### HR-06 · `GlassToastOverlay` Covers Top Navigation Bar & Hides Stacked Toasts Without Expand
- **Starting Page:** `GlassToast` → `Preview` → click `Stack 3 Toasts` (`1280×800`, Dark/Light).
- **Actual:** Top-centered toast stack overlaps and blocks `Overview | Components` and `GlassToast` header; toasts #2 and #1 collapse to unreadable `12px` slivers with no tap-to-expand interaction.
- **Root Cause:** `lib/src/glass_toast.dart:395-452` anchors `Alignment.topCenter` at `vertical: 16` without top-bar offset and stacks with fixed `12px` `offsetY`.
- **Evidence:** `docs/screenshots/audit/main-toast-stacked-dark.png`

### HR-07 · Light-Mode Clear Glass Over-Opacity + `GlassSwitch` White-on-White OFF Track + `GlassSlider` Dark Inverted Black Thumb
- **Starting Page:** `GlassButton` Light, `GlassSwitch` Light `States` & Inspector, `GlassSlider` Light & Dark (`1280×800`).
- **Actual:**
  - `GlassButton` Light (`Play`) paints `0x99FFFFFF` + `topLuminanceBoost`, erasing the radial grid behind it (looks like a flat opaque white pill vs crystal-clear glass in `ref-button-light.png`).
  - `GlassSwitch` Light `OFF` & `DISABLED OFF` paint `0x7AFFFFFF` track on `#ECECEE` / `0xE0FFFFFF` Inspector sheet + leftover mint-teal `#E6F4F2` thumb (`glass_switch.dart:105,167`) → near-zero visibility.
  - `GlassSlider` Light inactive track (`subtle` white on `#ECECEE`) is nearly invisible; Dark mode thumb (`prominent` `0xD1141518`) renders as a black circle with blue dot instead of luminous white/clear lens (`ref-slider-dark.png`).
- **Evidence:** `docs/screenshots/audit/main-button-preview-light.png` vs `ref-button-light.png`; `main-switch-states-light.png`; `main-narrow-inspector-sheet-light.png`; `main-slider-preview-light.png`; `main-slider-drag-dark.png` vs `ref-slider-dark.png`

### HR-08 · Narrow Top-Bar Height Jump, Stale Scroll Offset / Semantics Desync, and Broken Inspector / `States` Controls
- **Starting Page:** Narrow `390×844` navigation; `GlassBadge` Inspector; `GlassTextField` `States`; `GlassActionButton` `States`; `GlassButton` `Preview`.
- **Actual:**
  - Narrow top bar jumps between 1 row (`GlassBadge`) and 2 rows (`GlassSegmentedTabs`, `GlassSlideToConfirm`) on navigation (`gallery_shell.dart:675`).
  - `_CenterEditorialStage` `SingleChildScrollView` lacks a `ScrollController` reset on route switch, causing stale scroll position & Flutter Web semantics box offset (~340px shift after scrolling Overview).
  - `GlassBadge` Inspector `LG` button silently clamps to `MD` (`component_catalog.dart:1328`).
  - `GlassTextField` `States` constructs `TextEditingController(text: 'frosted-glass')` inline inside `build` (`component_catalog.dart:1102`) → leaks controller & resets text on rebuild.
  - `GlassActionButton` `States` renders double checkmarks (`✓ Published ✓`) (`component_catalog.dart:334` + `glass_action_button.dart:177`).
  - `GlassButton` `Preview` bottom 4 pills (`Continue`, `Publish`, `Delete`, `Cancel`) are custom `_SemanticGlassPill` wrappers (not `GlassButton`) that ignore Inspector settings.
  - `GlassButton` / `GlassActionButton` / `GlassButtonGroup` pass parent `constraints.maxWidth` to `normalizedPointerAlignment`, making pointer hover sheen off-center.
  - `GlassSwitch` wraps `AnimatedPositioned(110ms)` inside `AnimatedBuilder` driven by a spring controller (`glass_switch.dart:141`), causing double-smoothing lag/wobble.
  - `GlassSlider` throws `ArgumentError` if `width < 56` (`(thumbCenterX - 28).clamp(0.0, width - 56)`, `glass_slider.dart:294`).
- **Evidence:** `docs/screenshots/audit/main-narrow-badge-light.png` vs `main-narrow-tabs-light.png`; `main-action-button-states-light.png`; `main-narrow-inspector-sheet-light.png`
