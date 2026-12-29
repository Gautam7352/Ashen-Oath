shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never;

uniform vec4 flash_color : source_color = vec4(1.0, 0.96, 0.90, 0.85);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = flash_color.rgb;
	ALPHA = flash_color.a * flash_amount;
}
