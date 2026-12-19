#version 440
// Virtual lava lamp: metaballs rising and falling in aqua/lime glass.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float aspect;
};
void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = vec2(uv.x * aspect, uv.y);
    float f = 0.0;
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        float t = time * (0.10 + fi * 0.017) + fi * 1.7;
        vec2 c = vec2((0.5 + 0.28 * sin(t * 1.3 + fi)) * aspect, 0.5 + 0.42 * sin(t));
        float r = 0.06 + 0.035 * sin(fi * 3.1);
        f += r * r / dot(p - c, p - c);
    }
    // a pool of wax at the bottom
    f += 0.02 / max(0.001, 1.02 - uv.y) * smoothstep(0.85, 1.0, uv.y) * 3.0;
    float blob = smoothstep(0.95, 1.05, f);
    float edge = smoothstep(0.9, 1.0, f) - smoothstep(1.0, 1.25, f);
    vec3 liquid = mix(vec3(0.0, 0.35, 0.55), vec3(0.0, 0.62, 0.80), uv.y);
    vec3 wax = mix(vec3(0.73, 0.93, 0.45), vec3(0.47, 0.85, 0.69), uv.y);
    wax += vec3(1.0) * smoothstep(1.4, 3.0, f) * 0.25;
    vec3 col = mix(liquid, wax, blob) + vec3(0.9, 1.0, 0.8) * edge * 0.25;
    // glass gloss stripe
    col += vec3(1.0) * smoothstep(0.06, 0.0, abs(uv.x - 0.22)) * 0.35;
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
