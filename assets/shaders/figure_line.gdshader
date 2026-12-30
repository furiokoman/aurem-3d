shader_type spatial;
// Tuschelinie der Figuren; Leuchtendes bekommt keine.
render_mode unshaded, cull_front, shadows_disabled;

uniform float width = 0.012;
uniform float fade = 1.0;
varying float a;

void vertex() {
	a = COLOR.a;
	VERTEX += normalize(NORMAL) * width * step(0.6, a);
}

void fragment() {
	if (a < 0.6 || fade < 0.99) {
		discard;
	}
	ALBEDO = vec3(0.012, 0.01, 0.03);
}
