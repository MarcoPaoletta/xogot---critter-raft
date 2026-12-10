shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 ring_color : source_color = vec4(0.68, 0.94, 1.0, 0.92);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float pulse = 0.04 * sin(TIME * 4.5);
	float ring = smoothstep(0.66 + pulse, 0.78 + pulse, r) * (1.0 - smoothstep(0.84 + pulse, 0.96 + pulse, r));
	float glow = (1.0 - smoothstep(0.45, 1.0, r)) * 0.22;
	ALBEDO = ring_color.rgb;
	ALPHA = clamp(ring + glow, 0.0, 1.0) * ring_color.a;
}
