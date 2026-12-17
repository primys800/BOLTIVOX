shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.1,0.5,0.9,1.0);
uniform vec2 half_size = vec2(1.0,0.5);
uniform vec4 accent_color : source_color = vec4(0.0,0.0,0.0,1.0);
uniform float accent_mode=0.0;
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
 float brushed=sin((local_pos.x+local_pos.y*0.29)*180.0)*0.004;
 float mask=0.0;
 if(accent_mode>1.5){ mask=smoothstep(-0.04,0.04,p.x); }
 else if(accent_mode>0.5){mask=smoothstep(0.51,0.70,abs(p.x));}
 vec3 pigment=mix(base_color.rgb,accent_color.rgb,mask);
 vec3 col=pigment*(0.53+0.34*body+0.19*upper+brushed);
 col=mix(col,vec3(0.84,0.92,0.98),band*0.18+thin*0.25);
 col=mix(col,pigment*0.60,rim*face*0.30);
 col*=mix(0.60,1.0,face);
 ALBEDO=clamp(col,vec3(0.0),vec3(0.85));
 METALLIC=0.09;
 ROUGHNESS=0.24;
 SPECULAR=0.42;
}
