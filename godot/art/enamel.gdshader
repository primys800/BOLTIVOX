shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.1,0.5,0.9,1.0);
uniform vec2 half_size = vec2(1.0,0.5);
uniform vec4 accent_color : source_color = vec4(0.0,0.0,0.0,1.0);
uniform float accent_mode=0.0;
uniform int figure_style=0;
uniform int hole_count=0;
uniform vec2 hole_centers[6];
varying vec3 local_pos;
varying vec3 local_normal;
void vertex() {
 local_pos=VERTEX;
 local_normal=NORMAL;
}
void fragment() {
 vec2 p=local_pos.xy/max(half_size,vec2(0.01));
 vec3 n=normalize(local_normal);
 float face=abs(n.z);
 float upper=clamp(p.y*0.5+0.5,0.0,1.0);
 float radius=length(p*vec2(0.73,0.88));
 float body=clamp(1.0-radius*radius,0.0,1.0);
 float wide_pos=(p.y-0.50+0.21*p.x)*5.0;
 float thin_pos=(p.y-0.70+0.21*p.x)*23.0;
 float band=exp(-wide_pos*wide_pos)*face;
 float thin=exp(-thin_pos*thin_pos)*face;
 float rim=smoothstep(0.72,1.0,max(abs(p.x),abs(p.y)));
 float brushed=sin((local_pos.x+local_pos.y*0.29)*180.0)*0.006;
 float bevel_glow=pow(clamp(1.0-face,0.0,1.0),0.6);
 float facet=sin((p.x+p.y)*11.0)*sin((p.x-p.y)*9.0)*0.025;
 float mask=0.0;
 if(accent_mode>1.5){ mask=smoothstep(-0.04,0.04,p.x); }
 else if(accent_mode>0.5){mask=smoothstep(0.51,0.70,abs(p.x));}
 vec3 pigment=mix(base_color.rgb,accent_color.rgb,mask);
 vec3 col=pigment*(0.67+0.48*body+0.22*upper+brushed+facet);
 col=mix(col,vec3(0.89,0.96,1.0),band*0.20+thin*0.42);
 col=mix(col,pigment*0.68,rim*face*0.20);
 col=mix(col,pigment*1.45+vec3(0.12),bevel_glow*0.25);
 col*=mix(0.75,1.0,face);
 // Machined rings and decorative inlays are printed into the resin surface.
 // They cannot cover a screw, change collision, or obscure a letter.
 float safe_mask=1.0;
 float annulus=0.0;
 for(int i=0;i<6;i++){
  if(i<hole_count){
   float d=length(local_pos.xy-hole_centers[i]);
   safe_mask*=smoothstep(.23,.28,d);
   annulus=max(annulus,smoothstep(.225,.247,d)*(1.0-smoothstep(.266,.285,d)));
  }
 }
 float detail=0.0;
 if(figure_style==1){detail=exp(-pow((p.y+.66)*35.0,2.0));}
 if(figure_style==2){detail=exp(-pow((abs(p.y)-.76)*38.0,2.0));}
 if(figure_style==3){detail=exp(-pow((p.y+.65)*29.0,2.0))*smoothstep(.19,.45,abs(p.x));}
 if(figure_style==4){detail=exp(-pow((p.y-.77)*35.0,2.0));}
 if(figure_style==5){detail=exp(-pow((p.y+.75)*35.0,2.0))*(1.0-smoothstep(.49,.62,abs(p.x)));}
 if(figure_style==6){detail=exp(-pow((p.y+.75)*30.0,2.0));}
 if(figure_style>6){detail=exp(-pow((p.y-.65)*35.0,2.0));}
 if(figure_style==10){
  float a=floor((local_pos.x+local_pos.y)*5.8);
  float b=floor((local_pos.x-local_pos.y)*5.8);
  float facets=fract(sin(a*71.7+b*123.1)*43758.54);
  float inset=1.0-smoothstep(.60,.96,abs(p.y));
  col=pigment*(.56+.36*inset+.17*facets+.14*upper);
  float line=exp(-pow((abs(p.y)-.80)*28.0,2.0));
  float inner=exp(-pow((abs(p.y)-.68)*21.0,2.0));
  col=mix(col,pigment*.72+vec3(.23,.26,.30),line*.60*face);
  col=mix(col,pigment*1.14+vec3(.035),inner*.27*face);
  col=mix(col,vec3(.93,.98,1.0),band*.10+thin*.19);
  detail=0.0;
 }
 col=mix(col,pigment*.43,detail*safe_mask*face*.65);
 col=mix(col,vec3(.72,.82,.92),annulus*face*(figure_style==10 ? .30 : .67));
 ALBEDO=clamp(col,vec3(0.0),vec3(figure_style==10 ? .78 : .96));
 METALLIC=0.08;
 ROUGHNESS=0.19;
 SPECULAR=0.50;
 CLEARCOAT=0.72;
 CLEARCOAT_ROUGHNESS=0.15;
}
