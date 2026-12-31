shader_type spatial;
// Wand aus Wasser mit Schaumkrone. UV.y 0 = Fuß, 1 = Kamm.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(0.2, 0.55, 0.9, 1.0);
uniform float fade = 1.0;
global uniform float clock;
void vertex() {
	float n = texture(grain_tex, vec2(UV.x * 0.9 + clock * 0.1, UV.y * 0.5 - clock * 0.7)).r - 0.5;
	VERTEX += NORMAL * n * 0.5;
	VERTEX.y += n * 0.5 * UV.y;
}
void fragment() {
	vec2 t = vec2(UV.x * 2.6, UV.y * 0.8 - clock * 1.1);
	float n = texture(grain_tex, t).r;
	float m = texture(grain_tex, t * vec2(2.2, 1.7) + 0.3).g;
	float foam = smoothstep(0.62 - 0.45 * UV.y * UV.y, 0.95 - 0.45 * UV.y * UV.y, n * 0.6 + m * 0.4);
	foam = max(foam, smoothstep(0.88, 1.0, UV.y) * (0.4 + 0.6 * m));
	NORMAL = normalize(NORMAL + (vec3(n, m, 0.5) - 0.5) * 0.9);
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = mix(color.rgb * 0.35, vec3(0.92, 0.97, 1.0), foam);
	EMISSION = color.rgb * (0.25 + 0.9 * f + 0.5 * m * m) * (1.0 - foam) + vec3(0.5, 0.65, 0.8) * foam * 0.35;
	ROUGHNESS = mix(0.06, 0.7, foam);
	SPECULAR = 0.6;
	ALPHA = clamp(fade * (0.72 + 0.28 * foam) * smoothstep(0.0, 0.08, UV.y), 0.0, 1.0);
}
