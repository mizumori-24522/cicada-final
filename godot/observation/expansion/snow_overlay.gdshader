shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform float cover = 0.0;
varying vec3 world_normal;
varying vec3 world_position;
void vertex() {
	world_normal = normalize((MODEL_NORMAL_MATRIX * NORMAL));
	world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float variation = 0.96 + 0.04*sin(world_position.x*0.17 + sin(world_position.z*0.31));
	float top = smoothstep(0.25, 0.7, world_normal.y);
	ALBEDO = vec3(0.89,0.94,1.0);
	ROUGHNESS = 0.92;
	ALPHA = clamp(cover * top * variation,0.0,0.95);
}
