// The compatibility renderer uses RGBA8. Pair coarse and fractional channels
// to preserve slow motion and small density changes, even with bilinear reads.
vec4 pack_field(vec2 value) {
	vec2 scaled = 255.0 * clamp(value, vec2(0.0), vec2(1.0));
	return vec4(floor(scaled) / 255.0, fract(scaled));
}

vec2 unpack_field(vec4 encoded) {
	return encoded.rg + encoded.ba / 255.0;
}

// Velocity in logical pixels per second. Density uses one component of the
// same representation, with headroom to deposit bright tracks into red.
const float MAX_SPEED = 300.0;
vec2 velocity_at(vec4 encoded) {
	return (unpack_field(encoded) * 2.0 - 1.0) * MAX_SPEED;
}

const float MAX_DENSITY = 4.0;
float density_at(vec4 encoded) {
	return unpack_field(encoded).x * MAX_DENSITY;
}
