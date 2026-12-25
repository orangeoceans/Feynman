shader_type canvas_item;
render_mode unshaded;

#include "res://src/game/vapor.gdshaderinc"
#include "res://src/game/fields.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
uniform bool static_mist = true;
uniform float ambient_scale = 1.0;

void fragment() {
	vec2 pos = (UV - 0.5) * extent;
	float density = static_mist ? ambient(UV) * ambient_scale : density_at(texture(field, UV));
	// Leave quieter air behind the main drawing and its equation.
	float distance_from_board = length((pos - vec2(220.0, -20.0)) / vec2(640.0, 415.0));
	density *= mix(0.42, 1.0, smoothstep(0.2, 1.25, distance_from_board));
	density *= 1.0 - 0.66 * smoothstep(175.0, 365.0, abs(pos.y));
	vec3 hash = fract(FRAGCOORD.xyx * 0.1031);
	hash += dot(hash, hash.yzx + 33.33);
	float grain = fract((hash.x + hash.y) * hash.z) - 0.5;
	vec3 base = vec3(0.089, 0.114, 0.106);
	vec3 light = vec3(0.156, 0.185, 0.167);
	COLOR = vec4(base + light * density + grain * (0.014 + 0.085 * density), 1.0);
}
