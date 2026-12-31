shader_type spatial;
// Luft, die sich vor einer Druckwelle verzieht (nur PC).
render_mode unshaded, fog_disabled, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float k = 0.0;
uniform float bend = 0.06;
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float w = smoothstep(0.25, 0.75, f) * (1.0 - smoothstep(0.75, 1.0, f)) * (1.0 - k) * (1.0 - k);
	vec2 o = normalize(NORMAL.xy + 0.0001) * vec2(-1.0, 1.0) * w * bend;
	ALBEDO = vec3(texture(screen, SCREEN_UV + o * 1.04).r, texture(screen, SCREEN_UV + o).g, texture(screen, SCREEN_UV + o * 0.96).b);
	ALPHA = smoothstep(0.0, 0.05, w);
}
