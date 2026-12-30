shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/tone.gdshaderinc"
void fragment() { ALBEDO = mix(to_srgb(COLOR.rgb), fog_color, smoothstep(fog_near, fog_far, -VERTEX.z)); }
