// ╭──────────────────────────────────────────────────────────────────────────╮
// │                                                                          │
// │   G R O U N D                                                            │
// │   a painting brought to life · stirred paint, or reeded glass            │
// │                                                                          │
// │   github.com/andreumassanet/impasto                                      │
// │                                                                          │
// ╰──────────────────────────────────────────────────────────────────────────╯

// Compiled to ground.frag.qsb, which is what Qt loads:
//   /usr/lib/qt6/bin/qsb --qt6 -o ground.frag.qsb ground.frag
// and then `revision` in LiveGround.qml goes up by one, or a running shell
// keeps drawing the old one.
//
// `open` takes every style to the picture as it was painted.

#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float style;     // 0 paint, 1 reeded
    float time;      // seconds of movement
    float open;      // 0 the style whole, 1 the picture
    float awake;
    float dim;       // darkens it all, for lines of text over it
    vec2 res;        // the screen, in pixels
    vec2 lamp;       // where the light is, 0 to 1
};

layout(binding = 1) uniform sampler2D pic;    // the picture, cut to the screen
layout(binding = 2) uniform sampler2D wide;   // the clock's figures, blurred

float lum(vec3 c) { return dot(c, vec3(.3, .59, .11)); }

// Mirrored past its edges, which are never seen as lines.
vec3 C(vec2 u) { return texture(pic, 1. - abs(1. - mod(u, 2.))).rgb; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
    float s = 0., a = .5;
    for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 7.; a *= .5; }
    return s;
}

// The picture folded into itself like paint stirred on a board, lit across
// the folds.
vec3 paint(vec2 u, vec2 px, float asp) {
    float k = pow(1. - open, 1.5);
    vec2 a = vec2(asp, 1.), p = u * a * 1.15 + (lamp - .5) * .12;
    vec2 q = vec2(fbm(p + time * .045), fbm(p + vec2(5.2, 1.3) - time * .035));
    vec2 r = vec2(fbm(p + 3.2 * q + vec2(1.7, 9.2) + time * .03),
                  fbm(p + 3.2 * q + vec2(8.3, 2.8) - time * .025));
    vec2 v = u + ((r - .47) * vec2(1.5, 1.9) + (q - .47) * .7) * k * mix(1., .8, awake);
    vec3 c = vec3(0);
    for (int i = 0; i < 6; i++) {
        float t = float(i) * 2.4;
        c += C(v + vec2(cos(t), sin(t)) * sqrt(float(i)) * 7. * px * k);
    }
    c /= 6.;
    c = mix(vec3(lum(c)), c, 1. + .3 * k);
    vec2 fold = vec2(dFdx(r.x + r.y), dFdy(r.x + r.y)) * res / 12.;
    vec3 n = normalize(vec3(-fold * .09 * k, 1.)), l = normalize(vec3((lamp - u) * a, .5));
    float shine = pow(max(dot(reflect(-l, n), vec3(0, 0, 1)), 0.), 30.);
    c = c * mix(1., .38 + .62 * dot(n, l), k) + shine * .22 * k * (c + .2);
    return c * mix(1., .55, smoothstep(0., .6, texture(wide, u).a) * k) * mix(1., .82, k);
}

// The picture behind a pane of reeded glass. One reed stands in the middle and
// everything is the same to both sides of it: an odd number of reeds, each
// shaded alike at its two edges, and a picture that breathes from the centre.
vec3 reeded(vec2 u, vec2 px, float asp) {
    float n = mix(27., 19., awake), sh = 1. - open;
    float x = (u.x - .5) * n + .5, f = fract(x) - .5;
    vec2 q = vec2(.5 + (floor(x) + f * abs(f) * 10.4) / n, u.y + .012 * sin(time * .25 + abs(floor(x)) * .7));
    q = mix(u, (q - .5) * .9 + .5, sh);
    q.x += .07 * (q.x - .5) * sh * sin(time * .17 + q.y * 3.);
    vec3 c = vec3(0);
    vec2 o = vec2(.0035 * f * sh, 0);
    for (int i = 0; i < 10; i++) {
        float a = float(i) * 2.4 + hash(u * res) * 2.;
        vec2 j = vec2(cos(a) * .5, sin(a) * 1.8) * sqrt(float(i) + .5) * 7. * px * sh;
        c += vec3(C(q + j - o).r, C(q + j).g, C(q + j + o).b);
    }
    c /= 10.;
    c = mix(vec3(lum(c)), c, 1. + .25 * sh);
    float edge = smoothstep(.36, .5, abs(f));
    c *= .90 - .32 * edge;
    c += .12 * smoothstep(.24, .36, abs(f)) * (1. - edge) * (.3 + c) + .04 * pow(1. - abs(f) * 2., 6.);
    c *= mix(1., .62, smoothstep(0., .55, texture(wide, u).a));
    return mix(C(u), c * .86, sh);
}

void main() {
    vec2 u = qt_TexCoord0, px = 1. / res;
    float asp = res.x / res.y;
    vec3 c = style < .5 ? paint(u, px, asp) : reeded(u, px, asp);
    c *= 1. - dim * (1. - open);
    // Half a step of noise, against bands in the dark parts.
    c += (hash(u * res + fract(time)) - .5) / 255.;
    fragColor = vec4(c, 1.) * qt_Opacity;
}
