shader_type spatial;
// Wasser unter Stegen und in Gruben: Wellen aus zwei Schichten, spiegelt.
render_mode cull_disabled;
#include "surface.gdshaderinc"

uniform vec4 color : source_color = vec4(0.13, 0.35, 0.43, 0.88);
uniform vec4 crest : source_color = vec4(0.72, 0.92, 0.97, 1.0);
varying vec3 wp;

float wave(vec2 p) {
	return texture(grain, p * 0.055 + TIME * vec2(0.010, 0.006)).r + texture(grain, p * 0.13 - TIME * vec2(0.014, 0.019)).g * 0.55 + texture(grain, p * 0.41 + TIME * vec2(0.03, -0.02)).g * 0.14;
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float e = 0.12;
	float a = wave(wp.xz);
	vec2 d = vec2(wave(wp.xz + vec2(e, 0.0)) - a, wave(wp.xz + vec2(0.0, e)) - a) / e;
	float far = clamp(length(VERTEX) / 70.0, 0.0, 1.0);
	vec3 n = normalize(vec3(-d.x * mix(0.55, 0.15, far), 1.0, -d.y * mix(0.55, 0.15, far)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float foam = smoothstep(1.02, 1.22, a) * texture(grain, wp.xz * 0.6).a;
	vec3 deep = color.rgb * 0.45;
	ALBEDO = mix(mix(deep, color.rgb, smoothstep(0.7, 1.1, a)), crest.rgb, foam * 0.6);
	ROUGHNESS = mix(0.07, 0.6, foam);
	SPECULAR = 0.6;
	EMISSION = (crest.rgb * f * 0.10 + deep * 0.25) * (1.0 - night * 0.9);
}
