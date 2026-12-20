shader_type canvas_item;
render_mode unshaded;
uniform float bridge_y = 80.0;
uniform sampler2D current_texture : filter_linear_mipmap, repeat_enable;
varying vec2 world_pos;
void vertex(){

	world_pos=VERTEX;
}
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(25.17,81.34))) * 43758.5453);
}
float soft_noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	vec2 w=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),w.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),w.x),w.y);
}
void fragment(){
	vec2 p=world_pos*vec2(0.100,0.027);
	vec2 flow=p-vec2(0.0,TIME*1.04);
	float drift=soft_noise(flow*1.07);
	float grain=soft_noise(p*3.8-vec2(0.0,TIME*2.32));
	float thread=soft_noise((flow+vec2(drift*.48,0.0))*vec2(2.82,0.90));
	float glint=pow(max(0.0,sin((flow.y+drift*.47)*18.0)),11.0);
	float local_y=world_pos.y-bridge_y;
	float mid=sin(local_y*.013)*28.0+sin(local_y*.0054)*23.0;
	float width=58.0+14.0*sin(local_y*.011+1.3)+9.0*sin(local_y*.021+.6);
	float edge=abs(world_pos.x-mid)/width;
	float foam=smoothstep(.64,.94,edge)*smoothstep(.63,.82,grain*.5+drift*.5);
	float strokes=smoothstep(.51,.86,thread)*glint;
	vec3 deep=vec3(.061,.091,.096);
	vec3 shallows=vec3(.139,.166,.153);
	vec3 out_col=mix(deep,shallows,smoothstep(.42,.94,edge))+vec3(.020,.031,.030)*(drift-.34);
	out_col+=vec3(.088,.110,.109)*strokes + vec3(.25,.29,.25)*foam;
	vec2 u=fract(vec2(world_pos.x*.011 + drift*.02,(world_pos.y-TIME*6.0)*.022));
	vec2 feather=smoothstep(vec2(.0),vec2(.26),u)*smoothstep(vec2(.0),vec2(.26),1.0-u);
	vec4 bitmap=texture(current_texture,u);
	out_col=mix(out_col,bitmap.rgb*.50,bitmap.a*feather.x*feather.y*.25);
	out_col*=.94 + grain*.14;
	COLOR=vec4(out_col,1.0-smoothstep(.84,1.002,edge+.06*grain-.03));
}