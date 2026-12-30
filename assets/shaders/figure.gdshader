shader_type spatial;
// Figuren: zwei Lichtstufen und heller Rand. Farbe je Ecke, ihr Alpha sagt,
// wie sehr die Stelle leuchtet (0 = ganz).
render_mode ambient_light_disabled;

global uniform float night;
uniform vec4 shade : source_color = vec4(0.42, 0.42, 0.60, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.6, 1.0, 1.0);
uniform float glow = 1.0;
uniform float fade = 1.0;       // 1 = fest, darunter gerastert durchsichtig
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 tint : source_color = vec4(1.0);

varying vec4 base;

void vertex() {
	base = vec4(pow(COLOR.rgb, vec3(2.2)), 1.0 - COLOR.a);
	NORMAL = normalize(NORMAL);
}

void fragment() {
	if (fade < 0.99) {
		vec2 p = mod(floor(FRAGCOORD.xy), 4.0);
		float b = mod(p.x * 2.0 + p.y * 3.0 + floor(p.x * 0.5) * 5.0 + floor(p.y * 0.5) * 7.0, 16.0) / 16.0;
		if (b >= fade) {
			discard;
		}
	}
	vec3 c = base.rgb * tint.rgb;
	ALBEDO = mix(c, vec3(1.0), flash.a);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = (c * shade.rgb + rim.rgb * r * 0.28 * (0.35 + c)) * (1.0 - night * 0.8) + c * base.a * glow + flash.rgb * flash.a * 1.2;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.12, n) * 0.65 + smoothstep(0.45, 0.55, n) * 0.35;
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
}
