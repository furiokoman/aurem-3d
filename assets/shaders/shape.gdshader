shader_type spatial;
// Formen aus dem Pinsel (view/sketch.gd): je Instanz verzerrt und gefärbt.
render_mode ambient_light_disabled, skip_vertex_transform;

uniform vec4 shade : source_color = vec4(0.30, 0.30, 0.44, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.6, 1.0, 1.0);

global uniform float night;       // Dunkelheit eines Orts, 0 bis 1
instance uniform float fade = 1.0;   // Plattformen, die kommen und gehen
uniform float lift = 0.0;        // hebt die dunklen Töne der gemalten Kulissen
uniform vec3 hero = vec3(0.0, -9999.0, 0.0);  // was zwischen Kamera und Figur steht, wird löchrig

varying vec4 tone;
varying vec3 wp;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	vec3 n = cross(m[1], m[2]) * NORMAL.x + cross(m[2], m[0]) * NORMAL.y + cross(m[0], m[1]) * NORMAL.z;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	tone = COLOR;
}

void fragment() {
	if (hero.y > -9000.0) {
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 way = hero - eye;
		float len2 = dot(way, way);
		float k = dot(wp - eye, way) / len2;
		float off = length(wp - eye - way * k);
		float open = 1.0 - smoothstep(0.75, 1.35, off / (0.35 + 0.65 * clamp(k, 0.0, 1.0)));
		open *= step(0.0, k + 0.1) * (1.0 - smoothstep(0.78, 0.9, k));
		// Was der Kamera direkt vor der Linse hängt, verdeckt sonst das halbe Bild.
		open = max(open, 1.0 - smoothstep(1.5, 2.3, length(wp - eye)));
		vec2 q = mod(floor(FRAGCOORD.xy), 4.0);
		float grid = mod(q.x * 2.0 + q.y * 3.0 + floor(q.x * 0.5) * 5.0 + floor(q.y * 0.5) * 7.0, 16.0) / 16.0;
		if (open > grid + 0.02) {
			discard;
		}
	}
	vec3 t = tone.rgb;
	float v = max(t.r, max(t.g, t.b));
	float v2 = lift + (1.0 - lift) * pow(v, 1.0 - lift * 1.4);
	t += (v2 - v) * mix(vec3(1.0), t / max(v, 0.02), 0.65);
	vec3 c = pow(t, vec3(2.2));
	if (tone.a * fade < 0.98) {
		// Geister und Verblassendes: gerastert statt durchscheinend.
		vec2 p = mod(floor(FRAGCOORD.xy), 4.0);
		float b = mod(p.x * 2.0 + p.y * 3.0 + floor(p.x * 0.5) * 5.0 + floor(p.y * 0.5) * 7.0, 16.0) / 16.0;
		if (b >= tone.a * fade) {
			discard;
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float bright = max(c.r, max(c.g, c.b));
	EMISSION = (c * shade.rgb + rim.rgb * r * 0.18 * (0.4 + c)) * (1.0 - night * 0.93) + c * smoothstep(0.85, 1.0, bright) * (0.25 + 1.1 * clamp(max(c.r - c.b, 0.0) + max(c.g - c.r, 0.0) * 0.5, 0.0, 0.7));
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.12, n) * 0.65 + smoothstep(0.45, 0.55, n) * 0.35;
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
