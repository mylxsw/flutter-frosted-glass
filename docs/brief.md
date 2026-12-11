# Component library and gallery

## Scope

Build a reusable Flutter package and a standalone example app. Support iOS,
Android, macOS, Windows, Linux, and Web. Use Flutter's built-in backdrop blur
with a bounded clip and a tinted surface. Keep foreground text sharp. Match
the reference's spring and selection interactions where they suit the component.
Use an original visual design. Reference: https://github.com/bilalgursen/liquid-glass

The baseline catalog covers glass surface, button, button group, card,
segmented tabs, switch, checkbox, slider, badge, text field, select, dialog,
and slide to confirm. Specify additional components explicitly in the design
handoff. Every public visual component shipped must have a gallery entry.

## Gallery

The gallery must let users browse all components, interact with a live
preview, inspect states and relevant options, read a real Dart usage snippet,
and copy it. Include light and dark themes, a narrow-screen layout and a
wide-screen layout. Include keyboard focus, screen-reader labels and reduced
motion. Demonstrate the glass over a changing backdrop as well as a static
backdrop.

## Delivery

Neon prepares the original design, layout and interaction spec, component
matrix and visual evidence where available. Hydrogen implements that handoff
in the same repository, adds all six platform runners, and records targeted
verification, screenshots and actual platform coverage. mac-mini can run its
available targets. Do not label a missing platform as verified.

Global constraints:
https://gist.githubusercontent.com/mylxsw/6f03d19b3ce72d8b6b7c90af5a2e8236/raw/d5cf4d98320cbdba752d7c4fdeea18b86faacd57/context.md
