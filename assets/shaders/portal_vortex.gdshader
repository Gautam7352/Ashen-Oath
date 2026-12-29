shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 color_inner : source_color = vec4(0.45, 0.85, 1.0, 0.95);
uniform vec4 color_outer : source_color = vec4(0.55, 0.25, 0.95, 0.85);
uniform float swirl_speed : hint_range(0.1, 4.0) = 1.6;

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float angle = atan(uv.y, uv.x);
	float spiral = sin(angle * 4.0 - r * 9.0 + TIME * swirl_speed * 2.4) * 0.5 + 0.5;
	float ring = smoothstep(1.0, 0.45, r) * smoothstep(0.05, 0.30, r);
	float core = smoothstep(0.42, 0.0, r) * (0.75 + 0.25 * sin(TIME * 4.0));
	vec3 col = mix(color_outer.rgb, color_inner.rgb, clamp(spiral * 0.7 + core, 0.0, 1.0));
	ALBEDO = col * (1.25 + core * 0.9);
	ALPHA = clamp((ring * (0.35 + 0.65 * spiral) + core * 0.85), 0.0, 0.95);
}
