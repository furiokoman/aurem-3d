shader_type spatial;
// Laub, Nadeln, Farn, Gras: Karten mit Durchsicht, im Wind. Gebrochen
// (`hits`, `fall`) fliegen die Blätter fort.
#define RUIN
render_mode cull_disabled, depth_draw_opaque;
#include "surface.gdshaderinc"
#ifdef RUIN
#include "ruin.gdshaderinc"
#endif

uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 1.0;
uniform float cut = 0.42;
uniform vec3 hero = vec3(0.0, -9999.0, 0.0);
instance uniform float fade = 1.0;
varying vec3 tint;
varying vec3 wp;
varying float loose;

void vertex() {
	loose = 0.0;
	vec3 w0 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = COLOR.a * sway;
	vec4 g = textureLod(grain, w0.xz * 0.03 + TIME * vec2(0.035, 0.02), 0.0);
	float flut = sin(TIME * 5.0 + w0.x * 3.0 + w0.z * 2.3 + w0.y * 4.0) * 0.025;
	VERTEX += vec3((g.r - 0.42) * 0.55 + flut, flut * 0.5, (g.g - 0.45) * 0.4 + flut) * bend;
#ifdef RUIN
	vec3 n0 = NORMAL;
	loose = shatter(VERTEX, n0, CUSTOM0, UV2.y);
	NORMAL = n0;
#endif
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR.rgb;
}

void fragment() {
	vec4 t = texture(card, UV);
	// Weit weg wird Laub dünner, als es ist: Schwelle mit der Mip-Stufe senken.
	vec2 px = fwidth(UV) * 1024.0;
	float mip = clamp(log2(max(max(px.x, px.y), 1.0)), 0.0, 6.0);
	if (t.a * (1.0 + mip * 0.30) < cut || bayer(FRAGCOORD.xy) >= fade) {
		discard;
	}
	if (hero.y > -9000.0) {
		vec3 eye = CAMERA_POSITION_WORLD;
		vec3 way = hero - eye;
		float k = dot(wp - eye, way) / dot(way, way);
		float open = (1.0 - smoothstep(0.75, 1.35, length(wp - eye - way * k))) * step(0.0, k + 0.1) * (1.0 - smoothstep(0.78, 0.9, k));
		open = max(open, 1.0 - smoothstep(1.5, 2.4, length(wp - eye)));
		if (open > bayer(FRAGCOORD.xy) + 0.02) {
			discard;
		}
	}
	vec3 c = t.rgb * lin(tint) * 4.2;
	vec4 g = texture(grain, wp.xz * 0.06);
	c = mix(c, c * vec3(1.3, 1.05, 0.62), g.g * 0.5);
	ALBEDO = c;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.75;
#ifdef RUIN
	ALBEDO *= 1.0 - 0.6 * clamp(loose, 0.0, 1.0);
#endif
}
