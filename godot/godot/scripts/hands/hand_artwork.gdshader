shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, shadows_disabled, cull_disabled;

uniform sampler2D artwork : source_color, filter_linear, repeat_disable;
uniform sampler2D fatigue_art : source_color, filter_linear, repeat_disable;
uniform bool fatigue_active = false;
uniform bool mirrored = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform float defocus : hint_range(0.0, 1.0) = 0.0;

vec4 premultiply(vec4 sample_color) {
	return vec4(sample_color.rgb * sample_color.a, sample_color.a);
}

vec4 sample_hand(vec2 uv) {
	vec4 color = texture(artwork, uv);
	if (fatigue_active) {
		// The supplied drawings share a Full HD transparent canvas. Crop the
		// same region in every frame so the marks stay attached to the hand.
		vec4 marks = texture(fatigue_art, vec2(0.265, 0.265) + uv * vec2(0.53, 0.56));
		color.rgb = mix(color.rgb, marks.rgb, marks.a);
	}
	return color;
}

void fragment() {
	vec2 uv = vec2(mirrored ? 1.0 - UV.x : UV.x, UV.y);
	vec4 color = sample_hand(uv);
	if (defocus > 0.01) {
		vec2 spread = vec2(defocus * 0.021);
		vec4 soft = premultiply(color) * 0.24;
		soft += premultiply(sample_hand(uv + vec2(spread.x, 0.0))) * 0.14;
		soft += premultiply(sample_hand(uv - vec2(spread.x, 0.0))) * 0.14;
		soft += premultiply(sample_hand(uv + vec2(0.0, spread.y))) * 0.14;
		soft += premultiply(sample_hand(uv - vec2(0.0, spread.y))) * 0.14;
		soft += premultiply(sample_hand(uv + spread)) * 0.10;
		soft += premultiply(sample_hand(uv - spread)) * 0.10;
		// Keep the original coverage so blurring never fades the solid hand.
		color = vec4(soft.rgb / max(soft.a, 0.0001), max(color.a, soft.a));
	}
	ALBEDO = color.rgb * tint.rgb;
	ALPHA = color.a * tint.a;
}
