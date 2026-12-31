shader_type spatial;
// Funken: helle Striche, die im Flug verglühen.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tone;
void vertex() { tone = COLOR; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float k = max(0.0, 1.0 - abs(q.x)) * max(0.0, 1.0 - q.y * q.y);
	ALBEDO = mix(tone.rgb * tone.rgb, vec3(1.0), k * k * 0.6) * 4.0;
	ALPHA = k * tone.a;
}
