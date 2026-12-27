shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
#include "res://shaders/ridge_horizon.gdshaderinc"
// Atlas and sun state are shared with woodland.gdshader. Only the highland
// batches receive this more muted distant palette. No extra atlas or pass.
uniform sampler2D ridge_grid:filter_linear,repeat_disable;
uniform sampler2D valley:filter_linear,repeat_disable;
uniform sampler2D pages:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D horizon:filter_linear,repeat_disable;
uniform float evening=0.;
uniform float season=0.;
varying vec2 cell;
varying float light;
varying vec4 leaf_tone;
varying float range_fade;
varying vec2 aerial;
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec2 uv=origin.xz+vec2(4320.,10848.);
	if(all(greaterThanEqual(uv,vec2(0.)))&&all(lessThan(uv,vec2(3712.,2384.)))){
		float reserved=textureLod(valley,(uv+.5)/vec2(3712.,2384.),0.).g;
		vec2 grid=((origin.xz+vec2(7680.,11324.))*.25+.5)/vec2(2049.,2177.);
		origin.y=dot(textureLod(ridge_grid,grid,0.).rg,vec2(1.9921875,510.))-.28;
		if(reserved>.46)origin.y-=335.;
	}
	vec3 d=CAMERA_POSITION_WORLD-origin;
	float dist=length(d);
	float kind=mod(INSTANCE_CUSTOM.x,8.);
	cell=vec2(mod(kind,4.),floor(kind*.25));
	vec2 hz=((origin.xz+vec2(7680.,11324.))*.125+.5)/vec2(1025.,1089.);
	vec3 occlusion=textureLod(horizon,hz,0.).rgb;
	float sunset=use_path?mountain_shadow(origin.xz):mix(occlusion.r,occlusion.g,evening);
	float sun=(1.-.38*occlusion.b)*(1.-.4*sunset*smoothstep(94.,205.,dist));
	float seed=fract(52.982*fract(dot(origin.xz,vec2(.06711056,.00583715))));
	float zone=.5+.22*sin(origin.x*.051+origin.z*.018)+.26*sin(origin.z*.033-origin.x*.021);
	float group=.5+.25*sin(origin.z*.031+origin.x*.025)+.13*cos(origin.x*.097-origin.z*.008)+.12*sin(origin.z*.097);
	float needle=(kind==1.||kind==5.)?1.:0.;
	float distant=smoothstep(128.,421.,dist);
	float shift=smoothstep(.18,.69,zone*.67+seed*.388+group*.085);
	vec3 gold=mix(vec3(1.014,.658,.162),vec3(1.54,1.008,.214),.64*group+.36*seed);
	vec3 amber=mix(gold,vec3(1.406,.266,.102),smoothstep(.52,.91,seed*.21+zone*.58+group*.31));
	leaf_tone=vec4(amber,clamp(season+.065,0.,1.)*shift*(1.-needle));
	light=INSTANCE_CUSTOM.w*sun*mix(.63,.94,group);
	aerial=vec2(distant,needle);
	float opening=INSTANCE_CUSTOM.x>=8.?smoothstep(107.,133.,dist):1.;
	range_fade=(1.-smoothstep(1240.,1840.,dist))*opening;
	vec3 forward=normalize(d);
	vec3 side=normalize(cross(vec3(0.,1.,0.),forward)+vec3(.00001,0.,0.));
	vec3 axis=normalize(mix(vec3(0.,1.,0.),cross(forward,side),smoothstep(.22,.99,abs(forward.y))*.91));
	vec3 shift_to_camera=side*((UV.x-.5)*15.*INSTANCE_CUSTOM.y)+axis*((14.02-15.*UV.y)*INSTANCE_CUSTOM.z);
	shift_to_camera.y-=.5;
	VERTEX=shift_to_camera+origin-MODEL_MATRIX[3].xyz;
	NORMAL=normalize(vec3(0.,.9,0.)+side*(UV.x-.5)*1.7+forward*.365);
}
void fragment(){
	vec2 uv=(cell+clamp(UV,vec2(.008),vec2(.992)))*vec2(.25,.5);
	vec4 page=texture(pages,uv);
	float mask=mix(.43,.128,smoothstep(32.,762.,-VERTEX.z));
	if(page.a*range_fade<mask) discard;
	vec3 canopy=mix(page.rgb,leaf_tone.rgb*dot(page.rgb,vec3(.33,1.025,.194)),leaf_tone.w);
	float l=dot(canopy,vec3(.272,.628,.1));
	float haze=aerial.x;
	float fir=aerial.y;
	float warm=smoothstep(.69,1.25,canopy.r/max(.025,canopy.g));
	// Compress the bright yellow leaves into larger green masses in summer.
	// Preserve autumn colour and keep pines from becoming little black cones.
	vec3 wash=mix(vec3(.728,.973,.632),vec3(.566,.895,.734),fir);
	wash=mix(wash,vec3(1.262,.836,.417),leaf_tone.w);
	vec3 colour=mix(canopy,wash*l,haze*(.47+.26*warm));
	colour=colour/(1.+haze*l*(1.34-.72*fir));
	colour+=vec3(.025,.039,.028)*haze*(.24+.76*fir);
	float shelter=mix(.541,.987,smoothstep(.17,.84,1.-UV.y));
	ALBEDO=colour*light*vec3(.529,.556,.484)*shelter;
	BACKLIGHT=ALBEDO*.21;
	ROUGHNESS=.95;
	SPECULAR=.1;
}
