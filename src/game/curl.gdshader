shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;

// Bake a periodic perpendicular gradient once. Drift and scale it at runtime.
void fragment() {
	vec2 dx = vec2(SCREEN_PIXEL_SIZE.x, 0.0);
	vec2 dy = vec2(0.0, SCREEN_PIXEL_SIZE.y);
	float x = texture(vapor, UV + dx, 2.0).r - texture(vapor, UV - dx, 2.0).r;
	float y = texture(vapor, UV + dy, 2.0).r - texture(vapor, UV - dy, 2.0).r;
	COLOR = vec4(0.5 + vec2(y, -x) * 3.5, 0.0, 1.0);
}
