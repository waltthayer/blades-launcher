shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(0.0, 0.85, 1.0, 1.0);
uniform float curve_dir = -1.0;
uniform float curve_amount = 0.44;
uniform float active_glow = 0.0;

vec4 sample_safe(sampler2D tex, vec2 p) {
	if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) {
		return vec4(0.0);
	}
	return texture(tex, p);
}

void fragment() {
	vec2 uv = UV;
	float y_centered = (uv.y - 0.5) * 2.0;
	float arc = ((1.0 - y_centered * y_centered) - 0.38) * (-curve_dir) * curve_amount;
	vec2 suv = vec2(uv.x - arc, uv.y);

	vec4 core = sample_safe(TEXTURE, suv);

	// 8-tap radial bloom for neon blade text glow
	vec2 px = TEXTURE_PIXEL_SIZE * (2.6 + active_glow * 1.8);
	float halo = 0.0;
	halo += sample_safe(TEXTURE, suv + vec2(px.x, 0.0)).a;
	halo += sample_safe(TEXTURE, suv - vec2(px.x, 0.0)).a;
	halo += sample_safe(TEXTURE, suv + vec2(0.0, px.y)).a;
	halo += sample_safe(TEXTURE, suv - vec2(0.0, px.y)).a;
	halo += sample_safe(TEXTURE, suv + vec2(px.x, px.y) * 0.7).a;
	halo += sample_safe(TEXTURE, suv + vec2(-px.x, px.y) * 0.7).a;
	halo += sample_safe(TEXTURE, suv + vec2(px.x, -px.y) * 0.7).a;
	halo += sample_safe(TEXTURE, suv + vec2(-px.x, -px.y) * 0.7).a;
	halo /= 8.0;

	// Wide soft outer aura
	vec2 px2 = TEXTURE_PIXEL_SIZE * (6.0 + active_glow * 3.0);
	float aura = (
		sample_safe(TEXTURE, suv + vec2(px2.x, 0.0)).a +
		sample_safe(TEXTURE, suv - vec2(px2.x, 0.0)).a +
		sample_safe(TEXTURE, suv + vec2(0.0, px2.y)).a +
		sample_safe(TEXTURE, suv - vec2(0.0, px2.y)).a
	) * 0.25;

	float glow_strength = (halo * 1.15 + aura * 0.85) * (0.75 + active_glow * 0.85);
	vec3 neon = mix(glow_color.rgb, vec3(1.0), 0.22);
	vec3 out_rgb = neon * glow_strength + core.rgb * core.a * (1.15 + active_glow * 0.35);
	float out_a = clamp(core.a + glow_strength * 0.9, 0.0, 1.0);

	COLOR = vec4(out_rgb, out_a);
}
