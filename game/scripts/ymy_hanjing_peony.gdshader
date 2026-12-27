shader_type spatial;
render_mode cull_disabled,world_vertex_coords,diffuse_burley;
uniform float autumn=.0;
uniform float wet=.0;
uniform bool blossom=false;
varying float high;
void vertex(){
	high=clamp(VERTEX.y-.09,.0,1.4);
	float phase=dot(VERTEX.xz,vec2(.417,.311))+TIME*1.68;
	float sway=.019*sin(phase)+.006*sin(phase*1.932+.27*TIME);
	VERTEX.xz+=vec2(1.,.419)*sway*high*high;
}
void fragment(){
	vec3 shade=COLOR.rgb;
	if(!blossom){
		shade=mix(shade,shade*vec3(2.039,.73,.45),autumn*.811);
		shade*=.68+.32*smoothstep(.0,.818,high);
	}else if(UV.x>.5){
		shade=vec3(.954,.563,.098);
	}
	ALBEDO=clamp(shade*(1.-.117*wet),vec3(.003),vec3(.98));
	BACKLIGHT=shade*(blossom?.46:.192);
	ROUGHNESS=(blossom?.698:.846)-.22*wet;
	SPECULAR=.21+.17*wet;
}
