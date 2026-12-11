# Global Reference-Fidelity Design Specification — Flutter Frosted Glass

> [!IMPORTANT]
> **Scope Update (Supersedes Prior Single-Component & Coastal Frost Specs):**  
> Per explicit user correction, the earlier **single-component-only scope** and **original Coastal Frost teal palette** (`docs/design.md` v1 & `docs/slide-to-confirm-exemplar-design.md` v2-partial) are **VOID / SUPERSEDED**.  
> The authoritative goal is now **global visual-language and color-system restoration** faithful to [`bilalgursen/liquid-glass`](https://github.com/bilalgursen/liquid-glass) (MIT License), implemented natively with Flutter's built-in frosted glass (`ClipRRect`/`ClipOval` + `BackdropFilter(TileMode.clamp)` + pure-Flutter vector/gradient optics — **never claiming true WebGL2 refraction**).

> **Design Owner:** Gemini 4 Neon  
> **Implementation Owner:** Gemini 4 Hydrogen (`mac-mini`)  
> **Branch:** `design/reference-fidelity` (branch-isolated; do **not** merge to `main`, do **not** manually trigger or poll CI)  
> **Scope Coverage:** Entire default Demo (**Overview, Navigation, Component Page Chrome, Preview Stage, Code Panel, Secondary Inspector**) + Shared default library theme (**`GlassThemeData.light()` & `GlassThemeData.dark()`**) + Default states & semantic colors of **all 16 exported components**, with **`GlassSlideToConfirm`** continuing as the deep motion & material benchmark.  
> **Preserved Contracts:** Package name `frosted_glass`, all **16** exported visual components, backward-compatible public APIs, custom re-theming (`GlassThemeData.copyWith` / `accentColor` / `tint`), 6-platform support (`ios`, `android`, `macos`, `windows`, `linux`, `web`), and Preview / States / Copyable Dart Code capabilities.  
> **MIT Attribution:** Preserve MIT copyright/permission notice for `bilalgursen/liquid-glass` in [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md) (see §0.2). Do **not** reuse reference brand logos, sponsor blocks, or brand assets.

---

## 0. Global Restoration Principles & License Contract

### 0.1 Five Non-Negotiable Visual Principles
1. **Kill the Teal & Gradient Wash Completely:** Remove default sea-glass teal (`#1F7A70` / `#4EC4B6`) and global pastel/aurora gradient backdrops from default themes and default Demo chrome. Restore the reference's crisp monochrome neutral gallery architecture (`#FBFBFC` / `#08090A` canvas, `#ECECEE` / `#121315` preview stage, `#FFFFFF` / `#0D0E10` elevated cards, `#F6F6F7` / `#0D0E10` code well).
2. **Restrained Precision Accent (`#3291FF`):** Reserve `#3291FF` (`--brand`; Light focus ring `#2788F5`) strictly for focus rings, text selection, active/checked semantic controls (`GlassSwitch`, `GlassCheckbox`, `GlassSlider`, `GlassSlideToConfirm` default fill, `GlassButton(variant: tinted)`, `GlassBadge(tone: accent)`, `GlassDialog` primary CTA). **Never** tint sidebars, headers, unselected tracks, or whole panels with brand blue or teal.
3. **Scene-Local Color Only:** Accent hues like vivid orange (`#FF6B00` on the `Slide to Confirm` contextual stage) belong strictly to a specific contextual stage scene where they serve a real interaction/reflection role — never paint them uniformly across unrelated areas.
4. **Glass Concentrated on Interactive Controls, Weak Hairlines on Chrome:** Navigation rails, top bars, page headers, cards, and code panels are quiet, flat, hairline-bordered editorial surfaces (`rgba(0,0,0,0.08)` Light / `rgba(255,255,255,0.075)` Dark). Put frosted glass (`BackdropFilter` + specular rim + layered contact/lift shadows) on the interactive controls themselves so every glass object immediately commands visual gravity.
5. **Honest Pure-Flutter Frosted Glass + Custom Theming Intact:** Implement every optical highlight, specular rim, shadow, dome fill, membrane bulge, and spring animation with pure Flutter SDK primitives (zero GLSL shaders, zero platform channels, zero third-party runtime packages). Never claim real WebGL2 refraction in copy, docs, or verification reports. Keep `GlassThemeData.copyWith(...)` and per-widget `accentColor`/`tint` overrides fully functional so host apps can still customize colors freely.

### 0.2 MIT License & Attribution Requirement
- Reference source: [`bilalgursen/liquid-glass`](https://github.com/bilalgursen/liquid-glass) (`src/styles.css` and component design/motion specifications), licensed under **MIT License — `Copyright (c) 2026 Bilal Abdullah Gürşen`**.
- Keep the verbatim MIT notice in [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md) and link to it from `README.md` / gallery footer notice.
- Keep our package identity (`frosted_glass` / `Flutter Frosted Glass`); do **not** copy the reference site's brand logo, sponsors sidebar, or unrelated marketing copy.

---

## 1. Exact Reference Color Role Mapping (`src/styles.css` → Flutter Tokens)

Every value below is audited directly against [`bilalgursen/liquid-glass/src/styles.css`](https://github.com/bilalgursen/liquid-glass/blob/main/src/styles.css) and live pages (`/`, `/docs/button`, `/docs/tabs`, `/docs/slide-to-confirm`).

### 1.1 Site & Chrome Surfaces (Gallery Shell, Overview, Nav, Stage, Code)

| Reference CSS Token | Role | Light Value (`Color`) | Dark Value (`Color`) | Flutter Usage |
| --- | --- | --- | --- | --- |
| `--background` | Page canvas & left rail bg | `#FBFBFC` (`0xFFFBFBFC`) | `#08090A` (`0xFF08090A`) | `Scaffold.backgroundColor`, `GalleryBackdropKind.referenceStage` default canvas, sidebar bg |
| `--surface` / `--card` | Elevated card / top bar / popover | `#FFFFFF` (`0xFFFFFFFF`) | `#0D0E10` (`0xFF0D0E10`) | Overview card outer shell, Showcase frame header bar, modal/drawer base |
| `--muted` | Subtle hover / active nav row / quiet pill | `#F3F3F5` (`0xFFF3F3F5`) | `#131416` (`0xFF131416`) | Active left-nav row fill, subtle pill tabs, secondary chips |
| `--stage` | Preview plinth canvas | `#ECECEE` (`0xFFECECEE`) | `#121315` (`0xFF121315`) | Live component Preview Stage background & Overview mini-stage well |
| `--code` | Dart code block surface | `#F6F6F7` (`0xFFF6F6F7`) | `#0D0E10` (`0xFF0D0E10`) | `DartCodePanel` background |
| `--border` | Primary weak hairline (`1.0px`) | `rgba(0,0,0,0.08)` (`0x14000000`) | `rgba(255,255,255,0.075)` (`0x13FFFFFF`) | Sidebar divider, top bar rule, Preview/Code card frames, hairline dividers |
| `--border-strong` | Input / control hairline (`1.0px`) | `rgba(0,0,0,0.14)` (`0x24000000`) | `rgba(255,255,255,0.14)` (`0x24FFFFFF`) | Outlined controls, inputs, button-group hairlines |
| `--rail` | Editorial structural guide / stage grid | `rgba(10,20,40,0.075)` (`0x130A1428`) | `rgba(220,230,255,0.08)` (`0x14DCE6FF`) | Optional subtle centered grid behind clear `GlassButton` / `GlassSurface` |

### 1.2 Typography & Ink Hierarchy

| Reference CSS Token | Role | Light Value (`Color`) | Dark Value (`Color`) | Contrast Note |
| --- | --- | --- | --- | --- |
| `--foreground` | `primaryInk` | `#0B0B0C` (`0xFF0B0B0C`) | `#F4F4F5` (`0xFFF4F4F5`) | Headings, active labels, sharp control foregrounds (`> 14:1`) |
| `--muted-foreground` | `secondaryInk` | `#66666E` (`0xFF66666E`) | `#8E8F98` (`0xFF8E8F98`) | Descriptions, eyebrows, inactive nav items, inactive tab labels (`≥ 4.5:1`) |
| `--faint` | Tertiary metadata / dimmed track label | `#6E6E75` (`0xFF6E6E75`) | `#7C7D85` (`0xFF7C7D85`) | File tags, secondary captions, dimmed shimmer base |
| — | `disabledInk` | `0x610B0B0C` (38%) | `0x61F4F4F5` (38%) | Disabled labels & icons (paired with `0.40` control opacity) |

### 1.3 Brand Accent, Focus Ring & Semantic Colors (`GlassThemeData`)

| Reference Role / Token | Flutter Field | Light Value (`Color`) | Dark Value (`Color`) | Usage Scope |
| --- | --- | --- | --- | --- |
| `--brand` | `accent` | `#3291FF` (`0xFF3291FF`) | `#3291FF` (`0xFF3291FF`) | Primary tinted CTA, `GlassSlideToConfirm` default fill, `GlassSwitch` on-track, `GlassCheckbox` checked, `GlassSlider` active track, `GlassBadge(accent)` |
| — | `accentHover` | `#1F82F5` (`0xFF1F82F5`) | `#4CA1FF` (`0xFF4CA1FF`) | Hover tint on accented controls |
| — | `accentPressed` | `#1672DC` (`0xFF1672DC`) | `#2382F0` (`0xFF2382F0`) | Pressed tint on accented controls |
| — | `onAccent` | `#FFFFFF` (`0xFFFFFFFF`) | `#FFFFFF` (`0xFFFFFFFF`) | Foreground text/icons over `#3291FF` |
| `--ring` | `focusRingColor` | `#2788F5` (`0xFF2788F5`) | `#3291FF` (`0xFF3291FF`) | `2.0px` outer unclipped focus ring (`2.0px` offset) across ALL interactive controls |
| `--kind-new` | `success` | `#007044` (`0xFF007044`) | `#4FD6A0` (`0xFF4FD6A0`) | Success badges, toasts, confirmed states (use `#16A34A` / `#22C55E` if filled disc needs white ink) |
| `--kind-improved` | `info` | `#1B5BCC` (`0xFF1B5BCC`) | `#7CB0FF` (`0xFF7CB0FF`) | Info badges, updated micro-tags, info toasts |
| `--kind-fixed` | `warning` | `#954F00` (`0xFF954F00`) | `#F2C27B` (`0xFFF2C27B`) | Warning badges, toasts, fixed tags |
| `--kind-removed` / dialog destructive | `danger` | `#B4234A` (`0xFFB4234A`) / CTA `#FF383C` | `#F58AA6` (`0xFFF58AA6`) / CTA `#FF4245` | Error text, validation shake, destructive dialog buttons, error toasts |
| Stage scene warm action | `warmAccent` / `warmHighlight` | `#FF6B00` / `#FF8533` | `#FF6B00` / `#FF8533` | **Stage-scene only** (e.g. Slide-to-Confirm contextual neighbor button); **never** applied globally |

> **Additive `GlassThemeData` Surface Fields (Backward-Compatible):** Add optional fields (with defaults matching §1.1) or a clean palette helper on `GlassThemeData` (`pageBackground`, `surfaceColor`, `mutedSurface`, `stageSurface`, `codeSurface`, `borderColor`, `borderStrongColor`, `faintInk`) while keeping every existing constructor parameter/field intact (`primaryInk`, `secondaryInk`, `accent`, `warmAccent`, `subtle`, `regular`, `prominent`, `tinted`, etc.) so zero existing callers break.

### 1.4 Shared Default Glass Material Tiers (`GlassMaterialTier`) — Neutralized

Replace all teal/mint-tinted defaults in `GlassThemeData.light()` and `GlassThemeData.dark()` with pure neutral glass calibrated to the reference's clear-glass and frosted-surface layers (`glass-button.tsx`, `glass-card.tsx`, `glass-input.tsx`, `glass-dialog.tsx`, `glass-toast.tsx`):

| Tier | Blur Sigma | Light Fill (`ARGB`) | Light Outer Rim / Top Specular | Dark Fill (`ARGB`) | Dark Outer Rim / Top Specular |
| --- | --- | --- | --- | --- | --- |
| `subtle` | `10` | `#7AFFFFFF` (white 48%) | `#14000000` (black 8%) / `#CCFFFFFF` | `#14FFFFFF` (white 8%) | `#17FFFFFF` (white 9%) / `#38FFFFFF` |
| `regular` | `16` | `#99FFFFFF` (white 60% — matches `bg-white/60`) | `#1A000000` (black 10% — matches `border-black/10`) / `#EBFFFFFF` | `#1AFFFFFF` (white 10% — matches `bg-white/10`) | `#26FFFFFF` (white 15% — matches `border-white/15`) / `#52FFFFFF` |
| `prominent` | `24` | `#E0FFFFFF` (white 88%) | `#1A000000` (black 10%) / `#F5FFFFFF` | `#D1141518` (obsidian 82%) | `#1FFFFFFF` (white 12%) / `#5CFFFFFF` |
| `tinted` | `14` | `#EB3291FF` (`#3291FF` 92%) | `#4DFFFFFF` / `#B8FFFFFF` | `#E03291FF` (`#3291FF` 88%) | `#59FFFFFF` / `#B8FFFFFF` |

- **Shadows (Neutral Slate/Black — Zero Green Cast):**
  - Light: `shadowColor: Color(0x14000000)` (`black` 8%), `blurRadius: 16`, `offset: Offset(0, 4)` + tight contact `Color(0x0F000000)` `blurRadius: 3, offset: (0, 1)`.
  - Dark: `shadowColor: Color(0x52000000)` (`black` 32%), `blurRadius: 22`, `offset: Offset(0, 8)` + tight contact `Color(0x3D000000)` `blurRadius: 4, offset: (0, 2)`.
- **Recessed Neutral Track Token (Used by `GlassSegmentedTabs`, `GlassSlideToConfirm`, `GlassSwitch` off, `GlassSlider` inactive):**
  - Light: `Color(0x0F000000)` (`black` 6% — matches `bg-black/[0.06]`), **no outer border**.
  - Dark: `Color(0x1AFFFFFF)` (`white` 10% — matches `bg-white/[0.10]`), **no outer border**.
- **High Contrast (`MediaQuery.highContrastOf` || `GlassThemeData.highContrast`):**
  - Raise glass fill alpha by `+0.24` (clamped `0.94`), render crisp `1.5px` borders (`#0B0B0C` 65% Light / `#F4F4F5` 70% Dark; `#2788F5` / `#3291FF` for tinted), disable dim shimmer fade, and thicken focus ring to `2.5px`.

### 1.5 Code Panel Syntax Highlighting (`DartCodePanel`)

Directly mirror `styles.css` `--tok-*` variables on `--code` (`#F6F6F7` Light / `#0D0E10` Dark):

| Token Kind | Light (`#F6F6F7` bg) | Dark (`#0D0E10` bg) |
| --- | --- | --- |
| Plain text / punctuation | `#0B0B0C` | `#F4F4F5` |
| Keyword (`import`, `const`, `return`, `async`, `await`, `true`, `false`, `null`) | `#B4237E` | `#F37AC2` |
| String literal | `#0A7D55` | `#6FD3A3` |
| Class / Widget / Type name (`GlassButton`, `GlassSlideToConfirm`) | `#2463D6` | `#7CB0FF` |
| Named parameter / Number (`size:`, `blurSigma:`, `16`) | `#8A4F00` | `#F2C27B` |
| Comment (`// ...`, `/// ...`) | `#707078` (italic) | `#7B7B85` (italic) |

---

## 2. Typography Scale, Weights, Spacing & Motion Curves (`src/styles.css`)

| Role | Size | Weight | Line Height | Tracking | Usage |
| --- | --- | --- | --- | --- | --- |
| `landingHero` | `52–60 px` (Narrow `36 px`) | `w700` | `1.05` | `-2.0` | Overview landing headline (`Glass that bends...` equivalent, original Flutter copy) |
| `pageTitle` | `34 px` (Narrow `28 px`) | `w700` | `1.15` | `-0.8` | Component doc page H1 (`Button`, `Tabs`, `Slide to Confirm`, etc.) |
| `sectionTitle` (`--text-title`) | `22 px` | `w600` | `1.25` | `-0.3` | Section headings (`States`, `Examples`, `Overview` group headings) |
| `lead` (`--text-lead`) | `17 px` | `w400` | `1.60` | `0.0` | 1–2 line component page subtitle right beneath H1 |
| `body` (`--text-body`) | `15 px` | `w400` | `1.70` | `0.0` | Body prose & dialog/card descriptions |
| `bodySm` (`--text-body-sm`) | `14 px` | `w400–w500` | `1.50` | `0.0` | Secondary labels, inspector rows, medium controls |
| `ui` (`--text-ui`) | `13 px` | `w500` | `1.50` | `0.0` | Sidebar navigation items, small controls, code panel (`monospace`, `13px`, `1.55` height), preview tab bar |
| `caption` (`--text-caption`) | `12 px` | `w500` | `1.50` | `0.0` | Category eyebrows (`Components`, `Actions`), metadata, file names |
| `micro` (`--text-micro`) | `11 px` | `w600` | `1.45` | `+0.2` | Compact status pills (`16`, state labels, mono tags) |

- **Motion Curves (`styles.css`)**:
  - `easeOut`: `Cubic(0.23, 1.0, 0.32, 1.0)` (enter/exit, hover/press `150ms`, active scale `0.96`)
  - `easeInOut`: `Cubic(0.77, 0.0, 0.175, 1.0)` (on-screen shifts)
  - `easeDrawer`: `Cubic(0.32, 0.72, 0.0, 1.0)` (sliding sheets & drawers)
- **Whitespace & Frame Proportions**:
  - Outer horizontal padding on Wide (`≥ 1080px`): generous calm breathing room; centered editorial content measure **`maxWidth: 760–820px`** inside the main column (reference article width is `654px` inside a `1232px` container with `248px` left rail).
  - Preview Stage card: `borderRadius: 16px`, `1px` `--border`, top chrome bar height `44px` on `--surface` (`#FFFFFF` / `#0D0E10`) with hairline bottom divider, stage interior on `--stage` (`#ECECEE` / `#121315`), `minHeight: 340–380px`, generous internal padding (`32–48px`).

---

## 3. Full Gallery Chrome Architecture (Overview, Nav, Component Frame, Inspector)

### 3.1 Top Bar (`60–64 px`, `--background`, `1px` bottom `--border`)
- **Left**: Clean typography title **`Frosted Glass`** + quiet mono version tag (`Flutter · 16`). No reference logo/brand asset.
- **Center (Wide/Medium)**: Quiet floating pill nav (`--surface`, `1px` `--border`, subtle shadow `0 1px 4px rgba(0,0,0,0.04)`) with `Overview` and `Components` quick switches.
- **Right**: Minimal icon/pill actions:
  - Theme toggle (`Light` / `Dark` sun/moon icon button, `32×32px` quiet hover `--muted`)
  - **`Customize`** (`Icons.tune_rounded`) button opening the **secondary Inspector drawer** (closed by default on all breakpoints!)

### 3.2 Left Navigation Sidebar (`240 px` Wide / `216 px` Medium / Drawer Narrow)
- Flat `--background` (`#FBFBFC` / `#08090A`) separated by a single `1px` `--border` right rule (**NOT** a floating glass card!).
- Compact search field at top (`Cmd/Ctrl + K`, `--surface`/`--muted`, `1px` `--border`).
- Top entry: `Overview` (`selectedRouteId == null`).
- All **16 components** grouped under quiet `12px` `--muted-foreground` category headers (`Surfaces`, `Actions`, `Selection`, `Inputs`, `Overlays`):
  - Row height `32px`, `borderRadius: 8px`, `13px` `w500` text.
  - Inactive: `--muted-foreground`; Hover: `--muted` fill + `--foreground` text.
  - Active: `--muted` (`#F3F3F5` / `#131416`) fill + `--foreground` `w600` text (**NO saturated blue/teal active slab!**). Optional tiny muted right verb label (`Press`, `Drag`, `Travel`, etc. in `--faint` `11px`).

### 3.3 Overview Page (`OverviewShowcase` — Matching `/` Restraint + 16-Component Directory)
Replace the colorful pastel/teal Bento cards in `overview_showcase.dart` with two calm, reference-faithful bands on `--background`:
1. **Editorial Hero Band** (generous top/bottom padding `48–64px`, centered):
   - Bold display headline (`52px` Wide / `34px` Narrow, `w700`, `-1.8` tracking, `--foreground`): e.g. **`Frosted glass for Flutter.`**
   - Calm subtitle (`17px`, `--muted-foreground`): **`16 pure-Flutter components built on native bounded BackdropFilter across 6 platforms.`**
   - Centered live interactive `GlassSlideToConfirm` hero control (`size: xl` or `lg`, `label: 'Slide to explore'`, `showFill: false`, frosted white thumb on neutral recessed track — sliding it smoothly scrolls to or opens `GlassSlideToConfirm` / components grid!).
2. **All-16 Component Directory Grid** (`1 col` Narrow, `2 cols` Medium, `3 cols` Wide, `16px` gutter):
   - Each card uses `--surface` (`#FFFFFF` / `#0D0E10`), `borderRadius: 16px`, `1px` `--border` (hover `--border-strong`), padding `12px`.
   - Inside top: a clean `--stage` (`#ECECEE` / `#121315`, `borderRadius: 10px`, height `128px`) mini-plinth displaying a live interactive mini-specimen in its true neutral/reference palette!
   - Inside bottom: crisp `14px` `w600` `--foreground` component name + subtle `11px` `--faint` verb tag + 1-line `12.5px` `--muted-foreground` caption.

### 3.4 Component Page Frame (All 16 Components)
- Centered editorial column (`maxWidth: 820px`, scrollable):
  1. **Header Block**:
     - Eyebrow (`12px` `--muted-foreground`, e.g. `Actions`) + optional Prev / Next `28×28px` hairline icon buttons on the right.
     - H1 (`34px`, `w700`, `-0.8` tracking, `--foreground`, e.g. `GlassSlideToConfirm` or `Slide to Confirm` with class subtitle).
     - Lead description (`17px`, `--muted-foreground`, 1–2 concise lines).
  2. **Primary Unified Showcase Card** (`borderRadius: 16px`, `1px` `--border`, clipped cleanly):
     - **Top Bar (`44px`, `--surface`, `1px` bottom `--border`)**:
       - Left segmented pills (`height: 28px`, `borderRadius: 7px`): **`Preview`** (active pill `--muted`, `--foreground` `w600`) | **`States`** | **`Code`** (inactive transparent, `--muted-foreground`).
       - Right subtle controls: optional **`Reset`** text/icon button (when applicable), plus quiet filename/hint tag in `12px` monospace `--faint` (e.g. `glass_slide_to_confirm.dart`).
     - **Body**:
       - **`Preview` tab**: Calm `--stage` (`#ECECEE` / `#121315`) plinth (`minHeight: 340–380px`) hosting the live contextual component preview! If the user switches `Stage Backdrop` inside the Inspector to `Changing Motion` / `High-Contrast Pattern`, the plinth swaps behind the glass cleanly to prove live blur over moving content.
       - **`States` tab**: Clean grid of labeled live specimens on `--stage` (`#ECECEE` / `#121315`) inside `surface`-framed cells (`1px` `--border`, `11px` `--faint` uppercase label) so all states (`Idle`, `Hover/Focused`, `Active`, `Disabled`, `Error`, etc.) are inspectable at once.
       - **`Code` tab**: Full `DartCodePanel` on `--code` (`#F6F6F7` / `#0D0E10`) using exact §1.5 `--tok-*` syntax colors + sticky top-right hairline **`Copy`** button (`Copied ✓` + semantic announcement).

### 3.5 Secondary Inspector Drawer & Backdrop Presets
- Opened ONLY when the user clicks **`Customize`** in the top bar (or `Controls` tab/button on Narrow).
- Uses `GlassSheet(side: GlassSheetSide.trailing)` (`320px` width) on Wide/Medium, bottom sheet on Narrow, styled with `--surface`/`prominent` neutral glass + `1px` `--border`.
- Contains:
  1. Component-specific live options (immediately mutating both `Preview` and `Code` snippet) + `Reset` button.
  2. Global **Environment & Accessibility** section:
     - **Stage Surface**: `Reference Stage` *(default — calm `#ECECEE` / `#121315`)* · `Subtle Grid` *(centered hairline grid)* · `Changing Motion` *(refined neutral monochrome + subtle cool-blue/warm architectural drifting shapes to verify live `BackdropFilter` over moving content — NO garish cyan/orange neon gradients!)* · `High-Contrast Pattern` *(crisp neutral monochrome + accent architectural tiles)*.
     - **Theme**: Light / Dark toggle.
     - **Reduced Motion** switch.
     - **High Contrast** switch (newly exposed live in Inspector so users and verification captures can toggle `GlassThemeData.highContrast` directly!).

---

## 4. Complete 16-Component Reference Role & Default State Mapping

Every one of the **16 exported visual components** must adhere to these default material, color, and contextual preview roles (while still honoring explicit caller overrides like `accentColor`, `tint`, or `GlassThemeData.copyWith`):

| # | Component | Default Material & Resting Look (Light / Dark) | Active / Selected / Focus Color | Semantic / Disabled States | Default Contextual Preview Stage (`--stage`) |
| --- | --- | --- | --- | --- | --- |
| 1 | `GlassSurface` | Neutral `regular` glass (`white 60%`, `black 10%` rim / `white 10%`, `white 15%` rim), crisp top specular rim, soft neutral shadow | Focus `#2788F5` / `#3291FF` | `Blur = 0` clean fallback; `tinted` uses `#3291FF` | Draggable neutral frosted lens card over a subtle centered architectural hairline grid (matches `/docs/button` & `/docs/card` refraction grid feel) so blur & edge cleanliness read immediately. |
| 2 | `GlassCard` | Neutral frosted card (`white 70%` / `#282828` 70% or `white 10%`), `radius: 20–24`, hairline rim, sharp `--foreground` header/body | `selected`: `1.5px` `#3291FF` rim (no green tint!) | `disabled`: `0.40` opacity | Clean structured content card (e.g., compact audio/project summary card) over subtle grid or draggable stage; zero teal badge clutter. |
| 3 | `GlassButton` | **Reference `/docs/button` parity:** Default `regular` (clear frosted pill: Light `white 60%`, `black 10%` border, `#0B0B0C` text; Dark `white 10%`, `white 15%` border, `#F4F4F5` text), layered soft drop shadow, `0.96` active press scale | `variant: tinted` uses **`#3291FF`** fill + `#FFFFFF` text; Focus ring `#2788F5`/`#3291FF` | `disabled`: `0.40` opacity, no press scale | **Primary preview matches `/docs/button`:** Centered crisp clear frosted-glass pill (`Play` / `Get started`) over an ultra-subtle centered hairline grid (`--rail`) fading outward on `--stage`; States tab shows `Clear (Regular)`, `Tinted (#3291FF)`, `Subtle`, `Disabled`. |
| 4 | `GlassActionButton` | Neutral frosted pill (or `#0B0B0C` / `#F4F4F5` high-contrast action or `#3291FF` tinted option) with trailing frosted droplet holding arrow | Busy spinner merges droplet inward; Focus `#3291FF` | Success: `#007044`/`#4FD6A0` check; Error: `#B4234A`/`#F58AA6` retry; Disabled `0.40` | Clean single-action async pill (`Save changes` → `Saving…` → `Saved`) centered on `--stage` (no teal fill!). |
| 5 | `GlassButtonGroup` | Unified continuous neutral frosted pill (`white 60%` / `white 10%`) with `1px` `--border-strong` hairlines | Selected segment: subtle elevated `white`/`neutral-700` pill or `#3291FF` tinted icon; Focus `#3291FF` | Disabled item: `0.40` opacity | Clean compact 3-item toolbar (e.g., `Align` / `Stack` / `Share` or media controls) centered on `--stage`. |
| 6 | `GlassSlideToConfirm` | **Deep Motion & Material Benchmark (`/docs/slide-to-confirm`):** Flat borderless recessed neutral track (`black 6%` Light / `white 10%` Dark) + **6-layer pure-Flutter frosted-white glass thumb** (`#FFFFFF` radial dome, `#171717` dark icon, 3-contour specular rim, layered contact/lift shadows) + dim `ShaderMask` shimmer label | Drag: thumb clears (`BackdropFilter σ≈2.6`), swells `+12%`, stretches by speed, bulges track membrane (`4.3%`), catches directional neighbor color on facing bevel (`ambientTintColor`). Default `fillColor`: **`#3291FF`** (white text), lagging `TAIL` spring + concave neck bridge | Confirming: track retracts into circular ring (`DRAW`), status label beside ring, spinner; Confirmed: color dissolve (`#3291FF` or `confirmedColor` `#16A34A`/`#34D399`), 3-pt chevron→check morph + swell pop; Error: `#B4234A`/`#F58AA6` inline `errorLabel` + two-stage reopen; Disabled `0.40` | **Contextual Hero Scene on `--stage` (`#ECECEE` / `#121315`):** Left: `⚡ Bay 04 · Ready`, bold `84%`, `142 kW · 11 min left`; Right (`288px`): vivid scene-only **`#FF6B00`** (`Pause` / `Resume`) pill `16px` above `288 × 92 px` `GlassSlideToConfirm(size: xl, showFill: false, ambientTintColor: Color(0xFFFF6B00), label: 'Slide to unplug', confirmingLabel: 'Unlocking', confirmedLabel: 'Unplugged')`. Quiet footer toggle switches to **Trailing Fill (`#3291FF`) + Async** mode at the same `288 × 92 px` size! *(Full spring/layer specs in [`slide-to-confirm-exemplar-design.md`](./slide-to-confirm-exemplar-design.md) §3–§5.)* |
| 7 | `GlassSegmentedTabs` | **Reference `/docs/tabs` parity:** Flat borderless recessed neutral pill track (`black 6%` Light / `white 10%` Dark, `4px` inner padding); inactive labels `--muted-foreground` (`#66666E` / `#8E8F98`) | Active travelling glass lens: **neutral `#FFFFFF`** (Light, soft shadow `0 1px 3px rgba(0,0,0,0.10)`) / **`#404040` (`neutral-700`)** (Dark, crisp top specular edge), sharp `--foreground` text — **NO teal/blue lens wash!** While travelling, lens slightly clears/frosted-swells; Focus `#3291FF` | Disabled tab: `0.40` opacity | **Primary preview matches `/docs/tabs`:** Bold contextual metric (`52.1 km` + `Distance this week`, updating live when switching `Day / Week / Month / Year`!) centered above a 4-segment `GlassSegmentedTabs` on `--stage`. |
| 8 | `GlassSwitch` | Off track: recessed neutral (`black 10%` Light / `white 14%` Dark); Thumb: frosted white optical disc (`#FFFFFF` dome + layered drop shadow, swells horizontally while flipping) | On track: **`#3291FF`** (or custom `accentColor`; green `#34C759` optional via `accentColor`); Focus `#3291FF` | Disabled `0.40` opacity | Clean settings row card (`--surface`, `1px` `--border`) or centered labeled switch on `--stage`. |
| 9 | `GlassCheckbox` | Unchecked: neutral frosted rounded square (`white 70%`, `black 14%` border / `white 10%`, `white 16%` border) | Checked / Indeterminate: **`#3291FF`** frosted cap + sharp `#FFFFFF` path-drawn checkmark/dash; Focus `#3291FF` | Disabled `0.40` opacity | Clean compact checklist item on `--stage`. |
| 10 | `GlassSelect` | Neutral frosted trigger (`white 60%`, `black 10%` border / `white 10%`, `white 15%` border); anchored `prominent` neutral dropdown menu (`#FFFFFF` 90% / `#0D0E10` 88%, `1px` `--border`) | Highlighted option: `--muted`; Selected check: **`#3291FF`**; Focus `#3291FF` | Error border/text: `#B4234A` / `#F58AA6`; Disabled `0.40` | Clean labeled selector (e.g., `Timezone` or `Export quality`) centered on `--stage`. |
| 11 | `GlassTextField` | Matches `glass-input.tsx`: Light `white 70%` (`#B3FFFFFF`) + `black 10%` border; Dark `#171717` 70% (`#B3171717`) + `white 15%` border; placeholder `current 50%` | Focus rim: `1.5px` **`#3291FF`**; Clear button: subtle neutral frosted circle | Error: `#B4234A` / `#F58AA6` border + shake + message; Disabled `0.40` | Clean input field (e.g., `Email address` or `Search`) centered on `--stage`. |
| 12 | `GlassSlider` | Recessed neutral track (`black 8%` / `white 12%`) + frosted white optical glass thumb (expands into clear frosted lens pill while dragged, floating neutral value bubble above) | Active filled track: **`#3291FF`**; Focus `#3291FF` | Disabled `0.40` opacity | Clean labeled slider (e.g., `Volume` / `Brightness` with tabular `%` readout) on `--stage`. |
| 13 | `GlassBadge` | Compact frosted pill: Neutral (`--muted` / `black 6%` / `white 10%`, `--foreground` ink); `accent` uses `#3291FF` (translucent blue tint + `#1B5BCC`/`#7CB0FF` ink, or solid `#3291FF` + white ink like reference `Updated` pill) | Semantic tones map strictly to §1.3 (`success #007044/#4FD6A0`, `info #1B5BCC/#7CB0FF`, `warning #954F00/#F2C27B`, `danger #B4234A/#F58AA6`) | — | Clean horizontal cluster of status pills (`Updated`, `New`, `Fixed`, `Beta`) on `--stage`. |
| 14 | `GlassDialog` | Matches `glass-dialog.tsx`: `prominent` neutral frosted pane (`white 90%` Light / `#141518` 86% Dark, `1px` `--border`, `radius: 28px`), soft dimmed scrim | Primary action button: **`#3291FF`** (`#0088FF`) + white ink; Secondary: neutral `black 8%`/`white 10%`; Destructive text/CTA: **`#FF383C`** / **`#FF4245`** | — | Inline crisp neutral dialog preview on `--stage` + `"Open Modal Dialog"` neutral `GlassButton`. |
| 15 | `GlassSheet` | `prominent` neutral frosted panel (`white 90%` / `#141518` 88%, `1px` `--border`, `radius: 28px`), neutral `black 18%`/`white 24%` drag handle | Interactive buttons inside use neutral / `#3291FF` primary | — | Clean inline sheet preview + `"Open Bottom Sheet"` & `"Open Side Sheet"` neutral triggers on `--stage`. |
| 16 | `GlassToast` | Matches `glass-toast.tsx`: `prominent` neutral frosted capsule (`white 92%` / `#141518` 90%, `border-black/8` / `border-white/8`, soft elevation shadow), `--foreground` title + `--muted-foreground` body | Tone accent strictly limited to compact leading icon & hairline progress bar (`info #3291FF`, `success #007044/#4FD6A0`, `warning #954F00/#F2C27B`, `danger #B4234A/#F58AA6`) | — | Clean stacked neutral toast specimen + `"Show Toast"` / `"Stack 3"` neutral buttons on `--stage`. |

---

## 5. Global Side-by-Side Acceptance Checklist for Hydrogen

Hydrogen must implement the global restoration above, run targeted verification, and produce **same-theme, same-size side-by-side verification artifacts** from the **final running build** (no stale captures, no claiming true WebGL2 refraction).

### 5.1 Standardized Same-Theme × Same-Size Comparison Matrix (`docs/screenshots/reference-fidelity/`)

Capture from the **final running Flutter Web build** (plus any verified native targets on `mac-mini`) at exact **`1280 × 800`** Wide (matching the live reference viewport directly) and **`390 × 844`** Narrow:

| # | Page / Case | Light (`1280×800`) | Dark (`1280×800`) | Reference Parity Pass Criteria |
| --- | --- | --- | --- | --- |
| 1 | **Overview** (`/`) | `overview-light-wide.png` | `overview-dark-wide.png` | Pure `#FBFBFC` / `#08090A` canvas (zero teal/aurora wash), bold editorial hero + live slider, hairline-bordered 16-component directory grid with `--stage` mini-plinths, flat hairline left rail, no permanent right Inspector. |
| 2 | **Button** (`/docs/button`) | `button-light-wide.png` | `button-dark-wide.png` | Quiet page chrome, `Preview \| States \| Code` frame, crisp neutral clear frosted-glass `GlassButton` centered over subtle `--rail` hairline grid on `#ECECEE` / `#121315`, soft layered shadow & top specular rim; `#3291FF` shown in `Tinted` state only. |
| 3 | **Tabs** (`/docs/tabs`) | `tabs-light-wide.png` | `tabs-dark-wide.png` | Contextual metric (`52.1 km` / `Distance this week`) above borderless recessed neutral pill track (`black 6%` / `white 10%`) + neutral white / `#404040` floating glass lens (zero teal/blue slab!). |
| 4 | **Slide to Confirm — Idle** | `slide-light-idle.png` | `slide-dark-idle.png` | Contextual EV unlock stage (`Bay 04 · Ready · 84%` + scene-local `#FF6B00` `Pause` pill + `288×92` `Slide to unplug`), recessed borderless track, luminous frosted-white thumb with dark `#171717` icon, 3-contour rim & layered drop shadow, dim shimmer label. |
| 5 | **Slide to Confirm — Mid-Drag** | `slide-light-mid-drag.png` | `slide-dark-mid-drag.png` | Held at `~55%`: thumb shifts to translucent frosted glass (`BackdropFilter` visibly blurring label/track behind), subtle localized `#FF6B00` warm rim reflection along upper bevel facing `Pause`, visible top/bottom Gaussian membrane bulge on track, deeper lifted shadow. |
| 6 | **Slide to Confirm — Trailing Fill Drag** | — | `slide-dark-fill-drag.png` | Switched to **Trailing Fill** mode: `#3291FF` fill lagging behind clear glass thumb via smooth concave pinched neck bridge + crisp white inverted label clipped to fill, zero resting fringe. |
| 7 | **Slide to Confirm — Confirmed** | `slide-light-confirmed.png` | `slide-dark-confirmed.png` | Track retracted into tight circular ring around trailing thumb (`DRAW` spring), crisp `Unplugged` label beside ring, semantic fill dissolve + morphed 3-point checkmark, left scene updated to `Bay 04 · Released`. |
| 8 | **Code Panel & Secondary Inspector** | `code-panel-light.png` | `inspector-drawer-dark.png` | Code panel uses `#F6F6F7` / `#0D0E10` with exact `--tok-*` syntax palette + working `Copy` feedback; Inspector drawer opens cleanly on demand without crowding default `Preview`. |
| 9 | **Narrow Layout (`390×844`)** | `narrow-light-slide.png` | `narrow-dark-overview.png` | Clean single-column vertical stacking on Overview & Slide to Confirm, drawer nav accessible, zero `RenderFlex` overflow or horizontal scroll clipping. |
| 10 | **Large Text Scale (`1.8x–2.0x`)** | `large-text-scale.png` | — | Verified at `2.0x` text scaler (`MediaQuery.textScalerOf`) across Overview & Slide to Confirm with readable labels and zero overflow exceptions. |
| 11 | **High Contrast & Reduced Motion** | `a11y-high-contrast-light.png` | `a11y-high-contrast-dark.png` | Crisp `1.5px` high-contrast borders on tracks/thumbs/cards, static non-dimmed labels (shimmer off), strong `≥ 7:1` ink contrast, zero motion overshoot/bulge. |

### 5.2 Required Short Interaction Screen Recordings (From Final Running Build)
Record smooth `30–60 fps` `.mp4` or `.webm` clips (`6–12 seconds` each) directly from the final running build:
1. **`slide-dark-interaction.mp4` (or `.webm`)** — Dark mode `1280×800`: resting shimmer → short drag (~45%) showing clear glass, warm `#FF6B00` top-rim reflection & membrane bulge → early release elastic snap-back & wall squash → full drag & immediate end-confirm → track retracting into circular ring + spinner + checkmark dissolve & pop → reset + quick `#3291FF` Trailing Fill drag showing concave neck lag.
2. **`slide-light-interaction.mp4` (or `.webm`)** — Light mode `1280×800`: same complete choreography in Light mode (shimmer → short drag & snap-back → full drag & contracted confirm → reset).

### 5.3 Code, API, Licensing & Honesty Checklist
- [ ] **Zero leftover default teal / global gradient chrome:** `GlassThemeData.light()` and `GlassThemeData.dark()` use exact §1 tokens (`#FBFBFC`/`#08090A`, `#0B0B0C`/`#F4F4F5`, `#66666E`/`#8E8F98`, `#ECECEE`/`#121315`, `#F6F6F7`/`#0D0E10`, `#FFFFFF`/`#0D0E10`, `#3291FF` accent, neutral glass tiers); default gallery backdrop is `Reference Stage`.
- [ ] **Custom theming still works:** Passing custom `GlassThemeData.copyWith(accent: ...)` or widget `accentColor`/`tint` overrides cleanly re-skins controls.
- [ ] **All 16 components + public APIs intact:** All 16 components exported in `lib/frosted_glass.dart`, rendered in Overview & sidebar, and passing Light/Dark widget tests with backward-compatible constructors.
- [ ] **MIT Attribution preserved:** `THIRD_PARTY_NOTICES.md` retains `Copyright (c) 2026 Bilal Abdullah Gürşen` MIT notice; zero reference brand logo/sponsor assets copied; package remains `frosted_glass`.
- [ ] **Honest rendering & platform claims:** No claim of real WebGL2 refraction (explicitly Flutter native `BackdropFilter` + vector/gradient optics); honest distinction between platforms built/run on `mac-mini` vs generated-only (`windows`/`linux`).
- [ ] **Targeted verification clean:** `flutter analyze`, `flutter test`, `cd example && flutter analyze && flutter test` pass with zero warnings/errors; no manual CI triggers or polling; branch-isolated commit(s) pushed without touching `main`, every commit including `Co-authored-by: OpenBot <335604065+openbotgit[bot]@users.noreply.github.com>`.
