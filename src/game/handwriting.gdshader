shader_type canvas_item;

uniform bool alternate = false;

void vertex() {
	if (alternate) {
		vec2 at = VERTEX;
		VERTEX += vec2(sin(at.x * 0.13 + at.y * 0.28) * 0.45,
				sin(at.x * 0.11 - at.y * 0.16) * 0.65);
	}
}
