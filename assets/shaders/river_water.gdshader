shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.373, 0.839, 0.824, 1.0); // #5FD6D2
uniform vec4 deep_color : source_color = vec4(0.165, 0.659, 0.722, 1.0);    // #2AA8B8
uniform vec4 foam_color : source_color = vec4(0.95, 0.99, 1.0, 1.0);
uniform float flow_speed : hint_range(0.0, 4.0) = 0.55;
uniform float foam_amount : hint_range(0.0, 1.5) = 0.35;
uniform float bank_foam_width : hint_range(0.01, 0.25) = 0.075;
uniform float uv_length_scale : hint_range(1.0, 200.0) = 42.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear;

varying vec2 v_river_uv;
varying vec3 v_world_pos;

void vertex() {
	v_river_uv = UV;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Subtle vertex ripple so surface feels alive without breaking raft contact
	float w = sin(v_world_pos.x * 0.9 + TIME * 2.1) * cos(v_world_pos.z * 0.7 - TIME * 1.7) * 0.025;
	VERTEX.y += w;
}

void fragment() {
	// Two scrolling samples of one cheap noise texture (GDD Section 14, zero depth/screen texture)
	vec2 uv_a = vec2(v_river_uv.x * 2.4, v_river_uv.y * uv_length_scale - TIME * flow_speed * 0.65);
	vec2 uv_b = vec2(v_river_uv.x * 3.8 + 0.37, v_river_uv.y * uv_length_scale * 1.35 - TIME * flow_speed * 0.95);
	float n1 = texture(noise_tex, uv_a).r;
	float n2 = texture(noise_tex, uv_b).r;
	float wave = (n1 + n2) * 0.5;

	// Shallow near banks (UV.x near 0 or 1), deep in center
	float edge_dist = min(v_river_uv.x, 1.0 - v_river_uv.x);
	float shallow_t = smoothstep(0.04, 0.36, edge_dist);
	vec3 water_col = mix(shallow_color.rgb, deep_color.rgb, shallow_t);

	// Stylized sun-kissed caustic bands
	float caustic = smoothstep(0.58, 0.78, wave);
	water_col = mix(water_col, shallow_color.rgb * 1.15, caustic * 0.32);

	// White foam bands along the banks + rapids streaks in center
	float bank_mask = 1.0 - smoothstep(bank_foam_width * 0.35, bank_foam_width + n1 * 0.045, edge_dist);
	float rapid_streaks = smoothstep(0.76 - foam_amount * 0.24, 0.86 - foam_amount * 0.16, wave) * foam_amount;
	float foam = clamp(bank_mask * 0.92 + rapid_streaks * 0.85, 0.0, 1.0);

	ALBEDO = mix(water_col, foam_color.rgb, foam);
	ROUGHNESS = mix(0.22, 0.55, foam);
	SPECULAR = mix(0.65, 0.15, foam);
}
