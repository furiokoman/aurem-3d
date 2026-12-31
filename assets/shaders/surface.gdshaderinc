// Oberflächen: die Bilder aus tools/surfaces.py liegen als Stapel in `surf`.
// Rot/Grün Neigung, Blau Helligkeit (0.5 = unverändert), Alpha Rauheit.

global uniform sampler2DArray surf : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
global uniform float night;    // Dunkelheit eines Orts, 0 bis 1

const int WOOD = 0;
const int PLANKS = 1;
const int PLASTER = 2;
const int STONE = 3;
const int TILE = 4;
const int METAL = 5;
const int GRASS = 6;
const int CLOTH = 7;
const int PAVING = 8;
const int DIRT = 9;
const int CLAY = 10;
const int ROCK = 11;
const int BARK = 12;
const int SAND = 13;
const int LEATHER = 14;
const int CRYSTAL = 15;
const int LAMP = 16;          // leuchtet selbst, ohne Bild

// Wie oft ein Bild auf einen Meter passt.
const float PER_M[17] = float[17](0.9, 0.42, 0.36, 0.42, 0.42, 0.8, 0.7, 2.2, 0.24, 0.34, 0.34, 0.24, 0.6, 0.3, 2.6, 0.5, 1.0);

vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

float bayer(vec2 at) {
	vec2 p = mod(floor(at), 4.0);
	return mod(p.x * 2.0 + p.y * 3.0 + floor(p.x * 0.5) * 5.0 + floor(p.y * 0.5) * 7.0, 16.0) / 16.0;
}

// Aus der Farbe geschlossen: woraus ist das wohl? (wie Surfaces.guess)
int guess_kind(vec3 c) {
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	float s = (hi - lo) / max(hi, 0.001);
	if (hi > 0.93 && c.r > c.b * 1.5 && c.g > 0.55) return LAMP;
	if (s < 0.2) return hi > 0.7 ? PLASTER : STONE;
	if (c.b >= hi) return c.r > c.g ? STONE : (hi < 0.5 ? TILE : METAL);
	if (c.g >= hi) return GRASS;
	if (c.g > c.r * 0.55 && hi > 0.62) return CLAY;
	if (c.g < c.r * 0.45 && hi > 0.45) return CLOTH;
	return WOOD;
}

// Bezugssystem aus den Ableitungen, damit kein Netz Tangenten braucht.
vec3 bump(vec3 n, vec3 pos, vec2 uv, vec2 tilt, float k) {
	vec3 dpx = dFdx(pos), dpy = dFdy(pos);
	vec2 dux = dFdx(uv), duy = dFdy(uv);
	vec3 ax = cross(dpy, n), ay = cross(n, dpx);
	vec3 t = ax * dux.x + ay * duy.x;
	vec3 b = ax * dux.y + ay * duy.y;
	float m = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	return normalize(n + (t * tilt.x + b * tilt.y) * m * k);
}

// Uebliche Alterung: Schmutz unten, helle Kanten oben, Flecken im Grossen.
vec3 weather(vec3 c, vec3 at, float up, float foot, float amount) {
	vec4 g = texture(grain, at.xz * 0.043 + at.y * 0.031);
	vec4 h = texture(grain, vec2(at.x + at.z, at.y) * 0.17);
	c *= mix(1.0, 0.72 + 0.56 * g.r, amount);
	c = mix(c, c * vec3(1.08, 0.98, 0.86), g.g * amount * 0.7);
	float dirt = clamp(foot * (0.4 + h.g), 0.0, 1.0) * amount;
	return mix(c, dot(c, vec3(0.3, 0.5, 0.2)) * vec3(0.62, 0.52, 0.42), dirt * 0.65);
}
