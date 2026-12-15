shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 spread;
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
	vec2 diagonal = vec2(spread.x, -spread.y);
	float coverage = 0.28 * ink_at(texture(TEXTURE, UV))
		+ 0.18 * (ink_at(texture(TEXTURE, UV + spread)) + ink_at(texture(TEXTURE, UV - spread))
			+ ink_at(texture(TEXTURE, UV + diagonal)) + ink_at(texture(TEXTURE, UV - diagonal)));
	// Share the lettering's density and single-step upward impulse.
	COLOR = vec4(1.0, 1.0, 0.0, coverage * strength);
}
