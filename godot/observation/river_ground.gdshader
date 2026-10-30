shader_type spatial;
uniform sampler2D meadow_color : source_color, repeat_disable;
varying vec3 world_point;
float center(float z) { return 12.8+1.1*sin(z*0.17+0.5)+0.25*sin(z*0.47); }
float width(float z) { return 0.95+0.13*sin(z*0.23+0.4); }
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	float d=abs(world_point.x-center(world_point.z));
	float w=width(world_point.z);
	float bank=1.0-smoothstep(w+0.4,w+1.45,d);
	float grain=noise2(world_point.xz*17.0);
	float broad=noise2(world_point.xz*2.5);
	vec3 sand=vec3(0.27,0.23,0.155)*(0.91+0.14*broad+0.04*grain);
	float wet=1.0-smoothstep(w-0.2,w+0.55,d);
	sand*=mix(1.0,0.66,wet);
	ALBEDO=mix(texture(meadow_color,UV).rgb,sand,bank);
	ROUGHNESS=mix(0.96,0.78,wet*bank);
	SPECULAR=0.2;
}
