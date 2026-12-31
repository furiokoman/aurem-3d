shader_type spatial;
// Brocken, die durch die Luft fliegen.
#include "surface.gdshaderinc"
varying vec4 tone;
varying vec2 at;
varying flat int kind;
void vertex() {
	tone = COLOR;
	kind = tone.g > tone.r ? GRASS : (tone.r > tone.b * 1.6 ? WOOD : ROCK);
	at = VERTEX.xz * 0.7 + VERTEX.y * 0.6;
}
void fragment() {
	vec4 s = texture(surf, vec3(at, float(kind)));
	ALBEDO = lin(tone.rgb) * s.b * 2.0;
	ROUGHNESS = s.a;
}
