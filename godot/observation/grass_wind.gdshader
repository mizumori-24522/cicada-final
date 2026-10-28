shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, world_vertex_coords;

uniform float wind_strength : hint_range(0.0, 2.0) = 0.5;
uniform vec2 wind_direction = vec2(0.92, 0.39);
// エンジン共通のTIMEではなく、停止・再開できる草の時計を使う。
uniform float wind_time = 0.0;
varying vec3 blade_color;

void vertex() {
	// UV.y=0の根元は必ず固定。各インスタンスの位相だけ変える。
	float weight = UV.y * UV.y;
	vec2 anchor_xz = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	float phase = INSTANCE_CUSTOM.x * TAU + dot(anchor_xz, vec2(0.45, 0.32));
	float wave = sin(wind_time * 1.8 + phase) * 0.65 + sin(wind_time * 0.73 + phase * 1.7) * 0.35;
	VERTEX.xz += normalize(wind_direction) * weight * wind_strength * (0.055 + 0.065 * wave);
	blade_color = COLOR.rgb * INSTANCE_CUSTOM.y;
}

void fragment() {
	ALBEDO = blade_color;
	ROUGHNESS = 0.95;
}
