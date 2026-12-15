// All layers sample independently moving windows of one seamless texture.
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform vec2 extent;
uniform float vapor_time;

vec2 flow(vec2 p) {
	return vec2(texture(vapor, p).r, texture(vapor, p + vec2(0.41, 0.73)).r) - 0.5;
}

float ambient(vec2 uv) {
	vec2 p = (uv - 0.5) * extent / 1410.0;
	// Move both distortion fields across the clouds, so the same patch
	// stretches and folds differently as it travels through the chamber.
	vec2 wind = flow(p * 0.69 + vapor_time * vec2(0.0047, 0.0083));
	vec2 q = p + 0.21 * wind;
	vec2 eddy = flow(q * 1.75 + vapor_time * vec2(-0.0153, 0.0061));
	q += eddy * 0.057;
	float cloud = texture(vapor, q + vapor_time * vec2(-0.0137, 0.0049), 1.1).r;
	float wisps = texture(vapor, q * 2.1 + wind * 0.17 + vapor_time * vec2(0.0091, -0.0173), 0.6).r;
	float veil = texture(vapor, p * 0.86 + eddy * 0.08 + 0.38 + vapor_time * vec2(0.0089, 0.0057), 2.0).r;
	float density = smoothstep(0.33, 0.89, cloud * 0.65 + wisps * 0.35);
	float strands = texture(vapor, q * 4.4 + eddy * 0.48 + wind + vapor_time * vec2(-0.031, -0.014)).r;
	return density * density * (0.52 + strands) + 0.28 * smoothstep(0.35, 0.81, veil);
}
