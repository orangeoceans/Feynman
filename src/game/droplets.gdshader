shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 slice;

// Green stores progress along the track. Write each droplet just once.
void vertex() {
	if (COLOR.g < slice.x || COLOR.g >= slice.y) {
		VERTEX = vec2(0.0);
	}
}

// Deposit only into this step's density target. Future transport, decay
// and lighting are shared with the surrounding vapor.
void fragment() {
	vec2 r = UV * 2.0 - 1.0;
	COLOR = vec4(1.0, 0.0, 0.0, COLOR.a * exp(-4.0 * dot(r, r)));
}
