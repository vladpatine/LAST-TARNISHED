shader_type canvas_item;
render_mode blend_mix, unshaded;
float hash12(vec2 p) { return fract(sin(dot(p, vec2(133.3, 81.7))) * 43758.5453); }
float rough(vec2 p){
	vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash12(i),hash12(i+vec2(1,0)),f.x),mix(hash12(i+vec2(0,1)),hash12(i+1.),f.x),f.y);
}
void fragment(){
	vec4 base=COLOR;
	float chips=rough(UV*vec2(107.,144.));
	float pores=hash12(floor(UV*vec2(280.,280.)));
	float water=rough(UV*vec2(7.,31.)+2.)*rough(UV*vec2(11.,7.)+4.);
	float dirt=smoothstep(.38,.66,water)*(.8+.2*UV.y);
	vec3 ink=base.rgb*mix(.68,1.17,chips)*mix(.84,1.15,pores);
	ink=mix(ink,vec3(0.193,0.207,0.161)*(.8+.36*chips),dirt*.44);
	ink=ink*mix(1.10,.82,UV.y);
	COLOR=vec4(ink,base.a);
}
