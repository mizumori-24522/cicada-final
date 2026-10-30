shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.115,0.035,0.016,1.0);
uniform float roughness_value = 0.58;
uniform float pattern_strength = 1.0;
varying vec3 wing_point;
float hash(vec3 p) { return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453); }
float noise3(vec3 p) {
	vec3 i=floor(p); vec3 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() { wing_point=VERTEX; }
void fragment() {
	// 写真を使わず、局所座標の大小2つの模様を重ねる。翅脈は別surfaceのまま。
	float broad=noise3(wing_point*750.0);
	float fine=noise3(wing_point*2100.0+vec3(4,2,7));
	float pale=smoothstep(0.55,0.79,broad*0.8+fine*0.2);
	vec3 cream=vec3(0.40,0.255,0.115);
	vec3 brown=base_color.rgb*mix(0.82,1.16,fine);
	ALBEDO=mix(base_color.rgb,mix(brown,cream,pale*0.72),pattern_strength);
	ROUGHNESS=roughness_value;
}
