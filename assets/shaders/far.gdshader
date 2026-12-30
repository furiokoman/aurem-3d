shader_type spatial;
// Gemalte Ferne: Himmel und Horizont, unbeleuchtet und ohne Nebel.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

global uniform float night;
uniform float bright = 1.0;
varying vec4 tone;

void vertex() { tone = COLOR; }

void fragment() {
	ALBEDO = pow(tone.rgb, vec3(2.2)) * bright * (1.0 - night * 0.93);
	ALPHA = tone.a;
}
