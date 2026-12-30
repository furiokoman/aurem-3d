shader_type spatial;
// Kopfsteinpflaster auf dem Dorfplatz, nach außen Erde und Asche.
render_mode ambient_light_disabled;

varying vec3 wp;

vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wp.xz * 1.35;
	vec2 cell = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = 0.5 + (hash2(cell + g) - 0.5) * 0.72;
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; id = cell + g; } else if (d < d2) { d2 = d; }
	}
	float edge = smoothstep(0.03, 0.10, d2 - d1);
	float tone = hash2(id + 3.0).x;
	vec3 stone = mix(vec3(0.27, 0.245, 0.29), vec3(0.42, 0.37, 0.39), tone);
	stone *= 0.9 + 0.1 * smoothstep(0.1, 0.3, d2 - d1);
	vec3 paved = mix(vec3(0.115, 0.095, 0.125), stone, edge);
	float n = noise(wp.xz * 0.7) * 0.6 + noise(wp.xz * 2.3) * 0.4;
	vec3 dirt = mix(vec3(0.17, 0.115, 0.11), vec3(0.29, 0.21, 0.19), smoothstep(0.35, 0.65, n));
	float r = length(wp.xz) + (n - 0.5) * 5.0;
	vec3 c = mix(paved, dirt, smoothstep(10.5, 12.0, r));
	c = mix(c, vec3(0.12, 0.10, 0.115), smoothstep(0.62, 0.78, noise(wp.xz * 0.33 + 9.0)) * 0.5); // Asche
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * vec3(0.25, 0.23, 0.38);
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.0, 0.5, dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
