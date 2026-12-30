shader_type spatial;
// Gemalte Ferne: Himmel und Horizont, unbeleuchtet und ohne Nebel.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float bright = 1.0;
varying vec4 tone;

void vertex() { tone = COLOR; }

void fragment() {
	ALBEDO = pow(tone.rgb, vec3(2.2)) * bright;
	ALPHA = tone.a;
}
