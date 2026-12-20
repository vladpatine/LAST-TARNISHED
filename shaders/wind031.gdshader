shader_type canvas_item;
uniform float sway = 1.0;
void vertex() {
	vec2 world = MODEL_MATRIX[3].xy;
	float gust = sin(TIME*1.72 + world.x*0.016 + world.y*0.007) + 0.36*sin(TIME*3.8 + world.x*0.043);
	float tip = clamp(0.5 - VERTEX.y * TEXTURE_PIXEL_SIZE.y,0.0,1.0);
	VERTEX.x += gust*sway*tip*tip*3.8;
}
