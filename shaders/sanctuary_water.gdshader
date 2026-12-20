shader_type canvas_item;
render_mode unshaded;
varying vec2 ground;
uniform float sanctified = 0.0;
uniform sampler2D stone_reflection;
void vertex(){ground=VERTEX;}
void fragment() {
 vec2 p=ground;
 float t=TIME;
 float rip=sin(p.y*0.32+p.x*0.052-t*1.4)*0.56+sin(p.y*0.73-p.x*0.092+t*0.86)*0.27;
 float texture_variation=sin(p.x*.37+p.y*.41)*sin(p.y*.52-p.x*.21);
 float narrow = 1.0 - smoothstep(0.01,0.13,abs(rip-0.33));
 vec2 reflect_uv=vec2(0.5+(p.x+2.6*rip)/205.0, clamp(0.92-(p.y+68.0)*0.007,0.0,1.0));
 vec4 refl=texture(stone_reflection,reflect_uv);
 float depth = 1.0-smoothstep(0.08,1.0,length((p-vec2(101.,-25.))/vec2(39.,46.)));
 float tint = clamp(narrow*0.09+(texture_variation+1.)*.024,0.0,1.0);
 vec3 col=mix(vec3(.071,.117,.116),vec3(.032,.063,.062),depth*.78);
 col+=tint*vec3(.48,.61,.58);
 col+=refl.rgb*refl.a*0.12*(1.0-smoothstep(-60.0,60.0,p.y));
 col+=sanctified*vec3(.095,.045,.008)*exp(-abs(p.x)*.033)*(0.65+narrow*.35);
 float blend=1.0-smoothstep(.53,1.01,length((p-vec2(0.0,10.0))/vec2(134.,78.))); COLOR=vec4(col,(0.37+depth*.44)*blend);
}