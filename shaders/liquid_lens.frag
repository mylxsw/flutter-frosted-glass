#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 extent;
uniform vec2 origin;
uniform vec2 axisX;
uniform vec2 axisY;
uniform float strength;
uniform sampler2D scene;
out vec4 fragColor;
void main() {
  vec2 p = FlutterFragCoord().xy - extent * .5;
  float r = min(extent.x, extent.y) * .5;
  vec2 radial = p - clamp(p, -extent*.5+r, extent*.5-r);
  float d = length(radial);
  vec2 normal = radial / max(d, .001);
  float edge = smoothstep(.44*r, r, d);
  vec2 local = p / (1. + .018 * (1. - edge) * strength) + extent*.5 - normal * edge * r * .43 * strength;
  vec3 color = texture(scene, origin + local.x*axisX + local.y*axisY).rgb;
  float light = max(0., dot(normal, vec2(-.55,-.835)));
  vec2 neighbor = origin + (local.x + normal.x*r)*axisX + (local.y + normal.y*r)*axisY;
  vec3 reflection = mix(texture(scene, neighbor).rgb, vec3(1.,.97,.88), .72);
  color = mix(color, reflection, edge*edge*(.08+.46*light));
  fragColor = vec4(color, 1.);
}
