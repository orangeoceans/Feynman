shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 pixel;
uniform bool disperse;
varying float strength;

void vertex() {
	// Preserve the dose beyond the center texel, where fragment COLOR.a
	// already includes the mask's alpha.
	strength = COLOR.a;
}

// The mask contains the ordinary, composited diagram. White and colored
// strokes all leave mist. Dark cutouts at crossings and hollow markers do not.
float ink_at(vec4 ink) {
	float light = max(ink.r, max(ink.g, ink.b));
	return max(0.0, (light - 0.17 * ink.a) / 0.83);
}

void fragment() {
	vec2 spread = pixel * 2.8;
	vec2 diagonal = vec2(spread.x, -spread.y);
	float coverage = 0.28 * ink_at(texture(TEXTURE, UV))
		+ 0.18 * (ink_at(texture(TEXTURE, UV + spread)) + ink_at(texture(TEXTURE, UV - spread))
			+ ink_at(texture(TEXTURE, UV + diagonal)) + ink_at(texture(TEXTURE, UV - diagonal)));
	if (disperse) {
		// Distribute samples over the disk and taper the outer rings to zero.
		// Rotate the spiral per texel to avoid repeated outlines.
		float angle = TAU * fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
		vec2 direction = vec2(cos(angle), sin(angle));
		float cloud = 0.0;
		for (int i = 0; i < 24; i++) {
			float area = (float(i) + 0.5) / 24.0;
			vec2 offset = direction * pixel * (45.0 * sqrt(area));
			float falloff = 1.0 - area;
			cloud += ink_at(texture(TEXTURE, UV + offset)) * falloff * falloff;
			direction = mat2(vec2(-0.73737, 0.67549), vec2(-0.67549, -0.73737)) * direction;
		}
		coverage = 1.0 - (1.0 - 0.72 * coverage) * exp(-cloud * (9.0 / 24.0));
	}
	// Share the lettering's density and single-step upward impulse.
	COLOR = vec4(1.0, 1.0, 0.0, coverage * strength);
}
