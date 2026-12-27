extends RefCounted
## Paint the deep reveals and ageing of Chongqing's old apartment blocks.
## Their night lighting and wet surfaces follow the rest of the district.
const HOUSE:="""
shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D paint_tex : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mortar_tex : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brick_tex : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cement_tex : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slab_diff : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D slab_n : hint_normal, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber_tex : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D masonry_n : hint_normal, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D concrete_n : hint_normal, filter_linear_mipmap,repeat_enable;
uniform sampler2D timber_n : hint_normal, filter_linear_mipmap,repeat_enable;
uniform float night=0.;
uniform float wet=0.;
varying flat vec4 form;
varying vec3 world;
varying vec3 local;
varying vec3 extent;
varying vec2 meters;
float dice(vec2 v){
	vec3 q=fract(v.xyx*vec3(.13442,.12311,.17323));
	q+=dot(q,q.zxy+42.944);
	return fract((q.x+q.y)*q.z);
}
float seam(float t,float w){
	float edge=abs(fract(t+.5)-.5);
	float aa=clamp(fwidth(t)*.619,.0005,.228);
	return 1.-smoothstep(w-aa,w+aa,edge);
}
void vertex(){
	form=INSTANCE_CUSTOM;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 rel=VERTEX*extent;
	meters=(form.z<.5)?vec2(dot(rel,TANGENT),dot(rel,BINORMAL)):vec2(UV.x*extent.x*3.141592,UV.y*extent.y);
	if(abs(form.z-11.)<.1)meters=vec2(rel.z,rel.y);
}
void fragment(){
	int type=int(form.x+.5);
	vec3 tint=COLOR.rgb;
	vec3 al=tint;
	vec3 glow=vec3(.0);
	vec3 normal=vec3(.5,.5,1.);
	float rough=.69;
	float metal=.0;
	float seed=form.y;
	float dist=length(VERTEX);
	vec2 uv=meters;
	if(type==0||type==1){
		if(extent.y>extent.x&&extent.y>extent.z)uv=uv.yx;
		uv*=vec2(.41,.29);
		uv.x+=seed*.693;
		vec3 grain=texture(timber_tex,uv).rgb;
		al=tint*(.44+grain*1.977);
		normal=texture(timber_n,uv).rgb;
		rough=.667-.284*wet;
		glow=al*night*vec3(.327,.174,.063);
	}else if(type==2||type==3||type==4||type==9||type==15||type==16){
		vec2 q=uv*.316;
		if(type==2||type==3)q.y=-world.y*.292;
		else q+=vec2(.307*seed,.0);
		vec2 streak=vec2((world.x+.756*world.z)*.631,-world.y*.085);
		float wash=texture(cement_tex,streak).r;
		float spots=texture(paint_tex,uv*.088).r;
		float ledge=1.-smoothstep(.0,.206,fract((world.y-7.12+seed*.135)/3.102));
		float damp=1.-smoothstep(7.43+wash,8.95+wash*3.,world.y);
		if(type==2||type==9){
			vec3 stone=texture(cement_tex,q).rgb;
			al=tint*(.473+2.018*stone);
			normal=texture(concrete_n,q).rgb;
		}else if(type==3){
			vec3 stone=texture(mortar_tex,q).rgb;
			al=tint*(.356+3.45*stone);
			normal=texture(masonry_n,q).rgb;
		}else if(type==15){
			vec3 brick=texture(brick_tex,q*vec2(.81,.72)).rgb;
			al=tint*(.36+brick*1.772);
			normal=texture(concrete_n,q).rgb;
		}else{
			vec3 stucco=texture(paint_tex,q).rgb;
			al=tint*(.31+stucco*1.034);
			normal=texture(concrete_n,q*1.838).rgb;
			if(type==16){
				float detail=1.-smoothstep(23.,83.,dist);
				float edge=max(seam(uv.x*4.94,.017),seam(uv.y*8.14,.035));
				float mismatch=dice(floor(uv*vec2(4.94,8.14)));
				al*=mix(1.,.893+mismatch*.207-edge*.302,detail);
			}
		}
		float run=smoothstep(.0,.235,wash);
		al*=.704+.221*run+.131*spots-.124*ledge*(1.-run);
		al=mix(al,al*vec3(.364,.454,.305),damp*.623);
		rough=.862-.315*wet;
		float shaft=pow(.5+.5*cos(world.x*1.19+world.z*1.763),3.);
		float lamps=exp(-.18*pow(abs(world.y-10.732),2.));
		glow=al*vec3(.93,.583,.25)*night*(.117+.73*lamps*(.527+.484*shaft));
	}else if(type==5){
		metal=.593;
		rough=.356;
		if(form.z>11.5){
			float patina=texture(cement_tex,uv*vec2(.441,.281)).r;
			float rib=sin(TAU*uv.y*12.315);
			al*=.739+.768*patina+.053*rib;
			normal.y+=.046*rib;
			metal=.76;
			rough=.29+.18*patina;
		}
		glow=tint*vec3(.31,.19,.071)*night;
	}else if(type==6||type==8){
		float fillet=.893+.107*cos(UV.y*42.221);
		glow=tint*fillet*(.085+night*form.w);
		al=tint*(.737+.263*fillet);
		rough=.346;
	}else if(type==7){
		// Mullions remain in the plane of the window. A projected inner plane
		// carries the curtains and shades as the viewer passes at a steep angle.
		vec2 v=vec2(local.x,-local.y)+.5;
		vec2 d=min(v,1.-v)*extent.xy;
		vec2 slope=vec2(-dot(VIEW,TANGENT),dot(VIEW,BINORMAL))/max(dot(VIEW,NORMAL),.062);
		vec2 inner=v+slope*.516/max(extent.xy,vec2(.2));
		float glass=pow(1.-abs(dot(VIEW,NORMAL)),1.35);
		float reveal=smoothstep(.0,.085,min(min(inner.x,inner.y),min(1.-inner.x,1.-inner.y)));
		float inner_edge=abs(inner.x-.5);
		float c=.311+.087*cos(seed*TAU);
		float cloth=smoothstep(c-.017,c+.017,inner_edge);
		float folds=(.677+.293*cos(inner.x*115.+seed*12.))*cloth;
		float shade=.71+.29*cos(inner.y*1.67+seed*.644);
		vec3 room=tint*(.473+.553*folds)*shade*(.224+.776*reveal);
		float head=1.-smoothstep(.101,.146,inner.y);
		float light=1.-smoothstep(.056,.081,length((inner-vec2(.25+.454*seed,.24))*vec2(1.247,1.)));
		vec3 reflection=mix(vec3(.044,.063,.077),vec3(.291,.398,.46),1.-v.y);
		float balcony=step(.33,seed)*smoothstep(.791,.811,inner.y);
		room*=1.-.264*balcony-.351*head;
		float mullion=max(seam(v.x*(extent.x>1.95?3.:2.),.023),seam((v.y-.224)*.792,.013));
		float rail=1.-smoothstep(.037,.058,min(d.x,d.y));
		float frame=clamp(max(mullion,rail),0.,1.);
		float face=step(.431,local.z);
		vec3 trim=mix(vec3(.037,.042,.043),vec3(.172,.167,.131),step(.71,seed));
		float close=1.-smoothstep(72.,154.,dist);
		room=mix(tint*(.45+.138*seed),room,close);
		frame=1.-face*(1.-frame*close);
		al=mix(mix(room,reflection,.313+.512*glass),trim,frame);
		glow=night*(room*(.914+light)*form.w+.067*trim)*(1.-frame);
		metal=.296;
		rough=mix(.129,.561,frame);
	}else if(type==17){
		// Mottled fired tiles, pronounced roll at each cover joint.
		vec2 cell=uv*vec2(4.42,3.177);
		float roll=cos(TAU*cell.x);
		float cap=seam(cell.x,.115);
		float overlap=smoothstep(.791,.98,fract(cell.y));
		float detail=1.-smoothstep(52.,131.,dist);
		al=tint*(.954+.454*texture(cement_tex,uv*.286).r);
		al*=mix(1.,.671+.348*roll+.537*cap+.339*overlap+.284*dice(floor(cell)),detail);
		normal.xy+=vec2(.218*sin(TAU*cell.x),-.26*overlap)*detail;
		glow=al*vec3(.366,.184,.114)*night;
		rough=.571-.334*wet;
	}else if(type==18){
		// Concentric guard wires and the impeller behind a domestic compressor.
		vec2 c=local.xy*2.;
		float r=length(c);
		float spokes=seam(atan(c.y,c.x)*1.90986,.042);
		float blade=smoothstep(.252,.666,sin(atan(c.y,c.x)*4.+r*3.1));
		float grid=max(spokes,seam(r*9.1,.145));
		float grating=.152+.211*blade+.48*grid;
		al=tint*mix(grating,.853,max(1.-smoothstep(.168,.197,r),smoothstep(.88,.911,r)));
		rough=.455;
		metal=.416;
	}else if(type==19){
		al*=.47+.44*seam(uv.y*14.6,.226);
		normal.y+=.164*sin(uv.y*91.73);
		metal=.347;
		rough=.652;
	}else if(type==20){
		float rod=max(seam(uv.x*6.385,.047),seam(uv.y*1.911,.036));
		float frame=1.-smoothstep(.426,.461,max(abs(local.x),abs(local.y)));
		al=tint*(1.-.246*frame)*(.618+.382*rod);
		glow=al*vec3(.787,.472,.196)*night;
	}else if(type==21){
		al*=1.-.14*wet;
		glow=tint*vec3(.657,.447,.343)*night;
		rough=.524;
	}else if(type==22){
		// Sandstone treads laid in staggered courses. The grooves belong
		// to each tread so there are no grazing-angle floating decals.
		vec2 tile=vec2((local.x+.5)*extent.x,(local.z+.5)*extent.z);
		vec2 plane=mix(uv,world.xz,step(.483,local.y));
		vec2 st=plane*vec2(.372,.476);
		float chips=texture(cement_tex,st).r;
		float grit=texture(paint_tex,st*2.782).r;
		float band=tile.x*.792+step(.5,seed)*.5;
		float brick=dice(vec2(floor(band),seed));
		float bevel=smoothstep(.0,.024,abs(fract(band+.5)-.5));
		float front=1.-smoothstep(.0,.019,tile.y);
		float back=1.-smoothstep(.0,.025,extent.z-tile.y);
		float grout=max(seam(band,.005),back);
		float grooves=seam((tile.y-.042)*38.,.109);
		grooves*=step(.029,tile.y)*step(tile.y,.084);
		float detail=1.-smoothstep(6.,31.,dist);
		float edge=1.-smoothstep(.15,1.75,min(tile.x,extent.x-tile.x));
		vec2 stone=plane*vec2(.218,.337)+seed*.448;
		float vein=dot(texture(slab_diff,stone).rgb,vec3(.343,.549,.108));
		float dirt=.374+chips*.643+grit*.102+vein*2.614;
		float lip=step(.477,local.y);
		al=tint*dirt*(.912+.153*brick+.036*seed);
		al*=.906+.094*bevel+.142*front-.464*grout-.341*grooves*detail;
		al*=mix(.751,1.,lip)*(1.-.238*edge);
		normal=mix(texture(concrete_n,st*1.72).rgb,texture(slab_n,stone).rgb,.616);
		rough=.778-.399*wet;
		glow=al*night*vec3(.69,.399,.178)*(.387+.267*edge);
	}else if(type==23){
		float patina=texture(cement_tex,uv*.214).r;
		float stain=texture(slab_diff,uv*.163).g;
		float seal=max(seam(uv.x*.433,.007),seam(uv.y*.527,.006));
		float detail=1.-smoothstep(21.,137.,dist);
		float edge=1.-smoothstep(.0,1.638,min((.5-abs(local.x))*extent.x,(.5-abs(local.z))*extent.z));
		float shade=.438+.683*patina+stain*1.82+.136*dice(floor(uv*vec2(.433,.527)));
		al=tint*shade*(1.-seal*.497*detail-edge*.318);
		normal=texture(concrete_n,uv*.582).rgb;
		rough=.836-.481*wet;
		glow=al*night*vec3(.393,.235,.109);
	}else{
		glow=tint*vec3(.23,.149,.096)*night;
	}
	NORMAL_MAP=normal;
	NORMAL_MAP_DEPTH=.675;
	ALBEDO=al;
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=glow;
}
"""
const CLOTH:="""
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform float night=0.;
uniform float wet=0.;
varying vec3 place;
void vertex(){
	float t=TIME*1.617+VERTEX.x*1.361+VERTEX.z*.715;
	float flutter=UV.y*UV.y*(.018+.062*COLOR.a);
	VERTEX.z+=sin(t+UV.x*2.24)*flutter;
	VERTEX.x+=cos(t*.835+UV.x*3.49)*flutter;
	VERTEX.y+=.19*cos(t+UV.x)*flutter;
	place=VERTEX;
}
void fragment(){
	float nap=.048*sin(211.03*UV.x)*sin(176.62*UV.y);
	float creases=sin(UV.x*34.18+cos(UV.y*3.143)*.918);
	float hem=1.-smoothstep(.0,.016,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	float stripe=step(.456,COLOR.a)*step(.533,fract(UV.y*9.));
	vec3 dyed=COLOR.rgb*vec3(.872+.089*creases+nap-.217*hem-.161*stripe);
	ALBEDO=dyed*(1.-wet*.218);
	ROUGHNESS=.892;
	EMISSION=dyed*night*vec3(.341,.196,.109);
}
"""
