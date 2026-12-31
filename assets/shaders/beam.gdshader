shader_type spatial;
// Strahl: ein Rohr entlang +X, UV.x die Länge (0..1), UV.y der Winkel.
// layer 0 = Kern, 1 = Mantel aus fließendem Licht, 2 = weicher Schein.
render_mode unshaded, fog_disabled, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform vec4 core : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float len = 10.0;
uniform float layer = 0.0;
uniform float twist = 1.0;
global uniform float clock;

void vertex() {
	float x = UV.x * len;
	float puls = 1.0 + 0.10 * sin(x * 2.2 - clock * 34.0) + 0.06 * sin(x * 5.7 - clock * 51.0);
	float mouth = smoothstep(0.0, 1.4, x);
	float end = 1.0 - smoothstep(0.86, 1.0, UV.x);
	VERTEX.yz *= puls * mix(0.55, 1.0, mouth) * mix(0.12, 1.0, sqrt(end));
}

void fragment() {
	float x = UV.x * len;
	float f = abs(dot(normalize(NORMAL), VIEW));
	float n1 = texture(grain_tex, vec2(x * 0.045 - clock * 1.5, UV.y * 2.0 + x * 0.05 * twist - clock * 0.7)).r;
	float n2 = texture(grain_tex, vec2(x * 0.11 - clock * 3.1, UV.y * 3.0 - x * 0.09 * twist + clock * 0.9)).g;
	float n = n1 * 0.6 + n2 * 0.4;
	vec3 e;
	float a;
	if (layer < 0.5) {
		e = mix(core.rgb, color.rgb, clamp((1.0 - f) * 1.3 + 0.15, 0.0, 1.0)) * (3.0 + 4.0 * n);
		a = 1.0;
	} else if (layer < 1.5) {
		float s = smoothstep(0.40, 0.72, n);
		float thread = pow(1.0 - abs(fract(UV.y * 2.0 + x * 0.16 * twist - clock * 2.2) * 2.0 - 1.0), 9.0);
		e = color.rgb * (s * 4.0 + 0.9) * (0.35 + 0.65 * f) + mix(color.rgb, vec3(1.0), 0.35) * thread * 6.0;
		a = clamp(s * 0.4 + thread * 0.5, 0.0, 1.0) * 0.25;
		e *= 0.55;
	} else {
		float g = f * f * f;
		e = color.rgb * g * (0.35 + 0.9 * smoothstep(0.3, 0.8, n1));
		a = 0.0;
	}
	float ends = smoothstep(0.0, 0.01, UV.x) * (1.0 - smoothstep(0.95, 1.0, UV.x));
	ALBEDO = e * fade * ends;
	ALPHA = a * fade * ends;
}
