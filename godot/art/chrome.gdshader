shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 base_color : source_color = vec4(0.80,0.83,0.86,1.0);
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
 float brushing=sin(r*680.0)*0.014;
 float value=0.66+0.30*band-0.30*dark+0.10*h+brushing;
 value=mix(value,0.30+0.62*direction,rim*0.80);
 value*=0.62+0.38*abs(n.z);
 vec3 tint=mix(vec3(0.73,0.78,0.84),base_color.rgb,0.55);
 vec3 col=tint*value+vec3(0.13)*band;
 ALBEDO=clamp(col,vec3(0.07),vec3(0.95));
}
