shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform float flow_time=0.0;
uniform float flow_speed=0.22;
varying vec2 flow_uv;
varying float ripple;
void vertex() {
	flow_uv=UV;
	float phase=UV.y*6.0-flow_time*flow_speed*6.0+UV.x*4.0;
	float second=UV.y*12.0-flow_time*flow_speed*8.0-UV.x*9.0;
	ripple=sin(phase)*0.65+sin(second)*0.35;
	VERTEX.y+=ripple*0.004*sin(UV.x*3.14159265);
	NORMAL=normalize(vec3(-0.04*cos(second),1.0,-0.035*cos(phase)));
}
void fragment() {
	float edge=abs(flow_uv.x-0.5)*2.0;
	float phase=flow_uv.y-flow_time*flow_speed;
	float threads=pow(max(0.0,sin(phase*10.0+sin(flow_uv.x*19.0)*1.8)),22.0);
	threads*=0.5+0.5*sin(flow_uv.x*51.0+phase*2.1);
	vec3 deep=vec3(0.035,0.14,0.125);
	vec3 shallow=vec3(0.13,0.245,0.17);
	ALBEDO=mix(deep,shallow,smoothstep(0.35,1.0,edge))+vec3(0.24,0.29,0.25)*threads*0.24;
	ROUGHNESS=0.24;
	SPECULAR=0.65;
	ALPHA=mix(0.72,0.35,smoothstep(0.74,1.0,edge));
}
