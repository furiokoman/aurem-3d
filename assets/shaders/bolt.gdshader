shader_type spatial;
// Blitz: ein Band, in der Mitte weiß. COLOR trägt Farbe und Stärke.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 tone;
void vertex() { tone = COLOR; }
void fragment() {
	float k = 1.0 - abs(UV.y * 2.0 - 1.0);
	float c = smoothstep(0.62, 0.86, k);
	ALBEDO = tone.rgb * tone.rgb * k * k * k * 3.0 + mix(tone.rgb * tone.rgb, vec3(1.0), 0.35) * c * 5.0;
	ALPHA = tone.a;
}
