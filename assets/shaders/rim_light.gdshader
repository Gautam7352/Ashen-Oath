shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never;

uniform vec4 rim_color : source_color = vec4(0.95, 0.78, 0.35, 0.55);
uniform float rim_power : hint_range(0.5, 6.0) = 2.8;
uniform float intensity : hint_range(0.0, 3.0) = 0.75;

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = rim_color.rgb * intensity;
	ALPHA = fres * rim_color.a;
}
