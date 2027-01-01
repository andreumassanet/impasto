// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G R O U N D                                                            │
// │   a drop of paint that opens until it is the whole screen                │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

// Compiled to ground.frag.qsb, which is what Qt loads:
//   /usr/lib/qt6/bin/qsb --qt6 -o ground.frag.qsb ground.frag
//
// Closed, it is the boot splash's drop, drawn by the same formulas.

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float turn;      // where the paint is on its loop, in radians
    float open;      // 0 the drop, 1 the whole screen
    float size;      // the drop's radius, 0 to 1 of its own
    float unit;      // one design pixel, in screen pixels
    vec2 res;        // the screen, in pixels
};

layout(binding = 1) uniform sampler2D grain;  // 256 × 256 of noise
layout(binding = 2) uniform sampler2D wide;   // the clock's figures, blurred

float at(vec2 p) { return texture(grain, (mod(p, 256.) + .5) / 256.).r; }

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(at(i), at(i + vec2(1, 0)), f.x),
               mix(at(i + vec2(0, 1)), at(i + vec2(1, 1)), f.x), f.y);
}

float two(vec2 p) { return .5 * noise(p) + .25 * noise(p * 2.03 + 7.); }

float three(vec2 p) { return two(p) + .125 * noise((p * 2.03 + 7.) * 2.03 + 7.); }

// Deep water, pale water and the orange of a koi, along 0 to 6.
vec3 stop(float i) {
    return i < .5 ? vec3(.03, .10, .16) : i < 1.5 ? vec3(.05, .34, .40)
         : i < 2.5 ? vec3(.36, .76, .72) : i < 3.5 ? vec3(.93, .95, .84)
         : i < 4.5 ? vec3(1., .62, .20) : i < 5.5 ? vec3(.95, .27, .07) : vec3(.38, .05, .04);
}

vec3 paint(vec2 p) {
    float a = .42 * cos(turn), b = .42 * sin(turn);
    p *= .62;
    vec2 q = vec2(two(p + vec2(a, b)), two(p + vec2(5.2 - b, 1.3 + a)));
    float r = three(p + 2.3 * q + vec2(1.7, 9.2 + b * .6));
    float s = two(p + 2.3 * q + vec2(8.3 + a * .5, 2.8));
    float v = pow(clamp((r - .47) * 2.5 + .5 + .45 * (s - .4) + .1 * sin(9. * s), 0., .999), 1.35) * 6.;
    // Mostly water, and nothing else once open, so the time is read on it.
    v *= mix(.72, .4, smoothstep(0., .8, open));
    float i = floor(v), f = v - i;
    return mix(stop(i), stop(i + 1.), f * f * (3. - 2. * f));
}

void main() {
    vec2 p = (qt_TexCoord0 - .5) * res;
    float own = 190. * unit, drop = own * size;
    float radius = mix(drop, length(res) * .5 + 4., open * open);
    float d = length(p), e = min(d / max(radius, 1.), 1.), z = sqrt(1. - e * e);

    // The ball flattens as it opens.
    float ball = 1. - smoothstep(0., .45, open);
    vec2 n = p / max(radius, 1.);
    vec2 on = n * asin(e) / max(e, 1e-4) * .95;
    vec2 flat_ = p / own * .95 / pow(1. + 2.9 * open, 1.2);
    vec3 c = paint(mix(flat_, on, ball) + 1.);
    c *= mix(.78, .25 + .9 * pow(z, .6), ball);
    vec2 h = n + vec2(.38, .45);
    c += ball * .38 * pow(clamp(1. - dot(h, h) / .11, 0., 1.), 2.);
    c += ball * .55 * vec3(.35, .8, .8) * pow(clamp((e - .8) / .2, 0., 1.), 2.)
        * clamp(.3 - n.x * .5 + n.y * .8, 0., 1.);
    c *= mix(1., .62, smoothstep(0., .55, texture(wide, qt_TexCoord0).a) * smoothstep(.75, 1., open));

    float halo = exp(-pow(d / (max(own, radius) * 2.1), 2.));
    vec3 glow = clamp((halo - .2) / .8, 0., 1.) * .2 * vec3(.25, .75, .72) * size * (1. - open);
    c = mix(glow, c, clamp(radius - d + .5, 0., 1.) * step(.001, size));
    // A step of noise, against bands in the dark parts.
    c += (at(floor(gl_FragCoord.xy)) + at(floor(gl_FragCoord.yx) + 91.) - 1.) / 255.;
    fragColor = vec4(c, 1.) * qt_Opacity;
}
