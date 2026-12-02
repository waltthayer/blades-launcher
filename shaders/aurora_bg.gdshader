shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.02, 0.14, 0.08, 1.0);
uniform vec4 accent_color : source_color = vec4(0.10, 0.90, 0.42, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.00, 0.72, 1.00, 1.0);
uniform float time_scale = 0.38;

float band_curve(float x, float freq, float spd, float phase, float amp, float slope, float y0) {
	return y0 + slope * (x - 0.5)
		+ sin(x * freq + TIME * spd + phase) * amp
		+ cos(x * (freq * 0.52) - TIME * (spd * 0.6) + phase * 1.4) * (amp * 0.55);
}

void fragment() {
	vec2 uv = UV;
	float vig = 1.0 - length((uv - vec2(0.5, 0.48)) * vec2(0.95, 1.25));
	vec3 col = mix(vec3(0.01, 0.02, 0.02), base_color.rgb * 1.35, clamp(vig, 0.0, 1.0));

	// Flowing multi-ribbon glowing bands + crisp luminous filament lines
	for (int i = 0; i < 6; i++) {
		float fi = float(i);
		float y_c = band_curve(
			uv.x,
			2.4 + fi * 0.55,
			0.45 + fi * 0.11,
			fi * 1.35,
			0.13 + mod(fi, 2.0) * 0.05,
			(fi - 2.5) * -0.14,
			0.34 + fi * 0.075
		);
		float dist = abs(uv.y - y_c);
		float soft_band = exp(-dist * (7.5 + fi * 1.5));
		float sharp_line = exp(-dist * (95.0 + fi * 20.0));

		vec3 ribbon_col = mix(accent_color.rgb, secondary_color.rgb, fi / 5.0);
		vec3 core_col = mix(ribbon_col, vec3(0.92, 1.0, 0.98), 0.7);

		col += ribbon_col * soft_band * 0.36;
		col += core_col * sharp_line * 0.55;
	}

	// Diagonal Frutiger Aero light beam
	float beam = pow(max(0.0, 1.0 - abs((uv.x * 0.65 + uv.y * 0.7) - (0.64 + sin(TIME * 0.25) * 0.05)) * 2.1), 2.5);
	col += mix(accent_color.rgb, vec3(1.0), 0.35) * beam * 0.22;

	COLOR = vec4(col, 1.0);
}
