# Global Reference-Fidelity Verification Matrix

Branch: `t3/slide-confirm-exemplar`  
Synced design spec baseline: `origin/design/reference-fidelity` (`3887820`)  
Reference site checked: `https://liquidglass.onemorethink.dev/` (`/`, `/docs/button`, `/docs/tabs`, `/docs/slide-to-confirm`)

> **Honest Material & Platform Note:** `flutter-frosted-glass` renders all frosted-glass optics using 100% pure Flutter SDK primitives (`BackdropFilter` with `ClipRRect` / `ClipOval` + `TileMode.clamp`, vector contours, gradients, and multi-tier `BoxShadow`), **not** true WebGL2 dispersion/refraction shaders. In this closeout pass, **Web** (`example/web`) was compiled (`flutter build web --release`) and executed live in headless Chrome on `mac-mini`; the other five platform runners (`example/ios`, `example/android`, `example/macos`, `example/windows`, `example/linux`) retain their full native entrypoints and were **not** compiled or run on target hosts/devices in this pass.

---

## 1. Documentation, Attribution & Spec Sync

- Synced directly from `3887820` without modification:
  - [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md) (MIT copyright & permission notice for `bilalgursen/liquid-glass`, Copyright (c) 2026 Bilal Abdullah Gürşen)
  - [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md)
  - [`docs/design.md`](./design.md)
  - [`docs/slide-to-confirm-exemplar-design.md`](./slide-to-confirm-exemplar-design.md)
  - [`docs/slide-to-confirm-exemplar-spec.svg`](./slide-to-confirm-exemplar-spec.svg)
- Linked [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md), [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md), and [`docs/verification-matrix.md`](./verification-matrix.md) in [`README.md`](../README.md), documenting the pure-Flutter `BackdropFilter` implementation honestly.

---

## 2. Targeted Package & Example Verification (Observed on `mac-mini`)

Executed after final source edits:

```sh
flutter analyze && flutter test test/frosted_glass_test.dart && cd example && flutter analyze && flutter test test/widget_test.dart
```

Observed results:

- Root analyzer (`flutter analyze`): **`No issues found! (ran in 9.8s)`**
- Package tests (`flutter test test/frosted_glass_test.dart`): **`+12: All tests passed!`**
  - `GlassSurface preserves defaults and skips BackdropFilter at sigma 0`
  - `All 16 visual components render cleanly in Light and Dark themes`
  - `GlassSlideToConfirm snaps back on short drag, commits past 85%, and prevents re-entry`
  - `GlassSlideToConfirm recovers cleanly when onConfirmed throws`
  - `GlassActionButton ignores taps when busy or disabled`
  - `GlassSegmentedTabs updates selection on tap and arrow keys`
  - `GlassTextField supports clear button and error text`
  - `GlassCheckbox tristate cycles false -> true -> null -> false`
  - `GlassSelect opens menu and commits chosen option`
  - `GlassToastController stacks and dismisses toasts`
  - `GlassSlideToConfirm supports shimmer, reducedMotion, highContrast, sizes, and two-stage reset`
  - `GlassSlideToConfirm supports keyboard End activation`
- Example analyzer (`cd example && flutter analyze`): **`No issues found! (ran in 5.8s)`**
- Example widget tests (`cd example && flutter test test/widget_test.dart`): **`+5: All tests passed!`**
  - `GalleryApp renders Overview and all 16 component workbenches without errors`
  - `GalleryApp switches Light/Dark theme, Inspector drawer, Backdrop, Reduced Motion, High Contrast, and copies Dart snippet`
  - `GalleryApp GlassSlideToConfirm contextual preview toggles Pause/Resume and Trailing Fill mode`
  - `GalleryApp adapts cleanly to Narrow, Medium, Wide, and 2.0x text scale without overflow`
  - `GalleryBackdrop switches all five presets`

---

## 3. Platform Scope Matrix

| Platform | Runner Path | Status in This Pass | Notes |
| --- | --- | --- | --- |
| **Web** | [`example/web`](../example/web) | **Built & live-verified (`mac-mini`)** | `flutter build web --release`, live headless Chrome `1280×800` & `390×844` @ 2x DPR, `?textScale=2.0`, screencast `.mp4` drags. |
| **iOS** | [`example/ios`](../example/ios) | Entrypoint preserved (not run) | Existing iOS runner preserved untouched; widget & package tests cover shared Flutter widgets. |
| **Android** | [`example/android`](../example/android) | Entrypoint preserved (not run) | Existing Android runner preserved untouched; widget & package tests cover shared Flutter widgets. |
| **macOS** | [`example/macos`](../example/macos) | Entrypoint preserved (not run) | Existing macOS runner preserved untouched; widget & package tests cover shared Flutter widgets. |
| **Windows** | [`example/windows`](../example/windows) | Entrypoint preserved (not run) | Existing Windows runner preserved untouched. |
| **Linux** | [`example/linux`](../example/linux) | Entrypoint preserved (not run) | Existing Linux runner preserved untouched. |

---

## 4. Sixteen-Component Audit vs `reference-fidelity-global-design.md` (§1 & §4)

Shared theme tokens in `lib/src/glass_theme.dart` (`GlassThemeData.light` / `GlassThemeData.dark`) strictly match §1.1–§1.4:
- Light neutrals: `--background` `#FBFBFC`, `--stage` `#ECECEE`, `--surface` `#FFFFFF`, `--muted` `#F3F3F5`, `--code` `#F6F6F7`, `--border` `#14000000`, `primaryInk` `#0B0B0C`, `secondaryInk` `#66666E`.
- Dark neutrals: `--background` `#08090A`, `--stage` `#121315`, `--surface` `#0D0E10`, `--muted` `#131416`, `--code` `#0D0E10`, `--border` `#13FFFFFF`, `primaryInk` `#F4F4F5`, `secondaryInk` `#8E8F98`.
- Semantic accents: `accent` `#3291FF`, `success` `#007044` / `#4FD6A0`, `warning` `#954F00` / `#F2C27B`, `danger` `#B4234A` / `#F58AA6`, `info` `#1B5BCC` / `#7CB0FF`, `focusRingColor` `#2788F5` / `#3291FF`, contextual warm accent `#FF6B00`.

| # | Component | §1 / §4 Role Mapping | Actual Implementation & Any Deviation + Rationale |
| --- | --- | --- | --- |
| 1 | `GlassSurface` | 4 tiers (`subtle` / `regular` / `prominent` / `tinted`) matching §1.4 fills, borders, `blurSigma` (`10`/`16`/`24`), top specular rim; optional `shadowColor` | **Aligned.** Skips `BackdropFilter` at `blurSigma == 0`; high-contrast raises borders and disables translucent bleed. |
| 2 | `GlassCard` | `GlassMaterialTier.regular` surface, `primaryInk` title/body, `secondaryInk` footer, `--border` / focused `theme.accent` highlight | **Aligned.** Preserves header/footer slots, hover sheen, and spring press lift. |
| 3 | `GlassButton` | Clear frosted `Play` hero over radial `--rail` grid; semantic pill variants: `Continue` (`#3291FF`), `Publish` (`#171717`/`#F4F4F5`), `Delete` (`#FF383C`/`#FF4245`), `Cancel` neutral (`#FFFFFF` Light / dark-neutral `#1F2024` Dark) | **Minor Dark-neutral deviation on `Cancel` pill:** uses `#1F2024` fill + `0x26FFFFFF` hairline border + `#F4F4F5` ink in Dark mode (replacing a stark pure-white pill on `#121315` stage) to preserve contrast balance without bright glare while retaining Light `#FFFFFF` + `#24000000` hairline. |
| 4 | `GlassActionButton` | Idle pill -> circular progress ring -> confirmed/error pill with `theme.success` / `theme.danger` | **Luminance-aware solid contrast foreground:** when filling solidly with `success` (`#4FD6A0` Dark) or `danger` (`#F58AA6` Dark), computes foreground ink luminance (`computeLuminance() > 0.45 ? #0B0B0C : #FFFFFF` per §1.3 contrast rule) so light semantic fills never pair with illegible white icons. |
| 5 | `GlassButtonGroup` | `GlassMaterialTier.regular` container pill, `primaryInk` items, `theme.accent` active tint, `theme.focusRingColor` focus border | **Aligned.** Horizontal/vertical layout with hairline separators. |
| 6 | `GlassSlideToConfirm` | Recessed borderless track (`#0F000000`/`#1AFFFFFF`), resting ceramic dome thumb (`#171717` arrow), dragged optical glass (`BackdropFilter`), `#FF6B00` warm ambient bleed, membrane bulge, lagging fill + concave neck, contracted circular confirm ring | **Intentional exemplar deviations:** (a) Gallery scene uses EV Fast-Charge connector unlock copy (`Bay 04 · Ready`, `84%`, `#FF6B00` `Pause` pill, `Slide to unplug`) with original widget optics preserved; (b) Confirmed circular disc defaults to solid `#16A34A` Light / `#22C55E` Dark (overridable via `theme.success`) so white checkmark retains >=4.5:1 contrast without dimming `theme.success` text tokens (`#007044`/`#4FD6A0`). |
| 7 | `GlassSegmentedTabs` | `52.1 km` / `Distance this week` contextual stage; flat borderless recessed slot (`#0F000000`/`#1AFFFFFF`, no slot drop shadow); elevated active lens (`#FFFFFF` Light / `#404040` Dark) | **Aligned (Neon shadow fix verified):** outer track enforces `blurSigma: 0`, `showShadow: false`, and borderless recessed fill (hairline rim enabled only in High Contrast). |
| 8 | `GlassSwitch` | `GlassMaterialTier.subtle` off track -> `GlassMaterialTier.tinted` (`theme.accent`) on track, glossy/frosted thumb | **Aligned.** Supports drag-scrubbing and keyboard Space/Enter. |
| 9 | `GlassCheckbox` | `GlassMaterialTier.regular` unchecked -> `GlassMaterialTier.tinted` (`theme.accent`) checked/indeterminate | **Aligned.** Supports `tristate`, crisp `#FFFFFF` check stroke over accent fill. |
| 10 | `GlassSelect` | `GlassMaterialTier.regular` trigger, `GlassMaterialTier.prominent` popup menu, `theme.accent` selection highlight & check, `theme.danger` error border/text | **Aligned.** |
| 11 | `GlassTextField` | `GlassMaterialTier.regular` recessed field well, `theme.accent` focus border/cursor, `theme.danger` validation state, `primaryInk`/`secondaryInk` | **Aligned.** |
| 12 | `GlassSlider` | `GlassMaterialTier.subtle` recessed track, `theme.accent` active fill, `GlassMaterialTier.prominent` circular thumb | **Aligned.** Drag & arrow step support. |
| 13 | `GlassBadge` | `GlassMaterialTier.subtle` / semantic tinted pill with colored indicator dot & neutral/dark-mode container `#FFFFFF`/`#0D0E10` in badge contextual frame | **Aligned.** |
| 14 | `GlassDialog` | `GlassMaterialTier.prominent` sheet over `#59000000` scrim, `primaryInk`/`secondaryInk` typography, `#FF383C`/`#FF4245` destructive confirm button in catalog demo | **Aligned.** Catalog destructive dialog button (`Revoke`) uses §1.3 `#FF383C`/`#FF4245` rather than muted `#B4234A`/`#F58AA6` text danger token for crisp CTA hierarchy. |
| 15 | `GlassSheet` | `GlassMaterialTier.prominent` bottom or trailing drawer over `#52000000` scrim, `primaryInk` heading, drag-to-dismiss | **Aligned.** Also powers the secondary trailing Inspector drawer (closed by default). |
| 16 | `GlassToast` | `GlassMaterialTier.prominent` floating banner, `primaryInk`/`secondaryInk`, semantic `GlassTone` dot & optional tinted action | **Aligned.** |
| *Shared* | `GlassFocusRing` | Crisp `2px` `theme.focusRingColor` (`#2788F5`/`#3291FF`) focus ring | **Aligned.** Applied consistently across all interactive components. |

*Gallery overview note:* `OverviewShowcase` renders a calm neutral 2-column directory card grid across all 16 components (`--background` / `--stage` + subtle mini-previews, zero cyan/teal gradient halo) rather than adding an extra standalone `GlassSlideToConfirm` hero band above the grid.

---

## 5. Final Evidence Index (`docs/screenshots/exemplar/`)

### 5.1 Paired Reference vs Final Flutter (`1280×800` @ 2x DPR = `5120×1600` side-by-side PNGs)

Left panel = live reference site (`https://liquidglass.onemorethink.dev/...`); Right panel = final `flutter build web --release`.

| Page | Light Paired | Dark Paired | Reference Source PNGs | Final Flutter PNGs |
| --- | --- | --- | --- | --- |
| **Overview** | [`pair-overview-light.png`](./screenshots/exemplar/pair-overview-light.png) | [`pair-overview-dark.png`](./screenshots/exemplar/pair-overview-dark.png) | [`ref-overview-light.png`](./screenshots/exemplar/ref-overview-light.png), [`ref-overview-dark.png`](./screenshots/exemplar/ref-overview-dark.png) | [`overview-light.png`](./screenshots/exemplar/overview-light.png), [`overview-dark.png`](./screenshots/exemplar/overview-dark.png) |
| **Button** | [`pair-button-light.png`](./screenshots/exemplar/pair-button-light.png) | [`pair-button-dark.png`](./screenshots/exemplar/pair-button-dark.png) | [`ref-button-light.png`](./screenshots/exemplar/ref-button-light.png), [`ref-button-dark.png`](./screenshots/exemplar/ref-button-dark.png) | [`button-light.png`](./screenshots/exemplar/button-light.png), [`button-dark.png`](./screenshots/exemplar/button-dark.png) |
| **Tabs** | [`pair-tabs-light.png`](./screenshots/exemplar/pair-tabs-light.png) | [`pair-tabs-dark.png`](./screenshots/exemplar/pair-tabs-dark.png) | [`ref-tabs-light.png`](./screenshots/exemplar/ref-tabs-light.png), [`ref-tabs-dark.png`](./screenshots/exemplar/ref-tabs-dark.png) | [`tabs-light.png`](./screenshots/exemplar/tabs-light.png), [`tabs-dark.png`](./screenshots/exemplar/tabs-dark.png) |
| **Slide to Confirm** | [`pair-slide-light.png`](./screenshots/exemplar/pair-slide-light.png) | [`pair-slide-dark.png`](./screenshots/exemplar/pair-slide-dark.png) | [`ref-slide-light.png`](./screenshots/exemplar/ref-slide-light.png), [`ref-slide-dark.png`](./screenshots/exemplar/ref-slide-dark.png) | [`slide-light-idle.png`](./screenshots/exemplar/slide-light-idle.png), [`slide-dark-idle.png`](./screenshots/exemplar/slide-dark-idle.png) |

### 5.2 `GlassSlideToConfirm` Optical States, Code Panel, A11y & Narrow Viewports

- **Slide States (Light & Dark, `1280×800`):**
  - Light: [`slide-light-idle.png`](./screenshots/exemplar/slide-light-idle.png), [`slide-light-mid-drag.png`](./screenshots/exemplar/slide-light-mid-drag.png), [`slide-light-confirmed.png`](./screenshots/exemplar/slide-light-confirmed.png)
  - Dark: [`slide-dark-idle.png`](./screenshots/exemplar/slide-dark-idle.png), [`slide-dark-mid-drag.png`](./screenshots/exemplar/slide-dark-mid-drag.png), [`slide-dark-confirmed.png`](./screenshots/exemplar/slide-dark-confirmed.png)
  - Trailing Fill + Concave Neck Mid-Drag: [`slide-dark-fill-mid-drag.png`](./screenshots/exemplar/slide-dark-fill-mid-drag.png)
- **Code Panel (Light `#F6F6F7` & Dark `#0D0E10`, `1280×800`):**
  - [`code-panel-light.png`](./screenshots/exemplar/code-panel-light.png)
  - [`code-panel-dark.png`](./screenshots/exemplar/code-panel-dark.png)
- **Secondary Inspector Drawer + States Tab (`1280×800`):**
  - [`slide-secondary-inspector-states.png`](./screenshots/exemplar/slide-secondary-inspector-states.png)
- **High Contrast + Reduced Motion (`1280×800`):**
  - [`slide-a11y-hc-reduced.png`](./screenshots/exemplar/slide-a11y-hc-reduced.png)
- **Narrow Responsive & Live `2.0x` Text Scale (`390×844` @ 2x DPR = `780×1688`):**
  - Narrow default: [`slide-narrow-390x844.png`](./screenshots/exemplar/slide-narrow-390x844.png)
  - Narrow live `2.0x` text scale: [`slide-narrow-390x844-text2x.png`](./screenshots/exemplar/slide-narrow-390x844-text2x.png)
  - *Practical `2.0x` Web Capture Method:* Headless Chrome CDP `Emulation.setDeviceMetricsOverride` does not override browser font scale metrics seen by `MediaQuery.textScalerOf`, so [`example/lib/main.dart`](../example/lib/main.dart) accepts an optional `?textScale=2.0` query parameter (clamped to `[0.8, 3.0]`) passed into `GalleryApp(textScaleOverride: ...)` and applied via `MediaQuery.withClampedTextScaling(minScaleFactor: 2.0, maxScaleFactor: 2.0)`. This drives real Flutter layout wrapping at `390×844` without affecting default behavior.

### 5.3 Live Drag Interaction Recordings (`1280×800`, 30 fps H.264 `.mp4`)

Both recordings were captured directly from the final `example/build/web` bundle in headless Chrome via CDP `Page.startScreencast`:

1. **Light Mode — [`slide-light-interaction.mp4`](./screenshots/exemplar/slide-light-interaction.mp4)** (`8.60s`, `258` frames @ 30fps)
   - `~0.00s – 1.50s`: Resting ceramic-frosted thumb with track text shimmer (`Slide to unplug`).
   - `~1.50s – 2.94s`: Short drag (~48% travel) showing translucent optical glass (`BackdropFilter`), `#FF6B00` warm top-rim bleed, and membrane track bulge -> early release & elastic spring snap-back.
   - `~3.90s – 7.14s`: Full drag past 85% threshold -> contracted circular confirmation ring (`Unlocking` -> `Unplugged` green disc + check morph).
   - `~7.14s – 8.60s`: Two-stage Reset reopen -> fly-home return to idle.

2. **Dark Mode — [`slide-dark-interaction.mp4`](./screenshots/exemplar/slide-dark-interaction.mp4)** (`11.67s`, `350` frames @ 30fps)
   - `~0.00s – 1.51s`: Resting idle shimmer on Dark stage (`#121315`).
   - `~1.51s – 3.17s`: Short drag (~48% travel) -> early release & elastic spring snap-back.
   - `~4.12s – 7.58s`: Full drag to confirmation -> contracted circular ring (`Unplugged`) -> Reset to idle.
   - `~8.65s – 11.67s`: Mode switch to **Trailing Fill + Async**, mid-drag showing coastal-teal lagging fill with pinched cubic-Bézier concave neck bridge -> early release snap-back.
