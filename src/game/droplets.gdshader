shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 extent;
uniform float seconds;
uniform vec3 disturbance;
varying float opacity;

void vertex() {
	float age = seconds - (INSTANCE_CUSTOM.x + INSTANCE_CUSTOM.y);
	float t = age / INSTANCE_CUSTOM.z;
	opacity = 0.0;
	if (t < 0.0 || t >= 1.0) {
		// Collapse inactive quads to avoid shading the empty part of the pool.
		VERTEX = vec2(0.0);
	} else {
		vec2 pos = MODEL_MATRIX[3].xy / length(MODEL_MATRIX[0].xy) - 0.5 * extent;
		vec2 d = (pos - disturbance.xy) / 145.0;
		float strength = exp(-dot(d, d)) * disturbance.z;
		vec2 wind = vec2(sin(pos.y * 0.019 + seconds * 0.4), cos(pos.x * 0.015));
		float seed = INSTANCE_CUSTOM.z * 137.0;
		vec2 diffusion = vec2(sin(seed), cos(seed)) * sqrt(t) * (1.0 + 5.0 * fract(seed));
		VERTEX *= (5.0 + 6.0 * fract(seed * 0.33)) * (0.65 + 2.6 * t);
		VERTEX += wind * age * 3.0 + diffusion + strength * 55.0 * (d + vec2(-d.y, d.x));
		// Let tracks pass under controls and prose without competing with the ink.
		float quiet = max(smoothstep(156.0, 326.0, abs(pos.y)), smoothstep(330.0, 490.0, -pos.x));
		opacity = (1.0 - 0.62 * quiet) * INSTANCE_CUSTOM.w * smoothstep(0.0, 0.07, age) * (1.0 - t) * (1.0 - t);
	}
}

void fragment() {
	vec2 r = UV * 2.0 - 1.0;
	float radius = dot(r, r);
	float intensity = exp(-radius * 14.0) + 0.16 * exp(-radius * 3.5);
	COLOR = vec4(vec3(0.82, 0.91, 1.0), opacity * intensity);
}
