shader_type spatial;
// Wasserfall: Strähnen, die stürzen und nach unten zerstäuben. UV.x quer,
// UV.y in Metern von oben, COLOR.a wie weit unten (0 bis 1).
render_mode cull_disabled, depth_draw_never;
#include "surface.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.62, 0.74, 0.80, 1.0);
global uniform float clock;

void fragment() {
	float t = clock * 0.55;
	float down = COLOR.a;
	float a = texture(grain, vec2(UV.x * 0.11, UV.y * 0.016 - t * 0.21)).r;
	float b = texture(grain, vec2(UV.x * 0.43 + 0.3, UV.y * 0.034 - t * 0.37)).g;
	float c = texture(grain, vec2(UV.x * 1.30, UV.y * 0.110 - t * 0.80)).b;
	float s = a * 0.5 + b * 0.35 + c * 0.25;
	float edge = 1.0 - smoothstep(0.55, 1.0, abs(UV2.x) + (b - 0.5) * 0.5);
	ALBEDO = mix(lin(tint.rgb) * 0.7, vec3(0.86, 0.92, 0.95), smoothstep(0.42, 0.72, s));
	ALPHA = clamp(smoothstep(0.28 + down * 0.14, 0.55 + down * 0.1, s) * 0.9 + 0.25 * (1.0 - down), 0.0, 1.0) * edge * (1.0 - smoothstep(0.86, 1.0, down) * 0.8);
	ROUGHNESS = 0.35;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a - 0.5) * 1.2, 0.0, (b - 0.5) * 1.2, 0.0)).xyz);
	EMISSION = ALBEDO * 0.10 * (1.0 - night * 0.9);
}
