shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
uniform vec4 base_color : source_color = vec4(1.0);
uniform float roughness_value = 0.9;
uniform float specular_value = 0.5;
uniform float wind_strength = 0.0;
uniform float wind_time = 0.0;
uniform vec2 wind_direction = vec2(0.92,0.39);
uniform bool leaf_flutter = false;
void vertex() {
	float phase=dot(VERTEX.xz,vec2(0.45,0.32));
	float wave=0.65*sin(wind_time*1.8+phase)+0.35*sin(wind_time*0.73+phase*1.7);
	VERTEX.xz+=normalize(wind_direction)*0.025*wind_strength*clamp(UV.x,0.0,1.0)*wave;
	if (leaf_flutter) {
		float tip=clamp(1.0-UV.y,0.0,1.0);
		VERTEX+=NORMAL*0.004*wind_strength*tip*tip*sin(wind_time*4.2+phase*2.3);
	}
}
void fragment() {
	ALBEDO=base_color.rgb;
	ROUGHNESS=roughness_value;
	SPECULAR=specular_value;
}
