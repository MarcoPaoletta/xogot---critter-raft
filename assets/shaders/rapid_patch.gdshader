shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 foam_color : source_color = vec4(0.94, 0.99, 1.0, 0.88);
uniform vec4 swirl_aqua : source_color = vec4(0.42, 0.88, 0.94, 0.55);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float swirl = sin(r * 14.0 - TIME * 6.5 + ang * 3.0) * 0.5 + 0.5;
	float outer = 1.0 - smoothstep(0.55, 0.96, r + (swirl - 0.5) * 0.16);
	float ring = smoothstep(0.18, 0.52, r) * outer;
	vec3 col = mix(swirl_aqua.rgb, foam_color.rgb, smoothstep(0.35, 0.78, swirl));
	ALBEDO = col;
	ALPHA = clamp((ring * 0.85 + outer * swirl * 0.35), 0.0, 0.85);
}
