shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.80,0.83,0.86,1.0);
uniform sampler2D crown_art : source_color, filter_linear, repeat_disable;
uniform bool has_crown_art=false;
uniform vec4 crown_region=vec4(0.0,0.0,1.0,1.0);
varying vec3 local_pos;
varying vec3 local_normal;
void vertex(){
 local_pos=VERTEX;
 local_normal=NORMAL;
}
void fragment(){
 vec2 p=local_pos.xy/0.20;
 vec3 n=normalize(local_normal);
 float r=length(p);
 float h=p.y*0.85+p.x*0.42;
 float band=exp(-pow(abs(h-0.52)*7.0,2.0));
 float dark=exp(-pow(abs(h+0.20)*4.5,2.0));
 float rim=smoothstep(0.73,0.99,r);
 float direction=0.5+0.5*dot(normalize(p+vec2(0.0001)),normalize(vec2(-0.7,1.0)));
 float brushing=sin(r*680.0)*0.018;
 float gold_reflect=exp(-pow(abs(h+0.66)*10.0,2.0))*rim;
 float value=0.93+0.16*band-0.10*dark+0.05*h+brushing;
 value=mix(value,0.38+0.68*direction,rim*0.80);
 value*=0.62+0.38*abs(n.z);
 vec3 tint=mix(vec3(0.73,0.78,0.84),base_color.rgb,0.55);
 vec3 col=tint*value+vec3(0.18)*band+vec3(0.21,0.11,0.025)*gold_reflect;
 if(has_crown_art && n.z>0.15){
  vec2 uv=vec2(p.x*.5+.5,.5-p.y*.5);
  vec3 art=texture(crown_art,crown_region.xy+uv*crown_region.zw).rgb;
  vec3 tint_factor=clamp(base_color.rgb/vec3(.80,.83,.86),vec3(.40),vec3(1.10));
  col=mix(col,art*tint_factor,smoothstep(.15,.90,n.z));
 }
 col=mix(col,col*.65,rim*.40);
 ALBEDO=clamp(col,vec3(0.07),vec3(1.0));
 METALLIC=.38;
 ROUGHNESS=.31;
 SPECULAR=.48;
 EMISSION=ALBEDO*.20;
}
