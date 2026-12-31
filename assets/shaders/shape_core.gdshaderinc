// Feste Formen der Welt. BRUSH: Netz aus dem SolidBrush (UV in Metern, Stoff in
// UV2.x), sonst Vielfache eines Grundkörpers (sketch.gd), Stoff aus der Farbe.
#include "surface.gdshaderinc"
#ifdef RUIN
#include "ruin.gdshaderinc"
#endif

instance uniform float fade = 1.0;   // Plattformen, die kommen und gehen
uniform float lift = 0.0;        // hebt die dunklen Töne der gemalten Kulissen
uniform vec3 hero = vec3(0.0, -9999.0, 0.0);  // was zwischen Kamera und Figur steht, wird löchrig

varying vec4 tone;
varying vec3 wp;
varying vec3 rest;
varying vec2 at;
varying flat int kind;
varying float loose;
varying float foot;

void vertex() {
	vec3 n0 = NORMAL;
	loose = 0.0;
	rest = VERTEX;
	foot = 0.0;
#ifdef BRUSH
	kind = int(UV2.x + 0.5);
	at = UV * PER_M[kind];
	foot = exp(-max(VERTEX.y, 0.0) * 2.4);
#ifdef RUIN
	loose = shatter(VERTEX, n0, CUSTOM0, UV2.y);
#endif
#else
	kind = guess_kind(COLOR.rgb);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 q = VERTEX * size;
	vec3 a = abs(NORMAL);
	at = (a.y > a.x && a.y > a.z ? q.zx : a.x > a.z ? q.zy : q.yx) * PER_M[kind];
#endif
	mat3 m = mat3(MODEL_MATRIX);
	vec3 n = cross(m[1], m[2]) * n0.x + cross(m[2], m[0]) * n0.y + cross(m[0], m[1]) * n0.z;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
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
		if (open > bayer(FRAGCOORD.xy) + 0.02) {
			discard;
		}
	}
	if (tone.a * fade < 0.98 && bayer(FRAGCOORD.xy) >= tone.a * fade) {
		discard;      // Geister und Verblassendes: gerastert statt durchscheinend
	}
	vec3 t = tone.rgb;
	float v = max(t.r, max(t.g, t.b));
	float v2 = lift + (1.0 - lift) * pow(v, 1.0 - lift * 1.4);
	t += (v2 - v) * mix(vec3(1.0), t / max(v, 0.02), 0.65);
	vec3 c = lin(t);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 glow = vec3(0.0);
	if (kind >= LAMP) {
		float lit = 1.0 - clamp(loose * 0.8, 0.0, 1.0);
		vec4 g = texture(grain, at * 0.35);
		ALBEDO = c * 0.7;
		ROUGHNESS = 0.35;
		EMISSION = c * lit * (1.6 + 1.3 * g.r);
	} else {
		vec4 s = texture(surf, vec3(at, float(kind)));
		vec3 up = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		c *= s.b * 2.0;
		c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), 0.12);
		c = weather(c, wp, up.y, foot, kind == METAL || kind == CLOTH ? 0.45 : 0.9);
		float rough = s.a;
#ifdef RUIN
		scorch(rest, at, loose, c, rough, glow);
#endif
		NORMAL = bump(n, VERTEX, at, s.rg * 2.0 - 1.0, 1.0);
		ALBEDO = min(c, vec3(0.92));
		ROUGHNESS = rough;
		METALLIC = kind == METAL ? 0.75 : 0.0;
		SPECULAR = 0.4;
		if (kind == CRYSTAL) {
			float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
			glow += c * (0.5 + 1.6 * r) * (1.0 - night * 0.6);
			SPECULAR = 0.8;
		}
		float bright = max(c.r, max(c.g, c.b));
		glow += c * smoothstep(0.80, 1.0, max(tone.r, max(tone.g, tone.b))) * 0.35 * step(0.25, bright) * step(tone.b, tone.r * 0.8);
		EMISSION = glow;
	}
}
