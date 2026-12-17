shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec2 size_px=vec2(100.0,100.0);
uniform float radius_px=18.0;
uniform vec4 base_color : source_color=vec4(.1,.4,.8,1.0);
uniform int style=0;
float rounded_distance(vec2 p,vec2 h,float r){
 vec2 q=abs(p)-h+vec2(r);
 return length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-r;
}
void fragment(){
 vec2 p=(UV-.5)*size_px;
 float r=min(radius_px,min(size_px.x,size_px.y)*.49);
 float d=rounded_distance(p,size_px*.5-vec2(1.0),r);
 if(d>0.0){discard;}
 float edge=-d;
 float t=UV.y;
 float border=min(4.0,min(size_px.x,size_px.y)*.11);
 vec3 gold_top=vec3(.99,.80,.38);
 vec3 gold_bottom=vec3(.44,.19,.025);
 vec3 metal=mix(gold_top,gold_bottom,t);
 metal=mix(metal,vec3(1.0,.93,.63),exp(-pow((t-.14)*10.0,2.0))*.55);
 vec3 col=metal;
 if(edge<1.0){col=mix(vec3(.24,.09,.025),metal,.6);}
 if(edge>border){
  float k=smoothstep(border,border+1.5,edge);
  float gloss=exp(-pow((t-.16)*5.5,2.0));
  float narrow=exp(-pow((t-.085)*28.0,2.0));
  vec3 base=base_color.rgb;
  vec3 body=base*(1.12-.43*t);
  body=mix(body,vec3(.96,.97,1.0),gloss*.13+narrow*.12);
  body=mix(body,base*.32,exp(-pow((edge-border-1.0)*.72,2.0))*.65);
  body=mix(body,vec3(.98,.91,.68),exp(-pow((edge-border-3.6)*1.20,2.0))*.32);
  if(style==1){
   float grain=sin(p.y*1.7+sin(p.x*.043)*1.7)*.024+sin(p.y*4.1+p.x*.027)*.013;
   body=base*(1.14-.43*t+grain)+vec3(.07,.027,.008)*gloss;
  }else if(style==2){
   body=mix(vec3(.99,.96,.82),base*.75,t);
   body=mix(body,vec3(1.0,.98,.87),gloss*.35);
  }else if(style==3){
   body=mix(vec3(.94,.97,1.0),vec3(.45,.48,.52),t);
   body=mix(body,vec3(1.0),narrow*.45);
  }
  col=mix(metal,body,k);
 }
 float shine=exp(-pow((UV.x-.20)*7.0,2.0))*exp(-pow((edge-2.0)*1.2,2.0));
 col=mix(col,vec3(1.0,.96,.79),shine*.58);
 ALBEDO=clamp(col,vec3(0.0),vec3(1.0));
}
