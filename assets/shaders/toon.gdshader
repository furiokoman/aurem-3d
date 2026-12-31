shader_type spatial;
// Stoffbänder (Schal, Zopf): matt, leicht durchscheinend.
render_mode cull_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.25, 0.25, 0.4, 1.0); // Farbe im Schatten
uniform vec4 rim : source_color = vec4(0.55, 0.6, 1.0, 1.0);
uniform float rim_strength = 0.25;
uniform float glow = 0.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform bool use_vertex_color = false;

global uniform sampler2DArray surf : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 base;

void vertex() {
	base = COLOR.rgb;
}

void fragment() {
	vec3 c = color.rgb * (use_vertex_color ? base : vec3(1.0));
	ALBEDO = mix(c, vec3(1.0), flash.a);
	vec4 w = texture(surf, vec3(UV * 2.5, 7.0));
	ALBEDO *= mix(1.0, w.b * 2.0, 0.6);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.4;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * shade.rgb * 0.12 + rim.rgb * r * rim_strength * 0.5 * (0.4 + c) + c * glow + flash.rgb * flash.a * 1.2;
}
