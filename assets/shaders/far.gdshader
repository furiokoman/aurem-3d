shader_type spatial;
// Ferne Berge, Klippen, Dünen: ein Ring aus Gelände um die Kamera. Je weiter,
// desto mehr geht er in der Luft auf.
render_mode cull_disabled, shadows_disabled, fog_disabled;
#include "surface.gdshaderinc"

uniform vec4 low : source_color = vec4(0.2, 0.25, 0.15, 1.0);
uniform vec4 high : source_color = vec4(0.4, 0.38, 0.36, 1.0);
uniform vec4 haze : source_color = vec4(0.6, 0.65, 0.7, 1.0);
uniform float thick = 0.6;
uniform vec4 lamps : source_color = vec4(0.0);
varying vec3 p;
varying float up;

void vertex() {
	p = VERTEX;
	up = NORMAL.y;
}

void fragment() {
	vec4 a = texture(surf, vec3(p.xz * 0.035 + p.y * 0.02, float(ROCK)));
	vec4 g = texture(grain, p.xz * 0.011 + p.y * 0.013);
	float flat_ = smoothstep(0.55, 0.8, up + (g.r - 0.5) * 0.5);
	vec3 c = mix(high.rgb * a.b * 2.0, low.rgb * (0.6 + 0.8 * g.g), flat_);
	float away = length(p.xz);
	float k = clamp(thick * smoothstep(60.0, 420.0, away) + 0.28 * exp(-max(p.y, 0.0) * 0.035), 0.0, 0.97);
	ALBEDO = c * (1.0 - k);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = haze.rgb * k * (1.0 - night * 0.93);
	if (lamps.a > 0.0) {
		vec2 q = vec2(atan(p.x, p.z) * 190.0, p.y * 0.8);
		vec4 r = texture(grain, floor(q) * 0.137);
		vec2 f = abs(fract(q) - 0.5);
		EMISSION += lamps.rgb * step(0.80, r.r) * step(max(f.x, f.y), 0.22) * (1.0 - flat_) * 2.0 * lamps.a;
	}
}
