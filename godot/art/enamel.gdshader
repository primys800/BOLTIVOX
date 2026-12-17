shader_type spatial;
render_mode cull_disabled;
uniform vec4 base_color : source_color = vec4(0.1,0.5,0.9,1.0);
uniform vec2 half_size = vec2(1.0,0.5);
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
 float body=clamp(1.0-dot(p*vec2(0.65,0.85),p*vec2(0.65,0.85)),0.0,1.0);
 float wide_pos=(p.y-0.52+0.25*p.x)*6.0;
 float thin_pos=(p.y-0.70+0.25*p.x)*25.0;
 float band=exp(-wide_pos*wide_pos)*face;
 float thin=exp(-thin_pos*thin_pos)*face;
 float rim=smoothstep(0.70,0.99,max(abs(p.x),abs(p.y)));
 float brushed=sin((local_pos.x+local_pos.y*0.38)*460.0)*0.013;
 vec3 col=base_color.rgb*(0.68+0.38*body+0.20*upper+brushed);
 col=mix(col,vec3(0.96,0.98,1.0),band*0.24+thin*0.22);
 col=mix(col,base_color.rgb*1.35,rim*face*0.25);
 col*=mix(0.68,1.0,face);
 ALBEDO=clamp(col,vec3(0.0),vec3(1.0));
 METALLIC=0.18;
 ROUGHNESS=0.23;
 SPECULAR=0.58;
}
