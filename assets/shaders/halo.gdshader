shader_type spatial;
// Lichthof mit Strahlen, immer zur Kamera.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#endif
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float rays = 0.0;
global uniform float clock;
void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	VERTEX = mid.xyz + vec3(VERTEX.xy * r, 0.0);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float l = length(q);
	float g = max(0.0, 1.0 - l);
	float a = atan(q.y, q.x) / TAU;
	float n = texture(grain_tex, vec2(a * 3.0 + clock * 0.05, clock * 0.25)).r * texture(grain_tex, vec2(a * 5.0 - clock * 0.09, 0.4 - clock * 0.17)).g;
	float ray = smoothstep(0.16, 0.5, n) * pow(g, 1.5) * rays;
	ALBEDO = color.rgb * (g * g * g * 0.8 + ray * 1.5) + mix(color.rgb, vec3(1.0), 0.5) * pow(g, 14.0) * 1.2;
	ALPHA = clamp(fade, 0.0, 1.0);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	ALPHA *= clamp((VERTEX.z - w.z / w.w) * 2.0, 0.0, 1.0);
#endif
}
