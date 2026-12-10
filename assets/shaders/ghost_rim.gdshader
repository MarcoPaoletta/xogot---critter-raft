shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded;

uniform vec4 rim_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform float rim_power : hint_range(0.5, 6.0) = 2.2;
uniform float rim_intensity : hint_range(0.0, 2.0) = 0.85;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = rim_color.rgb;
	ALPHA = fresnel * rim_intensity;
}
