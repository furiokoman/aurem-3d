shader_type spatial;
// Formen aus dem Pinsel (view/sketch.gd): je Instanz verzerrt und gefärbt.
render_mode ambient_light_disabled, skip_vertex_transform;

uniform vec4 shade : source_color = vec4(0.30, 0.30, 0.44, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.6, 1.0, 1.0);

varying vec4 tone;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	vec3 n = cross(m[1], m[2]) * NORMAL.x + cross(m[2], m[0]) * NORMAL.y + cross(m[0], m[1]) * NORMAL.z;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	tone = COLOR;
}

void fragment() {
	vec3 c = pow(tone.rgb, vec3(2.2));
	if (tone.a < 0.98) {
		// Geister und Verblassendes: gerastert statt durchscheinend.
		vec2 p = mod(floor(FRAGCOORD.xy), 4.0);
		float b = mod(p.x * 2.0 + p.y * 3.0 + floor(p.x * 0.5) * 5.0 + floor(p.y * 0.5) * 7.0, 16.0) / 16.0;
		if (b >= tone.a) {
			discard;
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float bright = max(c.r, max(c.g, c.b));
	EMISSION = c * shade.rgb + rim.rgb * r * 0.18 * (0.4 + c) + c * smoothstep(0.85, 1.0, bright) * 0.4;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.12, n) * 0.65 + smoothstep(0.45, 0.55, n) * 0.35;
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
