shader_type spatial;
// Sơn xe: thêm ánh bóng
render_mode specular_disabled, ambient_light_disabled, fog_disabled;
#include "res://shaders/surface.gdshaderinc"
void fragment() {
	SURFACE(COLOR.rgb, vec3(0.0))
}
void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	float shine = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0) * step(0.001, ndl);
	DIFFUSE_LIGHT += lit_delta((v_albedo * ndl + vec3(0.25) * shine) * sun_color * ATTENUATION);
}
