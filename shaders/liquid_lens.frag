// Adapted from engine.ts, glass-layer.tsx and glass-slide-to-confirm.tsx.
// Copyright (c) 2026 Bilal Abdullah Gürşen. MIT, docs/licenses/liquid-glass-MIT.txt.
#include <flutter/runtime_effect.glsl>
precision highp float;
uniform vec2 extent;
uniform float restHeight;
uniform vec2 origin;
uniform vec2 axisX;
uniform vec2 axisY;
uniform float strength;
uniform float pixel;
uniform float thumb;
uniform float press;
uniform float done;
uniform vec3 success;
uniform vec2 aim;
uniform vec2 touch;
uniform float glow;
uniform float spread;
uniform float white;
uniform vec3 ambient;
uniform vec2 toward;
uniform float overlay;
uniform vec2 layerSize;
uniform float corner;
uniform float neck;
uniform float shell;
uniform float opacity;
uniform vec4 topRadii;
uniform vec4 bottomRadii;
uniform vec4 tint;
uniform float specular;
uniform sampler2D scene;
uniform sampler2D track;
out vec4 fragColor;

// Flutter owns coverage. The normalized ellipse has its zero exactly on
// the arc. Divide by the gradient magnitude for pixel-scale rim lighting.
float cornerDistance(vec2 inset, vec2 r, float d) {
  if (inset.x >= r.x || inset.y >= r.y || min(r.x, r.y) <= 0.) return d;
  vec2 q = r - inset;
  if (r.x == r.y) return max(d, length(q) - r.x);
  vec2 u = q / r;
  float k = length(u);
  return max(d, (k - 1.) * k / max(length(u / r), .000001));
}

float distanceToGlass(vec2 p) {
  vec2 halfSize = extent * .5;
  if (shell > 0.) {
    vec2 start = halfSize + p;
    vec2 end = halfSize - p;
    vec2 sides = abs(p) - halfSize;
    float d = max(sides.x, sides.y);
    d = cornerDistance(start, topRadii.xy, d);
    d = cornerDistance(vec2(end.x, start.y), topRadii.zw, d);
    d = cornerDistance(vec2(start.x, end.y), bottomRadii.xy, d);
    return cornerDistance(end, bottomRadii.zw, d);
  }
  float r = min(halfSize.x, halfSize.y);
  if (corner > 0.) r = min(r, corner);
  if (abs(neck) > .001) {
    float nearEdge = smoothstep(0.,halfSize.y,p.y*sign(neck));
    float u = p.x / (.36*extent.x*abs(neck)+1.);
    p.y -= sign(neck)*nearEdge*exp(-u*u)*abs(neck)*16.;
  }
  vec2 q = abs(p) - halfSize + r;
  return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - r;
}

float dome(float d, float bevel) {
  float t = pow(clamp(-d / bevel, 0., 1.), 1. / 1.4);
  return sqrt(max(0., t * (2. - t)));
}

float dim(float light) {
  return pow(clamp(1. - light, 0., 1.), 1. / 2.2);
}

vec3 behind(vec2 p) {
  vec3 c = texture(scene, origin + p.x * axisX + p.y * axisY).rgb;
  if (overlay > .5) {
    vec4 bed = texture(track, .5 + p / layerSize);
    c = c * (1. - bed.a) + bed.rgb;
  }
  return c;
}

void main() {
  vec2 p = FlutterFragCoord().xy - extent * .5;
  vec2 ratio = 2. * p / extent;
  float d = distanceToGlass(p);
  // Work in CSS pixels. The source uses 120 units for the pill and 80 for the disc.
  // The thumb grows in a parent Transform. Button growth is in this shader.
  float unit = mix(restHeight * (1. + .08*press) / 120.,
                   restHeight / (80. * (1. + .12*press)), thumb);
  float optical = unit * mix(1., .9, thumb);
  float bevel = mix(.42 * extent.y, 62. * optical, press);
  if (corner > 0.) bevel = min(bevel,corner);
  float aa = pixel;

  // A shallow central magnification flows into a steeper rounded bevel.
  // Only coverage fades at the silhouette, never the texture at the shoulder.
  if (shell > 0.) {
    float span = min(extent.x, extent.y);
    float lip = min(18., span * .26);
    float edge = 1. - smoothstep(0., max(.01, lip), -d);
    vec2 dx = vec2(.5, 0.);
    vec2 g = vec2(distanceToGlass(p+dx)-distanceToGlass(p-dx),
                  distanceToGlass(p+dx.yx)-distanceToGlass(p-dx.yx));
    vec2 n = g / max(length(g), .001);
    float zoom = min(.035, 8. / max(extent.x, extent.y));
    // Keep the radial derivative positive even on a deep pressed surface.
    float bend = min(.58, .5 * shell);
    vec2 at = p - strength * (p * zoom * shell + n * lip * bend * edge);
    vec3 c = mix(behind(at), tint.rgb, tint.a);
    float facing = dot(n, normalize(vec2(-.55,-1.)));
    float glint = pow(abs(facing), 4.);
    float rim = 1.-smoothstep(0.,max(1.2,pixel*2.),abs(d+1.));
    c *= 1. - .11 * edge * (1. - facing);
    c = mix(c, vec3(1.), specular * (.09 * edge + rim * (.17 + .46 * glint)));
    fragColor = vec4(c * opacity, opacity);
    return;
  }

  float mask = 1. - smoothstep(-aa, aa, d);
  float softness = 34. * optical * mix(.6, 1., press);
  vec2 offset = vec2(0., 22. * optical * mix(.5, 1., press));
  float contact = 1. - smoothstep(-6.*unit, softness, distanceToGlass(p-offset));
  float farShade = 1. - smoothstep(-10.*unit, softness*1.5, distanceToGlass(p-1.6*offset));
  float shade = (contact + farShade) * .12 * mix(.55, 1., press);
  shade *= (.08 + .92 * smoothstep(-.1, .9, ratio.y)) * smoothstep(-4.*unit,14.*unit,d);
  float shadow = 1. - dim(shade);
  if (d > aa) {
    fragColor = vec4(0., 0., 0., shadow);
    return;
  }

  float e = 1.25 * unit;
  float dx = distanceToGlass(p + vec2(e,0.));
  float dy = distanceToGlass(p + vec2(0.,e));
  float h = dome(d, bevel);
  vec2 grad = vec2(dome(dx, bevel), dome(dy, bevel)) - h;
  vec3 normal = normalize(vec3(-grad * (42./1.25), 1.));
  vec2 dir = normalize(vec2(dx,dy) - d + .000001);
  float edge = 1. - smoothstep(0., bevel * .35, -d);
  float reach = mix(mix(44.,37.,press),mix(6.,37.,press)*mix(.06,1.,press),thumb);
  vec2 bend = -dir * reach * optical * pow(edge,1.6) * strength;
  vec2 at = p / (1. + .12 * thumb * press * h * strength) + bend;
  vec2 split = bend * (.10 * .35) * mix(1.,press,thumb);
  vec3 glass = behind(at);
  if (edge * strength > .01) {
    glass = mix(glass, vec3(behind(at + split).r,glass.g,behind(at - split).b), .45);
    // Small footprint at the lip, in lieu of WebGL textureLod.
    vec2 soft = vec2(.62 * unit * edge, 0.);
    glass = .60*glass + .10*(behind(at-soft)+behind(at+soft)+behind(at-soft.yx)+behind(at+soft.yx));
  }
  float top = (1.-smoothstep(-.05,.75,ratio.y)) * (1.-ratio.x*.12) * .18 + .02;
  glass *= vec3(dim(top),dim(top),dim(.72*top));
  glass = mix(glass,mix(vec3(1.),success,done),thumb*(1.-press));

  float up = max(0.,-dir.y), down = max(0.,dir.y);
  float left = max(0.,-dir.x), right = max(0.,dir.x);
  float inner = smoothstep(-.19*bevel,-.024*bevel,d);
  float deep = smoothstep(-.73*bevel,-.13*bevel,d);
  float hx = (d + bevel*.45)/(bevel*.26);
  glass *= dim(inner*(up+.6*left+.3*right+.15*down)*.22);
  glass *= dim(deep*left*.20);
  glass *= dim(exp(-hx*hx)*(.9*right+.5*up+.4*left+.3*down)*.15);

  float w = max(pixel*1.1,unit);
  float line = 1.-smoothstep(0.,w*1.6,abs(d+w*1.8));
  float fy = p.y/(30.*unit);
  float studio = .9*right*right*exp(-fy*fy) + .2*down*down + .55*left*left;
  float facing = max(0.,dot(dir,aim)), away = max(0.,-dot(dir,aim));
  float lean = .4 * length(aim);
  float light = mix(studio,.9*facing*facing+.55*away*away,lean);
  float fresnel = pow(max(0.,1.-normal.z),6.);
  glass += (1.-.34*mix(left,away,lean)) * (.55*line*light+.02*fresnel*mix(right,facing,lean));

  if (corner > 0.) {
    glass += line * (.20 + .24 * up + .12 * down);
    glass = mix(glass,vec3(1.),.055*h);
  }

  // The caller supplies the neighbouring surface and its bearing. Reflect it
  // only on the facing arc, with progressively less reach towards the centre.
  float facingTint = max(0.,dot(dir,toward));
  float band = max(0.,1.+d/(.29*extent.y)) * .7 * smoothstep(0.,w*1.8,-d);
  float mirror = max(line,band) * pow(facingTint,4.) * press;
  vec3 reflected = mix(ambient,vec3(1.),.24);
  glass = mix(glass,reflected,mirror * .98);

  vec2 delta = p - touch;
  float wide = smoothstep(2.,2.4,extent.x / extent.y);
  float radius = restHeight * mix(.70+.70*spread,1.65+3.*spread,wide);
  float intensity = 3.55*glow*exp(-dot(delta,delta)/(radius*radius));
  float luma = max(.0001,dot(glass,vec3(.2126,.7152,.0722)));
  // Preserve local contrast under the moving glare, even on light paper.
  float gain = pow(luma,1./(1.+intensity))/luma;
  glass = mix(glass, glass * gain, .52);
  glass = mix(glass,vec3(1.),white*max(0.,1.-length(delta)/clamp(.9*extent.x,36.,180.)));
  glass += vec3(1.,.92,.86)*smoothstep(.72,.98,1.-h)*down*.08;

  fragColor = vec4(clamp(glass,0.,1.)*mask,mask+(1.-mask)*shadow);
}
