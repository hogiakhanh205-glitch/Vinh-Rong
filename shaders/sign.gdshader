shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/tone.gdshaderinc"
global uniform float sign_glow;
uniform sampler2D tex : filter_linear_mipmap_anisotropic;
void fragment() {
	ALBEDO = mix(to_srgb(to_lin(texture(tex, UV).rgb) * sign_glow), fog_color, smoothstep(fog_near, fog_far, -VERTEX.z));
}
