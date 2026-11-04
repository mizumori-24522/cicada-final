shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled;
varying vec3 world_position;
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(cross(dFdx(world_position), dFdy(world_position)));
	float face = abs(dot(n, normalize(vec3(0.4, 0.8, 0.35))));
	float band = floor(face * 5.0) / 5.0;
	ALBEDO = vec3(mix(0.72, 1.12, band));
	ALPHA = 1.0;
}
