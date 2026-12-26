shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D elevation : filter_linear, repeat_disable;
uniform sampler2D land : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 terrain_uv;
float level(vec2 p) {
 vec2 rg=textureLod(elevation,(vec2(p.x,p.y+1.)*1000.+.5)/vec2(1001.,2001.),0.).rg;
 return dot(rg,vec2(31.875,8160.0));
}
void vertex(){
 // The built-up area has its own compressed street layout. Blend at the city limit.
 vec2 p=VERTEX.xz;
 float blend=smoothstep(.0,420.,max(max(-1820.-p.x,-2650.-p.y),max(p.x-524.,p.y-492.)));
 vec2 uv=(p+vec2(2540.,2360.))/vec2(8420.,8420.)+.5;
 terrain_uv=vec2(uv.x,uv.y*.5+.5);
 float h=level(uv);
 VERTEX.y=-4.+blend*(8.+max(0.,h-45.)*.23);
 VERTEX.y=mix(-6.,VERTEX.y,smoothstep(-2650.,-2540.,p.y));
 if(p.x < -1790. && p.y<1360.) VERTEX.y=-12.;
 vec2 e=vec2(.001,0.);
 NORMAL=normalize(vec3(level(uv-e)-level(uv+e),74.,level(uv-e.yx)-level(uv+e.yx)));
}
void fragment(){
 vec3 src=texture(land,terrain_uv).rgb;
 ALBEDO=clamp(pow(src,vec3(.72))*vec3(.84,1.14,1.05),vec3(.022,.045,.041),vec3(.22,.24,.21));
 ROUGHNESS=.94;
 SPECULAR=.14;
}
