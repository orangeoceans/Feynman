shader_type canvas_item;
render_mode unshaded;

// UV is distance along the curve and signed distance across it in board units.
uniform vec4 dimensions; // length, inset, pitch, reach
uniform float weight;
uniform vec3 first_badge;
uniform vec3 second_badge;
uniform vec4 first_color : source_color;
uniform vec4 second_color : source_color;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float frame; // -1 for clean ink
uniform float phase;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float badge_gap(vec3 badge) {
	vec2 offset = abs(point - badge.xy);
	return offset.x + offset.y - badge.z;
}

void fragment() {
	float side = UV.y < 0.0 ? -1.0 : 1.0;
	float pitch = dimensions.z;
	float reach = dimensions.w;
	float slope = 0.76;
	float origin = dimensions.y - side * phase * pitch;
	float start = origin + pitch * floor((UV.x - slope * UV.y - origin) / pitch + 0.5);
	float margin = min(start, dimensions.x - start) - dimensions.y;
	float fade = smoothstep(-0.5 * pitch, 0.0, margin);
	vec2 axis = normalize(vec2(slope, 1.0)) * side;
	vec2 local = vec2(UV.x - start, UV.y);
	float along = dot(local, axis);
	float across = dot(local, vec2(axis.y, -axis.x));
	float tip = reach * length(vec2(slope, 1.0));
	float radius = length(vec2(max(along - tip, 0.0), across));
	// Measure a pixel before the repeating pattern introduces discontinuities.
	float pixel = max(0.01, length(vec2(dFdx(UV.y), dFdy(UV.y))));
	float edge = frame < 0.0 ? 0.88 * pixel : max(0.01, fwidth(radius) * 0.5);
	float alpha = 1.0 - smoothstep(weight * 0.5 - edge, weight * 0.5 + edge, radius);
	if (frame >= 0.0) {
		// The same slash in sketch.png as the one-shot replay and thumbnail renderer.
		vec2 stamp = vec2(frame * 256.0 + 30.0 + 84.0 * along / tip, 126.0 + 36.0 * across / weight);
		alpha *= texture(atlas, stamp / vec2(512.0, 256.0)).a;
	}
	float gap = min(badge_gap(first_badge), badge_gap(second_badge));
	vec4 tint = side < 0.0 ? first_color : second_color;
	float clip = frame < 0.0 ? smoothstep(-pixel, pixel, gap) : step(0.0, gap);
	COLOR *= vec4(tint.rgb, tint.a * fade * alpha * clip);
}
