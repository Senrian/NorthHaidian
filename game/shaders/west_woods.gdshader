shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
uniform sampler2D pages:source_color,filter_linear_mipmap,repeat_disable;
varying vec2 cell;
varying float tint;
varying float range_fade;
uniform float season=0.;
varying vec4 warm;
void vertex(){
 vec3 origin=MODEL_MATRIX[3].xyz;
 vec3 dif=CAMERA_POSITION_WORLD-origin;
 float dist=length(dif);
 float kind=mod(INSTANCE_CUSTOM.x,8.);
 cell=vec2(mod(kind,4.),floor(kind*.25));
 tint=INSTANCE_CUSTOM.w;
 float seed=fract(52.982*fract(dot(origin.xz,vec2(.06711056,.00583715))));
 float zone=.5+.22*sin(origin.x*.051+origin.z*.018)+.26*sin(origin.z*.033-origin.x*.021);
 float group=.5+.25*sin(origin.z*.031+origin.x*.025)+.13*cos(origin.x*.097-origin.z*.008)+.12*sin(origin.z*.097);
 tint*=mix(.63,.94,group);
 vec3 gold=mix(vec3(1.014,.658,.162),vec3(1.54,1.008,.214),.64*group+.36*seed);
 vec3 autumn=mix(gold,vec3(1.406,.266,.102),smoothstep(.52,.91,seed*.21+zone*.58+group*.31));
 float change=smoothstep(.18,.69,zone*.67+seed*.388+group*.085);
 warm=vec4(autumn,clamp(season+.081,0.,1.)*change*((kind==1. || kind==5.)?0.:1.));
 float near_fade=smoothstep(60.,78.,dist);
 range_fade=(1.-smoothstep(1030.,1540.,dist))*near_fade;
 vec3 to_cam=normalize(dif);
 vec3 side=normalize(cross(vec3(0.,1.,0.),to_cam)+vec3(.00001,0.,0.));
 vec3 axis=normalize(mix(vec3(0.,1.,0.),cross(to_cam,side),smoothstep(.22,.99,abs(to_cam.y))*.91));
 vec3 shift=side*((UV.x-.5)*15.*INSTANCE_CUSTOM.y)+axis*((14.02-15.*UV.y)*INSTANCE_CUSTOM.z);
 shift.y-=.5;
 VERTEX=shift;
 NORMAL=normalize(vec3(0.,.9,0.)+side*(UV.x-.5)*1.7+to_cam*.365);
}
void fragment(){
 vec2 coord=(cell+clamp(UV,vec2(.008),vec2(.992)))*vec2(.25,.5);
 vec4 img=texture(pages,coord);
 float mask=mix(.43,.128,smoothstep(32.,762.,-VERTEX.z));
 if(img.a*range_fade<mask) discard;
 vec3 foliage=mix(img.rgb,warm.rgb*dot(img.rgb,vec3(.33,1.025,.194)),warm.w);
 // Shelter at the lower crown, softer highlights at the leaf tips.
 float shelter=mix(.57,1.04,smoothstep(.17,.84,1.-UV.y));
 ALBEDO=foliage*tint*vec3(.529,.556,.484)*shelter;
 BACKLIGHT=ALBEDO*.25;
 ROUGHNESS=.95;
 SPECULAR=.1;
}
