shader_type spatial;
// Brocken und Splitter, die durch die Luft fliegen: jeder ist anders verzogen.
#include "surface.gdshaderinc"
varying vec4 tone;
varying vec2 at;
varying flat int kind;
varying vec3 vp;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void vertex() {
	tone = COLOR;
	kind = tone.g > tone.r ? GRASS : (tone.r > tone.b * 1.6 ? WOOD : ROCK);
	float id = float(INSTANCE_ID) + 1.0;
	vec3 s = sign(VERTEX);
	float c = dot(s, vec3(1.0, 2.0, 4.0));
	if (kind != GRASS) {
		VERTEX *= 0.55 + 0.75 * vec3(h(id + c), h(id * 1.7 + c * 3.1), h(id * 2.3 + c * 5.7));
		VERTEX *= vec3(0.5 + h(id * 3.1), 0.45 + 0.8 * h(id * 4.7), 0.5 + h(id * 5.3));
	}
	at = VERTEX.xz * 0.7 + VERTEX.y * 0.6 + h(id) * 3.0;
	tone.rgb *= 0.65 + 0.6 * h(id * 7.7);
	vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 s = texture(surf, vec3(at, float(kind)));
	NORMAL = normalize(cross(dFdx(vp), dFdy(vp)));
	if (dot(NORMAL, VIEW) < 0.0) {
		NORMAL = -NORMAL;
	}
	NORMAL = normalize(NORMAL + vec3(s.rg - 0.5, 0.0) * 0.5);
	ALBEDO = lin(tone.rgb) * (0.35 + s.b * 1.3);
	EMISSION = ALBEDO * 0.08;
	ROUGHNESS = s.a;
}
