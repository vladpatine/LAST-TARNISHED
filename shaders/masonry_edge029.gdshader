shader_type canvas_item;

void fragment() {
	vec2 rim = min(UV, vec2(1.0) - UV);
	// A feather on legacy painted cutout crop edges, without blurring detail.
	float f = smoothstep(0.0, 0.033, rim.x) * smoothstep(0.0, 0.026, rim.y);
	COLOR.a *= f;
}
