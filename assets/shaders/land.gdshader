shader_type spatial;
// Gelände und Felsen aus Foto-Oberflächen (view/land_look.gd). Wo es eben ist,
// liegt Grund, auf dem Weg festgetretener oder gepflasterter, dazwischen
// Bewuchs; wo es steil wird, tritt Fels hervor (von drei Seiten projiziert).
// Treffer hinterlassen Krater mit Rissen, Ruß und Glut (`scar`).
//   COLOR.r  gepflastert, .g  auf dem Weg, .b  nackter Fels, .a  Verschattung
#include "surface.gdshaderinc"

uniform sampler2DArray photo : filter_linear_mipmap_anisotropic, repeat_enable;     // Farbe, Rauheit
uniform sampler2DArray photo_n : filter_linear_mipmap_anisotropic, repeat_enable;   // Neigung, Verschattung, Höhe
uniform int soil = 0;
uniform int cliff = 2;
uniform int cap = 1;                 // was auf Felsen wächst
uniform vec3 soil_tint : source_color = vec3(1.0);
uniform vec3 way_tint : source_color = vec3(0.8);
uniform vec3 cliff_tint : source_color = vec3(1.0);
uniform vec3 stone_tint : source_color = vec3(0.6);  // Pflaster
uniform vec4 green : source_color = vec4(0.3, 0.36, 0.12, 0.7);  // Bewuchs, Alpha = wie viel
uniform vec4 spark : source_color = vec4(0.0, 0.0, 0.0, 1.0);    // Adern der Leere
uniform int way = 8;                 // Stoff des Pflasters (surf)
uniform float wet = 0.0;
uniform float strata = 0.0;          // waagrechte Schichten im Fels
uniform float snow = 0.0;            // Asche oder Schnee auf allem Flachen
uniform float scale = 0.30;
uniform vec3 hero = vec3(0.0, -9999.0, 0.0);
uniform bool lite = false;

const int SCARS = 24;
global uniform float clock;
uniform vec4 scar[SCARS];
uniform vec4 scar_hot[SCARS];
uniform vec4 scar_end[SCARS];
uniform int scars = 0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

struct Layer { vec3 c; float rough; vec2 tilt; float ao; float high; };

Layer look(vec2 uv, int k, float far) {
	vec4 a = texture(photo, vec3(uv, float(k)));
	vec4 b = texture(photo_n, vec3(uv, float(k)));
	Layer l;
	l.c = lin(a.rgb);
	l.rough = a.a;
	l.tilt = b.rg * 2.0 - 1.0;
	l.ao = b.b;
	l.high = b.a;
	if (!lite) {
		// Dieselbe Oberfläche größer: aus der Ferne sieht man keine Kacheln.
		vec4 q = texture(photo, vec3(uv.yx * 0.23 + 0.37, float(k)));
		l.c = mix(l.c, lin(q.rgb), 0.28 + 0.45 * far);
	}
	return l;
}

Layer blend(Layer a, Layer b, float k) {
	Layer l;
	l.c = mix(a.c, b.c, k);
	l.rough = mix(a.rough, b.rough, k);
	l.tilt = mix(a.tilt, b.tilt, k);
	l.ao = mix(a.ao, b.ao, k);
	l.high = mix(a.high, b.high, k);
	return l;
}

void fragment() {
	if (hero.y > -9000.0) {
		vec3 to = hero - CAMERA_POSITION_WORLD;
		float k = dot(wp - CAMERA_POSITION_WORLD, to) / dot(to, to);
		if ((wn.y < 0.6 || CAMERA_POSITION_WORLD.y < wp.y) && (k > -0.1 && k < 0.8 && length(wp - CAMERA_POSITION_WORLD - to * k) < 1.1 || length(wp - CAMERA_POSITION_WORLD) < 1.2)) {
			discard;
		}
	}
	float far = smoothstep(8.0, 60.0, length(VERTEX));
	vec4 g = texture(grain, wp.xz * 0.021);
	vec4 h = texture(grain, wp.xz * 0.17 + 0.37);
	vec3 glow = vec3(0.0);
	float spec = 0.35;
	float up = wn.y + (h.g - 0.5) * 0.22 + (g.r - 0.5) * 0.12;
	float steep = 1.0 - smoothstep(0.60, 0.80, up - COLOR.b * 0.16);
	vec3 n = wn;
	vec3 c = vec3(0.0);
	float rough = 0.9;
	float ao = 1.0;
	vec3 flat_n = n;

	// Fels, von der Seite her projiziert
	if (steep > 0.004) {
		vec3 w = pow(abs(wn), vec3(5.0));
		if (lite) {
			w = abs(wn.x) > abs(wn.z) ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
			if (abs(wn.y) > 0.75) w = vec3(0.0, 1.0, 0.0);
		}
		w /= w.x + w.y + w.z;
		float s = scale * 0.62;
		Layer r;
		r.c = vec3(0.0); r.rough = 0.0; r.ao = 0.0; r.high = 0.0;
		vec3 add = vec3(0.0);
		if (w.x > 0.01) {
			Layer a = look(vec2(wp.z, -wp.y) * s, cliff, far);
			r.c += a.c * w.x; r.rough += a.rough * w.x; r.ao += a.ao * w.x; r.high += a.high * w.x;
			add += vec3(0.0, a.tilt.y, a.tilt.x) * w.x;
		}
		if (w.z > 0.01) {
			Layer a = look(vec2(wp.x, -wp.y) * s + 0.31, cliff, far);
			r.c += a.c * w.z; r.rough += a.rough * w.z; r.ao += a.ao * w.z; r.high += a.high * w.z;
			add += vec3(a.tilt.x, a.tilt.y, 0.0) * w.z;
		}
		if (w.y > 0.01) {
			Layer a = look(wp.xz * s + 0.67, cliff, far);
			r.c += a.c * w.y; r.rough += a.rough * w.y; r.ao += a.ao * w.y; r.high += a.high * w.y;
			add += vec3(a.tilt.x, 0.0, -a.tilt.y) * w.y;
		}
		r.c *= lin(cliff_tint);
		// Schichten, Rinnen, die das Wasser gezogen hat, helle Bruchkanten
		float bands = texture(grain, vec2(wp.y * 0.11 + g.g * 0.12, 0.3)).r;
		r.c *= mix(1.0, 0.78 + 0.95 * bands, strata);
		float runs = texture(grain, vec2((wp.x + wp.z) * 0.12, wp.y * 0.012)).g;
		r.c *= 0.86 + 0.6 * runs;
		c = r.c;
		rough = r.rough;
		ao = r.ao;
		n = normalize(wn + add * 1.1);
	}
	// Grund, Weg, Pflaster, Bewuchs
	if (steep < 0.996) {
		vec2 uv = wp.xz * scale;
		Layer s = look(uv, soil, far);
		s.c *= lin(soil_tint) * (0.90 + 0.7 * g.g);
		float track = COLOR.g;
		// Festgetreten: heller, glatter
		float worn = smoothstep(0.35, 0.8, track + (h.r - 0.5) * 0.5 + (g.b - 0.5) * 0.3);
		s.c = mix(s.c, s.c * lin(way_tint) * 2.0, worn * 0.75);
		s.tilt *= 1.0 - worn * 0.35;
		// Bewuchs
		float lush = green.a * (1.0 - worn * 0.9) * (1.0 - COLOR.b * 0.4);
		float where = g.r * 0.55 + h.b * 0.45;
		lush = smoothstep(0.62, 0.36, where + (1.0 - lush) * 0.45 - (1.0 - s.high) * 0.08);
		if (lush > 0.01) {
			Layer m = look(uv * 0.8 + 0.5, cap, far);
			float l = dot(m.c, vec3(0.33));
			m.c = mix(m.c, lin(green.rgb) * (0.25 + l * 3.4), 0.78);
			m.c = mix(m.c, m.c * vec3(1.5, 1.15, 0.55), g.b * 0.7);
			s = blend(s, m, lush);
		}
		if (COLOR.r > 0.02) {
			// Steine verschiedener Größe, ausgetreten; in den Fugen liegt Erde.
			vec2 at = wp.xz + (textureLod(grain, wp.xz * 0.021, 5.0).rg - 0.5) * 3.0;
			vec4 p = texture(surf, vec3(at * 0.40, float(way)));
			float joint = smoothstep(0.24, 0.44, p.b);
			float on = smoothstep(0.38, 0.58, COLOR.r * 0.95 + (h.g - 0.5) * 0.75 + (g.g - 0.5) * 0.5) * mix(0.25, 1.0, joint);
			Layer q;
			q.c = lin(stone_tint) * (0.35 + p.b * p.b * 2.4) * (0.85 + 0.95 * g.g) * mix(vec3(1.08, 0.98, 0.88), vec3(0.90, 1.0, 1.10), h.r);
			q.rough = p.a;
			q.tilt = p.rg * 2.0 - 1.0;
			q.ao = clamp(p.b * 1.6, 0.4, 1.0);
			q.high = p.b;
			s = blend(s, q, on);
		}
		if (snow > 0.0) {
			float k = snow * smoothstep(0.35, 0.62, g.r * 0.6 + h.r * 0.4 + (1.0 - s.high) * 0.12);
			s.c = mix(s.c, lin(vec3(0.42, 0.40, 0.40)) * (0.7 + 0.6 * h.g), k * 0.8);
			s.tilt *= 1.0 - k * 0.5;
		}
		float pool = wet * smoothstep(0.52, 0.66, g.r * 0.78 + (1.0 - s.high) * 0.30) * (1.0 - lush) * smoothstep(0.9, 0.97, wn.y);
		float damp = wet * smoothstep(0.35, 0.6, g.r);
		s.c *= 1.0 - damp * 0.35 - pool * 0.3;
		s.rough = mix(s.rough * (1.0 - damp * 0.35), 0.05, pool);
		s.tilt *= 1.0 - pool * 0.93;
		spec = mix(0.35, 0.6, pool);
		for (int i = 0; i < scars; i++) {
			vec3 run = scar_end[i].xyz - scar[i].xyz;
			float along = clamp(dot(wp - scar[i].xyz, run) / max(dot(run, run), 0.0001), 0.0, 1.0);
			vec3 q = wp - scar[i].xyz - run * along;
			float r = scar[i].w;
			if (abs(q.x) > r * 2.1 || abs(q.z) > r * 2.1 || abs(q.y) > 1.1) {
				continue;
			}
			float l = length(q.xz) / r;
			float ang = atan(q.z, q.x);
			float ragged = l + (h.g - 0.5) * 0.8 + (g.r - 0.5) * 0.5 + (texture(grain, wp.xz * 0.7).b - 0.5) * 0.35;
			float pit = 1.0 - smoothstep(0.35, 0.85, ragged);
			float rim = smoothstep(0.45, 0.75, ragged) * (1.0 - smoothstep(0.8, 1.15, ragged));
			float ray = abs(texture(grain, vec2(ang * 0.9 + float(i) * 0.37, l * 0.12)).r - 0.5) + abs(texture(grain, wp.xz * 0.33).g - 0.5) * 0.35;
			float crack = (1.0 - smoothstep(0.0, 0.045 * (2.1 - l), ray - 0.03)) * (1.0 - smoothstep(1.2, 2.0, l)) * smoothstep(0.1, 0.35, l);
			float age = max(clock - scar_hot[i].w, 0.0);
			float hot = exp(-age * 0.55);
			vec4 e = texture(surf, vec3(wp.xz * 0.5, float(DIRT)));
			s.c = mix(s.c, lin(soil_tint) * 0.10 * e.b * 2.0, pit * 0.85);
			s.tilt = mix(s.tilt, e.rg * 2.0 - 1.0, pit * 0.8);
			s.c *= 1.0 - 0.75 * (1.0 - smoothstep(0.5, 1.7, ragged)) * (0.45 + 0.55 * h.r);
			s.c *= 1.0 - crack * 0.9;
			s.c += s.c * rim * 0.22 * h.r;
			s.rough = mix(s.rough, 0.95, pit);
			vec2 out2 = q.xz / max(length(q.xz), 0.01);
			float slope = smoothstep(0.1, 0.5, ragged) * (1.0 - smoothstep(0.5, 0.85, ragged)) - smoothstep(0.7, 0.95, ragged) * (1.0 - smoothstep(0.95, 1.4, ragged)) * 0.6;
			s.tilt += vec2(-out2.x, out2.y) * slope * (0.35 + 0.9 * h.r);
			glow += lin(scar_hot[i].rgb) * hot * (crack * 5.0 + pit * smoothstep(0.5, 0.95, h.b) * 2.0) * (1.0 - steep);
		}
		// Nach Höhe gemischt: Steine ragen aus dem Grund.
		float k = clamp((steep - 0.5) * 3.0 + 0.5 + (0.5 - s.high) * 0.6 * step(0.004, steep), 0.0, 1.0);
		k = steep <= 0.004 ? 0.0 : k;
		c = mix(s.c, c, k);
		rough = mix(s.rough, rough, k);
		ao = mix(s.ao, ao, k);
		flat_n = normalize(wn + vec3(s.tilt.x, 0.0, -s.tilt.y) * 0.9);
		n = normalize(mix(flat_n, n, k));
	}
	if (spark.r + spark.b > 0.01) {
		float vein = 1.0 - smoothstep(0.0, 0.018, abs(texture(grain, wp.xz * 0.027 + wp.y * 0.013 + 0.4).r - 0.5));
		glow += lin(spark.rgb) * vein * 1.6;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = min(c * mix(0.55, 1.0, ao) * COLOR.a, vec3(0.85));
	AO = ao * COLOR.a;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	EMISSION = glow * (1.0 - night * 0.6);
}
