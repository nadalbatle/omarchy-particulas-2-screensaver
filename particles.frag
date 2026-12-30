#version 440
layout(location = 0) in vec2 offset;
layout(location = 1) in vec4 tint;
layout(location = 2) in float shape;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  vec4 accent, shine;
  vec2 view;
  float clock, first, stride, cover, seed, lag, kind;
};
void main() {
  float d = length(offset), a;
  if (shape < .5) {            // A dot
    a = smoothstep(1., .5, d);
  } else {
    a = max(1. - d, 0.);
    a *= a;
    if (shape > 1.5) {         // A star with four points
      vec2 q = abs(offset);
      a = a * a * .7 + max(1. - d, 0.) * (exp(-q.x * 45.) + exp(-q.y * 45.));
    }
  }
  fragColor = tint * vec4(1., 1., 1., cover) * min(a, 1.) * qt_Opacity;
}
