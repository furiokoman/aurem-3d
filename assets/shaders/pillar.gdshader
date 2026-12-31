shader_type spatial;
// Säule aus Licht und Wind: offenes Rohr, UV.y von unten (1) nach oben (0).
render_mode unshaded, fog_disabled, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float dens = 1.0;
global uniform float clock;
void vertex() {
	float h = 1.0 - UV.y;
	float n = texture(grain_tex, vec2(UV.x, h * 0.6 - clock * 1.1)).r;
	VERTEX.xz *= 0.75 + 0.5 * n * h + 0.35 * pow(1.0 - h, 6.0);
}
void fragment() {
	float h = 1.0 - UV.y;
	float f = abs(dot(normalize(NORMAL), VIEW));
	float n = texture(grain_tex, vec2(UV.x * 2.0 + h * 0.35, h * 0.5 - clock * 1.6)).r * 0.6 + texture(grain_tex, vec2(UV.x * 5.0 - h * 0.5, h * 0.9 - clock * 2.6)).g * 0.4;
	float s = smoothstep(0.42, 0.78, n);
	float k = fade * smoothstep(0.0, 0.03, h) * pow(1.0 - h, 1.1) * smoothstep(0.0, 0.35, f);
	ALBEDO = mix(color.rgb, vec3(1.0), s * s * 0.5) * (0.12 + 3.2 * s) * k * dens;
	ALPHA = s * 0.35 * k * dens;
}
