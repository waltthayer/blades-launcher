shader_type canvas_item;

uniform vec4 floor_tint : source_color = vec4(0.05, 0.22, 0.14, 1.0);

void fragment() {
	vec2 uv = UV;

	float persp = 1.0 + uv.y * 0.12;
	float rx = (uv.x - 0.5) / persp + 0.5;
	float ry = 1.0 - uv.y * 0.62;

	// Flowing light streaks on the glossy floor
	rx += sin(uv.y * 34.0 + TIME * 1.2) * 0.0014 * uv.y;

	vec4 refl = vec4(0.0);
	if (rx >= 0.0 && rx <= 1.0 && ry >= 0.0 && ry <= 1.0) {
		vec4 c1 = texture(TEXTURE, vec2(rx, ry));
		vec4 c2 = texture(TEXTURE, vec2(rx, clamp(ry - 0.005, 0.0, 1.0)));
		vec4 c3 = texture(TEXTURE, vec2(rx, clamp(ry + 0.005, 0.0, 1.0)));
		refl = (c1 * 0.6 + c2 * 0.2 + c3 * 0.2);
	}

	float fade = pow(1.0 - uv.y, 1.15) * 0.78;
	float horizon_glow = exp(-uv.y * 22.0) * 0.45;
	float streak = exp(-abs(sin(uv.x * 9.0 + uv.y * 4.0 + TIME * 0.4)) * 24.0) * 0.14 * (1.0 - uv.y);

	vec3 final_col = mix(floor_tint.rgb * 0.15, refl.rgb, fade);
	final_col += mix(floor_tint.rgb, vec3(0.88, 1.0, 0.96), 0.5) * (horizon_glow + streak);

	COLOR = vec4(final_col, 1.0);
}
