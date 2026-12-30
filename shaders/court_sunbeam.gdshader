shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.88, 0.62, 0.14);
uniform float speed : hint_range(0.0, 2.0) = 0.22;

void fragment() {
	// Soft radial fade across beam width (UV.x) and vertical dissipation (UV.y)
	float edge_x = sin(UV.x * 3.14159265);
	edge_x = pow(max(edge_x, 0.0), 1.8);
	float fade_top = smoothstep(0.0, 0.18, UV.y);
	float fade_bot = smoothstep(1.0, 0.25, UV.y);

	// Subtle animated sunlight streaks & dust shimmer
	float streak = 0.72 + 0.28 * sin(UV.x * 16.0 + TIME * speed * 1.4) * cos(UV.y * 5.0 - TIME * speed);
	// View-angle grazing fade so planes never look flat edge-on
	float fresnel = pow(abs(dot(NORMAL, VIEW)), 0.75);

	float alpha = beam_color.a * edge_x * fade_top * fade_bot * streak * fresnel;
	ALBEDO = beam_color.rgb;
	ALPHA = clamp(alpha, 0.0, 0.35);
}
