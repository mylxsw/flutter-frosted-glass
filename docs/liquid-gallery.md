# Liquid Glass gallery

Run the example with its default entry point. The first page retains Tabs, Switch
and Select. The other demo has Button and Slide to Confirm. Choose **Gallery
(16)** to open Surface, then use the left rail or the menu on a small screen.
Overview, States, Code and Inspector remain available. Explicit route arguments
and textScale links keep the direct gallery entry.

Use **Refraction on/off** in Preview. This zeros the displacement while keeping
the light, tint, blur, text and background in place. Compare where a diagonal
line crosses a rim. For moving detail select Inspector → Aurora. Reduced motion
stops that travel. High contrast bypasses the lens.

## Scene and limits

Use LiquidBackdrop above the Navigator that presents the controls and the toast
host. In a nested application choose useRootNavigator false for showGlassDialog
and showGlassSheet if the inner Navigator owns the scene. Both still default to
the root. The gallery authors one image per size, brightness and preset, at most
2400 pixels along its longest side. Aurora transforms this texture. The shader
maps the local centre and axes into the same image during paint.

The rim bends only the supplied image. The existing clipped blur still sees
local Flutter layers. Other widgets, text and the system desktop are not captured
as displacement sources. The slider additionally draws a thumb-sized track
patch with 8 logical pixels of padding, at up to 2x scale. Labels and icons are
painted after the shader. No lens starts a capture loop. Without an explicit
scene, or when loading the shader fails in the example, conventional glass
remains available. Setting lensDepth to zero disables the extra surface rim.

## Reproduction and design differences

Reference [Liquid Glass UI](https://liquidglass.onemorethink.dev/docs) and
[MIT source](https://github.com/bilalgursen/liquid-glass). Attribution is in
[the license](licenses/liquid-glass-MIT.txt). Surface and Sheet are adaptations
of material and overlay patterns with no one-to-one source specimen.

| Page | Try | Implementation and differences |
| --- | --- | --- |
| Surface | Drag across a band | Bounded frosted centre and bent rim. Keeps Flutter blur and tier controls. |
| Card | Drag the agenda and inspect the badge | Hover changes rim depth. Calendar content and sizes are local. |
| Button | Press and pull Play | Existing elastic pill. Custom variants retain their own styling. |
| Action Button | Hold Publish Build and release | Separate droplet and capsule deepen on press and merge for busy and success. No page-wide wave. |
| Button Group | Select Stack, drag out of Share, use arrows and Enter | Shared rim and individual selected lens. No whole-group swelling. |
| Slide to Confirm | Drag partway, release, then finish | Existing thumb and local track sampling. Gallery uses a timer example. |
| Segmented Tabs | Drag across periods | Existing travelling lens and local labels. |
| Switch | Click or press Space | Existing expanding thumb over the rail. |
| Checkbox | Click the mark and press Space | Stronger checked rim and spring. The glyph remains sharp above the cap. |
| Select | Open, use arrows, Enter or Escape | Existing anchored menu and sampled field. |
| Text Field | Type, clear and trigger an error | Focus deepens the rim and clear has its own lens. Unlike Input, clear stays inside. |
| Slider | Click, drag and press an arrow | Refracts track and texture under a widening pill. Plain numeric readout instead of rolling digits. |
| Badge | Inspect New over the corner | Small shallow rim. Stationary label, optional status pulse. |
| Dialog | Launch, Escape, then Enter | Frosted rising panel and route barrier. Local content and focus behavior. |
| Sheet | Open both sides, drag handles short and long | Directional drag changes the rim. Retains Flutter dismissal thresholds. |
| Toast | Stack three, expand, Escape, swipe | Short entrance, layered rims and timed removal. No page ripple or full-scene deformation. |

Web release can be built from example with
`flutter build web --release --no-web-resources-cdn`. The package script in
tool/liquid_pilot accepts a destination ZIP path from the repository root.
