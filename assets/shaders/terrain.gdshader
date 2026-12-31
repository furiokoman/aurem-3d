shader_type spatial;
// Boden einer Region: in der Mitte der Weg (Pflaster, Bohlen, Sand oder Erde),
// daneben loser Grund mit Bewuchs, an den Seiten Fels. Treffer hinterlassen
// Krater mit Rissen, Ruß und Glut (`scar`).
#include "surface.gdshaderinc"

uniform vec4 ground : source_color = vec4(0.16, 0.12, 0.14, 1.0);
uniform vec4 edge : source_color = vec4(0.45, 0.32, 0.3, 1.0);
uniform vec4 green : source_color = vec4(0.20, 0.27, 0.10, 0.6);   // Bewuchs, Alpha = wie viel
uniform vec4 spark : source_color = vec4(0.0, 0.0, 0.0, 1.0); // Adern der Leere
uniform float path = 5.0;      // halbe Breite des Wegs in m
uniform int way = 8;           // Stoff des Wegs
uniform int side = 9;          // Stoff daneben
uniform float wet = 0.0;       // Pfützen
uniform vec3 hero = vec3(0.0, -9999.0, 0.0);

const int SCARS = 24;
global uniform float clock;
uniform vec4 scar[SCARS];       // Ort, Radius
uniform vec4 scar_hot[SCARS];   // Farbe der Glut, w = Zeitpunkt
uniform vec4 scar_end[SCARS];   // Furche: bis wohin
uniform int scars = 0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}

vec4 pick(vec2 p, int k) {
	return texture(surf, vec3(p * PER_M[k], float(k)));
}

void fragment() {
	if (hero.y > -9000.0 && (wn.y < 0.5 || CAMERA_POSITION_WORLD.y < wp.y || hero.y < wp.y + 0.3)) {
		vec3 to = hero - CAMERA_POSITION_WORLD;
		float k = dot(wp - CAMERA_POSITION_WORLD, to) / dot(to, to);
		if (k > -0.1 && k < 0.8 && length(wp - CAMERA_POSITION_WORLD - to * k) < 1.1 || length(wp - CAMERA_POSITION_WORLD) < 1.3) {
			discard;
		}
	}
	vec3 c;
	vec3 glow = vec3(0.0);
	float rough;
	vec2 tilt;
	vec2 uv;
	float spec = 0.4;
	vec4 g = texture(grain, wp.xz * 0.035);
	vec4 h = texture(grain, wp.xz * 0.21 + 0.37);
	if (wn.y > 0.5) {
		uv = way == PLANKS ? wp.xz : wp.xz;
		vec4 a = pick(uv, way);
		vec4 b = pick(uv + 0.5, side);
		vec4 d = pick(uv, GRASS);
		// Der Weg franst aus: Steine enden an Fugen, Erde liegt darauf.
		float off = abs(wp.z) + (g.r - 0.5) * 3.2 + (h.g - 0.5) * 1.4;
		float m = smoothstep(path - 0.5, path + 0.4, off + (1.0 - a.b) * 0.7);
		float dusty = smoothstep(0.60, 0.78, g.g * 0.7 + h.r * 0.3 + (0.5 - a.b) * 0.35);
		if (way == PLANKS) {
			m = 0.0;
			dusty *= 0.3;
		}
		vec3 ca = edge.rgb * a.b * 2.0 * (0.8 + 0.4 * h.r);
		vec3 cb = mix(ground.rgb, edge.rgb, 0.22 + 0.4 * h.g) * b.b * 2.0 * 0.9;
		m = max(m, dusty * 0.8);
		c = mix(ca, cb, m);
		tilt = mix(a.rg, b.rg, m) * 2.0 - 1.0;
		rough = mix(a.a, b.a, m);
		// Bewuchs in den Fugen und am Rand
		float lush = green.a * (smoothstep(path - 1.6, path + 2.0, off) * 0.9 + 0.35 * smoothstep(0.55, 0.3, a.b) + 0.15);
		lush = smoothstep(0.42, 0.62, lush * (0.45 + g.b * 0.5 + h.g * 0.5));
		vec3 cg = green.rgb * d.b * 2.0 * (0.7 + 0.6 * h.r);
		cg = mix(cg, cg * vec3(1.35, 1.1, 0.6), g.g);
		c = mix(c, cg, lush);
		tilt = mix(tilt, d.rg * 2.0 - 1.0, lush);
		rough = mix(rough, d.a, lush);
		c *= 0.78 + 0.44 * g.g;
		// Nasse Stellen und Pfützen
		float pool = wet * smoothstep(0.50, 0.66, g.r * 0.75 + (1.0 - a.b) * 0.35) * (1.0 - lush);
		float damp = wet * smoothstep(0.35, 0.6, g.r);
		c *= 1.0 - damp * 0.35;
		rough = mix(rough * (1.0 - damp * 0.35), 0.06, pool);
		tilt *= 1.0 - pool * 0.92;
		c *= 1.0 - pool * 0.35;
		spec = mix(0.4, 0.6, pool);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(texture(grain, wp.xz * 0.027 + 0.4).r - 0.5));
		glow = spark.rgb * vein * 1.6;
		// Narben
		for (int i = 0; i < scars; i++) {
			vec3 run = scar_end[i].xyz - scar[i].xyz;
			float along = clamp(dot(wp - scar[i].xyz, run) / max(dot(run, run), 0.0001), 0.0, 1.0);
			vec3 q = wp - scar[i].xyz - run * along;
			float r = scar[i].w;
			if (abs(q.x) > r * 2.1 || abs(q.z) > r * 2.1 || abs(q.y) > 0.6) {
				continue;
			}
			float l = length(q.xz) / r;
			float ang = atan(q.z, q.x);
			float ragged = l + (h.g - 0.5) * 0.8 + (g.r - 0.5) * 0.5 + (texture(grain, wp.xz * 0.7).b - 0.5) * 0.35;
			float pit = 1.0 - smoothstep(0.35, 0.85, ragged);
			float rim = smoothstep(0.45, 0.75, ragged) * (1.0 - smoothstep(0.8, 1.15, ragged));
			// Risse strahlen nach außen
			float ray = abs(texture(grain, vec2(ang * 0.9 + float(i) * 0.37, l * 0.12)).r - 0.5) + abs(texture(grain, wp.xz * 0.33).g - 0.5) * 0.35;
			float crack = (1.0 - smoothstep(0.0, 0.045 * (2.1 - l), ray - 0.03)) * (1.0 - smoothstep(1.2, 2.0, l)) * smoothstep(0.1, 0.35, l);
			float age = max(clock - scar_hot[i].w, 0.0);
			float hot = exp(-age * 0.55);
			vec4 e = texture(surf, vec3(wp.xz * 0.5, float(DIRT)));
			c = mix(c, ground.rgb * 0.5 * e.b * 2.0, pit * 0.85);
			tilt = mix(tilt, e.rg * 2.0 - 1.0, pit * 0.8);
			c *= 1.0 - 0.75 * (1.0 - smoothstep(0.5, 1.7, ragged)) * (0.45 + 0.55 * h.r);
			c *= 1.0 - crack * 0.9;
			c += c * rim * 0.22 * h.r;
			rough = mix(rough, 0.95, pit);
			// Krater: die Wand neigt sich nach innen, der Wall nach außen.
			vec2 out2 = q.xz / max(length(q.xz), 0.01);
			float slope = smoothstep(0.1, 0.5, ragged) * (1.0 - smoothstep(0.5, 0.85, ragged)) - smoothstep(0.7, 0.95, ragged) * (1.0 - smoothstep(0.95, 1.4, ragged)) * 0.6;
			tilt += vec2(-out2.x, out2.y) * slope * (0.35 + 0.9 * h.r);
			glow += lin(scar_hot[i].rgb) * hot * (crack * 5.0 + pit * smoothstep(0.5, 0.95, h.b) * 2.0);
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(tilt.x, 1.0, -tilt.y)), 0.0)).xyz);
	} else {
		uv = vec2(abs(wn.x) > 0.5 ? wp.z : wp.x, -wp.y);
		int k = way == PLANKS ? PLANKS : ROCK;
		vec4 a = pick(uv, k);
		vec4 q = texture(grain, uv * 0.05);
		c = mix(ground.rgb, edge.rgb, 0.25 + 0.5 * q.r) * a.b * 2.0;
		tilt = a.rg * 2.0 - 1.0;
		rough = a.a;
		c = mix(c, green.rgb * a.b * 1.6, green.a * smoothstep(0.55, 0.75, q.g) * 0.7);
		NORMAL = bump(normalize(NORMAL), VERTEX, uv, tilt, 1.0);
	}
	ALBEDO = min(c, vec3(0.9));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	EMISSION = glow * (1.0 - night * 0.6);
}
