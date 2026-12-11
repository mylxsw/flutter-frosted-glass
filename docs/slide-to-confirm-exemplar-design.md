# `GlassSlideToConfirm` — Deep Motion & Pure-Flutter Optical Spec

> [!IMPORTANT]
> **Scope Notice (Updated by User):** The earlier **single-component-only scope and original Coastal Frost teal palette** in this document have been **VOIDED / SUPERSEDED** by [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md).  
> Use [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md) as the authoritative global source for palette tokens (`#FBFBFC`/`#08090A` bg, `#ECECEE`/`#121315` stage, `#FFFFFF`/`#0D0E10` surface, `#F6F6F7`/`#0D0E10` code, `#3291FF` accent, neutral glass tiers), typography, all 16 component role mappings, MIT attribution, and the global side-by-side acceptance matrix.  
> **Sections §3–§5 below remain the deep pure-Flutter optical & coupled-spring reference specifically for `GlassSlideToConfirm`** (color tokens below have been aligned to `src/styles.css` so there is zero conflict).

> **Owner:** Gemini 4 Neon (Design Lead)  
> **Implementation Owner:** Gemini 4 Hydrogen (`antigravity` / `gemini-4-hydrogen`, `mac-mini`)  
> **Branch:** `design/reference-fidelity`  
> **Visual Spec Sheet:** [`docs/slide-to-confirm-exemplar-spec.svg`](./slide-to-confirm-exemplar-spec.svg)

---

## 1. Honest Diagnosis: Why Reference Feels 80+ and Our Current Build Feels 10

Direct comparison between the live reference ([`liquidglass.onemorethink.dev/docs/slide-to-confirm`](https://liquidglass.onemorethink.dev/docs/slide-to-confirm), source [`bilalgursen/liquid-glass/src/components/liquid-glass/glass-slide-to-confirm.tsx`](https://github.com/bilalgursen/liquid-glass/blob/main/src/components/liquid-glass/glass-slide-to-confirm.tsx)) and our current captures ([`docs/screenshots/web-wide-dark-slide-workbench.png`](./screenshots/web-wide-dark-slide-workbench.png) and [`docs/screenshots/web-wide-light-overview.png`](./screenshots/web-wide-light-overview.png)) exposes **five structural failures** — none of which are caused by using frosted glass instead of WebGL2:

| Dimension | Reference (80+ Bar) | Current Flutter Build (10 Bar) | Root Cause & Correction |
| --- | --- | --- | --- |
| **1. Glass Concentration vs Chrome Clutter** | Calm, near-solid editorial page (`#08090A` dark / `#FBFBFC` light) + quiet matte preview plinth (`#121315` / `#ECECEE`, `1px` `7.5%`/`8%` border). **100% of the glass budget sits on the interactive thumb.** | Entire 3-column workbench (sidebar, top bar, stage frame, bottom dock, right inspector) wrapped in heavy `GlassSurface` boxes with bright `1px` white outlines over a loud saturated teal-blue-amber aurora gradient. | **De-glass the shell chrome.** Default the stage to a calm neutral plinth; keep loud/animated backdrops opt-in for blur inspection. When everything is glass, nothing reads as glass. |
| **2. Inverted Control Hierarchy** | **Track** is a flat, borderless, recessed neutral pill (`white 10%` dark / `black 6%` light) providing crisp figure-ground contrast. **Thumb** is the hero optical glass disc (frosted white at rest → clear frosted glass while dragged) with layered rim highlights, inner bevel, directional warm rim reflection, and soft lifted drop shadow. | **Track** uses `GlassSurface(tier: subtle)` + bright outline + shadow. **Thumb** uses `GlassSurface(tier: tinted, showShadow: false)` — rendering as a flat, solid-looking teal circle stuck inside a tool bar. | **Flip the hierarchy completely:** quiet recessed track + multi-layer pure-Flutter optical frosted-glass thumb with real contact/lift shadows, top specular crescent, inner bevel, and dynamic clarity transition. |
| **3. Living Physics & State Choreography** | 10 coupled damped springs: idle shimmer across dim label, press clarity + `+12%` swell, speed-driven droplet stretch (`+20% W / -12% H`), Gaussian **membrane bulge** on track & fill (`4.3%` height with underdamped wobble), **lagging fill** (`~90ms`) joined by a **pinching concave neck bridge**, wall give + landing squash, immediate end-confirm, **track retracting into a circular ring** around the thumb on confirm, status text emerging beside the ring, chevron-to-check geometric morph, and confirmed swell pop. | One linear `_progressController` (`0..1`). Track never bulges or retracts, fill has zero lag or neck, thumb has zero clarity/stretch/squash response, label has no shimmer, confirmed state leaves a static full-width green bar. | Implement a pure-Dart `Ticker`-driven coupled spring engine + `CustomPainter` / `CustomClipper<Path>` membrane & neck geometry + `ShaderMask` shimmer + morphing chevron→check stroke. **Zero shaders, zero platform channels.** |
| **4. Contextual Preview vs Floating Tool Widget** | Preview drops the control into an immediately intelligible real-world micro-scene (bold hero display figure on left, vivid warm action button stacked closely above the slide-to-confirm on right — also giving the glass thumb a real warm neighbor to reflect!). Documentation controls are quiet and secondary. | Naked `"Slide to deploy release"` bar + `"Reset Slider"` button floating in an empty gradient rectangle, permanently flanked by a `300px` right Inspector and a bottom 4-box States grid. | **Lead with an original real-world contextual scene** (see §2) in a clean `Preview | States | Code` frame; move **Inspector & debugging toggles into a secondary trailing drawer/sheet** (closed by default). |
| **5. Light & Dark Polarity Craft** | Light mode feels like precision industrial hardware (crisp white frosted disc + layered drop shadow sitting in a `#0000000F` recess on `#EBECEF` matte plinth). Dark mode feels like smoked anodized aluminum + luminous frosted glass (`#F8FAFC` resting disc → clear optical glass rimmed in warm light). | Light mode cards look muddy grey-blue over pastel gradients with heavy white strokes; dark mode looks like a generic cyan-accented developer dashboard. | Recalibrate neutral plinths, shadow opacity curves, resting frosted-white thumb luminance, and ink hierarchy specifically for both Light and Dark polarity. |

> **Non-Negotiable Bar:** The user explicitly accepted frosted glass (`BackdropFilter` + pure-Flutter vector/gradient optics) in place of WebGL2 refraction shaders. **That decision must NEVER be used to lower lighting, shadow, rim-layering, motion choreography, or composition standards.**

---

## 2. Original Contextual Preview & Gallery Layout Direction

### 2.1 Original Real-World Exemplar Scenario (Do Not Copy Reference Copy/Brand)

To make `GlassSlideToConfirm` immediately meaningful without copying the reference's alarm clock ("Time to wake up / 11:48 / Snooze / Slide to stop") or payment copy ("Slide to send $240"), use an **original, physically grounded EV Fast-Charge Connector Unlock scene**:

- **Why this scenario works:** Unlocking a high-power EV charging cable is a textbook deliberate action where an accidental tap must never trigger release, a bold tabular metric (`84%`) anchors the left side with instant visual clarity, and a vivid warm coral-orange secondary action pill (`Pause` / `Resume`) directly above the slider naturally casts a subtle warm reflection onto the top bevel of the dragged frosted glass thumb.

#### Contextual Hero Composition (Inside the `Preview` Tab Plinth)

```
┌───────────────────────────────────────────────────────────────────────────┐
│  [ Preview ]  [ States ]  [ Code ]                  [ Reset ]  [ Inspect ]│
├───────────────────────────────────────────────────────────────────────────┤
│                                                                           │
│                                                                           │
│        ⚡ Bay 04 · Ready                 ╭───────────────────────────╮    │
│                                          │           Pause           │    │
│        84%                               ╰───────────────────────────╯    │
│        142 kW · 11 min left                          16px gap             │
│                                          ╭───────────────────────────╮    │
│                                          │ ( ▸ )   Slide to unplug   │    │
│                                          ╰───────────────────────────╯    │
│                                                                           │
│                                                                           │
├───────────────────────────────────────────────────────────────────────────┤
│  Mode:  (● Bare Track + Rim Reflection)   (○ Trailing Fill + Async)       │
└───────────────────────────────────────────────────────────────────────────┘
```

- **Plinth Canvas**:
  - Dark mode: `#121315` (`--stage` on `#08090A` page), border `1px` `rgba(255, 255, 255, 0.075)`, radius `16px`.
  - Light mode: `#ECECEE` (`--stage` on `#FBFBFC` page), border `1px` `rgba(0, 0, 0, 0.08)`, radius `16px`.
  - Minimum stage height: `360px` (Wide), `320px` (Narrow, stacked vertically: `Bay 04 · 84%` header above the two `288px` pills).
- **Left Info Block (Wide: `flex: 1`, right-padded `40px`; Narrow: centered above)**:
  - Eyebrow row: `Icons.bolt_rounded` (`16px`, muted secondary ink) + `Bay 04 · ` (`#66666E` / `#8E8F98`, `14px`, `w500`) + **`Ready`** (`#0B0B0C` / `#F4F4F5`, `14px`, `w700`). When confirmed, updates live to `Bay 04 · ` + **`Released`**; when `Pause` toggled, updates to `Bay 04 · ` + **`Paused`**.
  - Hero Figure: **`84%`** (`58px`, `w700`, `letterSpacing: -2.2`, `height: 1.02`, `FontFeature.tabularFigures()`, `primaryInk`: `#F4F4F5` Dark / `#0B0B0C` Light).
  - Subtle Meta Line: **`142 kW · 11 min left`** (`12.5px`, `w500`, muted `#6E6E75` Light / `#7C7D85` Dark; switches to `Connector unlocked · Safe to remove` when confirmed).
- **Right Action Stack (`width: 288px`, `gap: 16px`)**:
  1. **Neighbor Warm Pill Button (`288 × 88 px`, radius `999`) — Scene-Only Color**:
     - Vivid warm orange fill following the reference stage scene: **`#FF6B00`** (pressed `#E65C00`, paused toggled state `#D97706` or neutral muted pill so user sees real interaction). **Do not** apply this orange globally to chrome or other components.
     - Label: **`Pause`** (toggles to **`Resume`** on tap), `#FFFFFF`, `19px`, `w600`, zero heavy outer outline, clean subtle shadow (`0 6px 18px rgba(255, 107, 0, 0.24)` in Light / `0 8px 24px rgba(255, 107, 0, 0.28)` in Dark).
     - Serves as the physical warm color source directly above `GlassSlideToConfirm` (`ambientTintColor: Color(0xFFFF6B00)`, `ambientTintAlignment: Alignment.topCenter`).
  2. **`GlassSlideToConfirm` Exemplar (`288 × 92 px`, `size: GlassSlideSize.xl`)**:
     - Mode 1 (**Default — Bare Track + Ambient Rim Reflection**):
       - `showFill: false`
       - `ambientTintColor: Color(0xFFFF6B00)` (or active neighbor pill color)
       - `ambientTintAlignment: Alignment.topCenter`
       - `label: 'Slide to unplug'`
       - `confirmingLabel: 'Unlocking'`
       - `confirmedLabel: 'Unplugged'`
       - `errorLabel: 'Retry unplug'`
       - `confirmedColor`: semantic emerald `#16A34A` (Light) / `#2EC27E` (Dark) (or default `#3291FF` when `confirmedColor` is omitted).
     - Mode 2 (**Switchable in Quiet Stage Footer — Trailing Fill + Concave Neck Bridge**):
       - Renders a focused `GlassSlideToConfirm` (`288 × 92 px`, matching the same footprint for clear side-by-side verification of fill lag & neck pinch):
       - `showFill: true`
       - `fillColor: Color(0xFF3291FF)` (exact reference brand blue `--brand` `#3291FF` with pure `#FFFFFF` on-fill ink!)
       - `label: 'Slide to unplug'` (or `'Slide to send'` / `'Slide to dispatch'`), `confirmingLabel: 'Unlocking'`, `confirmedLabel: 'Unplugged'`.

### 2.2 Gallery Shell & Secondary Panel Hierarchy (Preserving All 16 Components)

Update `GalleryShell` cleanly so the `GlassSlideToConfirm` page (and the shared shell frame) looks calm and editorial rather than a noisy 3-column glass dashboard, while keeping **every single existing capability**:

1. **All 16 Components Preserved**: Left navigation rail (`236px` Wide / `216px` Medium / Drawer Narrow) retains all 16 components across 5 categories, `Overview Showcase`, and `Cmd/Ctrl + K` search filter.
   - **Visual De-Cluttering of Rail**: Replace heavy bordered `GlassSurface` panel with a calm flat editorial sidebar (`#FBFBFC` Light / `#08090A` Dark, right hairline `1px` `rgba(0,0,0,0.06)` / `rgba(255,255,255,0.07)`). Active item uses a subtle neutral tint pill (`rgba(0,0,0,0.055)` Light / `rgba(255,255,255,0.08)` Dark) + crisp `primaryInk` — NO heavy saturated cyan block!
2. **Demote Inspector to Secondary Drawer/Sheet (All Breakpoints)**:
   - **Remove the permanent 300px right-hand Inspector column on Wide screens.**
   - Place a quiet **`Customize`** (or **`Inspector`**) pill button (`Icons.tune_rounded`) in the top-right utility bar that opens the `GlassSheet(side: GlassSheetSide.trailing)` (Wide/Medium) or bottom sheet (Narrow) containing all component controls (`Async Delay`, `Simulate Error`, `Disabled`, `Show Fill`, `Size`, `Ambient Rim Tint`, `Shimmer`, `Reset`) plus global `Reduced Motion`, `High Contrast`, and `Backdrop Environment` (`Studio Neutral` [default], `Coastal Mesh`, `Drift Aurora`, `Editorial Pattern`).
3. **Calm Centered Editorial Main Column (`maxWidth: 860px`)**:
   - **Top Compact Header** (flat, no heavy glass box): Category eyebrow (`Actions`), Title (`GlassSlideToConfirm`), concise 1-line description, and quiet right-aligned icons/pills: Theme toggle (`Light`/`Dark`) + `Inspector` drawer trigger (plus quick `Backdrop` chip when not on `Studio Neutral`).
   - **Unified Showcase Card** with lightweight hairline top bar:
     - Left segmented switch: **`Preview`** (default) | **`States`** | **`Code`**
     - Right subtle controls: **`Reset`** action (visible when on `GlassSlideToConfirm` `Preview`) + current size/mode indicator.
   - **Default First-Paint Experience**: User lands directly on **`Preview`** — spacious, quiet, calm, 100% visual focus on the real-world contextual `GlassSlideToConfirm` exemplar. Switching to **`States`** shows the full static state matrix (`Idle`, `Confirming`, `Confirmed`, `Disabled`, `High Contrast`). Switching to **`Code`** shows live-synced compilable Dart code with the working **`Copy`** button (`Copied ✓` + semantic announcement).
   - **Default Backdrop**: Add `GalleryBackdropKind.studioNeutral` (`Studio Neutral`) as the **new default backdrop** (`#FBFBFC` Light / `#08090A` Dark), while preserving `Coastal Mesh`, `Drift Aurora`, `Editorial Pattern`, and `Studio Matte` inside the Inspector's Backdrop selector so users can still verify live animated blur anytime.

> **Global Scope Update:** Per [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md), the calm reference palette (`#FBFBFC`/`#08090A`, `#ECECEE`/`#121315`, `#3291FF`) now applies globally across the entire default Demo, `GlassThemeData`, and all 16 components — not only `GlassSlideToConfirm`.

---

## 3. `GlassSlideToConfirm` — Visual Material & Pure-Flutter Optical Spec

All rendering uses **100% portable Flutter SDK primitives** (`CustomPainter`, `CustomClipper<Path>`, `ClipOval`, `BackdropFilter` with `ui.TileMode.clamp`, `ShaderMask`, `BoxShadow`, `LinearGradient`, `RadialGradient`, `SweepGradient`). **Zero GLSL `FragmentProgram` shaders, zero platform channels, zero third-party packages.**

### 3.1 Size Scale (`GlassSlideSize`)

Keep `GlassSlideSize.lg` (`56px`) as the constructor default so all existing callers and widget tests keep the exact same height without breaking layouts, while adding `sm`, `md`, and `xl` (used in the hero contextual preview):

| Size | Track Height (`h`) | Thumb Diameter (`d`) | Inset (`pad = (h-d)/2`) | Label Font Size | Icon Size | Typical Use |
| --- | --- | --- | --- | --- | --- | --- |
| `sm` | `40 px` | `32 px` | `4 px` | `13 px` (`w500`) | `16 px` | Compact inline confirm |
| `md` | `48 px` | `40 px` | `4 px` | `14 px` (`w500`) | `18 px` | Standard form / card |
| `lg` *(default)* | `56 px` | `48 px` | `4 px` | `15 px` (`w500`) | `20 px` | Default API compatibility |
| `xl` | `92 px` | `84 px` | `4 px` | `19 px` (`w500`) | `30 px` | Hero contextual exemplar (`288 × 92 px`) |

### 3.2 Track Surface & Recessed Contrast Tokens

The track is **NOT** a `GlassSurface`. It is a clean, borderless, recessed matte trough that anchors the luminous glass thumb:

| Token | Light Mode (on `#ECECEE` `--stage`) | Dark Mode (on `#121315` `--stage`) | High Contrast Override |
| --- | --- | --- | --- |
| **Track Bed Fill** | `Color(0x0F000000)` (`black` 6%) | `Color(0x1AFFFFFF)` (`white` 10%) | Light `Color(0x1F000000)` + `1.5px` `#0B0B0C` border; Dark `Color(0x29FFFFFF)` + `1.5px` `#F4F4F5` border |
| **Track Outer Border** | **None** (`0px`) | **None** (`0px`) | `1.5px` solid `primaryInk` at `65%` |
| **Track Subtle Inner Top Depth** | Optional whisper `0.5px` top inner shadow (`black 4%`) | Optional whisper `0.5px` top inner shadow (`black 18%`) | Off |
| **Idle Label Base (Dim)** | `Color(0xFF8E8E95)` | `Color(0xFF73747C)` | `primaryInk` (no dim) |
| **Shimmer Peak Color** | `Color(0xFF0B0B0C)` | `Color(0xFFFFFFFF)` | Disabled (static solid) |
| **Error Label Color** | `Color(0xFFB4234A)` | `Color(0xFFF58AA6)` | Same (no shimmer) |
| **Status Label (Beside Ring)** | `Color(0xFF0B0B0C)` (`w600`) | `Color(0xFFF4F4F5)` (`w600`) | `primaryInk` (`w700`) |
| **Default Fill Color** | `Color(0xFF3291FF)` (or `accentColor`) | `Color(0xFF3291FF)` (or `accentColor`) | Saturated `#2788F5` / `#3291FF` |
| **On-Fill Text & Drag Icon** | `Color(0xFFFFFFFF)` | `Color(0xFFFFFFFF)` (or `#0B0B0C` if luminance > 0.58) | Guaranteed `≥ 7:1` contrast |

### 3.3 The 6-Layer Pure-Flutter Frosted Glass Thumb Anatomy

Let:
- `clarity = clamp(pressSpring, 0.0, 1.0)` (`0.0` at rest = luminous frosted white glass; `1.0` while held/dragged = translucent optical frosted glass)
- `dissolve = clamp(dissolveSpring, 0.0, 1.0)` (`0.0` normal; `1.0` confirmed color fill)
- Thumb visual box scales dynamically by `(scaleX, scaleY)` around its center:
  - `swellFactor = 1.0 + 0.12 * pressSpring` (clamped `pressSpring` in `[-0.12, 1.15]`)
  - `scaleX = swellFactor * (1.0 + 0.20 * speedNorm) * (1.0 - squash) * (1.0 + 0.12 * popX)`
  - `scaleY = swellFactor * (1.0 - 0.12 * speedNorm) * (1.0 + 0.12 * squash) * (1.0 + 0.12 * popY)`
  - In **Reduced Motion**: `swellFactor = 1.0`, `speedNorm = 0`, `squash = 0`, `popX = popY = 0` (`scaleX = scaleY = 1.0`).

Paint layers in strict bottom-to-top order (inside a `Transform.scale` / custom oval box with `clipBehavior: Clip.none` on the outer shadow container):

1. **Layer 1 — Multi-Tier Drop Shadow & Confirmed Halo (Outside `ClipOval`)**:
   - **Contact shadow** (tight grounding directly under the disc):
     - Light: `Colors.black.withValues(alpha: lerp(0.14, 0.18, clarity))`, `blurRadius: lerp(3, 7, clarity)`, `offset: Offset(0, lerp(1.5, 3, clarity))`
     - Dark: `Colors.black.withValues(alpha: lerp(0.32, 0.44, clarity))`, `blurRadius: lerp(4, 9, clarity)`, `offset: Offset(0, lerp(2, 4, clarity))`
   - **Elevated ambient shadow** (soft wide lift that deepens as the finger grabs & lifts the glass):
     - Light: `Colors.black.withValues(alpha: lerp(0.12, 0.20, clarity))`, `blurRadius: lerp(12, 24, clarity)`, `spreadRadius: lerp(-1, 1, clarity)`, `offset: Offset(0, lerp(4, 10, clarity))`
     - Dark: `Colors.black.withValues(alpha: lerp(0.28, 0.48, clarity))`, `blurRadius: lerp(14, 28, clarity)`, `spreadRadius: lerp(-1, 2, clarity)`, `offset: Offset(0, lerp(6, 12, clarity))`
   - **Confirmed subtle glow** (when `dissolve > 0.01`):
     - `confirmedColor.withValues(alpha: 0.30 * dissolve)`, `blurRadius: 22`, `offset: Offset.zero`.

2. **Layer 2 — Bounded Optical Backdrop Blur (`ClipOval` + `BackdropFilter`)**:
   - Applies `ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma, tileMode: ui.TileMode.clamp)` ONLY inside the oval thumb boundary:
     - While dragging (`clarity > 0.02`, `dissolve < 0.98`): `blurSigma = lerp(6.0, 2.6, clarity)` — low optical sigma (`~2.6`) while clear lets the recessed track edge, lagging colored fill, and shimmering letters visibly refract/soften right through the moving glass!
     - At full rest (`clarity <= 0.02`): omit `BackdropFilter` (fast path; resting frosted white glass dome handles surface opacity cleanly — or use `sigma = 4.0` when over translucent/animated backdrops; skipping when `dissolve >= 0.98` or `blurSigma == 0` saves GPU passes).

3. **Layer 3 — Ceramic-Frosted Dome Fill & Edge Thickness Gradient (Inside `ClipOval`)**:
   - **Frosted White Resting State (`clarity = 0`)** — NOT a flat `#FFFFFF` circle! Use a radial dome gradient centered at `Alignment(-0.20, -0.26)` (`radius: 1.05`):
     - Light mode: `[Color(0xFFFFFFFF), Color(0xFFF6F7F9), Color(0xFFE7EAEF)]` (stops `0.0, 0.68, 1.0`)
     - Dark mode: `[Color(0xFFFCFDFF), Color(0xFFECEFF4), Color(0xFFD5DBE4)]` (stops `0.0, 0.65, 1.0`)
   - **Clear Translucent Dragging State (`clarity = 1`)**:
     - Body fill alpha drops sharply to reveal the blurred backdrop underneath, while keeping thicker luminous optical density near the outer rim (`RadialGradient`, center `Alignment(0, 0)`):
       - Light mode: `[Color(0x1CFFFFFF), Color(0x28FFFFFF), Color(0x52FFFFFF)]` (stops `0.0, 0.70, 1.0`) + subtle internal bottom caustic `[transparent -> Color(0x14000000)]` near top bevel.
       - Dark mode: `[Color(0x0DFFFFFF), Color(0x18FFFFFF), Color(0x38FFFFFF)]` (stops `0.0, 0.72, 1.0`) + subtle smoky inner contrast `[Color(0x12000000)]` so white icon pops cleanly.
     - Interpolate smoothly between Resting Dome and Clear Lens by `clarity`!
   - **Confirmed Dissolve (`dissolve: 0 -> 1`)**:
     - Lerp body fill into `confirmedColor` with a subtle glossy top radial highlight (`Color.lerp(confirmedColor, Colors.white, 0.16)` at top-left → `confirmedColor` at bottom-right).
   - **High Contrast Mode**: Floor dragging fill opacity at `0.78` (Light) / `0.68` (Dark) so the thumb never visually blends into the track.

4. **Layer 4 — Directional Warm Ambient Rim Bleed (Pure-Flutter `CustomPainter`)**:
   - When `ambientTintColor != null`:
     - Intensity: `bleedAlpha = clarity * (1.0 - dissolve)` (plus a whisper `0.06` at rest if desired; keeping `0.0` at rest and `1.0` while dragged faithfully matches the reference's rule: *"the thumb mirrors only while it is clear, never at rest"*!).
     - Direction angle `theta = atan2(ambientTintAlignment.y, ambientTintAlignment.x)` (for `Alignment.topCenter`, `theta = -pi / 2`, directly facing the orange `Pause` pill above!).
     - Paint two concentric optical strokes clipped to the oval:
       1. **Outer color-rim crescent** (`inset 0.75px`, `strokeWidth: max(2.2, d * 0.032)`): `SweepGradient` centered at `theta` spanning `±62°` with `[transparent, ambientTintColor(0.72 Dark / 0.58 Light), ambientTintColor(0.88 Dark / 0.70 Light), ambientTintColor(0.72 Dark / 0.58 Light), transparent]`.
       2. **Soft inner chromatic feather** (`RadialGradient` anchored at `ambientTintAlignment * 0.92`, `radius: 0.62`): `ambientTintColor.withValues(alpha: 0.24 * bleedAlpha)` fading cleanly to transparent within the top ~22% of the lens.
     - Result: dragging the glass thumb beneath the warm coral `Pause` pill lights up its upper bevel with a jewel-like warm amber-coral rim — 100% portable Flutter `Canvas`, zero shaders!

5. **Layer 5 — Three-Contour Specular Rim & Inner Bevel (`_GlassThumbRimPainter`)**:
   - **Contour A — Outer Crisp Hairline (`inset 0.5px`, `1.0px` stroke)**:
     - `LinearGradient(topLeft -> bottomRight)`:
       - Light: `[Color(0xF5FFFFFF), Color(0x45FFFFFF), Color(0x88FFFFFF)]` (stops `0.0, 0.48, 1.0`)
       - Dark: `[Color(0xD8FFFFFF), Color(0x30FFFFFF), Color(0x68FFFFFF)]` (stops `0.0, 0.50, 1.0`)
       - Boosted slightly while dragged (`+12%` opacity) so the clear lens boundary stays razor-sharp against dark/light tracks.
   - **Contour B — Narrow Upper Specular Highlight Arc (`inset 1.6px`, `1.6px` stroke)**:
     - `LinearGradient(topCenter -> Alignment(0, -0.35))`: pure white (`0.88` Light / `0.78` Dark) fading sharply to `0.0` over the top `24%` of the disc height — creating the signature tight glass rim glint!
   - **Contour C — Micro Inner Depth Ring (`inset 2.8px`, `1.0px` stroke)**:
     - Subtle `LinearGradient(topCenter -> bottomCenter)`:
       - Top inner refraction shadow (`Colors.black.withValues(alpha: lerp(0.06, 0.14, clarity))`) → transparent mid → subtle bottom inner bounce (`Colors.white.withValues(alpha: lerp(0.22, 0.34, clarity))`).
   - Together, Contours A + B + C produce unmistakable multi-layered optical glass thickness at rest AND in motion!

6. **Layer 6 — Sharp Foreground Glyph (Zero Blur, Crisp Ink & Geometric Morph)**:
   - **Idle at rest (`clarity < 0.5`)**: Dark charcoal `#171717` icon on luminous frosted white glass in **both** Light & Dark modes.
   - **Dragging (`clarity >= 0.5`)**:
     - If `showFill == true`: smoothly lerps to `onFillInk` (white `#FFFFFF`).
     - If `showFill == false`: Dark mode lerps to `#FFFFFF` (with subtle halo `Shadow(color: Color(0x59FFFFFF), blurRadius: 8)` when `ambientTintColor != null`); Light mode keeps crisp `#171717`.
   - **Confirming (`collapse > 0.60`)**: Cross-fades (`spinMix`) to a crisp anti-aliased custom-painted arc spinner (`2.5px` stroke, round cap, rotating continuously at `850ms/rev`).
   - **Confirmed (`collapse > 0.99`)**:
     - Default icon: **3-point geometric path morph** from Chevron `[(9.5, 5.5), (16.0, 12.0), (9.5, 18.5)]` to Checkmark `[(4.5, 12.75), (10.5, 18.75), (19.5, 5.25)]` (in `24 × 24` normalized coordinates, stroke `2.25`, round cap & join) driven by `morphMix` (`0 -> 1`), colored in `onConfirmedInk` (`#FFFFFF`).
     - Custom `icon` widget (if caller passes `icon:`): simultaneous cross-swap (`scale: 1.0 -> 0.25` + fade out while check enters `scale: 0.25 -> 1.0` + fade in).

---

## 4. Exact Motion, Physics & Interaction Contract

Every interaction observed on the live reference is mapped directly to pure-Dart damped harmonic springs (`d²x/dt² = -ω²(x - target) - 2ζω·v`, stepped in a single `Ticker` with clamped `dt <= 1/30s`, sub-stepped to `dt <= 1/120s` for unconditional stability on 60Hz/120Hz/Web):

### 4.1 Spring Constants Table

| Channel | Variable | `omega (ω)` | `zeta (ζ)` | Physical Behavior |
| --- | --- | --- | --- | --- |
| **Thumb Follow (Dragging)** | `thumbPos` (drag) | `40.0` | `0.999` | Tight, zero-lag critically damped finger tracking |
| **Thumb Snap-Back (Early Release)** | `thumbPos` (release) | `14.0` | `0.75` | Elastic, confident rubber-band return to `0` |
| **Thumb Fly Home (Post-Reset)** | `thumbPos` (homing) | `22.0` | `0.75` | Brisk return after track reopens, landing with subtle wall squash |
| **Lagging Fill Tail** | `tailPos` | `17.0` | `0.80` | Trails thumb by ~90ms; pulls concave neck ahead, absorbs smoothly behind |
| **Glass Clarity & Swell** | `pressClarity` | `16.0` | `0.60` | Frosted white → clear glass + `+12%` round swell with slight lively settle |
| **Track Membrane Bulge** | `membraneSwell` | `24.0` | `0.32` | Underdamped organic membrane bell (`4.3%` height) that wobbles once on grab/release |
| **Track Retract / Reopen** | `trackCollapse` | `13.4` | `1.00` | Smooth non-bouncing glide shrinking track left edge into a circular ring (`collapse: 0 -> 1`) |
| **Spinner Transition** | `spinMix` | `18.0` | `1.00` | Smooth handoff into confirming spinner once `collapse > 0.60` |
| **Confirmed Color Dissolve** | `dissolveMix` | `40.0` | `1.00` | Snappy glass tint dissolve into confirmed color once `collapse > 0.99` |
| **Chevron → Check Morph** | `morphMix` | `20.0` | `1.00` | Fluid 3-point stroke bend from chevron to checkmark |
| **Confirmed Swell Pop (X / Y)** | `popX` / `popY` | `17.0` / `12.0` | `0.42` / `0.34` | Kicked on confirmation (`vX += 29`, `vY += 18.7`, scaled by `0.12` max) for tactile celebratory pop |

### 4.2 Exact End-to-End State & Geometry Rules

1. **Idle (`state == idle`, pointer up)**:
   - Thumb rests at `x = 0` (`left = pad`) as frosted white glass with dark icon and soft layered drop shadow.
   - Track label renders dim with a `2.0s` linear shimmer band (`ShaderMask` over **one single `Text` widget** so `find.text(label)` remains `findsOneWidget` and accessibility stays clean!).
   - Optional idle hint (`showIdleHint == true`, disabled in `reducedMotion` and after first interaction): every `4.2s`, injects a small forward velocity kick (`thumbVel += 8 * d`) that springs right back to invite dragging.

2. **Drag (`pointerdown` → `pointermove`)**:
   - **Hit Ergonomics & Test Compatibility**: Start drag smoothly when dragging horizontally on the thumb OR anywhere along the track (`GestureDetector` horizontal drag + `Listener` pointer-down for immediate press-swell on thumb contact before drag threshold is even crossed!). Keeping track-wide horizontal drag guarantees both effortless thumb grabbing and 100% compatibility with existing Flutter widget tests (`tester.drag(find.byType(GlassSlideToConfirm), ...)`).
   - **Start Wall Give**: Dragging left of `0` yields gentle hyperbolic resistance `goal = (pad * dragGoal) / (d/2 - dragGoal)`, giving the track's left edge up to `min(16px, 0.75 * pad)` soft lean.
   - **Membrane Bulge (`_SlideMembranePath`)**: While held (`membraneSwell > 0.01`), top and bottom capsule edges rise by `amp * exp(-((x - thumbCenterX) / reach)^2)` where `amp = membraneSwell * 0.043 * h * (1 + 0.8 * speedNorm)` and `reach = 1.35 * (d / 2)`. Reserve `8px` vertical paint headroom (via `CustomPaint` painting outside box bounds with `Clip.none` — does NOT inflate layout height!).
   - **Lagging Fill & Concave Neck Bridge (`showFill == true`)**:
     - `tailPos` chases `thumbPos` on the `TAIL` spring.
     - Fill path runs from left cap at `trackLeft + pad` to `tailAt + r`; when `gap = headAt - tailAt > 0.5px`, cubic Bézier curves pinch inward by `waist = min(0.20 * gap, 0.74 * r)` to bridge smoothly onto the thumb circle!
     - **Zero Resting Fringe Rule**: Fill alpha ramps from `0` to `1` over the first `6px` of travel (`FILL_SHOWN = 6.0`) so at rest the frosted white thumb has zero colored edge bleed.
     - **Dual-Contrast Label**: Draw the inverted white copy of the label via `TextPainter` clipped strictly to the fill `Path` inside `_SlideFillPainter` (aligned pixel-for-pixel with the track label, shifting `+12px * progress`) so there is still only ONE `Text` widget in the widget tree!
   - **Immediate End-Confirm**: When `dragGoal >= travel` (thumb reaches trailing end), commit **immediately** without waiting for pointer up!

3. **Early Release (`pointerup` below threshold & below flick velocity)**:
   - Commit rule: `progress >= threshold` (default `0.85`) **OR** forward flick (`velocity >= 600 px/s` when `progress >= 0.50`).
   - Otherwise release: `pressClarity -> 0` (clear glass smoothly re-frosts into white glass as thumb nears home within `0.06 * d`), `membraneSwell -> 0` (wobbles softly once as it flattens), `thumbPos -> 0` on `SLIDE` spring (`ω=14, ζ=0.75`), `tailPos` chases thumb back and absorbs cleanly underneath.
   - **Landing Wall Squash**: If thumb rebounds slightly past `0` (`push = max(0, -thumbPos)` when not dragged), clamp visible edge inside track and apply horizontal squash `squash = min(0.20, 1.15 * push / d)` (`scaleX *= 1 - squash`, `scaleY *= 1 + 0.6 * squash`).

4. **Confirming → Confirmed (`commit`)**:
   - Re-entry lock `_inFlight = true` immediately blocks duplicate triggers; triggers `HapticFeedback.mediumImpact()` on touch platforms.
   - `trackCollapse` glides smoothly from `0 -> 1` (`DRAW: ω=13.4, ζ=1.0`, zero bounce): the track's left edge moves rightward (`left = collapse * travel`) until the track becomes a tight circular ring around the thumb at the right end!
   - As `collapse` passes `0.50 -> 1.0`, the status label (`confirmingLabel`, then `confirmedLabel`) fades in cleanly immediately to the left of the retracted ring (`paddingRight: 12px`).
   - Once `collapse > 0.60` and still `confirming`, `spinMix -> 1` reveals the spinner inside the frosted ring.
   - Once `onConfirmed` completes AND `collapse > 0.99`:
     - `spinMix -> 0`, `dissolveMix -> 1`, `morphMix -> 1`.
     - Track bed fades out (`opacity = 1 - dissolve`) so no grey rim fringes the colored confirmed disc.
     - `popX` and `popY` receive their celebratory velocity kick (`+29`, `+18.7`).
     - `SemanticsService.sendAnnouncement` announces `confirmedLabel`.

5. **Error Rollback & Reset (`controller.reset()` / `resetAfter` / exception in `onConfirmed`)**:
   - **Two-Stage Reopen Sequence**:
     1. First, `trackCollapse -> 0` reopens the track (`status` label exits smoothly with the retreating left edge), while `dissolveMix -> 0` reforms the frosted white disc once `collapse < 0.75`.
     2. Once the track is mostly open (`collapse <= 0.09`), the thumb unlocks and flies home on the `HOME` spring (`ω=22, ζ=0.75`), squashing gently as it cushions against the start wall.
   - On error: invokes `onError?.call(error, stackTrace)`, optionally displays `errorLabel` in danger ink (without shimmer) until the next drag starts, and announces failure via `SemanticsService.sendAnnouncement`.

### 4.3 Public API Contract (100% Backward Compatible)

Keep all existing parameters and defaults on `GlassSlideToConfirm`, adding only optional named parameters:

```dart
enum GlassSlideSize { sm, md, lg, xl }

class GlassSlideToConfirm extends StatefulWidget {
  const GlassSlideToConfirm({
    super.key,
    required this.label,
    this.confirmingLabel = 'Confirming…',
    this.confirmedLabel = 'Confirmed ✓',
    this.errorLabel,
    this.onConfirmed,
    this.onError,
    this.state,
    this.enabled = true,
    this.accentColor,
    this.confirmedColor,
    this.resettable = true,
    this.controller,
    this.semanticLabel,
    this.useBackdropGroup = false,
    // New additive exemplar parameters (backward-compatible defaults):
    this.size = GlassSlideSize.lg,
    this.showFill = true,
    this.shimmer = true,
    this.showIdleHint = false,
    this.threshold = 0.85,
    this.resetAfter,
    this.icon,
    this.ambientTintColor,
    this.ambientTintAlignment = Alignment.topCenter,
  });
}
```

> **Widget-Test `pumpAndSettle()` Note:** When `shimmer == true` and `!reducedMotion` and `state == idle` and `enabled`, the `2.0s` shimmer controller repeats continuously. Ensure:
> 1. Physics `Ticker` stops completely when all springs settle (`pos < 0.01 && vel < 0.01`).
> 2. Existing widget tests in `test/frosted_glass_test.dart` that call `tester.pumpAndSettle()` either pass `shimmer: false` or pump bounded frames while adding dedicated tests covering shimmer-on, `reducedMotion` shimmer-off, `highContrast`, trailing-fill drag, early-release snap-back, and contracted confirmation ring!

---

## 5. Accessibility Requirements (Non-Negotiable)

| Mode | Required Behavior |
| --- | --- |
| **Reduced Motion** (`MediaQuery.disableAnimationsOf` or `GlassThemeData.reducedMotion`) | Shimmer stops (label renders crisp static ink). Idle hint stops. Membrane bulge (`0`), velocity stretch (`1.0`), wall squash (`0`), and pop overshoot (`0`) are suppressed. Track snap-back, track collapse, color dissolve, and icon change complete with a clean `120ms` `Curves.easeOut` fade/slide with zero overshoot. |
| **High Contrast** (`MediaQuery.highContrastOf` or `GlassThemeData.highContrast`) | Track gets a crisp `1.5px` high-contrast border (`primaryInk` 65%) and deeper contrast against plinth. Shimmer dim is disabled (solid high-contrast label). Thumb keeps `>= 0.78` Light / `>= 0.68` Dark opacity even while dragging + `1.5px` bright outer rim so icon and boundary exceed WCAG AAA `7:1`. Focus ring thickens to `2.5px` outside clip. |
| **Keyboard Navigation** | Focusable (`FocusableActionDetector`), outer unclipped `2px` focus ring. `Enter` / `Space` activates confirmation; `ArrowRight` / `ArrowLeft` steps progress by `±10%`; `Home` returns to `0%`; `End` commits `100%`. |
| **Screen Readers (`Semantics`)** | Exposes `label`, `enabled`, `liveRegion: state != idle`, `value: '${(progress*100).round()}%'`, and actionable hint `'Slide or press Enter to confirm'`. Announces `confirmedLabel` and rollback errors via `SemanticsService.sendAnnouncement`. Success never relies on color alone (morphed checkmark + `confirmedLabel`). |
| **Text Scaling (`2.0x`)** | Track label uses `maxLines: 1`, `overflow: TextOverflow.ellipsis`, and contextual hero layout switches/wraps cleanly without `RenderFlex` overflow up to `2.0x` text scale. |

---

## 6. Verifiable Side-by-Side Acceptance Standard for Hydrogen

Hydrogen MUST implement, build, run, actually interact with the live app on `mac-mini`, and collect **standardized before/after screenshots + short interaction screen recordings**.

### 6.1 Standardized Capture Setup (Same Size × Light & Dark × Required States)

- **Primary Comparison Viewport:** Desktop Web Wide **`1280 × 800`** logical px (matches the reference viewport directly) + Narrow check **`390 × 844`**.
- **Exemplar Control Dimensions:** `288 × 92 px` (`GlassSlideSize.xl`) inside the contextual `Bay 04 · 84%` EV-unlock card, plus secondary `Trailing Fill` mode at the same `288 × 92 px` footprint.
- **Required Before Baseline:** Reference existing [`docs/screenshots/web-wide-dark-slide-workbench.png`](./screenshots/web-wide-dark-slide-workbench.png) (and capture/reference Light baseline before applying changes if needed).

### 6.2 Required Screenshot Matrix (`docs/screenshots/exemplar/`)

| Artifact Filename | Theme | State | Mandatory Visual Proof Points |
| --- | --- | --- | --- |
| `slide-dark-idle.png` | Dark (`1280×800`) | **Idle (静止)** | Calm `#08090A` page + `#121315` quiet plinth; Inspector collapsed; recessed borderless track (`white 10%`); luminous frosted-white glass thumb with crisp dark icon, 3-contour rim & layered drop shadow; visible shimmer contrast on `Slide to unplug`; scene-only warm `#FF6B00` `Pause` pill above; zero heavy glass borders around chrome. |
| `slide-dark-mid-drag.png` | Dark (`1280×800`) | **Mid-Drag (~55%)** | Thumb shifted to translucent optical frosted glass blurring track/label behind it; **visible subtle warm orange rim reflection along top edge facing `Pause`**; visible top/bottom **membrane bulge** on track; deeper lifted shadow; icon bright & legible. |
| `slide-dark-confirmed.png` | Dark (`1280×800`) | **Confirmed (提交成功)** | Track **retracted into a circular ring** around trailing thumb; crisp `Unplugged` label positioned to the left of the ring; thumb dissolved into semantic fill with clean checkmark; left status reads `Bay 04 · Released`. |
| `slide-light-idle.png` | Light (`1280×800`) | **Idle (静止)** | Calm `#FBFBFC` page + `#ECECEE` matte plinth; crisp white frosted glass thumb + soft layered drop shadow clearly separated from `#0000000F` recessed track; dark icon & shimmer label razor sharp. |
| `slide-light-mid-drag.png` | Light (`1280×800`) | **Mid-Drag (~55%)** | Clear frosted glass thumb over light track; visible warm coral tint along top rim; smooth top/bottom track membrane bulge; elevated shadow. |
| `slide-light-confirmed.png` | Light (`1280×800`) | **Confirmed (提交成功)** | Retracted circular ring + crisp `Unplugged` label beside it + emerald confirmed disc with checkmark. |
| `slide-dark-fill-mid-drag.png` | Dark (`1280×800`) | **Trailing Fill Drag** | Trailing Fill mode active: colored fill visibly lagging behind clear frosted glass thumb with smooth **concave pinched neck bridge** and inverted high-contrast label clipped to fill. |
| `slide-secondary-inspector-states.png` | Dark or Light | **Secondary Panels** | Demonstrates Inspector drawer open + `States` / `Code` tabs + all 16 components intact in left nav rail. |
| `slide-a11y-hc-reduced.png` | Light or Dark | **High Contrast + Reduced Motion** | Crisp `1.5px` borders on track/thumb, static high-contrast label (no dim shimmer), strong thumb contrast, zero overflow. |

### 6.3 Required Short Interaction Screen Recordings (`docs/screenshots/exemplar/`)

Record **two short interactive clips** (`6–12 seconds` each, smooth `30–60 fps`, `.mp4` or `.webm` — avoid choppy slideshow GIFs) by actually dragging the live running Flutter app:

1. **`slide-dark-interaction.mp4` (or `.webm`) — Dark Mode Full Choreography**:
   - `0–2s`: Resting state showing travelling light shimmer across `Slide to unplug`.
   - `2–4.5s`: **Short drag (~40–50%) & early release** — clearly showing frosted-white → clear glass transition, warm coral upper-rim reflection, membrane track bulge, elastic snap-back, and gentle start-wall squash.
   - `4.5–8s`: **Full drag to end & commit** — immediate end-confirm → track retracting cleanly into circular ring → `Unlocking` spinner → `Unplugged` emerald dissolve + chevron→check morph + swell pop.
   - `8–10.5s`: Click **Reset** (or switch to **Trailing Fill** mode and do one quick drag showing the lagging fill + concave neck bridge + snap-back).
2. **`slide-light-interaction.mp4` (or `.webm`) — Light Mode Full Choreography**:
   - Same sequence in Light mode: resting shimmer → short drag & snap-back (with membrane bulge + warm top-rim bleed) → full drag & contracted confirmation → reset.

### 6.4 10-Point Visual Self-Audit Bar (Iterate If Any Item Fails)

Before handing back, Hydrogen MUST inspect every captured screenshot and recording against this rubric — **if any item fails or looks unclear side-by-side against the reference, iterate and re-capture**:

1. **Glass Concentration:** Is the eye drawn immediately to the glass thumb (and contextual card) rather than competing glass borders on sidebars/toolbars?
2. **Track-vs-Thumb Contrast:** In both Light and Dark idle captures, is the frosted-white thumb unmistakably elevated and luminous against a flat, borderless, recessed neutral track?
3. **Rim & Shadow Craft:** Does the thumb show layered specular top glint + crisp outer edge + subtle inner bevel + soft grounded/lifted drop shadow (not a flat sticker or solid cyan button)?
4. **Clear-Glass Drag Transition:** In mid-drag captures, can you visibly see the blurred track/label/fill through the translucent thumb?
5. **Warm Ambient Rim Reflection:** In mid-drag captures beneath the orange `Pause` pill, is there a refined, localized warm coral highlight along the top bevel of the thumb (never muddy or washing out the whole disc)?
6. **Membrane Bulge:** In mid-drag captures and recordings, do the track's top and bottom edges visibly swell around the held thumb and settle smoothly on release?
7. **Lagging Fill & Neck Bridge:** In the Trailing Fill mode capture/recording, does the fill visibly trail behind the thumb via a smooth pinched waist, with zero colored fringe at rest?
8. **Contracted Confirmation State:** On commit, does the track retract smoothly into a circular ring around the thumb with the status label beside it, spinner while confirming, and morphed checkmark + swell pop on success?
9. **Accessibility Fidelity:** Do `Reduced Motion` and `High Contrast` visibly adapt cleanly without losing legibility or breaking layout?
10. **Global Parity & Regression Discipline:** Do all 16 components and the global Demo chrome follow [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md) (`#FBFBFC`/`#08090A`, `#ECECEE`/`#121315`, `#3291FF`, zero leftover default teal), keep backward-compatible public APIs and 6-platform runners, pass targeted `flutter analyze` and focused widget tests, and satisfy the full global checklist in [`docs/reference-fidelity-global-design.md`](./reference-fidelity-global-design.md) §5?
