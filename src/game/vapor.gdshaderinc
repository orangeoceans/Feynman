// Two overlapping sheets continuously supply fresh vapor to the chamber.
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform vec2 extent;
uniform float seconds;

vec2 flow(vec2 p) {
	return vec2(texture(vapor, p).r, texture(vapor, p + vec2(0.41, 0.73)).r) - 0.5;
}

float ambient(vec2 uv) {
	vec2 p = (uv - 0.5) * extent / 1410.0;
	vec2 drift = seconds * vec2(0.007, -0.003);
	vec2 wind = flow(p * 0.69 + drift * 0.55);
	vec2 q = p + 0.21 * wind;
	vec2 eddy = flow(q * 1.75 - drift * 0.8);
	q += eddy * 0.057;
	float cloud = texture(vapor, q - drift, 1.1).r;
	float wisps = texture(vapor, q * 2.1 + drift + wind * 0.17, 0.6).r;
	float veil = texture(vapor, p * 0.86 + eddy * 0.08 + drift + 0.38, 2.0).r;
	float density = smoothstep(0.33, 0.89, cloud * 0.65 + wisps * 0.35);
	float strands = texture(vapor, q * 4.4 + eddy * 0.48 + wind - drift * 1.5).r;
	return density * density * (0.52 + strands) + 0.28 * smoothstep(0.35, 0.81, veil);
}
