shader_type spatial;
uniform sampler2D shop_wall : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float dark=0.;
varying vec3 p;
varying vec3 slab;

void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slab=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float edge(float d,float w,float aa) {
	return (1.-smoothstep(max(w-aa,.0),w+aa,abs(d)))*min(1.,1.68*w/aa);
}
float nearest(float x,float repeat_size) {
	return abs(fract(x/repeat_size+.5)-.5)*repeat_size;
}
void fragment() {
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	vec3 n=normalize(slab);
	vec3 axis=vec3(n.z,0.,-n.x);
	float view=max(.023,dot(n,eye));
	vec2 ray=-vec2(dot(axis,eye),eye.y)/view;
	vec2 aa=max(fwidth(UV)*.64,vec2(.0006));
	vec2 box_size=UV2;
	int kind=int(floor(COLOR.a*255.+.5));
	float deep=kind==0 || kind==3 ? 3.48 : 2.62;
	vec2 limits=mix(UV,box_size-UV,step(vec2(0.),ray))/max(abs(ray),vec2(.0001));
	float dist=min(deep,min(limits.x,limits.y));
	vec2 hit=UV+dist*ray;
	vec2 coord=hit/box_size;
	float sides=step(limits.x,dist+.001);
	float upper=step(limits.y,dist+.001)*step(.0,ray.y);
	float floor_hit=step(limits.y,dist+.001)*step(ray.y,.0);
	vec2 shelf=coord;
	shelf.x=mix(coord.x,mix(dist/deep,1.-dist/deep,step(.0,ray.x)),sides);
	shelf.y=1.-coord.y;
	vec2 origin=vec2(float(kind%2)*.5,float(kind/2)*.25);
	vec2 uv=origin+clamp(shelf,vec2(.004),vec2(.996))*vec2(.5,.25);
	vec3 back=texture(shop_wall,uv).rgb;
	vec2 plane=vec2(hit.x,dist);
	float plaster=max(edge(nearest(plane.x,.81),.008,aa.x),edge(nearest(plane.y,.81),.008,aa.y));
	vec2 cap=vec2(nearest(plane.x+.79,1.37),nearest(plane.y+.45,1.29));
	float bulbs=edge(length(cap),.098,max(aa.x,aa.y))*upper;
	vec3 interior=back*(1.-.38*sides);
	interior=mix(interior,vec3(.24,.18,.12)*(1.-.51*plaster),floor_hit);
	interior=mix(interior,vec3(.47,.34,.23)*(1.-.27*plaster),upper);
	// Low plinths in front of the wall, independently occluding the shelves.
	vec2 at=UV+ray*1.46;
	float plinth=step(1.46,dist)*(1.-smoothstep(.94,.97,at.y))*step(.47,abs(at.x-.5*box_size.x));
	vec3 timber=mix(vec3(.158,.064,.023),vec3(.068,.027,.014),edge(nearest(at.x,.092),.012,aa.x));
	timber+=vec3(1.,.71,.32)*edge(at.y-.888,.028,aa.y);
	interior=mix(interior,timber,plinth);
	interior*=mix(vec3(1.),pow(COLOR.rgb,vec3(2.2)),.25);
	float transom=edge(UV.y-.81*box_size.y,.025,aa.y);
	float seam=edge(nearest(UV.x,box_size.x*.25),.017,aa.x);
	float frame=max(seam,transom);
	float pane=1.-frame;
	float fresnel=pow(1.-min(view,1.),3.);
	vec3 rim=mix(vec3(.052,.073,.076),vec3(.29,.26,.204),transom);
	float reveal=smoothstep(.0,.158,min(min(UV.x,UV.y),min(box_size.x-UV.x,box_size.y-UV.y)));
	vec3 ray_mirror=reflect(-eye,n);
	float reflected=sin((ray_mirror.x+ray_mirror.z)*45.+p.x*.78+p.z*.42);
	float skyline=smoothstep(-.07,.012,ray_mirror.y-.233*sin(reflected));
	vec3 glint=mix(vec3(.029,.045,.052),vec3(.217,.311,.406),skyline)*(.47+.39*reflected);
	vec3 light=vec3(1.,.679,.379)*bulbs;
	ALBEDO=mix(rim,interior*.52+glint*(.62+.26*fresnel),pane);
	ROUGHNESS=.14+.24*frame;
	METALLIC=.084+.36*frame;
	SPECULAR=.66;
	EMISSION=pane*(interior*(.27+dark*.68)*(.73+.27*reveal)*(1.-.69*fresnel)+light*(.94+dark*1.53));
}
