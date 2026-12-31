shader_type spatial;
// Druckwelle: dünne Kuppel, am Rand hell, mit laufenden Schlieren.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float k = 0.0;            // 0 bis 1: Alter
uniform float sharp = 3.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float f = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), sharp);
	float n = texture(grain_tex, vec2(atan(p.z, p.x) * 0.48, p.y * 0.4 - k * 0.5)).b;
	float a = (f * (0.45 + 1.3 * n) + 0.05) * (1.0 - k) * (1.0 - k);
	ALBEDO = mix(color.rgb, vec3(1.0), f * f * 0.35) * 2.2;
	ALPHA = clamp(a * color.a, 0.0, 1.0);
}
