#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uHeaderHeightPx;
uniform float uDirX;
uniform float uDirY;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / uSize;

  // Normalized vertical position within the header (0.0 = very top, 1.0 = bottom edge).
  float v = clamp(fragCoord.y / max(uHeaderHeightPx, 1.0), 0.0, 1.0);

  // Smooth cubic-like progressive falloff: strong blur over status bar & title,
  // tapering seamlessly to exact 0.0 at bottom edge (v == 1.0).
  float t = smoothstep(1.0, 0.25, v);
  float strength = t * t;

  // Max step size (~4.5% of header height / 4 steps -> ~18-22px Gaussian sigma at top).
  float maxStepPx = uHeaderHeightPx * 0.0155;
  vec2 stepUv = (vec2(uDirX, uDirY) * (strength * maxStepPx)) / uSize;

  // 9-tap separable 1D Gaussian kernel (weights sum to 1.0).
  // Composed H + V gives a true 81-tap 2D progressive Gaussian blur with zero ringing.
  vec4 acc = texture(uTexture, clamp(uv, vec2(0.0), vec2(1.0))) * 0.227027;
  acc += texture(uTexture, clamp(uv + stepUv * 1.0, vec2(0.0), vec2(1.0))) * 0.194595;
  acc += texture(uTexture, clamp(uv - stepUv * 1.0, vec2(0.0), vec2(1.0))) * 0.194595;
  acc += texture(uTexture, clamp(uv + stepUv * 2.0, vec2(0.0), vec2(1.0))) * 0.121622;
  acc += texture(uTexture, clamp(uv - stepUv * 2.0, vec2(0.0), vec2(1.0))) * 0.121622;
  acc += texture(uTexture, clamp(uv + stepUv * 3.0, vec2(0.0), vec2(1.0))) * 0.054054;
  acc += texture(uTexture, clamp(uv - stepUv * 3.0, vec2(0.0), vec2(1.0))) * 0.054054;
  acc += texture(uTexture, clamp(uv + stepUv * 4.0, vec2(0.0), vec2(1.0))) * 0.016216;
  acc += texture(uTexture, clamp(uv - stepUv * 4.0, vec2(0.0), vec2(1.0))) * 0.016216;

  fragColor = acc;
}
