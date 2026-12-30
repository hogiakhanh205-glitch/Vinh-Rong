// Ánh sáng Lambert + bầu trời/mặt đất. Lượt có đổ bóng của Compatibility cộng màu trong sRGB,
// nên lượt đó chỉ cộng đúng phần chênh giữa "có nắng" và "không nắng".
#include "res://shaders/tone.gdshaderinc"
global uniform vec3 hemi_sky;
global uniform vec3 hemi_ground;
global uniform vec3 sun_color;
global uniform bool shadow_pass;
varying float up;
varying vec3 v_albedo;
varying vec3 v_ambient;
varying vec3 v_base;
varying float v_fog;

void vertex() {
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

// Godot không cho gán varying trong hàm con nên phần này là macro, đặt trong fragment().
#define SURFACE(alb, extra) \
	v_albedo = alb; \
	v_ambient = v_albedo * mix(hemi_ground, hemi_sky, clamp(up * 0.5 + 0.5, 0.0, 1.0)) + extra; \
	v_fog = smoothstep(fog_near, fog_far, -VERTEX.z); \
	v_base = mix(tone(v_ambient), fog_color, v_fog); \
	ALBEDO = vec3(1.0); \
	EMISSION = v_base;

vec3 lit_delta(vec3 lit) {
	vec3 full = mix(tone(v_ambient + lit), fog_color, v_fog);
	return shadow_pass ? to_lin(max(full - v_base, vec3(0.0))) : max(to_lin(full) - to_lin(v_base), vec3(0.0));
}
