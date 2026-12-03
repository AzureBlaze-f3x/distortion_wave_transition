#version 460 core
// Port of DistortionWavesKit (c) 2026 Jakub Antalik, MIT. See LICENSE.
#include <flutter/runtime_effect.glsl>
precision highp float;

// The wave's state (WaveFront.pack in Dart).
uniform vec4 uA; // originX, originY, spine, radius
uniform vec4 uB; // squash, time, energy, swell
uniform vec4 uC; // width, height, gravity, glow
uniform vec4 uD; // clearRadius, rim, tilt, ring
uniform vec4 uE; // hold, launched, hairClearRadius, unused

// Signed distance to the front: > 0 not reached, 0 the front, < 0 passed.
struct Field {
  float d;
  vec2 n;    // away from the source, on screen
  vec2 q;    // relative to the origin, in the wave's frame
  vec2 raw;  // relative to the origin, on screen
  float g;   // growth rate of the raw distance, which d is divided by
};

// 0 on a held source (center type), 1 well clear of it.
float heldAt(vec2 p) {
  float hold = uE.x;
  if (hold <= 0.0) return 1.0;
  return smoothstep(hold * 0.9, hold * 1.8, length(p - uA.xy));
}

Field fieldAt(vec2 p) {
  vec2 raw = p - uA.xy;
  float cs = cos(uD.z), sn = sin(uD.z);
  vec2 q = vec2(cs * raw.x + sn * raw.y, -sn * raw.x + cs * raw.y);
  float spine = uA.z, radius = uA.w, squash = uB.x, time = uB.y, swell = uB.w;

  float mx = q.x * squash;
  vec2 v = vec2(max(abs(mx) - spine, 0.0), q.y);
  float l = max(length(v), 1e-3);
  vec2 grad = vec2(v.x * sign(q.x) * squash, v.y) / l;
  float g = max(length(grad), 1e-3);

  // A slow bend along the front.
  float bend;
  if (uD.w > 0.5) {
    float a = atan(q.y, q.x);
    bend = 0.62 * sin(2.0 * a + time * 1.1) + 0.38 * sin(3.0 * a - time * 1.5 + 1.7);
  } else {
    float s = mx * 0.0058;
    bend = 0.62 * sin(s + time * 1.1) + 0.38 * sin(s * 2.1 - time * 1.5 + 1.7);
  }

  vec2 n = grad / g;
  return Field(
    (l - radius) / g + swell * bend,
    vec2(cs * n.x - sn * n.y, sn * n.x + cs * n.y),
    q, raw, g);
}

uniform vec4 uBand; // lead, tail, strength, rimWidth
uniform vec4 uEdge; // rimSoftness, cornerRadius, unevenness, pulse
uniform vec4 uHair; // width, opacity, whiteness, palette colour count (max 7)
// OKLab: seven palette colours, then the fringe ahead and the one behind.
uniform vec3 uP0;
uniform vec3 uP1;
uniform vec3 uP2;
uniform vec3 uP3;
uniform vec3 uP4;
uniform vec3 uP5;
uniform vec3 uP6;
uniform vec3 uAhead;
uniform vec3 uBehind;
// Lumps on the edges: centre, length, depth (WaveRim in Dart).
uniform vec3 uL0;
uniform vec3 uL1;
uniform vec3 uL2;
uniform vec3 uL3;
uniform vec3 uL4;
uniform vec3 uL5;
uniform vec3 uL6;

out vec4 fragColor;

const float PI = 3.14159265359;

float sq(float x) { return x * x; }

vec3 oklabToSRGB(vec3 c) {
  float l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
  float m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
  float s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
  l = l * l * l; m = m * m * m; s = s * s * s;
  vec3 lin = clamp(vec3(
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s), 0.0, 1.0);
  return mix(12.92 * lin, 1.055 * pow(lin, vec3(1.0 / 2.4)) - 0.055,
      step(vec3(0.0031308), lin));
}

// Rounded rect with Apple-style continuous corners.
float continuousRectSDF(vec2 p, vec2 halfSize, float radius) {
  float a = min(radius * 1.528665, min(halfSize.x, halfSize.y));
  vec2 q = abs(p) - (halfSize - a);
  if (q.x <= 0.0 || q.y <= 0.0) {
    return max(abs(p.x) - halfSize.x, abs(p.y) - halfSize.y);
  }
  float n = 3.26;
  vec2 u = q / a;
  float nrm = pow(pow(u.x, n) + pow(u.y, n), 1.0 / n);
  vec2 g = pow(u / max(nrm, 1e-4), vec2(n - 1.0));
  return (nrm - 1.0) * a / max(length(g), 1e-3);
}

// x: distance along the edge, clockwise from top centre. y: the perimeter.
vec2 perimeterAt(vec2 p, vec2 halfSize, float r) {
  float ex = max(halfSize.x - r, 0.0);
  float ey = max(halfSize.y - r, 0.0);
  float arc = 0.5 * PI * r;
  float P = 4.0 * (ex + ey + arc);
  float ax = abs(p.x), ay = abs(p.y);
  if (ax > ex && ay > ey) {
    vec2 v = p - vec2(p.x < 0.0 ? -ex : ex, p.y < 0.0 ? -ey : ey);
    float a, base;
    if (p.x >= 0.0 && p.y < 0.0) { a = atan(v.x, -v.y); base = ex; }
    else if (p.x >= 0.0) { a = atan(v.y, v.x); base = ex + arc + 2.0 * ey; }
    else if (p.y >= 0.0) { a = atan(-v.x, v.y); base = 3.0 * ex + 2.0 * arc + 2.0 * ey; }
    else { a = atan(-v.y, -v.x); base = 3.0 * ex + 3.0 * arc + 4.0 * ey; }
    return vec2(base + r * clamp(a, 0.0, 0.5 * PI), P);
  }
  bool side = ax > ex ? true : (ay > ey ? false : (halfSize.x - ax) < (halfSize.y - ay));
  if (side) {
    return vec2(p.x >= 0.0 ? ex + arc + (p.y + ey)
                           : 3.0 * ex + 3.0 * arc + 2.0 * ey + (ey - p.y), P);
  }
  return vec2(p.y < 0.0 ? (p.x >= 0.0 ? p.x : P + p.x)
                        : ex + 2.0 * arc + 2.0 * ey + (ex - p.x), P);
}

float lump(vec3 l, float s, float P) {
  float ds = s - l.x;
  ds -= P * floor(ds / P + 0.5);
  return l.z * exp(-sq(ds / l.y));
}

float rimThickness(float s, float P) {
  return (0.08 + lump(uL0, s, P) + lump(uL1, s, P) + lump(uL2, s, P)
      + lump(uL3, s, P) + lump(uL4, s, P) + lump(uL5, s, P)
      + lump(uL6, s, P)) / 1.0498;
}

// No indexing of uniforms by variable, which some Flutter backends reject.
vec3 colorAt(float i) {
  if (i < 0.5) return uP0;
  if (i < 1.5) return uP1;
  if (i < 2.5) return uP2;
  if (i < 3.5) return uP3;
  if (i < 4.5) return uP4;
  if (i < 5.5) return uP5;
  return uP6;
}

vec3 paletteAt(float u) {
  float count = uHair.w;
  float x = fract(u) * count;
  float i = min(floor(x), count - 1.0);
  float j = i + 1.0 > count - 0.5 ? 0.0 : i + 1.0;
  float m = fract(x);
  m = m * m * (3.0 - 2.0 * m);
  return mix(colorAt(i), colorAt(j), m);
}

float dither(vec2 p) {
  return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))) - 0.5;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float lead = uBand.x, tail = uBand.y, strength = uBand.z, rimWidth = uBand.w;
  float rimSoftness = uEdge.x, cornerRadius = uEdge.y;
  float unevenness = uEdge.z, pulse = uEdge.w;
  float hairWidth = uHair.x;
  float glow = uC.w, rim = uD.y;
  vec2 size = uC.xy;
  vec2 c = p - size * 0.5;
  float inset = max(-continuousRectSDF(c, size * 0.5, cornerRadius), 0.0);
  bool nearEdge = rim > 0.0 && inset
      < max(rimWidth * 2.2 * (1.0 + 1.9 * unevenness), hairWidth * 0.5 + 0.75);
  if (glow <= 0.0 && !nearEdge) { fragColor = vec4(0.0); return; }

  Field w = fieldAt(p);
  float d = w.d, time = uB.y;

  bool ring = uD.w > 0.5;
  float turn = atan(w.q.y, w.q.x);
  float along = w.q.x * 0.0068;
  float lobes = ring
      ? 0.5 + 0.5 * sin(2.0 * turn + time * 1.4) * cos(turn - time * 0.7 + 1.2)
      : 0.5 + 0.5 * sin(along * 1.3 + time * 1.4) * cos(along * 0.6 - time * 0.7 + 1.2);
  float bandA = 0.0;
  if (glow > 0.0 && d < lead) {
    if (d >= 0.0) {
      float k = 1.0 - d / lead;
      bandA = k * k * k * (k * (k * 6.0 - 15.0) + 10.0);
    } else {
      bandA = pow(1.0 - clamp(-d / (tail * mix(0.6, 1.3, lobes)), 0.0, 1.0), 2.3);
    }
    bandA *= glow * strength * mix(0.6, 1.0, exp(-inset / 140.0)) * heldAt(p);
  }

  float around = atan(c.y / size.y, c.x / size.x);
  float rimA = 0.0;
  float hairA = 0.0;
  float shimmer = 0.5;
  if (nearEdge) {
    vec2 edge = perimeterAt(c, size * 0.5, cornerRadius);
    float thickness = 1.0;
    if (unevenness > 0.0) {
      thickness = max(1.0 + (rimThickness(edge.x, edge.y) - 1.0) * unevenness, 0.04);
    }
    float hug = exp(-sq(inset / (rimWidth * thickness)));
    float reached = 1.0 - smoothstep(-lead * 0.7, lead * 0.5, d);
    float kept = smoothstep(-rimSoftness, rimSoftness, d + (uA.w - uD.x) / w.g);
    shimmer = 0.5 + 0.5 * sin(time * 3.4 - edge.x / edge.y * 4.0 * PI);
    rimA = hug * reached * kept * rim * mix(1.0, 0.7 + 0.3 * shimmer, pulse);

    if (hairWidth > 0.0) {
      float line = 1.0 - smoothstep(hairWidth * 0.5, hairWidth * 0.5 + 0.75, inset);
      float hairKept = smoothstep(-rimSoftness, rimSoftness, d + (uA.w - uE.z) / w.g);
      hairA = line * reached * hairKept * rim * uHair.y
          * mix(0.5, 1.0, smoothstep(0.1, 1.5, thickness))
          * mix(1.0, 0.55 + 0.45 * shimmer, pulse);
    }
  }

  float a = 1.0 - (1.0 - bandA) * (1.0 - rimA);
  float total = 1.0 - (1.0 - a) * (1.0 - hairA);
  if (total <= 0.0005) { fragColor = vec4(0.0); return; }

  float flow = 0.62 + (ring ? turn / (2.0 * PI) : along * 0.2) + time * 0.13 + d * 0.0015
      + (ring ? 0.0 : 0.05 * sin(w.q.y * 0.009 + time));
  vec3 lab = paletteAt(flow);
  lab = mix(lab, uAhead, 0.5 * exp(-sq((d - 30.0) / 50.0)));
  lab = mix(lab, uBehind, 0.5 * exp(-sq((d + 84.0) / 72.0)));
  lab.yz *= 1.22;
  lab = mix(lab, vec3(0.99, 0.0, 0.0), 0.7 * exp(-sq((d + 8.0) / 26.0)));

  vec3 rimLab = paletteAt(around / (2.0 * PI) + time * (0.12 + 0.25 * pulse) + inset * 0.0012);
  rimLab.yz *= 1.1;
  lab = mix(lab, rimLab, rimA / (rimA + bandA + 1e-4));

  vec3 rgb = oklabToSRGB(lab);
  if (hairA > 0.0) {
    vec3 hair = mix(oklabToSRGB(rimLab), vec3(1.0), uHair.z * (0.5 + 0.5 * shimmer));
    rgb = (rgb * a * (1.0 - hairA) + hair * hairA) / total;
  }

  float noise = dither(p) * 2.0 / 255.0;
  fragColor = vec4(clamp(rgb * total + noise, 0.0, 1.0), clamp(total + noise, 0.0, 1.0));
}
