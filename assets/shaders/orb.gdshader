shader_type spatial;
// Kugel aus Energie. mode 0: glühend, mit brodelnder Oberfläche; 1: Wirbel mit
// dunklem Auge; 2: nur ein weicher Schein nach außen.
render_mode unshaded, fog_disabled, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform vec4 core : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float mode = 0.0;
uniform float spin = 3.0;
uniform float power = 1.0;
global uniform float clock;
varying vec3 p;

void vertex() {
	p = VERTEX;
	float n = texture(grain_tex, VERTEX.xy * 0.35 + VERTEX.z * 0.21 + clock * 0.35).r;
	VERTEX *= 1.0 + (n - 0.5) * 0.22 * step(mode, 1.5);
}

void fragment() {
	vec3 q = normalize(p);
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float an = atan(q.z, q.x) / TAU;
	float lat = q.y;
	vec3 e;
	float a;
	if (mode < 0.5) {
		float n = texture(grain_tex, vec2(an * 2.0 + clock * 0.3, lat * 0.6 - clock * 0.5)).r * 0.6 + texture(grain_tex, vec2(an * 4.0 - clock * 0.5, lat * 1.1 + clock * 0.7)).g * 0.4;
		float h = smoothstep(0.0, 0.85, f + (n - 0.5) * 0.7);
		e = mix(color.rgb * 2.0, mix(color.rgb, core.rgb, 0.6) * 5.0, h * h * h) * (0.7 + 0.7 * n);
		a = smoothstep(0.02, 0.35, f);
		e *= a;
	} else if (mode < 1.5) {
		float s = lat * lat * 0.35;
		float n1 = texture(grain_tex, vec2(an * 2.0 + lat * 0.55 - clock * spin * 0.35 + s, lat * 0.35)).r;
		float n2 = texture(grain_tex, vec2(an * 3.0 - lat * 0.8 - clock * spin * 0.6 - s, lat * 0.7 + 0.3)).g;
		float n = n1 * 0.6 + n2 * 0.4;
		float line = smoothstep(0.52, 0.60, n) * (1.0 - smoothstep(0.62, 0.74, n));
		float rim = pow(1.0 - f, 2.2);
		e = color.rgb * (rim * 3.4 + smoothstep(0.42, 0.75, n) * 1.5) + mix(color.rgb, vec3(1.0), 0.4) * line * 4.5;
		a = clamp(0.25 + 0.5 * smoothstep(0.35, 0.7, n) + rim * 0.3, 0.0, 0.9);
	} else {
		e = color.rgb * pow(f, 3.0) * 1.3;
		a = 0.0;
	}
	ALBEDO = e * fade * power;
	ALPHA = a * fade;
}
