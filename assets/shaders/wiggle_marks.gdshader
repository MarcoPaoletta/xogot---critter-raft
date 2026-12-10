shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 mark_color : source_color = vec4(1.0, 1.0, 1.0, 0.92);
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	// Camera-facing billboard
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Draw two cute parentheses arcs "((" on left and "))" on right
	float side = abs(p.x);
	float y = p.y;
	// Outer arc centered around side = 0.45
	float a1 = abs(length(vec2((side - 0.30) * 1.1, y * 0.95)) - 0.52);
	float a2 = abs(length(vec2((side - 0.14) * 1.1, y * 1.15)) - 0.42);
	float mask_x = smoothstep(0.48, 0.56, side);
	float mask_y = 1.0 - smoothstep(0.45, 0.72, abs(y));
	float arc1 = (1.0 - smoothstep(0.035, 0.075, a1)) * mask_x * mask_y;
	float arc2 = (1.0 - smoothstep(0.030, 0.068, a2)) * smoothstep(0.32, 0.40, side) * (1.0 - smoothstep(0.32, 0.56, abs(y)));
	float pulse = 0.75 + 0.25 * sin(TIME * 14.0);
	ALBEDO = mark_color.rgb;
	ALPHA = clamp(arc1 + arc2, 0.0, 1.0) * mark_color.a * intensity * pulse;
}
