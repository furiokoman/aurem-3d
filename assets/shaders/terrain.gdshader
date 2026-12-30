shader_type spatial;
// Boden einer Region: Erde mit Steinen, in der Mitte der ausgetretene Weg.
render_mode ambient_light_disabled;

uniform vec4 ground : source_color = vec4(0.16, 0.12, 0.14, 1.0);
uniform vec4 edge : source_color = vec4(0.45, 0.32, 0.3, 1.0);
global uniform float night;
uniform vec4 shade : source_color = vec4(0.42, 0.40, 0.56, 1.0);
uniform vec4 spark : source_color = vec4(0.0, 0.0, 0.0, 1.0); // Adern der Leere
uniform float path = 5.0;      // halbe Breite des Wegs in m
uniform float paved = 1.0;     // 1 = Pflaster, 0 = Erde
uniform float boards = 0.0;    // 1 = Bohlen quer zum Weg

uniform vec3 hero = vec3(0.0, -9999.0, 0.0);

varying vec3 wp;
varying vec3 wn;

vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	if (hero.y > -9000.0 && (wn.y < 0.5 || CAMERA_POSITION_WORLD.y < wp.y || hero.y < wp.y + 0.3)) {
		vec3 way = hero - CAMERA_POSITION_WORLD;
		float k = dot(wp - CAMERA_POSITION_WORLD, way) / dot(way, way);
		if (k > -0.1 && k < 0.8 && length(wp - CAMERA_POSITION_WORLD - way * k) < 1.1 || length(wp - CAMERA_POSITION_WORLD) < 1.3) {
			discard;
		}
	}
	vec3 c;
	vec3 glow = vec3(0.0);
	if (wn.y > 0.5) {
		vec2 p = wp.xz * 1.25;
		vec2 cell = floor(p), f = fract(p);
		float d1 = 9.0, d2 = 9.0;
		vec2 id = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + (hash2(cell + g) - 0.5) * 0.72;
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; id = cell + g; } else if (d < d2) { d2 = d; }
		}
		float tone = hash2(id + 3.0).x;
		float n = noise(wp.xz * 0.7) * 0.6 + noise(wp.xz * 2.3) * 0.4;
		vec3 stone = edge.rgb * mix(0.55, 0.95, tone);
		vec3 stones = mix(ground.rgb * 0.7, stone, smoothstep(0.03, 0.11, d2 - d1));
		vec3 dirt = mix(ground.rgb * 1.15, mix(ground.rgb, edge.rgb, 0.45), smoothstep(0.3, 0.7, n));
		vec3 way = mix(mix(ground.rgb, edge.rgb, 0.55) * (0.85 + 0.3 * n), stones, paved);
		float off = abs(wp.z) + (n - 0.5) * 2.4;
		c = mix(way, dirt, smoothstep(path - 0.6, path + 0.3, off));
		if (boards > 0.5) {
			float bx = wp.x * 1.6;
			float row = floor(bx);
			c = edge.rgb * mix(0.55, 0.8, hash2(vec2(row, 1.0)).x) * (0.88 + 0.12 * noise(vec2(wp.z * 6.0, row * 9.0)));
			c *= mix(0.35, 1.0, smoothstep(0.02, 0.07, min(fract(bx), 1.0 - fract(bx))));
		}
		float vein = 1.0 - smoothstep(0.0, 0.035, abs(noise(wp.xz * 0.45 + 40.0) - 0.5));
		glow = spark.rgb * vein;
	} else {
		float n = noise(vec2(wp.x + wp.z, wp.y) * 1.3) * 0.6 + noise(vec2(wp.x + wp.z, wp.y) * 4.0) * 0.4;
		c = mix(ground.rgb * 0.8, mix(ground.rgb, edge.rgb, 0.3), n);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * shade.rgb * (1.0 - night * 0.93) + glow * (1.0 - night * 0.6);
}

void light() {
	DIFFUSE_LIGHT += smoothstep(0.0, 0.5, dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
