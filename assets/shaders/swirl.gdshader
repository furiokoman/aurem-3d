shader_type spatial;
// Strudel: eine Scheibe, deren Arme sich nach innen drehen.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float spin = 3.0;
uniform float hole = 0.25;
global uniform float clock;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float l = length(q);
	float a = atan(q.y, q.x) / TAU;
	float n = texture(grain_tex, vec2(a * 2.0 + log(l + 0.05) * 0.55 + clock * spin * 0.22, log(l + 0.05) * 0.3 + clock * 0.55)).r;
	float m = texture(grain_tex, vec2(a * 5.0 + log(l + 0.05) * 1.3 + clock * spin * 0.4, l * 0.5 + clock * 0.9)).g;
	float s = smoothstep(0.48, 0.8, n * 0.65 + m * 0.35);
	float k = smoothstep(hole * 0.8, hole * 1.3, l) * pow(max(0.0, 1.0 - l), 1.3);
	ALBEDO = mix(color.rgb, vec3(1.0), s * s * 0.4) * (0.15 + 4.5 * s);
	ALPHA = clamp(k * fade * 1.6, 0.0, 1.0);
}
