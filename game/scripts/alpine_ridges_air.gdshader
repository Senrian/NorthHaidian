shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D wind: filter_linear_mipmap, repeat_enable;
uniform sampler2D grid: filter_linear, repeat_disable;
uniform vec3 mist_light=vec3(.54,.63,.71);
uniform float density=.314;
varying vec3 place;
varying float reach;
varying float seed;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 axis=CAMERA_POSITION_WORLD-base;
	float dist=length(axis);
	reach=smoothstep(89.,259.,dist)*(1.-smoothstep(1347.,2068.,dist));
	vec3 across=normalize(cross(vec3(0.,1.,0.),axis)+vec3(.0001,0.,0.));
	vec3 top=normalize(cross(axis,across)+vec3(0.,.0001,0.));
	seed=fract(dot(base.xz,vec2(.016741,.06789)));
	vec2 scale=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec2 sheet=vec2(UV.x-.5,.5-UV.y)*scale;
	place=base+across*sheet.x+top*sheet.y;
	VERTEX=(place-base)/vec3(scale.x,scale.y,scale.x);
}
void fragment(){
	vec2 flow=(place.xz+vec2(3112.,9560.))*.00381+vec2(1.,.69)*place.y*.006;
	vec2 w=vec2(-.00273,.00124)*TIME;
	float a=texture(wind,flow+w+seed).b;
	float b=texture(wind,2.776*flow+1.812*w-seed).b;
	float c=texture(wind,8.18*flow+3.34*w).b;
	vec2 ellipse=(UV-.5)*vec2(2.11,2.29);
	ellipse.y+=.39*(a-.5)+.28*(b-.5);
	float rim=dot(ellipse,ellipse);
	float drift=.57*a+.29*b+.14*c;
	float billow=smoothstep(.227,.682,drift+.203-.432*rim);
	float taper=(1.-smoothstep(.36,1.13,rim))*reach;
	vec2 site=((place.xz+vec2(7680.,11324.))*.25+.5)/vec2(2049.,2177.);
	float floor_y=dot(textureLod(grid,site,0.).rg,vec2(1.9921875,510.));
	float clearance=smoothstep(-.43,31.,place.y-floor_y);
	float shade=.782+.156*(1.-UV.y)+.129*drift;
	ALBEDO=mist_light*shade;
	ALPHA=clamp(billow*taper*clearance*density,.0,.415);
}
