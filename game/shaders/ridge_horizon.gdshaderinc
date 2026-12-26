// Terrain horizon at thirteen solar azimuths. Coordinates are in metres.
uniform sampler2D mountain_sun : filter_linear,repeat_disable;
uniform bool use_path=false;
uniform vec4 path_light=vec4(0.);
float sample_slope(vec2 uv,float idx) {
 vec2 rh_cell=vec2(mod(idx,4.),floor(idx*.25));
 return textureLod(mountain_sun,(uv+rh_cell)*.25,0.).r*1.574074;
}
float mountain_shadow(vec2 p){
 vec2 uv=(clamp((p+vec2(7680.,11324.))/12.,vec2(0.),vec2(682.,725.))+.5)/vec2(683.,726.);
 float idx=clamp(path_light.x,0.,11.999);
 float horizon_elev=mix(sample_slope(uv,floor(idx)),sample_slope(uv,floor(idx)+1.),fract(idx));
 return smoothstep(path_light.y-.022,path_light.y+.023,horizon_elev)*path_light.z;
}
