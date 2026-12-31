shader_type spatial;
// Vệt mưa rơi quanh máy quay
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz + INSTANCE_CUSTOM.xyz;
	float h = 26.0;
	float fall = mod(INSTANCE_CUSTOM.y - TIME * 32.0, h);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(INSTANCE_CUSTOM.x, fall - 6.0, INSTANCE_CUSTOM.z);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 world = at + right * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}
void fragment() {
	ALBEDO = vec3(0.67, 0.77, 0.91);
	ALPHA = 0.3;
}
