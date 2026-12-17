shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 base_color : source_color = vec4(0.3,0.4,0.5,1.0);
uniform vec2 half_size = vec2(1.0, 0.5);
uniform float gleam : hint_range(0.0,1.0) = 0.3;
uniform float gold : hint_range(0.0,1.0) = 0.0;
varying vec3 local_pos;
varying vec3 local_normal;
void vertex() {
 local_pos = VERTEX;
 local_normal = NORMAL;
}
void fragment() {
 vec2 p = local_pos.xy / max(half_size,vec2(0.01));
 vec3 n = normalize(local_normal);
 float face = abs(n.z);
 float upper = clamp(p.y*0.5+0.5,0.0,1.0);
 float edge = max(abs(p.x),abs(p.y));
 float shade = mix(0.47,1.06,upper);
 shade *= mix(0.57+0.27*max(n.y,0.0),1.0,smoothstep(0.25,0.95,face));
 vec3 col = base_color.rgb*shade;
 float glint = exp(-pow((p.y-0.60+0.16*p.x)*5.5,2.0))*face;
 float rim = smoothstep(0.79,1.0,edge)*face;
 col = mix(col,vec3(0.92,0.97,1.0),gleam*0.28*glint);
 col = mix(col,base_color.rgb*1.26,rim*0.22);
 vec3 brass = mix(vec3(0.24,0.075,0.012),vec3(0.94,0.57,0.12),upper);
 brass = mix(brass,vec3(1.0,0.84,0.40),glint*0.7);
 brass *= mix(0.55,1.0,face);
 ALBEDO = clamp(mix(col,brass,gold),vec3(0.0),vec3(0.95));
}
