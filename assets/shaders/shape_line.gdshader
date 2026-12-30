shader_type spatial;
// Tuschelinie um die Formen aus dem Pinsel.
render_mode unshaded, cull_front, shadows_disabled, skip_vertex_transform;

instance uniform float fade = 1.0;
uniform float width = 0.012;
uniform vec3 hero = vec3(0.0, -9999.0, 0.0);
varying float a;
varying vec3 wp;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	vec3 n = cross(m[1], m[2]) * NORMAL.x + cross(m[2], m[0]) * NORMAL.y + cross(m[0], m[1]) * NORMAL.z;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + normalize(mat3(VIEW_MATRIX) * n) * width;
	a = COLOR.a;
}

void fragment() {
	if (a * fade < 0.98) {
		discard;
	}
	if (hero.y > -9000.0) {
		vec3 way = hero - CAMERA_POSITION_WORLD;
		float k = dot(wp - CAMERA_POSITION_WORLD, way) / dot(way, way);
		if (k > -0.1 && k < 0.82 && length(wp - CAMERA_POSITION_WORLD - way * k) < 1.2 || length(wp - CAMERA_POSITION_WORLD) < 1.9) {
			discard;
		}
	}
	ALBEDO = vec3(0.012, 0.01, 0.03);
}
