shader_type canvas_item;
render_mode unshaded;

uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform vec2 extent;
uniform float seconds;
uniform vec3 disturbance;

// Displace two overlapping sheets of vapor by currents at several scales.
vec2 flow(vec2 p) {
	return vec2(texture(vapor, p).r, texture(vapor, p + vec2(0.41, 0.73)).r) - 0.5;
}

void fragment() {
	vec2 pos = (UV - 0.5) * extent;
	vec2 d = (pos - disturbance.xy) / 145.0;
	float strength = exp(-dot(d, d)) * disturbance.z;
	vec2 p = (pos - 65.0 * strength * (d + vec2(-d.y, d.x))) / 1410.0;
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
	density = density * density * (0.52 + strands) + 0.28 * smoothstep(0.35, 0.81, veil);
	// Leave quieter air behind the main drawing and its equation.
	float field = length((pos - vec2(220.0, -20.0)) / vec2(640.0, 415.0));
	density *= mix(0.42, 1.0, smoothstep(0.2, 1.25, field));
	density *= 1.0 - 0.55 * strength;
	density *= 1.0 - 0.66 * smoothstep(175.0, 365.0, abs(pos.y));
	vec3 hash = fract(FRAGCOORD.xyx * 0.1031);
	hash += dot(hash, hash.yzx + 33.33);
	float grain = fract((hash.x + hash.y) * hash.z) - 0.5;
	vec3 base = vec3(0.090, 0.108, 0.133);
	vec3 light = vec3(0.155, 0.182, 0.215);
	COLOR = vec4(base + light * density + grain * (0.014 + 0.085 * density), 1.0);
}
