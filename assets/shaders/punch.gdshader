shader_type canvas_item;
// Wucht im ganzen Bild: Zug zur Mitte des Einschlags, Farbsäume.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 at = vec2(0.5);
uniform float k = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - at;
	float w = k * smoothstep(0.05, 0.75, length(d));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float s = 1.0 - w * 0.022 * float(i);
		c.r += texture(screen, at + d * (s + w * 0.010)).r;
		c.g += texture(screen, at + d * s).g;
		c.b += texture(screen, at + d * (s - w * 0.010)).b;
	}
	COLOR = vec4(c / 6.0, 1.0);
}
