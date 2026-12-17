shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 base_color : source_color = vec4(0.3,0.4,0.5,1.0);
uniform vec2 half_size = vec2(1.0, 0.5);
uniform float gleam : hint_range(0.0,1.0) = 0.3;
uniform float gold : hint_range(0.0,1.0) = 0.0;
uniform float enamel : hint_range(0.0,1.0) = 0.0;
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
 float shade = mix(0.54,1.14,upper);
 shade *= mix(0.57+0.27*max(n.y,0.0),1.0,smoothstep(0.25,0.95,face));
 vec3 col = base_color.rgb*shade;
 float glint_pos = (p.y-0.60+0.16*p.x)*5.5;
 float glint = exp(-glint_pos*glint_pos)*face;
 float rim = smoothstep(0.79,1.0,edge)*face;
 col = mix(col,vec3(0.92,0.97,1.0),gleam*0.42*glint);
 col = mix(col,base_color.rgb*1.26,rim*0.22);
 vec3 brass = mix(vec3(0.72,0.31,0.025),vec3(1.0,0.87,0.42),upper);
 brass = mix(brass,vec3(1.0,0.95,0.63),glint*0.85);
 brass *= mix(0.45,1.0,face);
 float curved = clamp(1.0-dot(p*vec2(0.7,0.92),p*vec2(0.7,0.92)),0.0,1.0);
 float streak_pos = (p.y-0.64+0.11*p.x)*10.0;
 float streak = exp(-streak_pos*streak_pos)*(1.0-smoothstep(0.15,1.0,abs(p.x)));
 vec3 acrylic = base_color.rgb*(0.46+0.72*curved+0.17*upper);
 acrylic = mix(acrylic,vec3(0.90,0.96,1.0),streak*0.48*face);
 acrylic = mix(acrylic,base_color.rgb*1.28,rim*0.38);
 acrylic *= mix(0.46,1.0,smoothstep(0.1,0.9,face));
 col=mix(col,acrylic,enamel);
 ALBEDO = clamp(mix(col,brass,gold),vec3(0.0),vec3(0.95));
}
