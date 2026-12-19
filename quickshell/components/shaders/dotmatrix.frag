#version 440
// Dot-matrix LCD: quantises whatever is drawn into `source` onto a grid of
// round pixels. Lit pixels take the LCD ink colour (or the source colour,
// by `colorize`), unlit pixels stay faintly visible like a real panel, and
// brightness is continuous so dimmer "ink" gives half-lit segments.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    float cell;
    float colorize;
    vec4 lit;
    vec4 unlit;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 px = qt_TexCoord0 * size;
    vec2 c = (floor(px / cell) + 0.5) * cell;
    vec4 s = texture(source, c / size);
    float on = smoothstep(0.05, 0.85, s.a);
    vec2 d = (px - c) / cell;
    // rounded-square pixel, a little gap between them
    vec2 q = abs(d);
    float r = length(max(q - vec2(0.14), 0.0));
    float pix = 1.0 - smoothstep(0.20, 0.30, r);
    vec3 ink = mix(lit.rgb, s.rgb / max(s.a, 0.001), colorize);
    vec3 col = mix(unlit.rgb, ink, on);
    float a = mix(unlit.a, lit.a, on) * pix;
    // soft glow spilling round lit pixels
    float glow = on * exp(-length(d) * 4.0) * 0.30;
    fragColor = vec4(col * a + ink * glow, min(1.0, a + glow)) * qt_Opacity;
}
