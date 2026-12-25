shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://src/game/vapor.gdshaderinc"
#include "res://src/game/fields.gdshaderinc"

uniform sampler2D previous : filter_linear, repeat_disable;
uniform sampler2D velocity : filter_linear, repeat_disable;
uniform bool reset;
uniform float dt;
uniform float half_life;
uniform float ambient_scale = 1.0;

void fragment() {
	float density = ambient(UV) * ambient_scale;
	if (!reset) {
		// A fractional backtrace spreads the dye across adjacent texels.
		vec2 wind = velocity_at(texture(velocity, UV));
		vec2 origin = UV - wind * dt / extent;
		float carried = density_at(texture(previous, origin));
		density = mix(density, carried, exp2(-dt / half_life));
	}
	COLOR = pack_field(vec2(density / MAX_DENSITY, 0.0));
}
