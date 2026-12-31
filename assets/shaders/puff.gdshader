shader_type spatial;
// Rauch und Staub: Ballen aus assets/surfaces/smoke.webp, zur Kamera gedreht.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D puffs : filter_linear_mipmap, repeat_disable;
uniform vec4 lit : source_color = vec4(1.0, 0.9, 0.8, 1.0);
uniform vec4 dark : source_color = vec4(0.3, 0.3, 0.35, 1.0);
uniform float hot = 0.0;          // Glut im Inneren, solange er jung ist
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
#endif
global uniform float night;
varying vec4 tone;
varying flat vec2 cell;
varying float age;

void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.x;
	vec2 p = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a));
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	MODELVIEW_MATRIX = mat4(vec4(1, 0, 0, 0), vec4(0, 1, 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	VERTEX = mid.xyz + vec3(p * r, 0.0);
	tone = COLOR;
	age = INSTANCE_CUSTOM.y;
	float i = float(INSTANCE_ID % 4);
	cell = vec2(mod(i, 2.0), floor(i * 0.5)) * 0.5;
}

void fragment() {
	vec4 t = texture(puffs, cell + UV * 0.5);
	float l = mix(0.5, texture(puffs, cell + UV * 0.5, 3.0).r, 0.75) + (t.r - 0.5) * 0.14;
	vec3 c = tone.rgb * tone.rgb * mix(dark.rgb, lit.rgb, l * l) * 1.7 * (1.0 - night * 0.8);
	float h = hot * max(0.0, 1.0 - age * 3.2) * smoothstep(0.35, 0.8, t.a) * (1.3 - l);
	ALBEDO = c + vec3(3.2, 0.95, 0.16) * h * h * 2.0;
	float al = t.a * tone.a;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	al *= clamp((VERTEX.z - w.z / w.w) * 1.1, 0.0, 1.0);
#endif
	al *= clamp((-VERTEX.z - 0.5) * 0.7, 0.0, 1.0);
	ALPHA = clamp(al, 0.0, 1.0);
}
