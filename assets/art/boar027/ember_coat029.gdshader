shader_type canvas_item;

void fragment() {
	vec4 c = COLOR;
	float gray = dot(c.rgb, vec3(0.25, 0.65, 0.1));
	float edge = smoothstep(0.38, 0.9, max(c.r, max(c.g,c.b)));
	vec3 oxblood = vec3(gray*1.34+0.029, gray*0.57, gray*0.56);
	oxblood = mix(oxblood,c.rgb,0.22+edge*0.56);
	COLOR = vec4(oxblood, c.a);
}
