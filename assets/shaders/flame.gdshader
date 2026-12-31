shader_type spatial;
// Flammenzungen als Partikel.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#endif
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
varying vec4 tone;
varying float age;
varying flat float id;
void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	VERTEX = mid.xyz + vec3(VERTEX.xy * vec2(r, r * 1.6), 0.0);
	tone = COLOR;
	age = INSTANCE_CUSTOM.y;
	id = fract(float(INSTANCE_ID) * 0.377);
}
void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float n = texture(grain_tex, vec2(UV.x * 0.32 + id, UV.y * 0.36 + age * 0.7 + id)).r * 0.65 + texture(grain_tex, vec2(UV.x * 0.9 + id, UV.y * 0.8 + age * 1.6)).g * 0.35;
	float s = (1.0 - abs(q.x) * (1.0 + q.y * 0.9)) * (1.0 - q.y) * smoothstep(0.0, 0.16, q.y);
	float f = s * 1.5 + (n - 0.62) * 1.3 - age * age * 0.55;
	float a = smoothstep(0.05, 0.35, f);
	vec3 c = mix(tone.rgb * tone.rgb * 0.7, tone.rgb, smoothstep(0.1, 0.5, f));
	ALBEDO = mix(c, vec3(1.0, 0.92, 0.7), smoothstep(0.45, 0.9, f)) * 2.6;
	ALPHA = a * tone.a * (1.0 - age * age);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	ALPHA *= clamp((VERTEX.z - w.z / w.w) * 2.0, 0.0, 1.0);
#endif
}
