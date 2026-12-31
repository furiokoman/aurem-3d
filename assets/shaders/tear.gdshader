shader_type spatial;
// Der Riss am Himmel: ein gezackter Spalt, dahinter Sterne, der Rand glüht.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "surface.gdshaderinc"
uniform vec4 hue : source_color = vec4(0.62, 0.30, 1.0, 1.0);
global uniform float clock;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(grain, vec2(p.y * 0.05, clock * 0.004)).r - 0.5;
	float m = texture(grain, vec2(p.y * 0.16 + 0.3, clock * 0.011)).g - 0.5;
	float mid = n * 0.55 + m * 0.22;
	float wide = 0.30 * pow(max(1.0 - p.y * p.y, 0.0), 0.8) * (0.65 + (texture(grain, vec2(p.y * 0.09 + 0.7, 0.2)).b) * 0.7);
	float d = abs(p.x - mid) - wide;
	float in_ = 1.0 - smoothstep(-0.02, 0.0, d);
	float rim = exp(-abs(d) * 26.0) * step(0.001, wide);
	float haze = exp(-max(d, 0.0) * 7.0) * smoothstep(0.0, 0.12, wide);
	vec2 deep = (SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float cloud = texture(grain, deep * 0.6 + clock * 0.003).r * texture(grain, deep * 1.3 - clock * 0.004).g * 4.0;
	float star = smoothstep(0.80, 0.96, texture(grain, deep * 4.1).r * 0.6 + texture(grain, deep * 9.0).g * 0.5) * 1.4;
	vec3 c = lin(hue.rgb);
	vec3 inside = c * (0.10 + cloud * 0.35) + vec3(star);
	ALBEDO = inside * in_ + (c * 1.5 + 0.25) * rim + c * haze * 0.35;
	ALPHA = clamp(in_ + rim + haze * 0.55, 0.0, 1.0) * (1.0 - smoothstep(0.9, 1.0, abs(p.x)));
}
