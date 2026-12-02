shader_type canvas_item;

uniform vec4 blade_color : source_color = vec4(0.0, 0.65, 1.0, 1.0);
uniform float curve_dir = -1.0; // -1.0 = left stack ')', 1.0 = right stack '('
uniform float curve_amount = 0.44;
uniform float active_glow = 0.0;

void fragment() {
	vec2 uv = UV;
	float y_centered = (uv.y - 0.5) * 2.0;

	// Sweeping parabolic lens arc across the full blade canvas
	float center_x = 0.5 + ((1.0 - y_centered * y_centered) - 0.38) * (-curve_dir) * curve_amount;
	float half_w = 0.18 + active_glow * 0.025;
	float d = (uv.x - center_x) / half_w; // -1.0 = left edge, 0.0 = spine, +1.0 = right edge

	float mask = smoothstep(-1.04, -0.92, d) * smoothstep(1.04, 0.92, d);
	if (mask <= 0.001) {
		discard;
	}

	// Cylindrical glossy 3D glass shading
	float cyl = cos(clamp(d, -1.0, 1.0) * 1.35);
	vec3 col = blade_color.rgb * (0.28 + cyl * 0.78);

	// Flowing colored light bands inside the blade
	float band1 = exp(-abs(d - sin(uv.y * 4.5 + TIME * 0.7) * 0.42) * 5.0);
	float band2 = exp(-abs(d + cos(uv.y * 3.4 - TIME * 0.55) * 0.38) * 9.0);
	float top_sheen = pow(max(0.0, 1.0 - uv.y * 1.35), 2.0) * 0.36;

	col += mix(blade_color.rgb, vec3(1.0), 0.65) * (band1 * 0.42 + band2 * 0.38) * (0.8 + active_glow * 0.5);
	col += vec3(0.92, 0.98, 1.0) * top_sheen;

	// Crisp glowing glass rims
	float rim_l = exp(-abs(d + 0.92) * 14.0);
	float rim_r = exp(-abs(d - 0.92) * 14.0);
	float inner_rim = (curve_dir < 0.0) ? rim_r : rim_l;
	float outer_rim = (curve_dir < 0.0) ? rim_l : rim_r;

	col += vec3(0.88, 0.97, 1.0) * (outer_rim * 0.65 + inner_rim * (0.75 + active_glow * 0.85));

	float v_edge = smoothstep(0.0, 0.02, uv.y) * smoothstep(1.0, 0.98, uv.y);
	COLOR = vec4(col, mask * v_edge * (0.94 + active_glow * 0.06));
}
