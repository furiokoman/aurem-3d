shader_type spatial;
// Aura: eine Hülle aus Licht, nur am Rand hell, mit steigenden Schlieren.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, shadows_disabled, cull_back;

uniform vec4 color : source_color = vec4(1.0);
uniform float strength = 0.6;
varying vec3 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
	// Zungen, die nach oben schlagen
	float a = atan(lp.x, lp.z);
	float up = clamp(lp.y * 0.5 + 0.5, 0.0, 1.0);
	float n = noise(vec2(a * 2.5, lp.y * 2.0 - TIME * 3.4));
	VERTEX.xz *= (1.0 - 0.45 * up * up) * (0.86 + 0.34 * n * up);
	VERTEX.y += up * up * n * 0.35;
}

void fragment() {
	float e = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(e, 1.6) * (1.0 - smoothstep(0.55, 0.98, e)) * 1.7;
	float a = atan(lp.x, lp.z);
	float n = noise(vec2(a * 2.5, lp.y * 1.6 - TIME * 2.2)) * 0.6 + noise(vec2(a * 6.0, lp.y * 3.5 - TIME * 4.0)) * 0.4;
	ALBEDO = mix(color.rgb, vec3(1.0), pow(n, 6.0)) * (1.4 + 2.2 * smoothstep(0.5, 0.85, n));
	ALPHA = clamp((rim * 1.5 + 0.05) * (0.45 + 0.9 * smoothstep(0.35, 0.75, n)) * strength * smoothstep(-1.0, -0.4, lp.y) * (1.0 - smoothstep(0.35, 1.0, lp.y)), 0.0, 1.0);
}
