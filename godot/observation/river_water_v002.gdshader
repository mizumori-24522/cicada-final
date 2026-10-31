shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform float flow_time=0.0;
uniform float flow_speed=.16;
varying vec2 flow_uv;
varying float depth_fraction;
void vertex() {
	flow_uv=UV;
	// 実際の川床へのレイから得た水深（0〜50cm）を色と透明度へ渡す。
	depth_fraction=clamp(COLOR.r,0.0,1.0);
	float phase=UV.y*5.0-flow_time*flow_speed*5.0+UV.x*3.0;
	float second=UV.y*9.0-flow_time*flow_speed*7.0-UV.x*7.0;
	VERTEX.y+=(sin(phase)*.65+sin(second)*.35)*.002*sin(UV.x*3.14159265);
	NORMAL=normalize(vec3(-.018*cos(second),1.0,-.016*cos(phase)));
}
void fragment() {
	float phase=flow_uv.y-flow_time*flow_speed;
	float threads=pow(max(0.0,sin(phase*8.0+sin(flow_uv.x*15.0)*1.2)),20.0);
	threads*=smoothstep(.0,.17,flow_uv.x)*(1.0-smoothstep(.83,1.0,flow_uv.x));
	float depth=smoothstep(.05,.85,depth_fraction);
	vec3 shallow=vec3(.10,.30,.28);
	vec3 deep=vec3(.025,.13,.18);
	ALBEDO=mix(shallow,deep,depth)+vec3(.055,.075,.075)*threads;
	ROUGHNESS=.27;
	SPECULAR=.50;
	ALPHA=mix(.40,.72,depth);
}
