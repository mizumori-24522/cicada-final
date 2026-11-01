shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, world_vertex_coords;
// 夏の花（第38段階）。色は頂点カラー。草（grass_wind_v024）と同じ風の時計・強さ・向きで揺れる。
// INSTANCE_CUSTOM：x＝揺れの位相、y＝明るさ、z＝揺れやすさ
uniform float wind_strength : hint_range(0.0, 2.0) = 0.5;
uniform vec2 wind_direction = vec2(0.92, 0.39);
uniform float wind_time = 0.0;
uniform float sway_height = 0.6;     // この高さで揺れが最大になる（種類ごと）
uniform float sway_amount = 0.05;    // 揺れの大きさ（m）
varying vec3 petal_color;

void vertex() {
	vec3 anchor = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp((VERTEX.y - anchor.y) / sway_height, 0.0, 1.5);
	float weight = h * h;
	float phase = INSTANCE_CUSTOM.x * TAU + dot(anchor.xz, vec2(0.45, 0.32));
	float wave = sin(wind_time * 1.8 + phase) * 0.65 + sin(wind_time * 0.73 + phase * 1.7) * 0.35;
	float response = clamp(INSTANCE_CUSTOM.z, 0.0, 1.0);
	VERTEX.xz += normalize(wind_direction) * weight * wind_strength * response * sway_amount * (0.8 + 1.2 * wave);
	petal_color = COLOR.rgb * INSTANCE_CUSTOM.y;
}

void fragment() {
	ALBEDO = petal_color;
	ROUGHNESS = 0.9;
}
