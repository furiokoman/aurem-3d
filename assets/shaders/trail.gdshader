shader_type spatial;
// Bahn der Klinge. UV.x Alter (0 frisch), UV.y vom Griff (0) zur Spitze (1).
render_mode unshaded, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
varying vec4 tone;
global uniform float clock;
void vertex() { tone = COLOR; }
void fragment() {
	float k = 1.0 - UV.x;
	float n = texture(grain_tex, vec2(UV.y * 1.6, UV.x * 0.35 + clock * 0.9)).r * 0.6 + texture(grain_tex, vec2(UV.y * 3.7, UV.x * 0.5 + clock * 1.7)).g * 0.4;
	float s = smoothstep(0.75 - 0.6 * k, 1.0 - 0.35 * k, n + 0.25 * UV.y);
	float edge = smoothstep(0.86, 0.985, UV.y) * k;
	vec3 e = tone.rgb * s * 2.6 * UV.y + mix(tone.rgb, vec3(1.0), 0.75) * edge * 6.0 + mix(tone.rgb, vec3(1.0), 0.8) * pow(k, 8.0) * 2.5 * UV.y;
	ALBEDO = e * k * tone.a;
	ALPHA = clamp((s * 0.25 + edge * 0.4) * k * tone.a, 0.0, 1.0);
}
