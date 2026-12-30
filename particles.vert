#version 440
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 offset;
layout(location = 1) out vec4 tint;
layout(location = 2) out float shape;
layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
  vec4 accent, shine;
  vec2 view;
  float clock, first, stride, cover, seed, lag, kind;
};
layout(binding = 1) uniform sampler2D letters;

const float TAU = 6.2831853;
const float COUNT = 24000.;
// Each round of 20 s is a figure and then the wordmark.
const float ROUND = 20.;
const float FIGURE = 13.;
const float SCENES = 48.;
const float LOOP = SCENES * .5 * ROUND;

// On a narrow or portrait display the figures shrink to fit its width.
float fit() { return min(1., view.x / view.y / 1.5); }

// n as a count of whole groups of that size, and what is left over. Half a step in, so
// a GPU that rounds a division down never puts a particle in the wrong group.
vec2 split(float n, float size) {
  float whole = floor((n + .5) / size);
  return vec2(whole, n - whole * size);
}

vec2 turn(vec2 p, float a) {
  float s = sin(a), c = cos(a);
  return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

vec2 ray(float a) { return vec2(cos(a), sin(a)); }

// A random number from 0 to 1 for this scene and this use of it, new on every lap.
float dice(float s, float salt) {
  return fract(sin(s * 12.9898 + salt * 4.1414 + seed * 7.233) * 43758.5453);
}

// Four random numbers for particle n, without the sine of a large number, which each
// GPU rounds in its own way.
vec4 scatter(float n) {
  vec4 q = fract(vec4(n) * vec4(.1031, .1030, .0973, .1099));
  q += dot(q, q.wzxy + 33.33);
  return fract((q.xxyz + q.yzzw) * q.zywx);
}

// Deals the particles into threads: x runs along the thread from 0 to 1, y is its number.
vec2 thread(float n, float threads) {
  vec2 g = split(n, threads);
  return vec2(g.x * threads / COUNT, g.y);
}

// A wave from 0 to 1, narrower the higher sharp is. Never below 0: the power of a
// negative number is undefined, and a sine can fall a hair short of -1.
float wave(float x, float sharp) { return pow(max(.5 + .5 * sin(x), 0.), sharp); }

// n turns of the golden angle, split in two to keep its precision.
float golden(float n) {
  return fract(fract(floor(n / 256.) * .21669512) + mod(n, 256.) * .61803399);
}

// The outline of a square of side 2, from 0 to 1.
vec2 square(float u) {
  u = fract(u) * 4.;
  return turn(vec2(1., fract(u) * 2. - 1.), floor(u) * TAU / 4.);
}

// The twenty-four formulas. The display is 1 high and z points into it; t is the
// seconds since the scene began.
vec3 figure(float which, float t, float n, vec4 r) {
  float i = n / COUNT, wide = .5 * view.x / view.y / fit(), a;
  vec2 g;
  vec3 p;
  if (which < .5) {            // A winding tunnel, from circle to hexagon
    g = thread(n, 200.);
    float d = fract(g.x + t * .07), z = .3 * exp(3. * (1. - d));
    a = TAU * g.y / 200.;
    float hex = .866 / cos(mod(a, TAU / 6.) - TAU / 12.);
    vec2 ring = ray(a + z * .35 + t * .2) * .45 * mix(1., hex, .5 - .5 * cos(t * .5));
    vec2 path = vec2(sin(z * .7 + t * .9), cos(z * .55 + t * .7)) * .42 - vec2(sin(t * .9), cos(t * .7)) * .42;
    return vec3((ring + path * smoothstep(.3, 2., z)) / z, (z - 1.6) * .11);
  } else if (which < 1.5) {    // Times tables on a circle: chords that wrap a curve
    g = thread(n, 240.);
    a = TAU * g.y / 240.;
    float b = a * (3. + (t + 1.) * .17);
    p = vec3(mix(ray(a), ray(b), fract(g.x + t * .06)) * .46, 0.);
    p.xy = turn(p.xy, t * .08);
  } else if (which < 2.5) {    // Hopf fibration
    g = thread(n, 120.);
    vec2 k = split(g.y, 3.);
    float e = .28 + .3 * k.y, x = TAU * g.x + t * .5;
    vec2 u = cos(e) * ray(x + TAU * k.x / 40.), v = sin(e) * ray(x);
    p = vec3(u, v.x) * .17 / (1. - v.y);
    p.yz = turn(p.yz, .6 + t * .23);
    p.xy = turn(p.xy, t * .15);
  } else if (which < 3.5) {    // Twister
    g = thread(n, 40.);
    float x = fract(g.x + t * .025) * 2. - 1.;
    vec2 c = turn(square(g.y / 40.), 2.1 * sin(x * 2.4 + t * .9) + 1.4 * sin(x * 1.3 - t * .6) + t * .7);
    p = vec3(x * wide * 1.08, c * .17);
    p.y += .1 * sin(x * 2.2 + t * .7);
  } else if (which < 4.5) {    // Nested squares: turning them draws spirals
    g = thread(n, 48.);
    p = vec3(square(g.x + t * .02) * .4 * pow(.935, g.y), .15 * sin(g.y * .15 - t));
    p.xy = turn(p.xy, g.y * .16 * sin(t * .4) + t * .1);
  } else if (which < 5.5) {    // Three tesseracts turning in four dimensions
    g = split(n, 32.);
    vec2 m = split(g.x, 3.);
    float e = g.y, dim = floor(e / 8.);
    vec3 b = vec3(mod(e, 2.), mod(floor(e / 2.), 2.), mod(floor(e / 4.), 2.)) * 2. - 1.;
    float u = fract(m.x / 250. + t * .06) * 2. - 1.;
    vec4 v = dim < .5 ? vec4(u, b) : dim < 1.5 ? vec4(b.x, u, b.yz) : dim < 2.5 ? vec4(b.xy, u, b.z) : vec4(b, u);
    float s = t * .45 + m.y * .35;
    v.xw = turn(v.xw, s);
    v.yz = turn(v.yz, s * .7);
    v.zw = turn(v.zw, s * .5);
    p = v.xyz * (.62 - .19 * m.y) / (2.9 - v.w);
    p.xz = turn(p.xz, .5);
  } else if (which < 6.5) {    // Lissajous in three dimensions
    g = thread(n, 30.);
    a = TAU * (g.x + t * .012);
    g.y /= 30.;
    p = vec3(.68, .36, .34) * sin(a * vec3(3., 4., 5.) + vec3(t * .25 + g.y * .9, g.y * .5, t * .2 - g.y * .4));
  } else if (which < 7.5) {    // Moire: two sets of circles crossing
    float side = mod(n, 2.) * 2. - 1., m = floor(n / 2.) / 12000., ring = floor(26. * sqrt(m)) + 1.;
    a = TAU * golden(n) + side * t * .12;
    p = vec3(ray(a) * ring / 26. * .56, 0.);
    p.xy += side * vec2(.27 * cos(t * .4), .13 * sin(t * .53));
  } else if (which < 8.5) {    // Maurer rose
    g = thread(n, 360.);
    float s = (71. + .5 * sin(t * .3)) * TAU / 360.;
    float b = g.y * s, c = b + s;
    p = vec3(mix(ray(b) * sin(6. * b), ray(c) * sin(6. * c), fract(g.x + t * .07)) * .47, 0.);
    p.xy = turn(p.xy, -t * .07);
  } else if (which < 9.5) {    // Hyperboloids: nothing but straight lines
    g = thread(n, 120.);
    vec2 k = split(g.y, 3.);
    float u = fract(g.x + t * .05) * 2. - 1.;
    float twist = 1.35 * sin(t * .45 + k.y * .5) * (abs(k.y - 1.) < .5 ? -1. : 1.);
    a = TAU * k.x / 40. + t * .2;
    vec2 c = mix(ray(a - twist), ray(a + twist), u * .5 + .5) * (.36 - .09 * k.y);
    p = vec3(c.x, u * .36, c.y);
    p.yz = turn(p.yz, .5 + .5 * sin(t * .25));
    p.xy = turn(p.xy, t * .2);
  } else if (which < 10.5) {   // De Jong attractor
    vec2 q = r.xy * 2. - 1.;
    vec4 k = vec4(1.4, -2.3, 2.4, -2.1) + .25 * sin(t * vec4(.09, .07, .06, .08) + vec4(0., 1., 2., 3.));
    float old = 0.;
    for (int s = 0; s < 8; s++) {
      old = q.x;
      q = vec2(sin(k.x * q.y) - cos(k.y * q.x), sin(k.z * q.x) - cos(k.w * q.y));
    }
    p = vec3(q * vec2(.3, .22), old * .1);
    p.xz = turn(p.xz, .5 * sin(t * .3));
  } else if (which < 11.5) {   // A twisted torus of square section
    g = thread(n, 48.);
    a = TAU * g.x + t * .06;
    vec2 c = turn(square(g.y / 48.), a * .75 + t * .8) * .115;
    p = vec3(ray(a) * (.32 + c.x), c.y).xzy;
    p.yz = turn(p.yz, -.9 + .4 * sin(t * .4));
    p.xy = turn(p.xy, t * .12);
  } else if (which < 12.5) {   // Logarithmic spirals both ways: an endless zoom
    g = thread(n, 48.);
    float hand = mod(g.y, 2.) * 2. - 1., d = fract(g.x + t * .04);
    a = TAU * g.y / 48. + hand * d * (3. + 1.6 * sin(t * .3)) + t * .1;
    return vec3(ray(a) * .02 * exp(d * 4.), .35 * (1. - d) - .1);
  } else if (which < 13.5) {   // A cube of dots, whose planes line up as it turns
    vec2 row = split(split(n, 23520.).y, 28.), layer = split(row.x, 28.);
    p = (vec3(row.y, layer.y, layer.x) / vec3(27., 27., 29.) - .5) * .5;
    p += .035 * sin(p.yzx * 11. + t * vec3(1.1, .9, 1.3));
    p.xz = turn(p.xz, t * .3);
    p.yz = turn(p.yz, .3 + t * .21);
  } else if (which < 14.5) {   // A rosette from two wheels turning against each other
    g = thread(n, 40.);
    g.y /= 40.;
    a = TAU * g.x + t * .1;
    float b = -7. * a + t * .6 + g.y * 2.4 * sin(t * .35);
    p = vec3(.25 * ray(a) + (.04 + .18 * g.y) * ray(b), .14 * sin(b));
    p.yz = turn(p.yz, .5 * sin(t * .4));
  } else if (which < 15.5) {   // Superformula: from star to crystal
    g = thread(n, 80.);
    float lon, lat;
    if (g.y < 39.5) { lon = TAU * g.y / 40.; lat = (g.x - .5) * TAU * .5; }
    else { lon = TAU * g.x + t * .1; lat = ((g.y - 39.5) / 40. - .5) * TAU * .5; }
    vec2 power = vec2(2. + 1.1 * sin(t * .55), 2. + 1.1 * sin(t * .43 + 2.));
    vec2 f = vec2(pow(abs(cos(lon * 1.5)), power.x) + pow(abs(sin(lon * 1.5)), power.x),
                  pow(abs(cos(lat)), power.y) + pow(abs(sin(lat)), power.y));
    f = pow(f, vec2(-1.35));
    p = vec3(ray(lon) * f.x * cos(lat), sin(lat)).xzy * f.y * .33;
    p.xz = turn(p.xz, t * .3);
    p.yz = turn(p.yz, .5 + t * .17);
  } else if (which < 16.5) {   // Vibrating strings
    g = thread(n, 40.);
    float x = fract(g.x + t * .015) * 2. - 1.;
    float y = (g.y / 40. - .4875) * .92;
    float lift = sin(x * 5. + t * 1.1 + y * 6.) * cos(y * 5. - t * .7) + .6 * sin(x * 9. - t * 1.4 - y * 9.);
    p = vec3(x * wide * 1.08, y + .075 * lift, .13 * cos(x * 5. + t * 1.1 + y * 6.));
  } else if (which < 17.5) {   // Beating circles: the figure is their envelope
    g = thread(n, 160.);
    a = TAU * g.y / 160.;
    float d = .15 + .085 * sin(5. * a + t * .7) + .03 * sin(3. * a - t * .5);
    p = vec3(.23 * ray(a) + ray(TAU * g.x + t * .15) * d, .16 * sin(a * 2. + t * .6));
    p.yz = turn(p.yz, .45 * sin(t * .35));
  } else if (which < 18.5) {   // Klein bottle
    g = thread(n, 60.);
    a = TAU * g.x + t * .1;
    float b = TAU * g.y / 60. + t * .3, s = sin(a * .5), c = cos(a * .5);
    float d = 2.1 + c * sin(b) - s * sin(2. * b);
    p = vec3(d * ray(a), s * sin(b) + c * sin(2. * b)) * .135;
    p.yz = turn(p.yz, .7 + t * .19);
    p.xz = turn(p.xz, t * .23);
  } else if (which < 19.5) {   // Phyllotaxis: one angle, 24,000 times
    float d = sqrt(i);
    a = TAU * (golden(n) + i * 2.5 * sin(t * .3) + t * .02);
    p = vec3(ray(a) * d * .5, .16 * cos(d * 12. - t * 1.6));
    p.yz = turn(p.yz, .55 * sin(t * .35));
  } else if (which < 20.5) {   // Harmonograph: four pendulums dying away
    a = i * TAU * 34. + t * .25;
    float d = exp(-1.7 * i);
    p = vec3(.5 * sin(a * 2. + t * .19) + .24 * sin(a * 3.012 + 1.),
             .27 * sin(a * 3. + t * .13) + .18 * sin(a * 2.008 + 2.), .3 * sin(a + t * .3)) * d;
  } else if (which < 21.5) {   // Membrane: waves interfering on a disc
    g = thread(n, 120.);
    float d = g.x + .004;
    a = TAU * g.y / 120. + d * 1.6 * sin(t * .4);
    float h = .06 * cos(d * 20. - t * 2.2) + .1 * sin(a * 5. + t * .8) * sin(d * TAU * .75) * d;
    p = vec3(ray(a) * d * .72, h).xzy;
    p.yz = turn(p.yz, -.85 + .25 * sin(t * .3));
  } else if (which < 22.5) {   // Threads wound around a torus
    g = thread(n, 24.);
    a = TAU * g.x + t * .05;
    float b = 11. * a + TAU * g.y / 24. + t * .7, d = .12 + .045 * sin(5. * a - t * 1.2);
    p = vec3(ray(3. * a) * (.31 + d * cos(b)), d * sin(b)).xzy;
    p.yz = turn(p.yz, -.8 + t * .2);
    p.xy = turn(p.xy, t * .13);
  } else {                     // Spherical harmonics
    g = thread(n, 80.);
    float lat = (g.x - .5) * TAU * .5, hand = mod(g.y, 2.) * 2. - 1.;
    float lon = TAU * g.y / 80. + hand * lat * 1.2, c = cos(lat);
    float d = .29 + .13 * sin(6. * lon + t * .5) * c * c * c + .05 * sin(8. * lat - t * 1.7);
    p = vec3(ray(lon) * c, sin(lat)).xzy * d;
    p.xz = turn(p.xz, t * .25);
    p.yz = turn(p.yz, .4 + t * .16);
  }
  // Perspective: what is near is larger.
  p.xy *= 1.5 / (1.5 + p.z);
  return p;
}

// Odd scenes are the wordmark (-1). Even ones go through all 24 figures without
// repeating any, in an order that depends on the seed.
float chosen(float s) {
  if (mod(s, 2.) > .5) return -1.;
  float k = floor(dice(0., 1.) * 4.), jump = k < .5 ? 5. : k < 1.5 ? 7. : k < 2.5 ? 11. : 13.;
  return split(s * .5 * jump + floor(dice(0., 2.) * 24.), 24.).y;
}

// Effects come in once the figure has formed and leave before it changes.
float effect(float s, float t) {
  float end = mod(s, 2.) > .5 ? ROUND - FIGURE : FIGURE;
  return smoothstep(3., 4.4, t) * (1. - smoothstep(end - 1.2, end - .1, t));
}

// Distortions, one at random for each scene.
vec2 bend(float s, float t, vec2 p, vec4 r) {
  float which = floor(dice(s, 3.) * 6.), d = length(p), e = effect(s, t);
  if (e <= 0.) return p;
  if (which < .5) {            // Shock wave
    float front = (d - fract(t / 3.) * 1.3) * 9.;
    p *= 1. + e * .22 * exp(-front * front);
  } else if (which < 1.5) {    // Line ripple
    p.x += e * .028 * sin(p.y * 16. + t * 3.2);
  } else if (which < 2.5) {    // Bass drum
    p *= 1. + e * .16 * exp(-4. * fract(t / 1.5));
  } else if (which < 3.5) {    // A burst that falls back into place; never the wordmark, so it can be read
    if (mod(s, 2.) > .5) return p;
    float blast = fract(t / 5.);
    p += e * (r.xy - .5) * .8 * smoothstep(0., .06, blast) * exp(-7. * blast);
  } else if (which < 4.5) {    // Whirlpool
    p = turn(p, e * 1.3 * sin(t * .9) * exp(-d * 4.));
  }                            // And sometimes none
  return p;
}

// Lights, one at random for each scene.
float glow(float s, float t, vec2 p, vec4 r, float i) {
  float which = floor(dice(s, 5.) * 6.), light;
  if (which < .5) {            // Pulses running along the threads
    light = wave(TAU * (i * 5. - t * .5), 10.);
  } else if (which < 1.5) {    // Bars of light, like the copper's
    vec3 bar = (p.y - .42 * sin(t * 1.2 + vec3(0., .55, 1.1))) * vec3(16.);
    bar = exp(-bar * bar);
    light = max(bar.x, max(bar.y, bar.z));
  } else if (which < 2.5) {    // Rings opening out
    light = wave(length(p) * 16. - t * 4., 8.);
  } else if (which < 3.5) {    // Sparks
    light = wave(t * (2. + 4. * r.x) + r.y * TAU, 24.);
  } else if (which < 4.5) {    // Two spotlights crossing
    vec2 a = p - vec2(.6 * sin(t * .9), .3 * cos(t * 1.3)), b = p - vec2(.6 * cos(t * .7), .3 * sin(t * 1.1));
    light = exp(-dot(a, a) * 26.) + exp(-dot(b, b) * 26.);
  } else {                     // Radar sweep
    light = pow(fract(atan(p.y, p.x + .00001) / TAU - t * .22), 7.);
  }
  return min(light, 1.);
}

vec3 scene(float s, float t, float n, vec4 r, vec2 home) {
  float which = chosen(s);
  vec3 p;
  if (which > -.5) {
    p = figure(which, t, n, r);
    p.xy = bend(s, t, p.xy, r) * fit();
  } else {
    // The letters wave, like the text in a demo.
    p = vec3(home + vec2(.02 * sin(t * .5), .028 * sin(home.x * 4.5 - t * 1.6) + .0012 * sin(t * 2. + r.x * TAU)), 0.);
    p.xy = mix(p.xy, bend(s, t, p.xy, r), .5);
  }
  return p;
}

// The scene at a moment, and the seconds it has been on.
vec2 current(float t) {
  float lap = floor(t / ROUND), into = t - lap * ROUND;
  return into < FIGURE ? vec2(lap * 2., into) : vec2(lap * 2. + 1., into - FIGURE);
}

// Position and depth; w is how much of it is wordmark. along is 0 to 1 across the word.
vec4 place(float t, float n, vec4 r, vec2 home, float along) {
  vec2 now = current(mod(t + LOOP, LOOP));
  float s = now.x, local = now.y, word = mod(s, 2.);
  // Built and taken apart letter by letter, from left to right.
  float q = smoothstep(0., 2.4, local - along - .4 * n / COUNT);
  vec3 p = q > 0. ? scene(s, local, n, r, home) : vec3(0.);
  if (q < 1.) {
    vec3 from = scene(split(s + SCENES - 1., SCENES).y, local + (word > .5 ? FIGURE : ROUND - FIGURE), n, r, home);
    p = mix(from, p, q);
    // The path between figure and wordmark curves.
    p.xy += q * (1. - q) * 1.2 * vec2(-p.y, p.x);
    word = mix(1. - word, word, q);
  }
  return vec4(p, word);
}

// The particle's point in the wordmark: one pixel of letters.png for each particle.
vec2 target(float n) {
  vec3 raw = floor(texture(letters, (split(n, 200.).yx + .5) / vec2(200., 120.)).rgb * 255. + .5);
  return vec2(raw.r * 16. + floor(raw.g / 16.), mod(raw.g, 16.) * 256. + raw.b) / 4095.;
}

void main() {
  // Four columns of the mesh make a small square, closed at both ends.
  float column = floor(qt_MultiTexCoord0.x * 31999. + .5);
  float n = floor(column / 4.), part = column - n * 4.;
  vec2 corner = vec2(part < 1.5 ? -1. : 1., part < .5 || part > 2.5 ? 0. : qt_MultiTexCoord0.y * 2. - 1.);
  n = first + n * stride;
  float when = mod(clock - lag + LOOP, LOOP);

  vec4 r = scatter(n);
  float letters_wide = min(.8 * view.x / view.y, 1.9);
  vec2 at = target(n), home = (at - .5) * vec2(letters_wide, letters_wide / 4.265168539325843);

  vec4 now = place(when, n, r, home, at.x);
  vec2 p = now.xy;
  // Halos don't stretch, so they skip the second position.
  vec2 trail = kind > 1.5 ? vec2(0.) : p - place(when - .05, n, r, home, at.x).xy;
  vec2 moment = current(when);
  float s = moment.x, local = moment.y;
  float e = effect(s, local), light = e * glow(s, local, p, r, n / COUNT);

  // A dot that stretches the way it flies, and grows with the light.
  float size = mix(.0019, .0017 + .0011 * r.z, now.w) * clamp(1. - 1.1 * now.z, .55, 1.6) * (1. + .7 * light);
  float speed = length(trail);
  // One that jumps from end to end leaves no trail.
  speed *= step(speed, .12);
  // The attractor is chaotic: its folds are sharp without trails.
  if (abs(chosen(s) - 10.) < .5 && local > 3.) speed = 0.;
  vec2 along = speed > .0001 ? trail / speed : vec2(1., 0.);
  vec2 stretch = vec2(size + min(speed * .5, .025), size);

  // Always the accent color, with a gleam that sweeps across the figure.
  float gleam = wave(p.x * 4. + p.y * 3. - clock * TAU / 8., 5.);
  vec4 c = mix(accent, shine, min(.24 * gleam + .3 * light, .4));
  float shade = clamp(.8 - 1.7 * now.z, .22, 1.) * mix(1., .6, smoothstep(.006, .05, speed));
  shade = mix(shade, .7 + .3 * r.w, now.w);
  // While a light is on, the rest dims to let it show.
  shade = min(shade * mix(1., .55, e) + .75 * light, 1.);
  shape = 0.;

  if (kind > 1.5) {
    along = vec2(1., 0.);
    if (split(n, 120.).y < 2.5) {   // Star glints, each at its own time
      float flash = wave(when * TAU / LOOP * floor(70. + 90. * r.x) + r.y * TAU, 14.);
      shape = 2.;
      stretch = vec2(.05 * (flash + .7 * light * r.w));
      shade = min(flash + light, 1.) * .8;
    } else {                   // A halo around whatever is lit
      shape = 1.;
      stretch = vec2(light > .03 ? .017 : 0.);
      shade = .16 * light;
    }
  } else if (kind > .5) {      // An echo: the figure a moment ago, fading
    shade *= .55 * (1. - lag / .8) * mix(.5, .5 + dice(s, 7.), e);
    stretch *= .85;
  }

  stretch *= max(fit(), .45);
  offset = corner;
  p += along * corner.x * stretch.x + vec2(-along.y, along.x) * corner.y * stretch.y;
  tint = c * shade;

  gl_Position = qt_Matrix * vec4(p * view.y + .5 * view, 0., 1.);
}
