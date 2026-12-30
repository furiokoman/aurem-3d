shader_type spatial;
// Weiches Licht, immer zur Kamera gedreht.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

varying vec4 tone;

void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	VERTEX = mid.xyz + vec3(VERTEX.xy * r, 0.0);
	tone = COLOR;
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = pow(tone.rgb, vec3(2.2));
	ALPHA = d * d * tone.a;
}
