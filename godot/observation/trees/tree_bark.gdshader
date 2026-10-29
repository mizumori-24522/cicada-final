shader_type spatial;
render_mode cull_back;
uniform sampler2D bark_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool relief_enabled = true;
uniform vec3 bark_origin = vec3(0.0);
varying vec3 bark_position;
varying vec3 bark_world_normal;
void vertex() {
	bark_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz - bark_origin;
	bark_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 p = bark_position;
	vec3 n = normalize(bark_world_normal);
	vec3 w = pow(abs(n),vec3(4.0)); w /= max(w.x+w.y+w.z,0.0001);
	vec2 ux = vec2(p.z/0.4,p.y/0.8);
	vec2 uy = vec2(p.x/0.4,p.z/0.8);
	vec2 uz = vec2(p.x/0.4,p.y/0.8);
	vec3 color = texture(bark_color,ux).rgb*w.x + texture(bark_color,uy).rgb*w.y + texture(bark_color,uz).rgb*w.z;
	float macro = 0.84 + 0.11*sin(p.x*1.7-p.z*0.9+p.y*0.7)*sin(-p.z*2.1-p.y*0.51);
	ALBEDO = color*macro;
	ROUGHNESS = 0.94; SPECULAR = 0.22;
	if (relief_enabled) {
		vec3 nx = texture(bark_normal,ux).xyz*2.0-1.0;
		vec3 ny = texture(bark_normal,uy).xyz*2.0-1.0;
		vec3 nz = texture(bark_normal,uz).xyz*2.0-1.0;
		vec3 perturb = vec3(0.0,nx.y,nx.x)*w.x + vec3(ny.x,0.0,ny.y)*w.y + vec3(nz.x,nz.y,0.0)*w.z;
		// 3方向の微小な勾配を元の面へ投影。根・枝でも元の面法線を保つ。
		perturb -= n*dot(n,perturb);
		NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(n+0.65*perturb));
	}
}
