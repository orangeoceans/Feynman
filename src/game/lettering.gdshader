shader_type canvas_item;
render_mode unshaded, blend_add;

// Only a direct change between two atlas tiles has a previous alpha mask.
// Font draws and newly appearing tiles have already been filtered on the CPU.
uniform vec2 previous_offset;
varying vec2 stamp;

void vertex() {
	stamp = COLOR.ga;
}

void fragment() {
	float coverage = texture(TEXTURE, UV).a;
	if (stamp.x > 0.5) {
		coverage = max(0.0, coverage - texture(TEXTURE, UV + previous_offset).a);
	}
	// Red joins the mist. Green marks fresh lettering for just one velocity
	// update, since the density pass only carries red and its fraction in blue.
	COLOR = vec4(1.0, 1.0, 0.0, sqrt(coverage) * stamp.y);
}
