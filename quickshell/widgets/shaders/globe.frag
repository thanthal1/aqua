#version 440
// Living globe gadget: a procedural Earth lit by the real sun. The day/night
// terminator comes from the actual UTC time and season (sunLon/sunLat), the
// planet slowly spins, clouds drift, cities glow on the night side, and the
// whole thing sits inside a glossy glass bubble.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float spin;     // view longitude (radians)
    float sunLon;   // radians
    float sunLat;   // radians
};

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
    vec3 i = floor(x), f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
                   mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
               mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
                   mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float v = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.02; a *= 0.5; } return v; }

void main() {
    vec2 uv = qt_TexCoord0 * 2.0 - 1.0;
    uv.y = -uv.y;
    float r2 = dot(uv, uv);
    float R = 0.86;
    vec4 outc = vec4(0.0);
    float d = sqrt(r2);
    if (d < R) {
        vec2 q = uv / R;
        vec3 n = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
        // tilt the axis ~20 degrees toward the viewer for a nicer view
        float tilt = 0.35;
        vec3 w = vec3(n.x, n.y * cos(tilt) + n.z * sin(tilt), -n.y * sin(tilt) + n.z * cos(tilt));
        float lat = asin(clamp(w.y, -1.0, 1.0));
        float lon = atan(w.x, w.z) + spin;
        vec3 p = vec3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon));
        // land / sea
        float h = fbm(p * 2.2 + 3.7);
        float land = smoothstep(0.52, 0.55, h);
        vec3 sea = mix(vec3(0.0, 0.45, 0.80), vec3(0.0, 0.75, 0.92), smoothstep(0.35, 0.52, h));
        vec3 ground = mix(vec3(0.72, 0.93, 0.45), vec3(0.08, 0.50, 0.57), smoothstep(0.55, 0.75, h));
        ground = mix(ground, vec3(0.93, 0.86, 0.62), smoothstep(0.6, 0.9, fbm(p * 5.0)) * 0.35 * (1.0 - abs(sin(lat)) ));
        vec3 col = mix(sea, ground, land);
        col = mix(col, vec3(0.95, 0.99, 1.0), smoothstep(1.15, 1.3, abs(lat)));   // ice caps
        // sunlight from the real sub-solar point
        vec3 sunDir = vec3(cos(sunLat) * sin(sunLon), sin(sunLat), cos(sunLat) * cos(sunLon));
        float lit = dot(p, sunDir);
        float day = smoothstep(-0.12, 0.18, lit);
        // clouds
        float cl = smoothstep(0.55, 0.8, fbm(p * 3.0 + vec3(time * 0.01, 0.0, time * 0.006)));
        col = mix(col, vec3(1.0), cl * 0.8);
        vec3 dayCol = col * (0.35 + 0.75 * max(lit, 0.0));
        // sea glint
        dayCol += vec3(1.0) * pow(max(dot(reflect(-sunDir, p), vec3(0.0, 0.0, 1.0)), 0.0), 30.0) * (1.0 - land) * 0.6;
        // night side + city lights
        float cities = step(0.78, noise(p * 60.0)) * land * (1.0 - cl);
        vec3 nightCol = col * vec3(0.20, 0.30, 0.48) + vec3(0.02, 0.06, 0.14) + vec3(1.0, 0.85, 0.5) * cities * 1.2;   // moonlit, never black
        col = mix(nightCol, dayCol, day);
        // limb darkening + atmosphere
        col *= 0.55 + 0.45 * n.z;
        col += vec3(0.0, 0.75, 0.92) * pow(1.0 - n.z, 3.0) * 0.8;
        outc = vec4(col, 1.0) * smoothstep(R, R - 0.01, d);
    }
    // atmosphere halo outside the rim
    float halo = exp(-(d - R) * 22.0) * step(R, d);
    outc += vec4(0.0, 0.75, 0.92, 1.0) * halo * 0.55;
    // glass bubble: gloss on top + rim
    vec2 g = (uv - vec2(-0.08, 0.42)) * vec2(1.1, 2.2);
    float gloss = smoothstep(0.62, 0.2, length(g)) * step(d, R);
    outc += vec4(1.0) * gloss * 0.45;
    outc += vec4(1.0) * exp(-abs(d - R) * 120.0) * 0.6;
    fragColor = outc * qt_Opacity;
}
