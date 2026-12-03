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

uniform vec4 uLens; // amplitude, lensWidth, aberration, side
uniform vec4 uBlur; // blur, ahead, behind, nearRadius

uniform sampler2D uSharp;
uniform sampler2D uNear;  // lightly blurred copy
uniform sampler2D uFar;   // fully blurred copy

out vec4 fragColor;

const float coverZone = 60.0;

// One side of the transition at `s`, with the progressive blur mixed in.
vec4 content(vec2 s, float nearMix, float farMix) {
  vec2 uv = clamp(s, vec2(0.5), uC.xy - 0.5) / uC.xy;
  vec4 c = mix(texture(uSharp, uv), texture(uNear, uv), nearMix);
  return mix(c, texture(uFar, uv), farMix);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  Field w = fieldAt(p);
  float energy = uB.z, gravity = uC.z, side = uLens.w;

  float cover = 1.0;
  if (side > 0.0) {
    if (uE.y > 0.5) cover = smoothstep(-coverZone, coverZone, w.d);
    if (cover <= 0.0) { fragColor = vec4(0.0); return; }
  } else if (w.d > coverZone + 6.0) {
    fragColor = vec4(0.0);
    return;
  }

  float u = w.d / (uLens.y * (w.d > 0.0 ? 0.85 : 1.5));
  float lift = exp(-u * u);
  float r = max(length(w.raw), 1.0);

  float held = heldAt(p);
  vec2 swollen = w.n * energy * uLens.x * lift * held;
  vec2 inward = w.raw / r;
  vec2 s = p - swollen + inward * gravity * exp(-r / 900.0) * held;
  vec2 split = (swollen - inward * gravity * exp(-r / 240.0) * held) * uLens.z;

  // Blur radius at the sampled point.
  float nearMix = 0.0, farMix = 0.0;
  if (energy > 0.0) {
    Field at = fieldAt(s);
    float b = at.d / (at.d > 0.0 ? uBlur.y : uBlur.z);
    float radius = energy * uBlur.x * exp(-b * b) * heldAt(s);
    nearMix = smoothstep(0.0, 1.0, clamp(radius / uBlur.w, 0.0, 1.0));
    farMix = smoothstep(0.0, 1.0,
        clamp((radius - uBlur.w) / max(uBlur.x - uBlur.w, 1e-3), 0.0, 1.0));
  }

  if (dot(split, split) < 0.0625) {
    fragColor = content(s, nearMix, farMix) * cover;
    return;
  }

  // Five samples across the spectrum: a smooth chromatic split.
  vec4 c0 = content(s - split, nearMix, farMix);
  vec4 c1 = content(s - split * 0.5, nearMix, farMix);
  vec4 c2 = content(s, nearMix, farMix);
  vec4 c3 = content(s + split * 0.5, nearMix, farMix);
  vec4 c4 = content(s + split, nearMix, farMix);
  vec3 rgb = c0.rgb * vec3(0.571, 0.0, 0.0)
           + c1.rgb * vec3(0.343, 0.206, 0.0)
           + c2.rgb * vec3(0.086, 0.588, 0.086)
           + c3.rgb * vec3(0.0, 0.206, 0.343)
           + c4.rgb * vec3(0.0, 0.0, 0.571);
  float alpha = (c0.a + c1.a + c2.a + c3.a + c4.a) * 0.2;
  fragColor = vec4(rgb, alpha) * cover;
}
