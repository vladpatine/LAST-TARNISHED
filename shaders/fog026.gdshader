shader_type canvas_item;
render_mode unshaded;
uniform sampler2D visited : filter_linear, repeat_disable;
uniform vec2 player_at;
uniform vec2 map_origin;
uniform vec2 map_size;
varying vec2 world_at;
void vertex() { world_at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 d = (world_at - player_at) * vec2(1.0, 1.08);
	float lace = sin(world_at.x * 0.021 + world_at.y * 0.018 + TIME*0.29) * 13.0
		+ cos(world_at.y * 0.025 - world_at.x * 0.008 - TIME*0.21) * 10.0;
	float edge = smoothstep(206.0, 355.0, length(d) + lace);
	float read_before = texture(visited,clamp((world_at-map_origin)/map_size,vec2(0.0),vec2(1.0))).r;
	float w = sin(world_at.y*.014 - world_at.x*.010 + TIME*.32) * sin(world_at.x*.018 + TIME*.21);
	float bank = sin(world_at.y*.038 + world_at.x*.008 + w*.9 - TIME*.52);
	vec3 ink = mix(vec3(.035,.045,.049),vec3(.14,.16,.161),clamp(.19+w*.18+bank*.10,0.0,1.0));
	float depth = mix(.97,.46,read_before);
	COLOR = vec4(ink,edge * depth);
}