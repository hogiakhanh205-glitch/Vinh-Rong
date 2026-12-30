shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/tone.gdshaderinc"
uniform vec3 deep;
uniform vec3 sky_col;
uniform vec3 sun_dir;
uniform vec3 sun_col;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz;
	float a = p.x * 0.19 + TIME * 0.9, b = p.y * 0.23 - TIME * 1.1, c = (p.x + p.y) * 0.53 + TIME * 1.7, d = (p.x - p.y * 1.3) * 0.91 - TIME * 2.1;
	vec3 n = normalize(vec3(cos(a) * 0.09 + cos(c) * 0.07 + cos(d) * 0.05, 1.0, cos(b) * 0.09 + cos(c) * 0.07 - cos(d) * 0.05));
	vec3 v = normalize(CAMERA_POSITION_WORLD - w);
	float f = pow(1.0 - max(dot(v, n), 0.0), 3.0);
	vec3 col = mix(deep, sky_col, clamp(0.12 + f * 0.85, 0.0, 1.0));
	col += sun_col * pow(max(dot(n, normalize(sun_dir + v)), 0.0), 180.0) * 1.6;
	ALBEDO = mix(tone(col), fog_color, smoothstep(fog_near, fog_far, -VERTEX.z));
}
