shader_type sky;
// Himmel je Region: Farbverlauf, Sonne oder Mond, Wolken in zwei Schichten,
// Sterne, und in der Leere der Riss.
render_mode use_half_res_pass;

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 zenith : source_color = vec4(0.05, 0.07, 0.18, 1.0);
uniform vec4 horizon : source_color = vec4(0.8, 0.35, 0.22, 1.0);
uniform vec4 below : source_color = vec4(0.12, 0.08, 0.08, 1.0);
uniform vec4 cloud_lit : source_color = vec4(1.0, 0.6, 0.45, 1.0);
uniform vec4 cloud_dark : source_color = vec4(0.16, 0.10, 0.14, 1.0);
uniform float cover = 0.5;
uniform vec4 disc : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float disc_size = 0.03;
uniform float stars = 0.0;
uniform float rift = 0.0;
uniform float power = 1.0;
uniform vec3 sun_dir = vec3(-0.5, 0.4, -0.6);
global uniform float night;

vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float clouds(vec2 p, float t) {
	vec4 a = texture(grain_tex, p * 0.045 + t * 0.0010);
	vec4 b = texture(grain_tex, p * 0.13 - t * 0.0016 + a.rg * 0.04);
	vec4 c = texture(grain_tex, p * 0.41 + t * 0.002);
	return a.r * 0.60 + b.g * 0.28 + c.g * 0.12;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 sd = normalize(sun_dir);
	float mu = max(dot(d, sd), 0.0);
	vec3 c = mix(horizon.rgb, zenith.rgb, pow(clamp(h, 0.0, 1.0), 0.48));
	c = mix(c, below.rgb, smoothstep(0.02, -0.25, h));
	float side = pow(mu, 3.0);
	c += cloud_lit.rgb * side * 0.35 * exp(-max(h, 0.0) * 2.5);
	if (stars > 0.0 && h > 0.0) {
		vec2 sp = d.xz / (h + 0.4) * 70.0;
		float s = hash(floor(sp));
		float r = 1.0 - smoothstep(0.0, 0.12 + 0.12 * fract(s * 91.0), length(fract(sp) - 0.5));
		c += vec3(0.8, 0.88, 1.0) * r * step(0.975, s) * stars * smoothstep(0.05, 0.4, h) * (0.6 + 0.4 * sin(TIME * 2.0 + s * 900.0));
	}
	// Scheibe mit Hof
	float a = acos(clamp(dot(d, sd), -1.0, 1.0));
	float face = 1.0 - smoothstep(disc_size * 0.93, disc_size, a);
	c += disc.rgb * (face * disc.a * 9.0 + exp(-a * 16.0) * 0.9 + exp(-a * 4.5) * 0.22);
	if (h > 0.0) {
		vec2 p = d.xz / (h + 0.16) * 2.2;
		vec2 to = normalize(sd.xz + 0.001) * 0.32;
		float n = clouds(p, TIME);
		float k = smoothstep(1.0 - cover, 1.0 - cover + 0.24, n);
		float shade = clamp((n - clouds(p + to, TIME)) * 4.5 + 0.45, 0.0, 1.0);
		vec3 cc = mix(cloud_dark.rgb, cloud_lit.rgb, shade * (0.55 + 0.45 * side));
		cc += disc.rgb * pow(mu, 12.0) * (1.0 - k) * 1.2;
		c = mix(c, cc, k * smoothstep(0.0, 0.12, h) * 0.94);
	}
	if (rift > 0.0) {
		// Nebel und der Riss
		vec4 q = texture(grain_tex, d.xy * 0.35 + vec2(TIME * 0.002, 0.0));
		vec4 w = texture(grain_tex, d.zy * 0.9 + q.rg * 0.2);
		c += lin(vec3(0.62, 0.22, 0.95)) * pow(q.r * w.r * 1.7, 3.0) * rift * 0.9;
		c += lin(vec3(0.15, 0.55, 0.95)) * pow(q.g * w.g * 1.7, 4.0) * rift * 0.6;
		float x = d.z - (h - 0.4) * 0.35 - (texture(grain_tex, vec2(h * 0.35, 0.2)).r - 0.5) * 0.30;
		float wide = 0.035 * smoothstep(0.55, 0.0, abs(h - 0.42));
		float on = smoothstep(0.2, 0.5, d.x) * rift;
		c += lin(vec3(0.72, 0.35, 1.0)) * exp(-abs(x) * 13.0) * smoothstep(0.6, 0.0, abs(h - 0.42)) * on * 1.6;
		c = mix(c, vec3(2.2, 1.5, 3.2), (1.0 - smoothstep(wide * 0.6, wide + 0.004, abs(x))) * on);
	}
	COLOR = max(c, vec3(0.0)) * power * (1.0 - night * 0.93);
}
