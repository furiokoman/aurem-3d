shader_type sky;
// Nachthimmel über Ascheheim: Brandschein am Horizont, Mond, und der Riss.

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1) * 0.28 + noise(p * 4.3) * 0.17; }

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 c = mix(vec3(0.42, 0.13, 0.12), vec3(0.13, 0.07, 0.19), smoothstep(0.0, 0.22, h));
	c = mix(c, vec3(0.025, 0.03, 0.09), smoothstep(0.15, 0.75, h));
	// Sterne
	vec2 sp = d.xz / (abs(h) + 0.35) * 60.0;
	float s = hash(floor(sp));
	float dot_ = 1.0 - smoothstep(0.02, 0.16, length(fract(sp) - 0.5));
	c += vec3(0.8, 0.85, 1.0) * dot_ * step(0.982, s) * smoothstep(0.12, 0.4, h) * 0.9;
	// Mond
	vec3 m = normalize(vec3(-0.55, 0.52, -0.62));
	float md = distance(d, m);
	c += vec3(0.95, 0.9, 0.8) * (1.0 - smoothstep(0.085, 0.09, md)) * (0.85 + 0.15 * noise(d.xy * 22.0));
	c += vec3(0.25, 0.25, 0.4) * exp(-md * 6.0) * 0.5;
	// Rauchwolken, von unten rot beschienen
	float cl = smoothstep(0.42, 0.8, fbm(d.xz / (h + 0.25) * 1.6 + vec2(TIME * 0.008, 0.0)));
	c = mix(c, mix(vec3(0.30, 0.10, 0.11), vec3(0.07, 0.06, 0.13), smoothstep(0.05, 0.5, h)), cl * 0.75 * smoothstep(0.02, 0.15, h));
	// Der Riss im Himmel
	if (d.z < 0.3) {
		vec2 r = vec2(d.x - 0.22, h - 0.55);
		float path = r.x - r.y * 0.45 - (noise(vec2(h * 9.0, 2.0)) - 0.5) * 0.17 - (noise(vec2(h * 31.0, 7.0)) - 0.5) * 0.05;
		float width = 0.026 * smoothstep(0.40, 0.0, abs(r.y));
		float inside = 1.0 - smoothstep(width * 0.6, width + 0.002, abs(path));
		float halo = exp(-abs(path) * 16.0) * smoothstep(0.45, 0.05, abs(r.y));
		float mask = smoothstep(0.3, 0.0, d.z);
		c += vec3(0.42, 0.16, 0.85) * halo * 0.75 * mask * (0.85 + 0.15 * sin(TIME * 1.3));
		c = mix(c, vec3(0.93, 0.78, 1.0), inside * mask);
	}
	COLOR = max(c, vec3(0.0));
}
