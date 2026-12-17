shader_type spatial;
render_mode cull_disabled;
uniform vec4 wood_color : source_color = vec4(0.34,0.13,0.035,1.0);
varying vec3 local_pos;
void vertex(){ local_pos=VERTEX; }
void fragment(){
 vec2 p=local_pos.xy;
 float warp=sin(p.x*4.0+sin(p.y*12.0))*0.13+sin(p.x*11.0+p.y*7.0)*0.022;
 float grain=sin((p.y+warp)*64.0+sin(p.x*5.0)*2.0);
 float fine=sin((p.y+warp)*193.0+sin(p.x*17.0)*3.0);
 float knot=sin(length(vec2(p.x-0.8,(p.y+0.04)*4.0))*16.0);
 float pattern=0.88+0.075*grain+0.028*fine+0.03*knot;
 ALBEDO=wood_color.rgb*pattern;
 ROUGHNESS=0.76;
 SPECULAR=0.16;
}
