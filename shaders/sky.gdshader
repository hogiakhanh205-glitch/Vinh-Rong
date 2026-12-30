shader_type sky;
#include "res://shaders/tone.gdshaderinc"
uniform vec3 top;
uniform vec3 hor;
uniform vec3 sun_col;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform float night;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float t = pow(clamp(d.y, 0.0, 1.0), 0.55);
	vec3 col = mix(hor, top, t);
	float s = max(dot(d, sun_dir), 0.0);
	col += sun_col * (pow(s, 900.0) * 3.0 + pow(s, 12.0) * 0.32 * (1.0 - night));
	if (d.y > 0.05) {
		vec3 q = floor(d * 240.0);
		col += vec3(step(0.9965, h3(q))) * night * h3(q.zyx) * smoothstep(0.05, 0.35, d.y);
	}
	float band = smoothstep(0.02, 0.1, d.y) * (1.0 - smoothstep(0.1, 0.42, d.y));
	float cl = sin(d.x * 9.0 + sin(d.z * 7.0) * 2.0) * sin(d.z * 11.0 + d.y * 30.0);
	col = mix(col, mix(hor, sun_col, 0.45), band * smoothstep(0.25, 0.9, cl) * 0.4 * (1.0 - night * 0.7));
	if (d.y < 0.0) col = hor;
	COLOR = tone(col);
}
