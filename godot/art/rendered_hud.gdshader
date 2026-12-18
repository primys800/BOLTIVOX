shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform vec4 region = vec4(0.0,0.0,1.0,1.0);
uniform vec2 target_size=vec2(300.0,92.0);
uniform vec2 source_size=vec2(324.0,100.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform bool button_skin=false;
uniform bool restore_cream=false;
float remap_axis(float u,float dst,float src,float border){
 float p=u*dst;
 float edge=min(border,dst*0.44);
 if(p<edge) return (p/edge)*border/src;
 if(p>dst-edge) return 1.0-(dst-p)/edge*border/src;
 return (border+(p-edge)/max(dst-2.0*edge,0.01)*(src-2.0*border))/src;
}
void fragment(){
 vec2 uv=UV;
 if(button_skin){
  uv=vec2(remap_axis(uv.x,target_size.x,source_size.x,min(source_size.x*.14,24.0)),remap_axis(uv.y,target_size.y,source_size.y,min(source_size.y*.14,24.0)));
 }
 vec4 px=texture(art,region.xy+uv*region.zw);
 if(button_skin){
  float green_mask=smoothstep(0.04,0.20,px.g-px.r)*smoothstep(0.04,0.20,px.g-px.b);
  float intensity=clamp(px.g/0.80,0.0,1.24);
  vec3 recolor=mix(tint.rgb*intensity,vec3(1.0),smoothstep(0.80,1.0,px.r)*0.40);
  px.rgb=mix(px.rgb,clamp(recolor,vec3(0.0),vec3(1.0)),green_mask);
 }
 if(restore_cream){
  vec2 d=abs(UV-vec2(.5))-vec2(.34,.34);
  float inside=1.0-smoothstep(.055,.075,length(max(d,vec2(0.0))));
  vec3 cream=mix(vec3(.76,.63,.44),vec3(1.0,.94,.78),1.0-UV.y*.55);
  px.rgb=mix(cream,px.rgb,px.a);
  px.a=max(px.a,inside);
 }
 ALBEDO=px.rgb;
 ALPHA=px.a;
 ALPHA_SCISSOR_THRESHOLD=0.16;
}
