shader_type spatial;
// Figuren. Farbe je Ecke, ihr Alpha sagt, wie sehr die Stelle leuchtet
// (0 = ganz); UV2.x = Stoff, UV2.y = Gelenk.
#include "surface.gdshaderinc"
#include "bones.gdshaderinc"

uniform vec4 shade : source_color = vec4(0.42, 0.42, 0.60, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.6, 1.0, 1.0);
uniform float glow = 1.0;
uniform float fade = 1.0;       // 1 = fest, darunter gerastert durchsichtig
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0);

varying vec4 base;
varying flat int kind;
varying vec3 cloth;   // Ort und Richtung am ungebeugten Körper
varying vec3 facing;

void vertex() {
	base = vec4(pow(COLOR.rgb, vec3(2.2)), 1.0 - COLOR.a);
	cloth = VERTEX;
	facing = NORMAL;
	pose(UV2.y, VERTEX, NORMAL);
	NORMAL = normalize(NORMAL + vec3(0.0, 1e-6, 0.0));
	kind = int(UV2.x + 0.5);
}

void fragment() {
	if (fade < 0.99 && bayer(FRAGCOORD.xy) >= fade) {
		discard;
	}
	vec3 c = base.rgb * tint.rgb;
	vec3 n = normalize(NORMAL);
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
	if (kind < LAMP) {
		vec3 m = abs(facing);
		vec2 lay = m.y > m.x && m.y > m.z ? vec2(cloth.x, -cloth.z) : m.x > m.z ? vec2(cloth.z, -cloth.y) : vec2(cloth.x, -cloth.y);
		vec2 at = lay * PER_M[kind] * 1.6;
		vec4 s = texture(surf, vec3(at, float(kind)));
		NORMAL = bump(n, VERTEX, at, s.rg * 2.0 - 1.0, kind == METAL ? 0.35 : 0.8);
		c *= mix(1.0, s.b * 2.0, 0.75);
		c *= 0.82 + 0.36 * texture(grain, lay * 0.8).g;
		ROUGHNESS = s.a;
		if (kind == METAL) {
			METALLIC = 0.85;
			ROUGHNESS = s.a * 0.75;
		}
	} else {
		// Haut: weich, leicht durchscheinend
		float w = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.0);
		c = mix(c, c * vec3(1.15, 0.80, 0.70), w * 0.6);
		ROUGHNESS = 0.55;
		BACKLIGHT = c * vec3(0.35, 0.12, 0.08);
	}
	ALBEDO = mix(c, vec3(1.0), flash.a);
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	EMISSION = (c * shade.rgb * shade.rgb * 0.22 + rim.rgb * r * 0.16 * (0.35 + c)) * (1.0 - night * 0.8) + c * base.a * glow * 2.4 + flash.rgb * flash.a * 1.6;
}
