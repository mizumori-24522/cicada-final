shader_type spatial;
uniform sampler2D meadow_color : source_color, repeat_disable;
varying vec3 world_point;
varying vec2 bank_masks;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	// Rは岸の色、Gは湿り。造形で計算した値を使い数式の二重管理を避ける。
	bank_masks=COLOR.rg;
}
void fragment() {
	float grain=noise2(world_point.xz*18.0);
	float patch=noise2(world_point.xz*1.8);
	float bank=clamp(bank_masks.r,0.0,1.0);
	float wet=clamp(bank_masks.g,0.0,1.0);
	vec3 sand=mix(vec3(.23,.205,.135),vec3(.30,.265,.18),patch)*(.94+.10*grain);
	sand*=mix(1.0,.67,wet);
	ALBEDO=mix(texture(meadow_color,UV).rgb,sand,bank);
	ROUGHNESS=mix(.96,.82,wet*bank);
	SPECULAR=.18;
}
