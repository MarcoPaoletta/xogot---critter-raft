shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

uniform vec4 crest_foam : source_color = vec4(0.95, 0.99, 1.0, 0.92);
uniform vec4 wave_aqua : source_color = vec4(0.24, 0.78, 0.86, 0.72);

void vertex() {
	// Organic undulating wave crest curve so it looks like a real curling river wave (never a flat rectangle)
	float along = UV.x * 6.28318;
	VERTEX.y += sin(along * 2.0 + TIME * 4.5) * 0.08;
	VERTEX.z += sin(along + TIME * 3.0) * 0.14;
}

void fragment() {
	// Taper smoothly to 0 alpha at left/right ends and front/back skirts
	float edge_x = smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	float edge_y = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.82, 1.0, UV.y));
	float ripples = sin(UV.x * 26.0 + TIME * 5.5) * 0.5 + 0.5;
	float foam_band = smoothstep(0.32, 0.78, UV.y + ripples * 0.18);
	vec3 col = mix(wave_aqua.rgb, crest_foam.rgb, foam_band);
	float alpha = edge_x * edge_y * mix(wave_aqua.a, crest_foam.a, foam_band);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.92);
}
