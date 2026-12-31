shader_type spatial;
// Standbild einer Figur (Rig.copy): eine Farbe, leuchtend, deckend gemischt.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled;
#include "bones.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
varying vec3 own;

void vertex() {
	vec3 n = NORMAL;
	pose(UV2.y, VERTEX, n);
	own = COLOR.rgb;
}

void fragment() {
	ALBEDO = color.rgb * own;
	ALPHA = color.a;
}
