shader_type spatial;
// Welle am Boden: ein Ring, der nach außen läuft und hinter sich ausfranst.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float k = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float l = length(q);
	float a = atan(q.y, q.x);
	float n = texture(grain_tex, vec2(a * 0.955, l * 0.35 - k * 0.6)).b;
	float front = mix(0.12, 0.96, 1.0 - pow(1.0 - k, 2.2));
	float d = front - l;
	float ring = smoothstep(-0.03, 0.0, d) * exp(-max(d, 0.0) * mix(26.0, 7.0, k));
	float tail = smoothstep(0.0, 0.05, d) * exp(-max(d, 0.0) * 5.0) * smoothstep(0.55, 0.95, n);
	float v = (ring * (0.5 + n) + tail * 0.9) * (1.0 - k) * (1.0 - smoothstep(0.94, 1.0, l));
	ALBEDO = mix(color.rgb, vec3(1.0), ring * ring * 0.5) * 2.6;
	ALPHA = clamp(v * color.a, 0.0, 1.0);
}
