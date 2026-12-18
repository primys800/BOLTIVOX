shader_type spatial;
render_mode cull_back, depth_prepass_alpha;
uniform vec4 base_color : source_color=vec4(.05,.48,.92,1.0);
uniform vec2 half_size=vec2(1.2,.27);
uniform sampler2D plate_art : source_color, filter_linear, repeat_disable;
uniform vec4 plate_region=vec4(0.0,0.0,1.0,1.0);
uniform bool has_plate_art=false;
uniform float fade : hint_range(0.0,1.0)=1.0;
varying vec3 local_pos;
varying vec3 local_normal;
void vertex(){
 local_pos=VERTEX;
 local_normal=NORMAL;
}
void fragment(){
 vec2 p=local_pos.xy;
 float radius=half_size.y;
 float half_run=max(0.0,half_size.x-radius);
 float edge=max(0.0,radius-length(vec2(max(0.0,abs(p.x)-half_run),p.y)));
 float rim=1.0-smoothstep(.012,.065,edge);
 float bevel=1.0-smoothstep(.015,.04,edge);
 float face=abs(normalize(local_normal).z);
 float y=clamp(p.y/max(radius,.01)*.5+.5,0.0,1.0);
 float facet_a=floor((p.x+p.y)*6.8);
 float facet_b=floor((p.x-p.y)*6.8);
 float facet=fract(sin(facet_a*71.7+facet_b*123.1)*43758.54);
 vec3 pigment=base_color.rgb;
 vec3 color=pigment*(.72+.20*y+.12*facet);
 float glint=exp(-pow((y-.85)*22.0,2.0));
 color=mix(color,pigment*.58+vec3(.34,.39,.45),rim*.68);
 color=mix(color,vec3(.94,.98,1.0),bevel*.54+glint*.13);
 color=mix(color,pigment*.45,1.0-face);
 if(has_plate_art && local_normal.z>0.10){
  vec2 uv=clamp(vec2(.5+p.y/(2.0*half_size.y),.5-p.x/(2.0*half_size.x)),vec2(.02),vec2(.98));
  vec4 skin=texture(plate_art,plate_region.xy+uv*plate_region.zw);
  vec3 sheen=mix(skin.rgb,pigment,.18);
  sheen=mix(sheen,vec3(1.0,.98,.92),glint*.16+bevel*.22);
  color=mix(color,sheen,smoothstep(.1,.85,local_normal.z)*skin.a*.88);
 }
 ALBEDO=clamp(color,vec3(0.0),vec3(1.0));
 ROUGHNESS=.30;
 METALLIC=.04;
 SPECULAR=.42;
 EMISSION=ALBEDO*.16;
 // The sheet transmits the lower letters, but the bright polished edge
 // remains easy to distinguish. Visual transparency never changes picking.
 ALPHA=mix(.88,1.0,rim)*fade;
}
