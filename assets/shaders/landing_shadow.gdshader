shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 tint_color : source_color = vec4(0.30, 0.90, 0.48, 0.78);
uniform float pulse_amount : hint_range(0.0, 0.25) = 0.06;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float pulse = 1.0 + sin(TIME * 5.0) * pulse_amount;
	float disc = 1.0 - smoothstep(0.35 * pulse, 0.95, r);
	float ring = smoothstep(0.68, 0.80, r) * (1.0 - smoothstep(0.84, 0.96, r));
	ALBEDO = mix(tint_color.rgb * 0.75, tint_color.rgb * 1.25, ring);
	ALPHA = clamp(disc * 0.55 + ring * 0.85, 0.0, 1.0) * tint_color.a;
}
