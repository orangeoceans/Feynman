shader_type canvas_item;

void vertex() {
	// Boost the tint before sampling the sprite so translucent edges stay soft.
	float peak = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb = mix(vec3(peak), COLOR.rgb, 1.20) * max(1.0, COLOR.a);
	COLOR.a = min(1.0, COLOR.a);
}
