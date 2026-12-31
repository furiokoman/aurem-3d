shader_type spatial;
// Flamme auf einer Fläche, die sich zur Kamera dreht. COLOR färbt sie.
render_mode unshaded, fog_disabled, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
global uniform float clock;
varying vec4 tone;
varying flat float seed;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	seed = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.371, 0.713, 0.539)));
	vec3 w = MODEL_MATRIX[3].xyz + right * VERTEX.x * s.x + vec3(0.0, VERTEX.y * s.y, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = w;
	tone = COLOR;
}

void fragment() {
	vec2 u = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	u.x += (texture(grain_tex, vec2(seed, u.y * 0.3 - clock * 0.5)).b - 0.5) * u.y * 0.9;
	float n = texture(grain_tex, vec2(UV.x * 0.42 + seed, UV.y * 0.36 + clock * 0.75 + seed)).r * 0.62 + texture(grain_tex, vec2(UV.x * 1.1 + seed, UV.y * 0.9 + clock * 1.5)).g * 0.38;
	float shape = (1.0 - abs(u.x) * (1.05 + u.y * 1.1)) * (1.0 - u.y);
	float f = shape * 1.35 + (n - 0.60) * 1.25;
	f *= smoothstep(0.0, 0.10, u.y);
	float a = smoothstep(0.10, 0.36, f);
	vec3 hot = tone.rgb * tone.rgb;
	vec3 c = mix(hot * 0.45, hot * 1.2, smoothstep(0.15, 0.4, f));
	c = mix(c, mix(hot, vec3(1.0, 0.95, 0.8), 0.65) * 1.6, smoothstep(0.42, 0.8, f));
	ALBEDO = c * 1.25;
	ALPHA = a * clamp(tone.a * 1.1, 0.0, 1.0);
}
