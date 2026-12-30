shader_type spatial;
// Tuschelinie um die Formen aus dem Pinsel.
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;

uniform float width = 0.012;
varying float a;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	vec3 n = cross(m[1], m[2]) * NORMAL.x + cross(m[2], m[0]) * NORMAL.y + cross(m[0], m[1]) * NORMAL.z;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + normalize(mat3(VIEW_MATRIX) * n) * width;
	a = COLOR.a;
}

void fragment() {
	if (a < 0.98) {
		discard;
	}
	ALBEDO = vec3(0.012, 0.01, 0.03);
}
