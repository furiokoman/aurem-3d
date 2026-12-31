shader_type spatial;
// Klinge aus Leere: UV.x die Schneide entlang (0..1), UV.y von der Schneide
// (0) nach hinten (1). Vorn weiß glühend, dahinter der dunkle Riss, dann
// Fetzen aus Licht, die nach hinten abreißen.
render_mode unshaded, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(0.6, 0.4, 1.0, 1.0);
uniform vec4 core : source_color = vec4(0.1, 0.05, 0.2, 1.0);
uniform float fade = 1.0;
uniform float shell = 0.0;        // 1 = die weite Hülle, nur Schlieren
uniform float power = 1.0;
uniform float speed = 1.6;
global uniform float clock;

void vertex() {
	float w = texture(grain_tex, vec2(UV.x * 0.8 + clock * 0.4, UV.y * 0.3 - clock * speed * 0.4)).r - 0.5;
	VERTEX += NORMAL * w * 0.35 * UV.y;
	VERTEX.x -= w * 0.5 * UV.y;
}

void fragment() {
	float u = abs(UV.x * 2.0 - 1.0);
	float v = UV.y;
	float a = texture(grain_tex, vec2(UV.x * 2.3 + 0.1 * v, v * 0.28 - clock * speed)).r;
	float b = texture(grain_tex, vec2(UV.x * 5.1 - 0.2 * v, v * 0.5 - clock * speed * 1.9)).g;
	float n = a * 0.65 + b * 0.35;
	float tip = 1.0 - pow(u, 4.0);
	float len = 1.0 - smoothstep(0.1 + 0.55 * n, 0.35 + 0.65 * n, v);
	float edge = exp(-v * mix(13.0, 9.0, shell));
	float rift = smoothstep(0.05, 0.13, v) * (1.0 - smoothstep(0.24, 0.42 + 0.3 * n, v)) * (1.0 - shell);
	float wisp = smoothstep(0.42, 0.85, n + 0.25 * (1.0 - v)) * len;
	vec3 hot = mix(color.rgb, vec3(1.0), 0.4);
	vec3 e = hot * edge * 6.0 * (1.0 - shell * 0.65) + color.rgb * wisp * mix(3.2, 1.5, shell) + color.rgb * color.rgb * len * 0.5;
	e = mix(e, core.rgb * 2.2 + color.rgb * smoothstep(0.55, 0.8, b) * 1.6, rift * 0.85);
	float k = fade * tip;
	ALBEDO = e * k * power;
	ALPHA = clamp((rift * 0.92 + edge * 0.5 + wisp * 0.25) * k * (1.0 - shell * 0.8), 0.0, 1.0);
}
