#version 440
// AQUA wallpaper light layer. Drawn OVER the photograph as pure additive
// light (alpha 0 in premultiplied space = add), so the image itself is never
// repainted. Adds, below the waterline: moving caustics and slanted god rays;
// on the waterline: sparkling glitter. Strength follows the time of day.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float waterline;   // 0..1 from top; < 0 disables the underwater effects
    float daylight;
    float aspect;
    float strength;
    vec4 tint;
};

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float caustic(vec2 p, float t) {
    vec2 i = p;
    float c = 1.0, inten = 0.005;
    for (int n = 0; n < 4; n++) {
        float tt = t * (1.0 - (3.5 / float(n + 1)));
        i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));
        c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / inten), p.y / (cos(i.y + tt) / inten)));
    }
    c /= 4.0;
    c = 1.17 - pow(c, 1.4);
    return clamp(pow(abs(c), 8.0), 0.0, 1.0);
}

void main() {
    vec2 uv = qt_TexCoord0;              // y down
    vec2 p = vec2(uv.x * aspect, uv.y);
    vec3 light = vec3(0.0);
    float day = mix(0.35, 1.0, daylight);

    if (waterline >= 0.0) {
        float depth = uv.y - waterline;
        float wavy = waterline + 0.006 * sin(p.x * 14.0 + time * 1.3) + 0.004 * sin(p.x * 31.0 - time * 2.1);
        float under = smoothstep(wavy, wavy + 0.04, uv.y);
        // caustics, brightest just below the surface
        float cs = caustic(p * 5.0 + vec2(0.0, time * 0.04), time * 0.3);
        light += tint.rgb * cs * 0.32 * under * exp(-max(depth, 0.0) * 1.6);
        // god rays slanting down from the surface
        float rays = 0.0;
        for (int i = 0; i < 4; i++) {
            float fi = float(i);
            rays += pow(0.5 + 0.5 * sin((p.x - uv.y * 0.32) * (7.0 + fi * 3.1) + time * (0.10 + fi * 0.04) + fi * 1.9), 10.0);
        }
        light += vec3(0.85, 0.97, 1.0) * rays * 0.07 * under * exp(-max(depth, 0.0) * 2.5);
        // glitter on the surface line
        float band = exp(-abs(uv.y - wavy) * 90.0);
        float g = step(0.93, noise(vec2(p.x * 260.0, time * 2.5 + p.x * 3.0)));
        light += vec3(1.0) * band * (0.08 + g * 0.6);
    }
    // a slow diagonal glass sheen across the whole picture (the Aero gloss)
    float sweep = fract(time * 0.018);
    float d = (uv.x * 0.8 + uv.y * 0.5) - (sweep * 3.0 - 0.8);
    light += vec3(1.0) * exp(-d * d * 260.0) * 0.06;

    light = min(light * strength * day, vec3(0.55));
    fragColor = vec4(light, 0.0) * qt_Opacity;
}
