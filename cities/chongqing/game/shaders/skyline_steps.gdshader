shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D red_brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float dark = 0.;
uniform bool festival = false;
varying vec3 position;
varying vec3 normal_ws;

void vertex() {
	position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_ws = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float near_line(float x, float width, float aa) {
	return (1.-smoothstep(max(width-aa,.0),width+aa,abs(x)))*min(1.,1.68*width/aa);
}

void fragment() {
	int m=int(floor(COLOR.a*255.+.5));
	vec3 c=pow(max(COLOR.rgb,vec3(.0001)),vec3(2.2));
	vec3 n=abs(normal_ws);
	vec2 q=n.y>max(n.x,n.z) ? position.xz : (n.x>n.z ? position.zy : position.xy);
	vec3 glow=vec3(0.);
	float rough=.73;
	float met=.0;
	vec2 aa=max(fwidth(q)*.62,vec2(.0007));
	if (m==0) {
		vec3 plaster=texture(lime,q*.37).rgb;
		c*=.37+2.35*plaster;
		glow=c*dark*vec3(.19,.078,.026);
	} else if (m==3 || m==12) {
		// Worn stone above the wall, separate pavers below the eaves.
		vec3 grain=texture(rock,q*.42).rgb;
		if(m==12) {
			vec3 stones=texture(paving,q*vec2(.30,.54)).rgb;
			float value=dot(stones,vec3(.37,.52,.11));
			c*=clamp(.31+value*7.2+grain*.41,vec3(.28),vec3(1.52));
		} else {
			c*=.51+grain*2.95;
			vec2 bed=vec2(1.18,.46);
			vec2 seam=abs(fract(q/bed+.5+vec2(.36*floor(q.y/bed.y),0.))-.5)*bed;
			c*=1.-.41*max(near_line(seam.x,.009,aa.x),near_line(seam.y,.008,aa.y));
		}
		rough=m==3 ? .63 : .596;
		glow=c*dark*vec3(.13,.075,.045);
	} else if (m==4 || m==5) {
		vec3 grout=m==4 ? texture(brick,q*vec2(.32,.41)).rgb : texture(red_brick,q*.39).rgb;
		c*=clamp(vec3(.19)+grout*(m==4 ? 11.4 : 7.),vec3(.24),vec3(1.86));
		glow=c*dark*vec3(.12,.068,.046);
	} else if (m==1 || m==15) {
		rough=m==15 ? .23 : .42;
		met=m==15 ? .47 : .28;
		glow=c*dark*(m==15 ? .26 : .085);
	} else if(m==2) {
		vec3 grain=texture(wood,q*vec2(.48,.82)).rgb;
		c*=.64+grain*vec3(3.15,9.1,15.6);
		rough=.47;
		glow=c*dark*vec3(.24,.095,.036);
	} else if(m==10) {
		// The rolled ridges and staggered lips follow the actual pitch of
		// each roof panel. Fade the rib pattern before it becomes subpixel.
		vec2 pitch=vec2(.228,.292);
		vec2 t=UV/pitch;
		vec2 size=max(fwidth(t),vec2(.001));
		float roll=cos(t.x*6.283185);
		float curve=sin(t.x*6.283185);
		float edge=near_line(fract(t.y+.5+roll*.033)-.5,.048,size.y*.52);
		float sharp=1.-smoothstep(.25,1.78,size.x);
		float tile=mix(.0,.10*roll+.24*curve+.52*smoothstep(.71,.98,roll),sharp);
		float moss=texture(rock,position.xz*.29).g;
		c*=max(.24,.86+.84*moss+tile-.61*edge);
		rough=.43-.08*roll*sharp;
		glow=c*dark*vec3(.12,.123,.179);
	} else if(m==13) {
		// Paper skin over the ribs of a lantern.
		float rib=.91+.09*cos(UV.y*99.);
		float rib2=.92+.08*cos(UV.x*62.832);
		float light=.34+.66*pow(max(.0,1.-n.y*n.y),.91);
		float flicker=.97+.03*cos(TIME*4.6+position.x);
		vec3 core=c+vec3(.38,.063,.008)*light;
		glow=core*rib*rib2*light*flicker*((festival ? 1.76 : .23)+dark*(festival ? 2.5 : 1.61));
		rough=.62;
	} else if (m==6 || m==7 || m==8 || m==9 || m==14) {
		float base=m==7 ? .39 : (m==8 ? .21 : .02);
		float radiance=m==7 ? 3.22 : (m==8 ? 1.82 : (m==6 ? 1.21 : (m==9 ? .38 : .58)));
		if(festival && m==7) base+=.87+.49*sin(TIME*1.26+position.x*.22);
		glow=c*(base+dark*radiance);
		rough=.39;
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS=rough;
	METALLIC=met;
	ALBEDO=c;
	EMISSION=glow;
}
