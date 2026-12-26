shader_type canvas_item;
render_mode unshaded;

// All strokes see the same paper. A second stroke replaces the first at a
// crossing instead of applying the depth and replay opacity a second time.
uniform sampler2D paper : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 start;
uniform vec2 axis;
uniform vec2 opacity;
uniform float fade = 1.0;
varying float strength;

void vertex() {
	float t = clamp(dot(VERTEX - start, axis), 0., 1.);
	strength = mix(opacity.x, opacity.y, t) * fade;
}

void fragment() {
	COLOR.rgb = mix(textureLod(paper, SCREEN_UV, 0.0).rgb, COLOR.rgb, strength);
}
