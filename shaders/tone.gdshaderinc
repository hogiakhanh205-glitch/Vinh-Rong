// Chế độ Compatibility hiển thị thẳng giá trị shader ghi ra, nên tự tính tuyến tính rồi đổi sang sRGB,
// dùng đúng đường cong ACES của bản web.
global uniform vec3 fog_color;
global uniform float fog_near;
global uniform float fog_far;

vec3 to_lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 to_srgb(vec3 c) {
	c = max(c, vec3(0.0));
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}
vec3 tone(vec3 v) {
	v *= 1.05 / 0.6;
	v = mat3(vec3(0.59719, 0.07600, 0.02840), vec3(0.35458, 0.90834, 0.13383), vec3(0.04823, 0.01566, 0.83777)) * v;
	v = (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.4329510) + 0.238081);
	v = mat3(vec3(1.60475, -0.10208, -0.00327), vec3(-0.53108, 1.10813, -0.07276), vec3(-0.07367, -0.00605, 1.07602)) * v;
	return to_srgb(clamp(v, 0.0, 1.0));
}
