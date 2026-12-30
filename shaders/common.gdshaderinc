#include "res://shaders/surface.gdshaderinc"
global uniform float window_glow;
uniform sampler2D tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glow_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float self_light = 0.0;
uniform float use_windows = 0.0;

void fragment() {
	vec3 t = to_lin(texture(tex, UV).rgb);
	vec3 extra = t * self_light + to_lin(texture(glow_tex, UV).rgb) * window_glow * use_windows;
	SURFACE(t * COLOR.rgb, extra)
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += lit_delta(v_albedo * sun_color * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION);
}
