shader_type spatial;
render_mode cull_disabled;
uniform bool board_surface=false;
uniform vec4 wood_color : source_color = vec4(0.34,0.13,0.035,1.0);
varying vec3 local_pos;
varying vec3 world_pos;
void vertex(){
 local_pos=VERTEX;
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
 vec2 p=local_pos.xy;
 // Long restrained grain; avoid the previous orange, high-contrast swirl.
 float warp=sin(p.x*1.7+p.y*0.9)*0.045+sin(p.x*3.8)*0.018;
 float grain=sin((p.y+warp)*49.0);
 float fine=sin((p.y+warp)*141.0);
 float broad=sin((p.y+warp)*10.0);
 float pattern=0.82+0.025*grain+0.009*fine+0.028*broad;
 float vignette=1.0-0.14*clamp(abs(world_pos.x)/2.7,0.0,1.0);
 float glow=exp(-dot((world_pos.xy-vec2(-0.8,1.5))*vec2(0.45,0.23),(world_pos.xy-vec2(-0.8,1.5))*vec2(0.45,0.23)));
 vec3 wood=clamp(wood_color.rgb*pattern*vignette*(0.86+0.20*glow),vec3(0.02),vec3(0.85));
 // Existing decorative wood keeps its previous baked appearance; only
 // the board is lit and receives the real shadows of moving plates.
 ALBEDO=board_surface ? wood*vec3(.90,.78,.68) : vec3(0.0);
 EMISSION=board_surface ? wood*.08 : wood;
 ROUGHNESS=.83;
 SPECULAR=board_surface ? .20 : 0.0;
}
