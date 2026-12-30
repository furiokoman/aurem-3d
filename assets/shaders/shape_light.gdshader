shader_type spatial;
// Durchscheinende Formen: Auren, Strahlen, Funken.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform bool soft = false;
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	ALBEDO = pow(tone.rgb, vec3(2.2)) * 1.25;
	ALPHA = tone.a * (soft ? 1.0 - smoothstep(0.82, 1.0, length(UV - 0.5) * 2.0) : 1.0);
}
