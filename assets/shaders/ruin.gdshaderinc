// Zerbrechen: jedes Netz aus dem SolidBrush kennt je Ecke die Mitte ihres
// Bruchstücks (CUSTOM0: xyz, w = Größe). Ein Treffer ist eine Kugel, was darin
// liegt, bricht heraus und fällt; ist das Ding hin, fällt alles.
// Es gibt keinen Zustand: wo ein Stück ist, folgt aus der Uhr. Läuft die
// rückwärts (`mend`), setzt sich alles wieder zusammen.

global uniform float clock;
const int HITS = 10;
uniform vec4 hit[HITS];             // Mitte im Netz, Radius
uniform vec4 hit_from[HITS];        // Richtung der Wucht, w = Zeitpunkt
uniform int hits = 0;
uniform vec4 fall = vec4(0.0, 0.0, 0.0, 1e9);   // von wo aus es einstürzt, wann
uniform vec3 blow = vec3(0.0);      // Schub beim Einsturz
uniform float ground = 0.0;         // worauf Trümmer liegen bleiben
uniform float mend = 1e9;           // ab wann es sich wieder zusammensetzt
uniform float scale = 1.0;
uniform float topple = 0.0;         // 1 = kippt als Ganzes um (Bäume, Masten)
uniform vec3 char_color : source_color = vec3(0.05, 0.045, 0.045);

float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }

mat3 turn(vec3 a, float w) {
	float c = cos(w), s = sin(w), k = 1.0 - c;
	return mat3(vec3(c + a.x * a.x * k, a.y * a.x * k + a.z * s, a.z * a.x * k - a.y * s),
		vec3(a.x * a.y * k - a.z * s, c + a.y * a.y * k, a.z * a.y * k + a.x * s),
		vec3(a.x * a.z * k + a.y * s, a.y * a.z * k - a.x * s, c + a.z * a.z * k));
}

// Gibt zurück, wie lange das Stück schon los ist (0 = sitzt noch).
float shatter(inout vec3 v, inout vec3 n, vec4 part, float seed) {
	float now = clock;
	if (now > mend) {
		// Rückwärts, dreimal so schnell.
		now = mend - (now - mend) * 3.0;
	}
	// Hohes kippt zuerst als Ganzes, dann bricht es.
	float over = 0.0;
	if (topple > 0.5 && now > fall.w) {
		float t = now - fall.w;
		over = min(0.16 * t + 0.62 * t * t, 1.48);
		if (part.y > 0.7) {
			vec3 w = normalize(vec3(blow.x, 0.0, blow.z) + vec3(0.001, 0.0, 0.002));
			mat3 m = turn(normalize(vec3(w.z, 0.0, -w.x)), over);
			vec3 foot = vec3(0.0, 0.6, 0.0);
			v = foot + m * (v - foot);
			part.xyz = foot + m * (part.xyz - foot);
			n = m * n;
		}
	}
	float r1 = h1(seed + 0.13), r2 = h1(seed + 5.7), r3 = h1(seed + 11.9), r4 = h1(seed + 23.1);
	float t0 = 1e9;
	vec3 push = vec3(0.0);
	for (int i = 0; i < hits; i++) {
		vec3 d = part.xyz - hit[i].xyz;
		d.y *= d.y > 0.0 ? 0.62 : 1.0;    // was darüber saß, verliert den Halt
		float l = length(d);
		if (l < hit[i].w * (0.7 + 0.45 * r1)) {
			float at = hit_from[i].w + l * 0.035 + (d.y > hit[i].w * 0.5 ? 0.25 * r2 : 0.0);
			if (at < t0) {
				t0 = at;
				push = normalize(d + vec3(0.001)) * (1.2 + 2.6 * r2) + hit_from[i].xyz * (0.5 + 0.8 * r3) + vec3(0.0, 1.4 + 2.4 * r4, 0.0);
			}
		}
	}
	float l = length(part.xyz - fall.xyz);
	float tc = fall.w + l * 0.07 + r1 * 0.35;
	if (topple > 0.5) {
		tc = fall.w + 1.42 + r1 * 0.25;
	}
	if (tc < t0) {
		t0 = tc;
		push = vec3(r2 - 0.5, 0.0, r3 - 0.5) * 1.9 + blow * (0.3 + 0.6 * r4) + vec3(0.0, 0.7 * r4, 0.0);
	}
	float t = now - t0;
	if (t <= 0.0) {
		return 0.0;
	}
	push /= scale;
	float g = 9.8 / scale;
	vec3 c = part.xyz;
	float rest = min(ground + part.w * (0.12 + 0.35 * r3), c.y);
	float land = (push.y + sqrt(push.y * push.y + 2.0 * g * max(c.y - rest, 0.0))) / g;
	float tt = min(t, land);
	vec3 p = c + push * tt;
	p.y -= 0.5 * g * tt * tt;
	// Ein kleiner Hopser und ein Stück Rutschen.
	float after = clamp((t - land) / 0.35, 0.0, 1.0);
	p.y += sin(after * PI) * 0.16 * r4 * step(land, t);
	p.xz += push.xz * 0.16 * (1.0 - (1.0 - after) * (1.0 - after));
	vec3 axis = normalize(vec3(r2 - 0.5, 0.25 * (r1 - 0.5), r4 - 0.5) + 0.001);
	mat3 m = turn(axis, (2.0 + 7.0 * r3) * tt + after * 0.4 * (r2 - 0.5));
	v = p + m * (v - c) * min(0.94, 1.5 / (part.w * scale + 0.4)) ;   // riesige Platten zerspringen im Flug weiter
	n = m * n;
	return t;
}

// Um die Treffer: Ruß, Risse, Glut. rest = Ort im heilen Netz.
void scorch(vec3 rest, vec2 uv, float loose, inout vec3 c, inout float rough, inout vec3 glow) {
	float soot = 0.0, hot = 0.0;
	for (int i = 0; i < hits; i++) {
		float d = length(rest - hit[i].xyz) / hit[i].w;
		float k = 1.0 - smoothstep(0.7, 1.75, d);
		soot = max(soot, k);
		hot = max(hot, k * exp(-max(clock - hit_from[i].w, 0.0) * 0.45));
	}
	soot = max(soot, step(fall.w, clock) * 0.55);
	soot *= 1.0 - smoothstep(mend, mend + 1.6, clock);
	if (soot <= 0.002) {
		return;
	}
	vec4 g = texture(grain, uv * 0.35);
	float crack = 1.0 - smoothstep(0.0, 0.10 + 0.10 * soot, texture(grain, uv * 0.55 + g.rg * 0.06).a);
	crack *= smoothstep(0.15, 0.5, soot);
	c = mix(c, char_color, clamp(soot * (0.35 + 0.75 * g.g) - 0.08, 0.0, 0.9));
	c *= 1.0 - crack * 0.85;
	rough = mix(rough, 1.0, soot);
	// Glut nur in den Rissen; an losen Stücken verlischt sie im Flug.
	float cool = loose > 0.0 ? exp(-loose * 2.2) * 0.35 : 1.0;
	glow += vec3(1.0, 0.24, 0.04) * hot * hot * crack * (0.4 + g.b) * 1.8 * cool;
}
