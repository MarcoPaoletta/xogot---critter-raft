shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 water_color : source_color = vec4(0.42, 0.88, 0.90, 0.95);
uniform vec4 foam_color : source_color = vec4(0.95, 0.99, 1.0, 1.0);
uniform float scroll_speed : hint_range(0.5, 6.0) = 2.4;

void fragment() {
	float v_flow = UV.y * 4.0 - TIME * scroll_speed;
	float streak = sin(UV.x * 22.0 + sin(v_flow * 2.0) * 1.4) * 0.5 + 0.5;
	float foam_top = smoothstep(0.18, 0.0, UV.y);
	float foam_bot = smoothstep(0.75, 1.0, UV.y);
	float streaks = smoothstep(0.58, 0.88, streak * (0.65 + 0.35 * sin(v_flow * 5.0)));
	float foam = clamp(foam_top + foam_bot + streaks * 0.65, 0.0, 1.0);
	ALBEDO = mix(water_color.rgb, foam_color.rgb, foam);
	ALPHA = mix(0.88, 0.98, foam);
}
