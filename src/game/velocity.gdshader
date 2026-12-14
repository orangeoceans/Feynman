shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://src/game/fields.gdshaderinc"

uniform sampler2D previous : filter_linear, repeat_disable;
uniform sampler2D curl : filter_linear, repeat_enable;
uniform bool reset;
uniform vec2 extent;
uniform float seconds;
uniform float dt;
uniform float drag;
uniform float forcing;
uniform float radius;
uniform vec2 pointer;
uniform vec2 impulse;
uniform float spin;

void fragment() {
	vec2 pos = (UV - 0.5) * extent;
	vec2 v = vec2(0.0);
	if (!reset) {
		vec2 wind = velocity_at(texture(previous, UV));
		v = velocity_at(texture(previous, UV - wind * dt / extent));
		vec2 p = pos / 1650.0;
		vec2 large = texture(curl, p + seconds * vec2(-0.009, 0.004)).rg - 0.5;
		vec2 small = texture(curl, p * 2.4 + seconds * vec2(0.006, 0.014)).rg - 0.5;
		v = v * exp(-drag * dt) + (large + small * 0.45) * forcing * dt;
	}

	// Curl of a moving dipole and a localized tap vortex. Apply each input once.
	vec2 d = (pos - pointer) / radius;
	vec2 tangent = vec2(-d.y, d.x);
	v += exp(-dot(d, d)) * (impulse + tangent * (spin - 2.0 * dot(tangent, impulse)));
	COLOR = pack_field(0.5 + 0.5 * v / MAX_SPEED);
}
