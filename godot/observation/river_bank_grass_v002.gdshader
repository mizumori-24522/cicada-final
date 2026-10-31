shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;
uniform float wind_time=0.0;
uniform float wind_strength=.5;
uniform vec2 wind_direction=vec2(.92,.39);
varying vec3 blade_color;
void vertex() {
	float weight=COLOR.g*COLOR.g;
	float phase=COLOR.b*TAU+dot(VERTEX.xz,vec2(.45,.32));
	float wave=sin(wind_time*1.8+phase)*.65+sin(wind_time*.73+phase*1.7)*.35;
	vec2 direction=wind_direction/max(length(wind_direction),.001);
	VERTEX.xz+=direction*weight*wind_strength*(.040+.045*wave);
	blade_color=mix(vec3(.095,.19,.029),vec3(.245,.31,.075),COLOR.r);
}
void fragment() {
	ALBEDO=blade_color;
	ROUGHNESS=.95;
}
