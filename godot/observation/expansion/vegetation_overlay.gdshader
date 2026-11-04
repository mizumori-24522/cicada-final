shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, cull_disabled;
uniform vec4 multiplier : source_color = vec4(1.0);
void fragment() { ALBEDO = multiplier.rgb; ALPHA = 1.0; }
