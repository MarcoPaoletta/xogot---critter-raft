shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 foam_color : source_color = vec4(0.95, 0.99, 1.0, 0.85);
uniform float pulse_speed : hint_range(0.5, 6.0) = 2.4;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// Rounded box SDF matching raft 3.2 x 2.4 aspect
	vec2 q = abs(p) - vec2(0.58, 0.52);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float angle = atan(p.y, p.x);
	float wobble = sin(angle * 7.0 + TIME * pulse_speed) * 0.035 + cos(angle * 11.0 - TIME * pulse_speed * 1.3) * 0.02;
	float ring = smoothstep(0.02, 0.10, d + wobble) * (1.0 - smoothstep(0.24, 0.38, d + wobble));
	ALBEDO = foam_color.rgb;
	ALPHA = ring * foam_color.a;
}
