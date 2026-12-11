# Flutter Frosted Glass — Design & Gallery Specification

> [!IMPORTANT]
> **Authoritative Global Design Update (Supersedes Coastal Frost & Single-Exemplar Specs):**  
> Per explicit user correction, both the original Coastal Frost teal palette below and the intermediate single-component exemplar scope have been **superseded**.  
> **Authoritative Specification:** [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md) — restoring the full visual language, neutral monochrome + `#3291FF` accent palette, typography, weak hairline borders, and component material proportions of [`bilalgursen/liquid-glass`](https://github.com/bilalgursen/liquid-glass) (MIT — see [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md)) across the entire default Demo, shared library `GlassThemeData`, and all 16 components using Flutter's built-in frosted glass.  
> For `GlassSlideToConfirm`'s deep physics & 6-layer pure-Flutter optical thumb detail, refer to [`docs/slide-to-confirm-exemplar-design.md`](./slide-to-confirm-exemplar-design.md) §3–§5 (using the global palette tokens in `docs/reference-fidelity-global-design.md`).

> **Owner:** Gemini 4 Neon (Design Lead)  
> **Handoff Target:** Gemini 4 Hydrogen (Implementation & Verification)  
> **Scope:** `frosted_glass` reusable Flutter package + `frosted_glass_gallery` interactive 6-platform gallery app  
> **Visual Spec Sheet:** [`docs/visual-spec.svg`](./visual-spec.svg)

---

## 1. Design Direction & Core Architecture Decisions

### 1.1 Original Aesthetic: **Coastal Frost Studio**
An original architectural frosted-glass visual language evolved directly from the scaffold's palette (`#27857A`, `#7099DA`, `#F0BA88`, `#152623`, `#F6FAFA`). Rather than mimicking iOS blue-violet vibrancy or neon dark dashboards, **Coastal Frost** treats glass like etched mineral panes over natural atmospheric light:

- **Luminous top-edge specular rim** (thin inner top highlight + crisp outer hairline) to establish glass thickness without heavy drop shadows.
- **Tactile spring physics** inspired by [`bilalgursen/liquid-glass`](https://github.com/bilalgursen/liquid-glass)'s one-verb interaction model (*Press, Merge, Travel, Drag, Flip, Tick, Slide, Hold, Share, Type, Stretch, Rise, Unfold, Arrive*), re-engineered natively for Flutter without WebGL/shader lock-in.
- **Structure-first, minimal copy**: Gallery chrome uses layout, spatial hierarchy, 1-word verb badges, and live controls instead of verbose explanatory prose.

### 1.2 Rendering Strategy & Explicit Tradeoffs

| Decision | Chosen Approach | Alternative Rejected | Rationale & Mitigation |
| --- | --- | --- | --- |
| **Backdrop Blur Engine** | Flutter native `ClipRRect` / `ClipPath` (`Clip.antiAlias`) + `BackdropFilter` with `ui.ImageFilter.blur(sigmaX, sigmaY, tileMode: ui.TileMode.clamp)` | Custom GLSL `FragmentProgram` / WebGL refraction | Native `BackdropFilter` works consistently across Impeller (iOS/Android/macOS), Skia (Windows/Linux), and Web (CanvasKit/SkWasm) with zero native plugin bridges. `TileMode.clamp` prevents black/transparent halo edge bleed. |
| **Sharp Foreground Text** | Foreground child renders inside the post-blur `DecoratedBox` (or stacked above `BackdropFilter`); idle scale is strictly `1.0`. | Transforming or blurring the whole subtree | Ensures subpixel-crisp typography on all DPIs (`1x`–`3x`) and Web. |
| **Performance Guard** | `blurSigma == 0` short-circuits and omits `BackdropFilter`; gallery defaults to `<= 28` max sigma and wraps animated backdrops in `RepaintBoundary`. | Unbounded multi-pass blurs on every list tile | Keeps 60/120 fps on Web and mobile even over animated backdrops. |
| **Zero Extra Dependencies** | Pure Flutter SDK (`flutter/material.dart`, `flutter/physics.dart`, `flutter/services.dart`, `dart:ui`) for both package and gallery (including lightweight regex Dart highlighter). | Third-party syntax highlighters / animation libs | Eliminates platform/Web version friction and keeps package footprint minimal. |
| **Backward Compatibility** | Keep existing `GlassSurface({child, borderRadius = 24, blurSigma = 16, tint})` defaults and constructor parameters intact while adding optional named parameters (`tier`, `elevation`, `padding`, `showSpecularRim`, `borderColor`, `clipBehavior`). | Breaking rewrite of `GlassSurface` | Existing imports and tests continue compiling unchanged. |

---

## 2. Visual System & Reusable Tokens (`GlassThemeData`)

Expose a `ThemeExtension<GlassThemeData>` (with convenience `GlassTheme.of(context)` fallback that auto-derives Light/Dark defaults from `Theme.of(context).brightness` even if the host app never registers the extension).

### 2.1 Color & Glass Material Tokens

#### Light Mode (`GlassThemeData.light()`)
- **Primary Ink:** `#122321` (Deep Pine Slate — WCAG AAA on frosted alabaster)
- **Secondary Ink:** `#3B5250` (Muted Mineral Slate — WCAG AA ≥ 4.8:1)
- **Disabled Ink:** `#6E8280` at `55%` opacity (`#8C6E8280`)
- **Primary Accent (Sea-Glass Teal):** `#1F7A70` (Hover `#18665D`, Pressed `#13524B`, On-Accent `#F7FCFB`)
- **Secondary Warm Accent (Sunlit Amber):** `#C97A36` (Highlight/indicator tint `#E89E5A`)
- **Semantic States:** Success `#1F845A` · Warning `#B86E14` · Danger `#C63D45` · Info `#2D6BB0`
- **Focus Ring:** `#126158` (`2.0px` stroke, `2.0px` outer offset)
- **Shadow:** `#1A102422` (`blurRadius: 20`, `offset: (0, 8)`)

#### Dark Mode (`GlassThemeData.dark()`)
- **Primary Ink:** `#EEF6F5` (Frost White)
- **Secondary Ink:** `#AEC2C0` (Pale Sea Mist — WCAG AA ≥ 6.2:1)
- **Disabled Ink:** `#7B908E` at `50%` opacity (`#807B908E`)
- **Primary Accent (Glacier Teal):** `#4EC4B6` (Hover `#63D1C4`, Pressed `#39AE9F`, On-Accent `#0C1E1C`)
- **Secondary Warm Accent (Copper Glow):** `#F0B27A`
- **Semantic States:** Success `#4CD199` · Warning `#F2B65A` · Danger `#F2747B` · Info `#7BB3F0`
- **Focus Ring:** `#6CE0D2` (`2.0px` stroke, `2.0px` outer offset)
- **Shadow:** `#52060B0D` (`blurRadius: 24`, `offset: (0, 10)`)

#### Four Reusable Glass Material Tiers (`GlassMaterialTier`)

| Tier | Use Case | Blur Sigma | Light Fill (`ARGB`) | Light Outer Rim / Top Specular | Dark Fill (`ARGB`) | Dark Outer Rim / Top Specular |
| --- | --- | --- | --- | --- | --- | --- |
| `subtle` | Nested chips, tracks, badges, secondary pills | `10` | `#66F7FBFA` (40%) | `#80FFFFFF` / `#B8FFFFFF` | `#4D192429` (30%) | `#2EFFFFFF` / `#4DFFFFFF` |
| `regular` | Default `GlassSurface`, cards, buttons, inputs, tabs | `16` | `#8CF7FBFA` (55%) | `#B3FFFFFF` / `#E6FFFFFF` | `#73182328` (45%) | `#3DFFFFFF` / `#66FFFFFF` |
| `prominent` | `GlassDialog`, `GlassSheet`, `GlassSelect` menu, `GlassToast` | `24` | `#B8F8FCFB` (72%) | `#CCFFFFFF` / `#F2FFFFFF` | `#A6141E24` (65%) | `#4DFFFFFF` / `#7AFFFFFF` |
| `tinted` | Primary CTA buttons, active tab lens, active switch/slider thumb | `14` | `#CC1F7A70` (80%) | `#99A8F0E8` / `#CCF0FFFD` | `#BD4EC4B6` (74%) | `#80C7FFF8` / `#B8FFFFFF` |

> **High-Contrast Adaptation (`MediaQuery.highContrastOf(context)`)**: Automatically raise fill alpha by `+0.22` (clamped to `0.94`), strengthen outer border alpha to `0.85` (Light `#1F7A70` / Dark `#9FECE3`), and ensure text contrast exceeds `7:1`.

#### Glass Surface Rim Anatomy (Layered Painting Order)
1. **Outer Focus Ring** (drawn *outside* `ClipRRect` via outer wrapper so it is never clipped).
2. **Outer Drop Shadow** (soft directional shadow painted behind `ClipRRect`).
3. **`ClipRRect(clipBehavior: Clip.antiAlias)`** (strictly bounded radius).
4. **`BackdropFilter(filter: ui.ImageFilter.blur(sigmaX, sigmaY, tileMode: ui.TileMode.clamp))`** (omitted when `blurSigma == 0`).
5. **Tinted Fill + Subtle Vertical Frost Gradient**: Top `fill` with `+6%` white luminance down to base `fill` at bottom.
6. **Pointer Hover Specular Sheen** (interactive controls on hover/drag): radial gradient (`radius: 0.9`, centered at normalized local pointer offset, alpha `0.18` Light / `0.12` Dark, fading to transparent).
7. **Inner Specular Top Edge & Outer Hairline Border**: `1.0px` outer stroke + `1.0px` top-edge linear highlight fading vertically over top `28%`.
8. **Sharp Foreground Child** (typography, icons, controls).

### 2.2 Geometry, Spacing & Typography Tokens

| Category | Tokens |
| --- | --- |
| **Border Radii** (`GlassRadii`) | `xs: 8`, `sm: 12`, `md: 16`, `lg: 24` (default `GlassSurface`), `xl: 28` (`GlassDialog`/`GlassSheet`), `pill: 999` (`GlassBadge`, `GlassSwitch`, `GlassSlideToConfirm`, pills) |
| **Spacing** (4pt grid) | `xxs: 4`, `xs: 8`, `sm: 12`, `md: 16`, `lg: 24`, `xl: 32` |
| **Control Heights** | `sm: 36`, `md: 44` (default; mobile hit target padded to `48px`), `lg: 52` |
| **Typography** | System UI sans (`ThemeData.textTheme` sharp weights): Display `24/600` (`-0.4` tracking), Title `17/600`, Body `14/400` (`1.45` height), Label `13/600`, Micro/Badge `11/600` (`+0.3` tracking). Numeric readouts use `FontFeature.tabularFigures()`. Code panel uses platform monospace (`SF Mono` / `JetBrains Mono` / `Cascadia Mono` / `monospace`, `12.5px`, `1.5` height). |

### 2.3 Motion & Spring Physics Tokens (`GlassMotion`)

Implemented with `package:flutter/physics.dart` (`SpringDescription` + `SpringSimulation`):

| Preset | `mass` | `stiffness` | `damping` | Usage |
| --- | --- | --- | --- | --- |
| `snappy` | `1.0` | `520` | `32` | Button press/release, checkbox tick, switch thumb flip, focus transitions |
| `tactile` | `1.0` | `380` | `26` | `GlassSegmentedTabs` sliding lens, `GlassActionButton` width/state morph, `GlassSlider` lens expand |
| `gentle` | `1.0` | `260` | `28` | `GlassDialog` rise, `GlassSheet` open/close, `GlassSelect` menu unfold, `GlassToast` arrive |
| `rubberBand` | `1.0` | `320` | `22` | `GlassSlideToConfirm` early-release snap-back, `GlassSheet` overscroll rebound |
| `errorShake` | — | 3-cycle damped sine, `320ms`, `±6px` X | — | `GlassTextField` validation error feedback |

- **Reduced Motion Rule**: When `MediaQuery.disableAnimationsOf(context)` is `true` OR `GlassThemeData.reducedMotion == true` (exposed as a live toggle in the Gallery):
  - All spring overshoots, lens stretches, error shakes, and animated backdrop drifts stop immediately.
  - Transitions fall back to a `120ms` `Curves.easeOut` opacity/color cross-fade (no translation bounce, no scale overshoot).

---

## 3. Six-Platform Strategy & Ergonomics

All 6 Flutter targets (`ios`, `android`, `macos`, `windows`, `linux`, `web`) share one Dart widget library with platform-aware ergonomics:

| Dimension | Mobile (`iOS`, `Android`) | Desktop (`macOS`, `Windows`, `Linux`) | Web (`Chrome/Safari/Firefox`) |
| --- | --- | --- | --- |
| **Pointer & Hover** | Touch-first; hover sheen inactive on touch, press swell triggers on `onTapDown`. | Full `MouseRegion` hover sheen, `SystemMouseCursors.click` / `grab` / `grabbing` / `forbidden`, hover elevation. | Full hover sheen + touch fallback; pointer-type adaptive (`PointerDeviceKind`). |
| **Hit Targets** | Minimum `48 × 48 dp` interactive hit box (visual pill may be `36–44px` with transparent hit padding). | Minimum `36 × 36 px` visual/hit height; compact density supported. | Hybrid: `40–44px` default, responsive to viewport width. |
| **Haptics** | `HapticFeedback.selectionClick()` (tabs, switch, checkbox, slider ticks), `lightImpact()` (button press), `mediumImpact()` (slide confirmed). | No-op gracefully. | No-op gracefully. |
| **Keyboard & Shortcuts** | External keyboard / hardware Tab + Enter/Space supported. | Full Tab, Arrow keys, Escape, Enter/Space, `Cmd/Ctrl + K` gallery search, `Cmd/Ctrl + C` code copy. | Same as Desktop; respects browser focus ring & clipboard API (`Clipboard.setData`). |
| **Backdrop & Blur** | Bounded `ClipRRect` + `TileMode.clamp` on Impeller/Skia. | Bounded `ClipRRect` + `TileMode.clamp`; crisp DPI scaling. | CanvasKit/Wasm supported; Gallery includes a live `Blur: 0` option and `Reduced Motion` toggle to verify graceful fallback. |

> **Verification Honesty Rule (per `brief.md`)**: Hydrogen must generate all 6 platform runners in `example/` (`ios`, `android`, `macos`, `windows`, `linux`, `web`) and explicitly report which platforms were actually built/run on `mac-mini` vs. generated-only without claiming unrun platforms as verified.

---

## 4. Gallery Application Architecture & Responsive Layouts

### 4.1 Breakpoints & Layout Modes

| Mode | Viewport Width | Shell Structure |
| --- | --- | --- |
| **Narrow (Compact)** | `< 720px` | Single-column scaffold. Frosted top app bar (`56px`, safe-area aware) with Menu button (opens frosted navigation drawer/sheet), active Component Title, Theme toggle, and Backdrop toggle. Main vertical area: Live Preview Stage (`320–380px` height over chosen backdrop) + sticky segmented pill bar switching between **Controls**, **States**, and **Dart Code** in the lower panel. Zero horizontal scroll overflow. |
| **Medium** | `720px – 1079px` | Two-column shell: Left frosted navigation rail (`220px`) + Main Stage (Live Preview + bottom **States / Dart Code** tabs). Right Inspector opens as a frosted slide-over sheet via an `Inspect` icon button in the top bar. |
| **Wide** | `≥ 1080px` | Three-column Studio Workbench: Left frosted navigation rail (`240px`) + Center Stage (flexible, min `520px`, with Top Utility Bar, Live Interactive Canvas ~60% height, and Bottom Dual-Tab Dock for **States** & **Dart Code**) + Right Frosted Inspector (`300px`). |

### 4.2 Gallery Navigation & Screens
1. **Overview (`Showcase`)** — Default landing view:
   - Compact hero header (Title + Theme / Backdrop / Motion quick bar — no marketing fluff).
   - Responsive Bento grid (`1 col` Narrow, `2 cols` Medium, `3 cols` Wide) displaying live interactive mini-specimens of categorized components over the active backdrop. Tapping any specimen opens its component workbench.
2. **Component Workbench (16 Entries — 1:1 with Every Public Visual Component)**:
   - Grouped into 5 collapsible/cleanly labeled sections in the left rail / drawer:
     1. **Surfaces** (`GlassSurface`, `GlassCard`)
     2. **Actions** (`GlassButton`, `GlassActionButton`, `GlassButtonGroup`, `GlassSlideToConfirm`)
     3. **Selection** (`GlassSegmentedTabs`, `GlassSwitch`, `GlassCheckbox`, `GlassSelect`)
     4. **Inputs** (`GlassTextField`, `GlassSlider`)
     5. **Overlays & Feedback** (`GlassBadge`, `GlassDialog`, `GlassSheet`, `GlassToast`)
   - Left rail includes a compact `GlassTextField` search filter (`Cmd/Ctrl + K` focuses it) that filters components by name or interaction verb.

### 4.3 Static & Changing Backdrop Showcase
Every workbench stage sits over a dedicated `GalleryBackdrop` canvas (`RepaintBoundary`-isolated) controlled by a 4-option segmented switcher in the top bar:

1. **Coastal Mesh (Static)** — Default high-craft static layered mesh gradient (`#27857A`, `#7099DA`, `#F0BA88` in Light; `#0F2D33`, `#1E3554`, `#5E3E2E` in Dark) with crisp geometric architectural shapes & subtle grid lines behind the glass so blur refraction is immediately visible.
2. **Drift Aurora (Live Animated)** — Smoothly drifting luminous orbs + crossing diagonal architectural strips moving continuously behind the glass (`AnimationController` paused automatically when `Reduced Motion` is active or tab is hidden). Proves real-time backdrop blur over changing content.
3. **Editorial Pattern (High-Detail Static)** — High-contrast typographic + color-block mosaic (`#152623`, `#E89E5A`, `#27857A`, `#F6FAFA`) to stress-test foreground text legibility and blur boundary clipping.
4. **Studio Matte (Minimal)** — Subtle monochrome architectural paper/slate surface to verify glass rims and hierarchy even on quiet backgrounds.

> **Interactive Drag-Test Mode (Surfaces & Card demos):** On `GlassSurface` and `GlassCard` pages, include an inline **"Drag Surface"** toggle (`true` by default on `GlassSurface`) letting users drag the frosted panel freely across the backdrop bounds (with spring-clamped edges) to inspect live blur, `TileMode.clamp` cleanliness, and text sharpness.

### 4.4 State Preview Panel & Live Dart Code Panel

- **States Tab**: Renders a compact, horizontal-wrapping grid of labeled live specimens showing all relevant states side by side (`Idle`, `Hover/Focused`, `Pressed/Active`, `Selected`, `Loading`, `Disabled`, `Error`) over the active backdrop so designers/engineers inspect every visual state without toggling repeatedly.
- **Dart Code Tab**:
  - Displays **real, compilable Flutter Dart code** importing `package:frosted_glass/frosted_glass.dart`, dynamically regenerated from the current Inspector settings (e.g., changing `tier`, `blurSigma`, `size`, or `disabled` immediately updates the snippet).
  - Pure-Dart lightweight syntax highlighting (keywords, class names, strings, numbers, comments styled cleanly for Light & Dark modes).
  - Sticky top-right **Copy** `GlassButton(size: sm)` calling `Clipboard.setData(...)`, transitioning to `Copied ✓` for `1.8s` and emitting a `SemanticsService.announce('Code copied to clipboard', TextDirection.ltr)` announcement.

---

## 5. Complete Component Catalog (16 Public Visual Components)

Every public visual component exported by `lib/frosted_glass.dart` MUST appear in this matrix and have a dedicated gallery entry. Non-visual exports are limited to `GlassTheme`, `GlassThemeData`, `GlassMaterialTier`, `GlassRadii`, `GlassMotion`, and component option enums/data classes.

### 5.1 Master Component Matrix

| # | Component | Scope | Category | Verb | Primary Physics & Interaction | Required Preview States | Gallery Route ID |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `GlassSurface` | Baseline | Surfaces | `Frost` | Bounded blur + specular rim; gallery free-drag lens test | `Subtle`, `Regular`, `Prominent`, `Tinted`, `Blur=0` | `surface` |
| 2 | `GlassCard` | Baseline | Surfaces | `Hold` | Optional interactive tap/hover lift (`1.015x`) + pointer sheen | `Static`, `Interactive`, `Hover`, `Pressed`, `Selected` | `card` |
| 3 | `GlassButton` | Baseline | Actions | `Press` | Pointer hover sheen + spring press swell/compress (`0.965x`) + haptic | `Primary (Tinted)`, `Regular`, `Subtle`, `Hover`, `Pressed`, `Focused`, `Disabled` | `button` |
| 4 | `GlassActionButton` | **Extended** | Actions | `Merge` | Async state morph (`idle → busy → success/error`) with spring width & icon merge | `Idle`, `Busy`, `Success`, `Error`, `Disabled` | `action-button` |
| 5 | `GlassButtonGroup` | Baseline | Actions | `Share` | Unified continuous glass body, shared hairline dividers, roving focus & arrow nav | `Horizontal`, `Vertical`, `Selected Segment`, `Focused`, `Disabled Item` | `button-group` |
| 6 | `GlassSlideToConfirm` | Baseline | Actions | `Drag` | Horizontal glass thumb drag, progressive tint fill, ≥85% commit or spring-back | `Idle`, `Dragging`, `Confirming`, `Confirmed`, `Disabled` | `slide-to-confirm` |
| 7 | `GlassSegmentedTabs` | Baseline | Selection | `Travel` | Spring-driven floating glass lens sliding smoothly between segments + keyboard arrows | `2–4 Segments`, `Active Lens`, `Focused`, `Disabled` | `segmented-tabs` |
| 8 | `GlassSwitch` | Baseline | Selection | `Flip` | Glass thumb swells (`1.18x` width stretch) mid-travel while crossing frosted track | `Off`, `On`, `Pressed/Dragging`, `Focused`, `Disabled` | `switch` |
| 9 | `GlassCheckbox` | Baseline | Selection | `Tick` | Frosted glass cap + animated path-drawn checkmark + tristate dash + spring pop | `Unchecked`, `Checked`, `Indeterminate`, `Focused`, `Disabled` | `checkbox` |
| 10 | `GlassSelect` | Baseline | Selection | `Stretch` | Trigger unfolds into anchored frosted overlay menu (`CompositedTransformFollower`) | `Closed`, `Open`, `Selected`, `Focused`, `Disabled`, `Error` | `select` |
| 11 | `GlassTextField` | Baseline | Inputs | `Type` | Frosted input well, animated focus rim, morphing clear-pill button, error shake | `Empty`, `Focused`, `Filled + Clear`, `Error + Shake`, `Disabled` | `text-field` |
| 12 | `GlassSlider` | Baseline | Inputs | `Slide` | Thumb widens into frosted lens pill while dragged, floating value bubble, ticks | `Continuous`, `Discrete Steps`, `Dragging Lens`, `Focused`, `Disabled` | `slider` |
| 13 | `GlassBadge` | Baseline | Overlays | `Flow` | Compact frosted pill with optional pulse/status dot & semantic accent tint | `Neutral`, `Accent`, `Success`, `Warning`, `Danger`, `With Dot` | `badge` |
| 14 | `GlassDialog` | Baseline | Overlays | `Rise` | Frosted modal pane rises with spring scale (`0.94 → 1.0`) over blurred dimmed scrim | `Standard`, `Alert/Destructive`, `Form Dialog`, `Inline Preview` | `dialog` |
| 15 | `GlassSheet` | **Extended** | Overlays | `Unfold` | Frosted bottom sheet (narrow) / side sheet (wide option) with drag handle & rubber-band dismiss | `Bottom Sheet`, `Side Sheet`, `Dragging`, `Scrollable Content` | `sheet` |
| 16 | `GlassToast` | **Extended** | Overlays | `Arrive` | Floating frosted toast stack with spring entrance, auto-dismiss bar, swipe-to-dismiss | `Info`, `Success`, `Warning`, `Error`, `With Action`, `Stacked` | `toast` |

---

### 5.2 Per-Component Detailed Specifications

#### 1. `GlassSurface` (Baseline · `Frost`)
- **API (Backward-Compatible)**:
  ```dart
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blurSigma = 16,
    this.tint,
    this.tier = GlassMaterialTier.regular,
    this.padding,
    this.borderColor,
    this.showSpecularRim = true,
    this.showShadow = true,
    this.clipBehavior = Clip.antiAlias,
  });
  ```
- **Notes**: If `tint` is passed explicitly, it overrides `tier`'s fill color. If `blurSigma` is explicitly set to `0`, skip `BackdropFilter` entirely.
- **Gallery Inspector**: Tier (`subtle`/`regular`/`prominent`/`tinted`), Blur Sigma (`0–32`), Radius (`8–32`), Specular Rim toggle, Drag Surface toggle.

#### 2. `GlassCard` (Baseline · `Hold`)
- **Anatomy**: Built atop `GlassSurface` with optional `header`, `child`, `footer`, `padding` (`EdgeInsets.all(20)`), and optional `onTap` / `selected` state.
- **Interaction**: When `onTap != null`, enables pointer hover sheen, subtle spring scale (`1.0 → 1.012` on hover, `0.985` on press), and highlighted accent rim when `selected == true`.
- **Gallery Inspector**: Interactive toggle, Selected toggle, Material Tier, Blur Sigma, Radius.

#### 3. `GlassButton` (Baseline · `Press`)
- **API**: `onPressed`, `child`, `leading`, `trailing`, `variant` (`regular` | `tinted` | `subtle`), `size` (`sm: 36` | `md: 44` | `lg: 52`), `borderRadius` (default `pill` or `14`), `expanded` (bool), `semanticLabel`.
- **Interaction**: Hover shifts specular sheen to cursor position and boosts rim luminosity (`+15%`); press compresses with `snappy` spring (`scale: 0.965`), releases with subtle spring settle; `onPressed == null` dims ink to `Disabled Ink` and disables hover/press response.
- **Gallery Inspector**: Variant, Size, Leading Icon toggle, Full Width toggle, Disabled toggle.

#### 4. `GlassActionButton` (Extended · `Merge`)
- **API**: `state` (`GlassActionState.idle | busy | success | error`), `onPressed`, `idleLabel`, `busyLabel`, `successLabel`, `errorLabel`, `idleIcon` (default `Icons.arrow_forward_rounded`), `size`.
- **Interaction**: Inspired by `Merge` — at idle, a miniature glass droplet pill holds the trailing arrow right beside the label inside the button; upon tap/busy, the droplet merges inward into a sleek spinner while width animates smoothly (`tactile` spring), then resolves to a crisp emerald checkmark (`success`) or crimson retry (`error`).
- **Gallery Inspector**: Simulated outcome (`Success` / `Error`), Trigger Live Async Cycle button, Forced State selector, Disabled toggle.

#### 5. `GlassButtonGroup` (Baseline · `Share`)
- **API**: `items` (`List<GlassButtonGroupItem>` with `label`, `icon`, `onPressed`, `selected`, `enabled`), `axis` (`Axis.horizontal | Axis.vertical`), `size`, `tier`.
- **Interaction**: All items share ONE continuous bounded `GlassSurface` shell with `1px` translucent internal hairlines (`#26FFFFFF` Dark / `#40122321` Light). Hovering any segment sweeps a shared pointer sheen across the unified glass body; pressing slightly swells the active segment highlight inside the clipped container.
- **Keyboard**: Roving focus (`FocusTraversalGroup`), single logical toolbar group; `←/→` (or `↑/↓` when vertical) moves focus between enabled segments, `Enter/Space` activates.
- **Gallery Inspector**: Orientation (Horizontal/Vertical), Icon-only vs Label+Icon, Selection toggle, Disabled item toggle.

#### 6. `GlassSlideToConfirm` (Baseline · `Drag`)
- **API**: `label` (e.g. `'Slide to deploy'`), `confirmingLabel`, `confirmedLabel`, `onConfirmed` (`FutureOr<void> Function()`), `state` (`idle | confirming | confirmed`), `enabled`, `accentColor`, `resettable`.
- **Anatomy**: `56px` tall pill-shaped `subtle` frosted track with centered shimmering/sharp label and a `48 × 48px` `tinted` glass circular/pill thumb at the leading edge (`4px` inset).
- **Drag Interaction**:
  - Horizontal drag tracks thumb from `0.0` to `1.0` progress.
  - Progressive frosted accent trail fills smoothly behind the thumb while the idle prompt fades (`opacity = (1 - progress * 1.6).clamp(0, 1)`).
  - **Commit condition**: Releasing at `progress >= 0.85` OR fast forward fling (`velocity > 700 px/s` past `0.55`) locks thumb at end, triggers `HapticFeedback.mediumImpact()`, enters `confirming` (spinner) → `confirmed` (emerald checkmark).
  - **Early release**: Thumb snaps back to `0.0` using `rubberBand` spring simulation.
  - **Keyboard Accessibility**: Focusable as a button; pressing `Enter` or `Space` activates confirmation directly (with hint `'Double tap or press Enter to confirm'`).
- **Gallery Inspector**: Reset button, Async delay simulation toggle, Disabled toggle, Accent tint.

#### 7. `GlassSegmentedTabs` (Baseline · `Travel`)
- **API**: `tabs` (`List<GlassTabItem>` with `label`, `icon`, `enabled`), `selectedIndex`, `onChanged`, `size`, `expanded` (equal-width segments vs intrinsic).
- **Interaction**: A floating elevated frosted `GlassSurface` lens slides horizontally behind the active tab label using `tactile` spring physics (measured via `LayoutBuilder` / `RenderBox` geometry). During travel, the lens slightly compresses height (`-2px`) and widens slightly (`+4px`) for tactile motion cues (disabled in Reduced Motion). Supports drag-scrubbing across segments as well as tap and `←/→` arrow keys.
- **Gallery Inspector**: Tab count (`2`, `3`, `4`), Icons toggle, Expanded width toggle, Disabled tab toggle.

#### 8. `GlassSwitch` (Baseline · `Flip`)
- **API**: `value`, `onChanged`, `label`, `semanticLabel`, `accentColor`, `enabled`.
- **Anatomy**: `56 × 32px` frosted track (`subtle` when off, `tinted` translucent accent when on) + `26px` frosted glass thumb (`3px` inset).
- **Interaction**: Pressing or dragging horizontally stretches the thumb horizontally (`26px → 32px` pill, `snappy` spring) and brightens its specular rim as it glides across the track; releasing past midpoint toggles `value` with `selectionClick` haptic.
- **Gallery Inspector**: Value toggle, With Label toggle, Accent color, Disabled toggle.

#### 9. `GlassCheckbox` (Baseline · `Tick`)
- **API**: `value` (`bool?`), `tristate` (`bool`), `onChanged`, `label`, `enabled`, `accentColor`.
- **Anatomy**: `24 × 24px` rounded square (`radius: 7px`) wrapped in `48 × 48` touch target when standalone; frosted `regular` glass cap at rest, shifting to `tinted` frosted glass when checked/indeterminate.
- **Interaction**: Spring scale pop (`0.88 → 1.04 → 1.0`) while a custom `CustomPainter` draws the rounded checkmark stroke (`180ms`) or indeterminate dash.
- **Gallery Inspector**: Tristate toggle, Value (`Off`/`On`/`Mixed`), Label toggle, Disabled toggle.

#### 10. `GlassSelect<T>` (Baseline · `Stretch`)
- **API**: `items` (`List<GlassSelectItem<T>>`), `value`, `onChanged`, `placeholder`, `label`, `errorText`, `enabled`, `maxMenuHeight` (`260px`).
- **Interaction**:
  - Trigger button shows selected item + rotating chevron (`180°` spring).
  - Opening mounts an `OverlayPortal` anchored via `CompositedTransformTarget`/`Follower` with viewport-aware flip (opens upward if insufficient bottom space).
  - Menu unfolds from trigger edge with `gentle` spring scale (`0.94 → 1.0`) and opacity; uses `prominent` glass tier so menu text stays ultra-legible over any backdrop.
  - Keyboard: `Enter/Space/↓` opens, `↑/↓` highlights option, `Enter` commits, `Escape` or outside tap dismisses.
- **Gallery Inspector**: Placeholder vs Preselected, Error message toggle, Disabled toggle, Leading icons toggle.

#### 11. `GlassTextField` (Baseline · `Type`)
- **API**: `controller`, `focusNode`, `label`, `hintText`, `helperText`, `errorText`, `prefixIcon`, `showClearButton` (`true`), `obscureText`, `enabled`, `onChanged`, `onSubmitted`.
- **Anatomy**: Frosted `regular` glass well (`radius: 14px`, `48px` height) with subtle inner bottom shadow + crisp animated focus border (`1.5px` accent color).
- **Interaction**:
  - When text becomes non-empty and `showClearButton` is true, a compact circular frosted clear button springs into the trailing slot (`scale 0.6 → 1.0`) and smoothly recedes when cleared.
  - When `errorText` transitions from null to non-null (or on explicit validation trigger), the field performs `errorShake` horizontal oscillation (suppressed in Reduced Motion) and slides the error message in beneath the well (`160ms`).
- **Gallery Inspector**: Error state + "Trigger Shake" button, Prefix Icon toggle, Password/Obscure toggle, Clear Button toggle, Disabled toggle.

#### 12. `GlassSlider` (Baseline · `Slide`)
- **API**: `value`, `min` (`0.0`), `max` (`1.0`), `divisions`, `onChanged`, `onChangeStart`, `onChangeEnd`, `labelFormatter`, `showValueBubble` (`true`), `enabled`.
- **Anatomy**: `8px` tall `subtle` frosted track with rounded ends, active accent frosted fill, optional discrete tick marks, and a `24 × 24px` frosted circular thumb at rest.
- **Interaction**:
  - On pointer down / drag, the thumb morphs via `tactile` spring into a wider `36 × 26px` frosted glass lens pill with heightened rim luminance, and a floating `GlassBadge`-style value bubble rises `10px` above the thumb showing the tabular readout.
  - Supports tap-to-seek, drag scrubbing, and keyboard `←/→` (`5%` step or 1 division; `Shift + ←/→` for `10%`, `Home`/`End` for min/max).
- **Gallery Inspector**: Continuous vs Discrete (`divisions: 5` / `10`), Show Value Bubble toggle, Disabled toggle.

#### 13. `GlassBadge` (Baseline · `Flow`)
- **API**: `label`, `tone` (`neutral | accent | success | warning | danger`), `leadingIcon`, `showDot` (`false`), `pulseDot` (`false`), `size` (`sm | md`).
- **Anatomy**: Pill-shaped `subtle`/`tinted` glass capsule (`22px` or `28px` height), crisp `11px` semi-bold uppercase or title-case label, optional `6px` luminous status dot (gentle pulse disabled in Reduced Motion).
- **Gallery Inspector**: Tone selector, Size, Status Dot toggle, Pulse toggle, Leading Icon toggle.

#### 14. `GlassDialog` (Baseline · `Rise`)
- **API**: `showGlassDialog<T>({context, title, content, actions, barrierDismissible = true, maxWidth = 440})` + `GlassDialog` widget (directly embeddable inline inside gallery preview frame without blocking the entire app).
- **Anatomy**: `prominent` frosted pane (`radius: 28px`, padding `24px`) rising above a softly dimmed (`#590B1517`) + lightly blurred (`sigma: 6`) barrier scrim.
- **Interaction**: Enters with `gentle` spring (`scale 0.94 → 1.0`, `translateY: +16px → 0`, fade `0 → 1`); `Escape` or barrier tap dismisses unless `barrierDismissible == false`.
- **Gallery Preview**: Shows BOTH an interactive **Inline Live Stage Specimen** (so users immediately see the frosted pane over the live backdrop) AND a **"Launch Modal Dialog"** button to test full-screen scrim, focus trap, and Escape dismissal.

#### 15. `GlassSheet` (Extended · `Unfold`)
- **API**: `showGlassSheet<T>({context, builder, side = GlassSheetSide.bottom, initialChildSize, isDismissible = true})` + `GlassSheet` inline container widget.
- **Anatomy**:
  - **Bottom Sheet** (default on Narrow): Top-rounded `28px` `prominent` frosted panel with a centered `40 × 4px` translucent pill drag handle.
  - **Side Sheet** (optional on Wide): Leading-rounded `28px` `prominent` frosted panel anchored to trailing edge (`360px` width).
- **Drag Interaction**: Dragging the handle downward tracks 1:1 with the finger/pointer; dragging upward beyond open extent applies `0.25x` rubber-band resistance and rebounds via `rubberBand` spring. Dismisses when dragged past `35%` height or flicked (`velocity > 600 px/s`).
- **Gallery Preview**: Inline preview + **"Open Bottom Sheet"** and **"Open Side Sheet"** live triggers.

#### 16. `GlassToast` (Extended · `Arrive`)
- **API**: `GlassToastController` / `GlassToastOverlay` + `GlassToast` widget (`title`, `message`, `tone`, `actionLabel`, `onAction`, `duration = 4s`).
- **Anatomy**: Compact `prominent` frosted pill/card (`maxWidth: 380px`, `radius: 18px`) anchored top-center (Wide) or bottom-center above safe area (Narrow), with tone icon, concise 1–2 line message, optional compact `GlassButton(size: sm)` action, and subtle bottom auto-dismiss progress hairline.
- **Interaction**: Arrives with `gentle` spring lift (`translateY: 16px → 0`). Up to 3 visible toasts stack cleanly (older toasts scale down `0.95`, `0.90` with vertical peek offset). Each toast supports horizontal or vertical swipe-to-dismiss with spring return if below threshold.
- **Gallery Preview**: Inline specimens of all 4 tones + live **"Show Toast"** and **"Stack 3 Toasts"** buttons.

---

## 6. Keyboard Navigation & Accessibility Specification

| Requirement | Concrete Implementation Contract |
| --- | --- |
| **Keyboard Reachability** | Every interactive component uses `FocusableActionDetector` (or Flutter's built-in focusable primitives) with `Shortcuts` + `Actions` for `ActivateIntent` (`Enter`/`Space`), `DismissIntent` (`Escape`), and directional arrows where applicable (`GlassButtonGroup`, `GlassSegmentedTabs`, `GlassSlider`, `GlassSelect`). |
| **Gallery Shortcuts** | `Cmd/Ctrl + K` focuses sidebar search; `Escape` clears search or closes overlays/drawers; `Tab` traverses Rail → Stage → Inspector in logical reading order. |
| **Focus Indicator** | Drawn **outside** `ClipRRect` (`2px` solid `GlassThemeData.focusRingColor` with `2px` transparent gap) so focus rings are crisp and never clipped. Visible on keyboard navigation (`FocusManager.instance.highlightMode == FocusHighlightMode.traditional`). |
| **Semantics Tree** | Every component exposes accurate `Semantics`: `button`, `toggled` (`GlassSwitch`), `checked`/`mixed` (`GlassCheckbox`), `selected` (`GlassSegmentedTabs`, `GlassCard`), `slider` + `value` + `onIncrease`/`onDecrease` (`GlassSlider`), `textField` (`GlassTextField`), `liveRegion: true` (`GlassToast`, error messages, copy confirmation). |
| **Text Contrast & Scaling** | Minimum WCAG AA (`4.5:1` body, `3:1` large text/UI controls) in both Light & Dark across all 4 backdrops. All layouts and components tolerate `MediaQuery.textScalerOf(context)` up to `2.0x` without `RenderFlex` overflow or clipped labels. |
| **Reduced Motion** | Honors `MediaQuery.disableAnimationsOf(context)` globally AND gallery's manual `Reduced Motion` toggle. Disables spring overshoot, shimmer/pulse, error shake, and animated backdrop drift. |

---

## 7. Real Dart Snippet & Copy Contract

Each component's gallery entry provides a `String buildSnippet(InspectorState state)` generator (no stale hardcoded snippets that drift from controls):

```dart
import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

GlassButton(
  variant: GlassButtonVariant.tinted,
  size: GlassControlSize.md,
  leading: const Icon(Icons.auto_awesome_rounded, size: 18),
  onPressed: () {},
  child: const Text('Deploy Glass'),
)
```

- Snippets must be **valid, self-contained widget expressions** using the real public symbols from `package:frosted_glass/frosted_glass.dart`.
- Inspector mutations update the snippet on the same frame.
- Copy button writes plain UTF-8 Dart to `Clipboard.setData`, switches icon/label to `Copied ✓` for `1.8s`, and remains keyboard-activatable.

---

## 8. Acceptance Criteria & Verification Checklist for Hydrogen

Hydrogen should treat this checklist as the Definition of Done before final handoff:

### A. Package & API Integrity
- [ ] `lib/frosted_glass.dart` exports `GlassTheme`, `GlassThemeData`, tokens, and all **16** public visual components listed in §5.1.
- [ ] Existing `GlassSurface` constructor defaults (`borderRadius: 24`, `blurSigma: 16`, `tint`) remain backward-compatible.
- [ ] Every glass component uses bounded `ClipRRect` / `ClipPath` + `BackdropFilter` with `TileMode.clamp`, short-circuits when `blurSigma == 0`, and keeps foreground text sharp.
- [ ] Zero third-party runtime dependencies added to `pubspec.yaml` or `example/pubspec.yaml` (pure Flutter SDK).

### B. Gallery Completeness & UX
- [ ] All **16** visual components have a 1:1 gallery entry plus the **Overview (`Showcase`)** landing view.
- [ ] Switching **Light / Dark** themes updates tokens, surfaces, rims, backdrops, and code highlighting seamlessly.
- [ ] Switching **Static** (`Coastal Mesh`, `Editorial Pattern`, `Studio Matte`) and **Animated** (`Drift Aurora`) backdrops visibly demonstrates live refraction behind glass without UI stutter.
- [ ] Every component page shows: (1) Live Interactive Preview synced to Inspector controls, (2) Multi-State Specimen Matrix, (3) Live-updated real Dart snippet with working Copy button + feedback.
- [ ] Responsive layouts verified at **Narrow (`390×844`)**, **Medium (`834×1194`)**, and **Wide (`1440×900`)** with zero `RenderFlex` overflow warnings.

### C. Interaction, Physics & Accessibility
- [ ] Spring physics implemented for press, tab lens travel, switch thumb swell, slider lens expansion, slide-to-confirm snap-back, dialog rise, sheet drag-dismiss, and toast stack/swipe.
- [ ] `Reduced Motion` toggle and `MediaQuery.disableAnimations` stop backdrop drift, spring overshoot, pulses, and error shakes.
- [ ] Full keyboard walkthrough works (`Tab`, `Shift+Tab`, `Enter`, `Space`, `Arrows`, `Escape`, `Cmd/Ctrl+K`) with visible unclipped focus rings and accurate `Semantics`.
- [ ] Passes widget tests covering: all 16 components render in Light & Dark without exceptions, `GlassSlideToConfirm` drag/snap-back & commit, `GlassSegmentedTabs` selection travel, `GlassTextField` clear & error state, copy-to-clipboard action, and `2.0x` text scale overflow safety.

### D. 6-Platform Runners & Honest Verification Evidence
- [ ] `example/` contains valid Flutter platform runners for all 6 platforms (`ios`, `android`, `macos`, `windows`, `linux`, `web`).
- [ ] Run targeted `flutter analyze` and focused widget tests on `mac-mini` (no unnecessary full-suite loops, no manual CI polling).
- [ ] Capture and archive real screenshots on available `mac-mini` targets covering Light & Dark × Wide & Narrow layouts (plus interactive drag/overlay evidence) and clearly distinguish verified targets from generated-only targets.
