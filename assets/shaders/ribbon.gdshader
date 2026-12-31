shader_type spatial;
// Stoffbänder (Schal, Zopf, Umhang): matt, leicht durchscheinend. Das Netz ist
// ein flacher Streifen (UV: quer -1 bis 1, längs 0 bis 1); wo er hängt, sagen
// die Punkte der Kette (scripts/view/vfx/ribbon.gd). Gebogen wird hier.
render_mode cull_disabled;

uniform vec4 color : source_color = vec4(1.0);
uniform vec4 shade : source_color = vec4(0.25, 0.25, 0.4, 1.0); // Farbe im Schatten
uniform vec4 rim : source_color = vec4(0.55, 0.6, 1.0, 1.0);
uniform float rim_strength = 0.25;
uniform float glow = 0.0;
uniform vec4 points[10];
uniform int count = 2;
uniform vec3 across = vec3(1.0, 0.0, 0.0);
uniform float width = 0.1;
uniform float seg = 0.1;
uniform float t = 0.0;

global uniform sampler2DArray surf : filter_linear_mipmap_anisotropic, repeat_enable;

vec3 unit(vec3 v) { return v / max(length(v), 1e-5); }

void vertex() {
	float x = UV.x;
	float k = UV.y;
	float at = k * float(count - 1);
	int i = min(int(at), count - 2);
	float f = at - float(i);
	vec3 p0 = points[max(i - 1, 0)].xyz;
	vec3 p1 = points[i].xyz;
	vec3 p2 = points[i + 1].xyz;
	vec3 p3 = points[min(i + 2, count - 1)].xyz;
	vec3 mid = 0.5 * (2.0 * p1 + (p2 - p0) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f * f);
	vec3 dir = unit(mix(unit(p2 - p0), unit(p3 - p1), f));
	vec3 w = vec3(0.0, 0.8, 0.0) + across * 0.6;
	w = unit(w - dir * dot(w, dir));
	vec3 n = unit(cross(dir, w));
	float wave = x * 4.2 + k * 5.0 + t * 1.7;
	VERTEX = mid + w * width * 0.5 * (1.0 - 0.3 * k) * x + n * (sin(wave) * 0.10 - x * x * 0.12) * width;
	NORMAL = unit(n - w * (cos(wave) * 0.6 - x * 0.35));
	UV = vec2((x * 0.5 + 0.5) * width, at * seg);
}

void fragment() {
	vec3 c = color.rgb;
	vec4 w = texture(surf, vec3(UV * 2.5, 7.0));
	ALBEDO = c * mix(1.0, w.b * 2.0, 0.6);
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.4;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * shade.rgb * 0.12 + rim.rgb * r * rim_strength * 0.5 * (0.4 + c) + c * glow;
}
