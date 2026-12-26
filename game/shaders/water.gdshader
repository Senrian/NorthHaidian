shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled, depth_draw_opaque;

uniform vec3 water_deep : source_color = vec3(0.026, 0.072, 0.066);
uniform vec3 water_shallow : source_color = vec3(0.060, 0.125, 0.105);
uniform vec3 sky_reflect : source_color = vec3(0.40, 0.50, 0.60);
uniform vec3 sun_glint : source_color = vec3(1.0, 0.91, 0.76);
uniform vec3 sun_dir = vec3(0.35, 0.60, 0.45);
uniform float breeze=.75;
uniform float wave_strength = 0.16;
uniform float reflectivity = 0.42;
uniform float time_offset = 0.0;

uniform float shower = 0.;
uniform float storm_clock = 0.;
uniform mat4 mirror_matrix;
uniform sampler2D mirror_map : source_color, filter_linear, repeat_disable;
uniform float mirror_gain=0.;
uniform float mirror_plane=.102;
uniform vec4 vessel=vec4(0.);
uniform float scull_speed=0.;
uniform float oar_age=10.;
uniform vec4 oar_tips=vec4(0.);
vec2 scull_rings(vec2 p,float age){
 float r=length(p);
 float edge=r-.73*sqrt(age);
 float front=sin(edge*63.)*exp(-abs(edge+.12)*5.3);
 return p/max(r,.001)*.182*front*(1.-smoothstep(.21,2.42,age));
}

varying vec3 wpos;

// Two differently oriented fields of short-lived impulses. Random centres
// remain inside their cells so the wavefronts die out before the seam.
vec3 capillary(vec2 p, float clock_s) {
	vec2 tile = floor(p);
	vec3 h = fract(tile.xyx * vec3(.1031,.11369,.13787));
	h += dot(h,h.yzx + 19.19);
	vec3 seed = fract((h.xxy + h.yzz) * h.zyx);
	vec2 offset = fract(p) - (.245 + .51 * seed.xy);
	float age = fract(clock_s * (1.21 + .39 * seed.y) + seed.z);
	float r = length(offset);
	float d = r - .215 * sqrt(age);
	float crest = sin(d * 164.) * exp(-abs(d) * 48.) * (1. - age);
	float impact = max(0., 1. - r * 29.) * max(0., 1. - 12. * age);
	return vec3(offset * (crest / max(.002,r)), abs(crest) + impact);
}


// Smooth stochastic ripples. Distant roughness loses high frequencies as
// the derivatives approach one ripple per pixel. No aligned sine grid.
vec2 cap_hash(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
 v+=dot(v,v.yzx+19.19);
 return fract((v.xx+v.yz)*v.zy)*2.-1.;
}
vec2 cap_noise(vec2 p){
 vec2 id=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(cap_hash(id),cap_hash(id+vec2(1.,0.)),f.x),
            mix(cap_hash(id+vec2(0.,1.)),cap_hash(id+vec2(1.)),f.x),f.y);
}
vec2 waves(vec2 p,float t){
 vec2 a=p*.37;
 vec2 d=vec2(.812,.432);
 vec2 x=cap_noise(a-d*t*.49);
 vec2 y=cap_noise(a*.491+vec2(-.13,.045)*t);
 vec2 q=p+.25*y+.237*x;
 float range=max(length(dFdx(p)),length(dFdy(p)));
 vec2 slope=x*.018+y*.014;
 mat2 spin=mat2(vec2(.684,.729),vec2(-.729,.684));
 for(int i=0;i<7;i++){
  float n=float(i);
  float freq=1.471*pow(1.553,n);
  float phase=dot(q,d)*freq+t*sqrt(9.81*freq)+y.y*(.051*freq+1.07);
  slope+=d*cos(phase)*(.0205-.00147*n)*(1.-smoothstep(.79,3.18,range*freq));
  d=spin*d;
 }
 // Rotate the two short-wave fields against the swell. Their crests
 // have different lengths along and across the fetch. Fade under minification.
 mat2 short_dir=mat2(vec2(.927,.375),vec2(-.375,.927));
 vec2 local=short_dir*q;
 vec2 fine=cap_noise(local*vec2(5.57,11.34)-t*vec2(1.78,.43)+.786*x);
 slope+=fine*.025*(1.-smoothstep(.041,.19,range));
 vec2 cap=cap_noise((spin*local+fine*.008)*vec2(13.2,32.7)-vec2(1.73,.8)*t);
 slope+=cap*.0186*(1.-smoothstep(.018,.067,range));
 float micro=dot(local,vec2(51.2,69.34))+4.8*t+cap.y*3.73+fine.x*5.7;
 slope+=vec2(.0028,.0052)*cos(micro)*(1.-smoothstep(.008,.031,range));
 return slope;
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * 0.62 + time_offset;
	vec2 p = wpos.xz;
	float fade=1.-smoothstep(20.,200.,length(VERTEX));
	// Broad wind streaks run with the short capillary waves, breaking up the
	// regular spacing and leaving calm patches on the sheltered water.
	vec2 fetch=vec2(.928,.371);
	float front=dot(p,fetch)-t*.72;
	float lane=dot(p,vec2(-fetch.y,fetch.x));
	float gust=sin(front*.617+sin(lane*.338)*1.54)+.6*sin(front*1.418+sin(lane*.817)+t*.34);
	float ruffle=smoothstep(-1.,1.26,gust);
	float wind=(.454+.53*breeze)*(.61+.71*ruffle);
	vec2 slope=waves(p,t)*wave_strength*6.25*wind;
	vec2 foam_noise=cap_noise(p*5.+vec2(.59,.31)*t);
	slope+=foam_noise*.0075*fade*wind;
	float glints = 0.;
	if (shower > .001 && length(VERTEX) < 32.) {
		float near_strength = shower * (1. - smoothstep(8.,32.,length(VERTEX)));
		mat2 rot = mat2(vec2(.8, .6), vec2(-.6, .8));
		vec3 a = capillary(p * 1.12, storm_clock);
		vec3 b = capillary(rot * p * 1.71 + vec2(71.,39.), storm_clock * 1.17);
		slope += near_strength * (.235 * a.xy + .162 * (b.xy * rot));
		glints = near_strength * (a.z + .67 * b.z);
	}
	float foam=.0;
	if(scull_speed>.01 && length(p-vessel.xy)<16.){
	 vec2 forward=vessel.zw;
	 vec2 across=vec2(forward.y,-forward.x);
	 vec2 local=p-vessel.xy;
	 float back=2.03-dot(local,forward);
	 float lateral=dot(local,across);
	 float wake=abs(lateral)-.216-.396*back-.073*gust+.084*foam_noise.x;
	 float f=smoothstep(.04,1.16,back)*(1.-smoothstep(3.7,15.,back))*smoothstep(.01,2.67,scull_speed);
	 float line=sin(21.*wake+1.625*foam_noise.y)*exp(-abs(wake+.29)*3.04);
	 slope+=.196*f*line*(across*sign(lateral)+forward*.395);
	 foam=f*smoothstep(.09,.86,foam_noise.x+.22*foam_noise.y)*(1.-smoothstep(.0,.21,abs(wake)));
	}
	if(oar_age<2.42 && length(p-vessel.xy)<17.){
		slope+=scull_rings(p-oar_tips.xy,oar_age)+scull_rings(p-oar_tips.zw,oar_age);
	}
	float h0=slope.x;
	vec3 wn=normalize(vec3(slope.x,.82+.45*(1.-fade),slope.y));
	vec3 vdir = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 sd = normalize(sun_dir);
	float fres = pow(1.0 - clamp(dot(wn, vdir), 0.0, 1.0), 4.5);
	float ndl = clamp(sd.y, 0.0, 1.0);

	// body colour: quiet pond water that deepens with distance and lightens over ripples
	vec3 base = mix(water_deep, water_shallow, clamp(0.46 + 0.24 * h0 + 0.12 * ndl, 0.0, 1.0));
	vec3 refl = reflect(-vdir, wn);
	vec3 skyc = mix(sky_reflect, sky_reflect * 1.22 + vec3(0.04), smoothstep(0.08, 0.75, refl.y));
	float spec = pow(max(dot(refl, sd), 0.0), 240.0);

	ALBEDO = base*mix(vec3(.83,1.09,1.12),vec3(.84,.975,1.015),fres);
	ALBEDO=mix(ALBEDO,vec3(.52,.66,.625),foam*.32);
	ROUGHNESS = .041+.064*wind+.055*(1.-fade) + .053 * shower;
	METALLIC = 0.09;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	// sky reflection grows toward grazing angles; specular glints follow the sun
	EMISSION = skyc * reflectivity * (0.025 + 0.095 * fres) + sun_glint * spec * 0.55 + sky_reflect * (.34 * glints);
	if(mirror_gain>.001 && abs(wpos.y-mirror_plane)<.105){
		vec4 clip=mirror_matrix*vec4(wpos,1.);
		vec2 scene_uv=vec2(.5)+clip.xy*vec2(.5,-.5)/max(clip.w,.001);
		vec2 motion=(VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xy;
		vec2 ripple=vec2(motion.x,-dot(vdir.xz,slope))*(.723-.391*fres);
		vec2 q=scene_uv+ripple;
		vec2 edge=smoothstep(vec2(.0),vec2(.031),min(q,1.-q));
		vec4 image=texture(mirror_map,q);
		float amount=clamp(image.a*edge.x*edge.y*mirror_gain,0.,1.);
		if(amount>.002){
			float strong=.421+.438*fres;
			vec3 trees=image.rgb*vec3(.74,.835,.863);
			ALBEDO*=1.-strong*amount;
			EMISSION=mix(EMISSION,trees*strong+vec3(.003,.006,.012),amount);
			SPECULAR*=1.-amount*.967;
			METALLIC*=1.-amount;
			ROUGHNESS=mix(ROUGHNESS,.697,.842*amount);
		}
	}
}
