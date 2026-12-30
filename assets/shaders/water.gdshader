shader_type spatial;
// Wasser unter Stegen und in Gruben.
render_mode ambient_light_disabled, blend_mix, cull_disabled;
global uniform float night;

uniform vec4 color : source_color = vec4(0.13, 0.35, 0.43, 0.88);
uniform vec4 crest : source_color = vec4(0.72, 0.92, 0.97, 1.0);
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float a = sin(wp.x * 1.7 + TIME * 0.9 + sin(wp.z * 1.3 + TIME * 0.6) * 1.4);
	float b = sin(wp.z * 2.3 - TIME * 0.7 + sin(wp.x * 0.9) * 1.7);
	float w = smoothstep(0.90, 0.99, a * 0.5 + b * 0.5 + 0.25);
	ALBEDO = mix(color.rgb, crest.rgb, w * 0.6);
	EMISSION = ALBEDO * 0.5 * (1.0 - night * 0.9);
	ALPHA = color.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
