extends Node3D
## Chaotianmen Bridge. The central arch keeps the photographed 190 + 552 +
## 190 metre truss, paired ribs 29 metres apart and a 128 metre lower rise.
## The approaches, riverfront lifts and distant bends fit the playable map.
## References: Chongqing Housing and Urban-Rural Development Commission;
## ARCH'10, Figures 1 and 2; Meng et al., 2013, Figure 2.
## https://zfcxjw.cq.gov.cn/zjzj/tszj/qdcq/202211/t20221128_11339422.html
## https://dfz.cq.gov.cn/zqlswh/rwby_417819/202406/t20240605_13267964.html
## https://arch-bridges.fzu.edu.cn/__local/B/1F/9F/6C658C6089180FD531EED5F92C3_D789A559_7B1B6.pdf
## https://sygc.com.cn/sygcen/article/pdf/2013S124
## https://commons.wikimedia.org/wiki/File:Chaotianmen_Bridge.jpg

const Kit=preload("res://scripts/transit_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const AXIS:=1545.0
const CENTER:=247.0
const SPAN:=276.0
const SIDE:=190.0
const LOWER:=45.83
const ROAD:=57.66
const WALK:=58.0
const SPRING:=17.415
const START:=-441.8
const END:=1037.906
const OFF:=14.5
const PATH:=17.75
const TOWERS:=[-412.9,1021.14]
const ENDS:=[-408.972,1017.212]
const BANKS:=["江北","南岸"]
const RED:=0xcb3020
const ORANGE:=0xe24825
const BROWN:=0x8d221b
const BURGUNDY:=0x621e1c
const CORAL:=0xff4a25
const WHITE:=0xe2e3d2
const GRAY:=0xaba99f
const LIMESTONE:=0xccc8b8
const SLATE:=0x686c6b
const STEEL:=0x84928f
const INK:=0x28363c
const BRASS:=0xb88c50
const SIGN:=0x163931
const GREEN:=0x137452
const GOLD:=0xffbc57
const LIGHT:=0xffdf9a

# One shader shared by the solid bridge, train and distant river banks.
# Painted tubing, board-marked concrete, masonry, rain and lane markings are
# all in world metres. Tiny edges lose contrast below the pixel threshold.
const SKIN:="""
shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float night=0.0;
uniform float wet=0.0;
uniform sampler2D concrete:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 at;
varying vec3 tint;
void vertex(){
    at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    tint=pow(COLOR.rgb,vec3(2.18));
}
float hash(vec2 p){
    vec3 m=fract(vec3(p.x,p.y,p.x)*vec3(0.1088,0.1421,0.1028));
    m+=dot(m,m.zxy+32.12);
    return fract((m.x+m.z)*m.y);
}
float seam(vec2 p,vec2 w){
    vec2 d=abs(fract(p+0.5)-0.5);
    vec2 aa=max(fwidth(p),vec2(0.0001));
    vec2 line=(1.0-smoothstep(w,w+aa,d))*(1.0-smoothstep(vec2(0.06),vec2(0.46),aa));
    return max(line.x,line.y);
}
void fragment(){
    int k=int(UV2.x+0.5);
    float far_field=smoothstep(22.0,126.0,length(VERTEX));
    float lamp=UV2.y;
    vec3 c=tint;
    vec3 glow=vec3(0.0);
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    vec3 dir=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
    float sky=smoothstep(-0.06,0.57,dir.y);
    float damp=wet*max(0.0,(mat3(INV_VIEW_MATRIX)*n).y);
    float rough=0.662;
    float metal=0.0;
    if(k==0){
        rough=0.4;
        metal=0.18;
        float grime=texture(concrete,UV*vec2(0.49,0.209)).g;
        c*=0.812+grime*1.05;
        c+=0.014*sky;
        // Paint joints and rivet heads at the pedestrian eye level.
        float flank=smoothstep(0.85,0.97,abs((mat3(INV_VIEW_MATRIX)*n).x));
        vec2 plate=vec2((at.z-247.0)*0.25,(at.y-58.0)/1.934);
        float joints=seam(plate,vec2(0.002,0.004));
        float rivet=length(vec2(abs(fract(plate.x+0.5)-0.5)*4.0-0.081,(fract(plate.y*8.0)-0.5)*0.242));
        float head=1.0-smoothstep(0.019,0.033,rivet);
        c*=1.0-flank*(1.0-smoothstep(11.0,38.0,length(VERTEX)))*(0.21*joints+0.22*head);
        glow=c*vec3(0.79,0.275,0.19)*night*lamp*(0.484+0.492*far_field);
        lamp=0.0;
    }else if(k==1){
        float stone=texture(concrete,UV/4.671).r;
        float moss=texture(granite,UV*vec2(0.137,0.032)).g;
        float moisture=1.0-smoothstep(0.045,3.85,at.y);
        c*=clamp(0.44+2.57*stone+0.58*moss,0.402,1.56);
        c*=1.0-seam(UV/vec2(4.09,1.985),vec2(0.0031,0.009))*0.18;
        c*=mix(vec3(1.0),vec3(0.274,0.323,0.254),moisture);
        rough=0.817-moisture*0.322;
    }else if(k==2){
        rough=0.389;
        metal=0.47;
        c*=0.831+1.18*texture(concrete,UV*vec2(2.5,0.194)).g;
        c+=0.025*sky;
    }else if(k==3){
        float a=texture(asphalt,at.xz/6.326).g;
        float u=abs(at.x-1545.0);
        float x=abs(fract((u-0.975)/3.71+0.5)-0.5)*3.71;
        float z=fract((at.z+0.391)/10.5);
        float dashed=1.0-smoothstep(0.455,0.464,z);
        float edge=step(u,1.015)+step(11.76,u);
        float marks=max(1.0-smoothstep(0.067,0.094,abs(u-0.878)),1.0-smoothstep(0.075,0.098,abs(u-12.133)));
        marks=max(marks,dashed*(1.0-smoothstep(0.053,0.082,x))*(1.0-clamp(edge,0.0,1.0)));
        c*=0.548+3.88*a;
        c=mix(c,vec3(0.837,0.817,0.678),marks*0.882);
        rough=0.784;
        float zpool=abs(fract((at.z+0.095)/34.2+0.5)-0.5)*2.0;
        glow=night*vec3(1.0,0.638,0.233)*c*(0.11+0.37*(1.0-smoothstep(0.0,0.76,zpool)));
    }else if(k==4){
        vec2 st=at.xz/vec2(0.747,0.468);
        st.x+=0.5*mod(floor(st.y),2.0);
        float tile=texture(granite,at.xz/3.643).g;
        c*=clamp(tile*4.18+0.379,0.32,1.452);
        c*=0.853+hash(floor(st))*0.218;
        c*=1.0-0.47*seam(st,vec2(0.004,0.011));
        rough=0.546;
        float x=abs(abs(at.x-1545.0)-17.75);
        float z=abs(fract(at.z/34.2+0.5)-0.5);
        glow=night*vec3(1.0,0.576,0.22)*c*(0.19+0.26*(1.0-smoothstep(0.0,0.43,z))+0.062*x);
    }else if(k==5){
        rough=0.196;
        metal=0.374;
        c*=0.45+0.487*sky;
        glow=vec3(0.042,0.077,0.109)*(1.0-night)*sky;
        glow+=vec3(1.0,0.726,0.437)*lamp*night;
        lamp=0.0;
    }else if(k==6){
        float bias=hash(floor(at.xz/vec2(0.317,0.421)));
        c*=0.818+0.32*bias;
        rough=0.24;
    }else if(k==7){
        // Lower level outer windows on the two moving trainsets.
        float room=abs(fract((UV.x+0.615)/1.81+0.5)-0.5);
        float glass=1.0-smoothstep(0.372,0.427,room);
        c=mix(c,vec3(0.027,0.066,0.084)*(0.62+sky),glass);
        glow=glass*vec3(0.911,0.774,0.551)*(0.23+night*0.54);
        rough=0.272;
    }else if(k==8){
        vec3 rock_tex=texture(rock,UV/18.4).rgb;
        c*=clamp(rock_tex*3.35+0.37,vec3(0.317),vec3(1.286));
        c*=0.49+0.51*smoothstep(0.04,4.13,at.y);
        rough=0.89;
    }else if(k==9){
        // A distant facade is a single plane per side. Recesses, individual
        // window lights and floor bands are drawn analytically.
        vec3 style=fract(tint*vec3(12.92,7.39,15.11));
        float office=step(0.474,style.b);
        vec2 p=UV/vec2(2.684+style.y*0.804,3.248+style.x*0.361);
        vec2 zone=floor(p);
        float id=hash(zone+42.173*floor(at.xz/138.3));
        vec2 edge=abs(fract(p)-vec2(0.509,0.452));
        vec2 pixel=max(fwidth(p)*0.416,vec2(0.021));
        float annex=step(0.45,fract((zone.x+0.383)*0.261));
        float groove=1.0-smoothstep(0.049,0.093,abs(fract((p.x+0.383)*0.261)-0.434));
        vec2 pane=mix(vec2(0.351,0.276),vec2(0.283,0.396),annex)+vec2(0.077,0.041)*office;
        vec2 mask=1.0-smoothstep(pane-pixel,pane+pixel,edge);
        float aperture=mask.x*mask.y;
        float band=1.0-smoothstep(0.042,0.137,abs(fract(p.y)-0.923));
        float bay=1.0-smoothstep(0.039,0.07,abs(fract(p.x*0.16667)-0.04166));
        float curtain=step(0.83,fract(id*11.027));
        c*=1.0-0.293*band-0.28*annex-0.176*groove;
        vec3 glass=mix(vec3(0.047,0.085,0.102),vec3(0.055,0.119,0.159),office);
        c=mix(c,glass*(0.539+0.477*sky+0.391*id)+vec3(0.128,0.101,0.068)*curtain,aperture);
        c=mix(c,tint*0.732,bay*0.684);
        c*=0.732-0.168*night;
        float on=smoothstep(0.574,0.631,id);
        vec3 hue=mix(vec3(1.0,0.666,0.356),vec3(0.567,0.764,1.0),step(0.843,id));
        glow=aperture*hue*night*on*(0.118+0.511*id)*(1.0-0.523*bay);
        glow+=night*office*vec3(0.167,0.368,0.584)*groove*0.31;
        rough=0.428;
        metal=0.216;
    }else if(k==10){
        float foliage=texture(grass,UV/9.35).g;
        c*=clamp(0.29+foliage*5.26,0.381,1.348);
        rough=0.955;
    }else if(k==11){
        lamp*=0.656+0.344*far_field;
        rough=0.33;
        metal=0.117;
        c*=0.67+0.92*texture(granite,UV*0.221).g;
    }
    rough*=1.0-damp*0.54;
    c*=1.0-0.19*damp;
    glow+=damp*vec3(0.101,0.123,0.149)*sky*(1.0-night*0.77);
    NORMAL=n;
    ROUGHNESS=rough;
    METALLIC=metal;
    ALBEDO=c;
    EMISSION=glow+c*(lamp<0.0?-lamp:night*lamp);
}
"""

var g:Kit
var world
var surface:=ShaderMaterial.new()
var glass:=ShaderMaterial.new()
var canopy:=ShaderMaterial.new()
var font:Font
var display:Font
var rng:=RandomNumberGenerator.new()
var _trains:Array[Node3D]=[]
var _time:=0.0
var teleport:=Vector3.INF
var _look:=Vector3.INF

func build(w)->void:
	world=w
	rng.seed=597482
	var shader:=Shader.new()
	shader.code=SKIN
	surface.shader=shader
	for item in [["concrete","concrete_wall_004"],["granite","concrete_pavement_02"],["asphalt","asphalt_02"],["grass","leafy_grass"],["rock","pavement_04"]]:
		surface.set_shader_parameter(item[0],load("res://assets/surface/"+item[1]+"_Diffuse.jpg"))
	glass.shader=load("res://shaders/transit_glass.gdshader")
	canopy.shader=load("res://shaders/transit_green.gdshader")
	canopy.set_shader_parameter("flora",load("res://assets/crown/elm.png"))
	if ResourceLoader.exists("res://assets/sans.ttf"):font=load("res://assets/sans.ttf")
	if ResourceLoader.exists("res://assets/serif.ttf"):display=load("res://assets/serif.ttf")
	g=Kit.new([surface,surface,glass])
	g.push(Vector3(AXIS,0,0))
	_spans()
	_crown()
	_supports()
	_promenade()
	_lifts()
	g.pop()
	_shore(0)
	_shore(1)
	_downstream()
	_ring_line()
	update_time(14.0,0.0)

func _emit(title:String,limit:=0.0,shadow:=true)->void:
	g.put(self,title,limit,shadow)

func _inscription(at:Vector3,face:Vector3,msg:String,ht:float,shade:int,limit:float,serif:=false)->void:
	var glyph:=Label3D.new()
	glyph.name="BridgeInscription"
	glyph.text=msg
	glyph.font=display if serif else font
	glyph.font_size=16 if ht>3.0 else 112
	glyph.pixel_size=ht/glyph.font_size
	glyph.double_sided=false
	glyph.outline_size=1 if ht>3.0 else 0
	glyph.outline_modulate=g.color(shade)
	glyph.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glyph.modulate=g.color(shade)
	glyph.position=g.xf*at
	var n:=g.xf.basis*face
	glyph.rotation.y=atan2(n.x,n.z)
	glyph.visibility_range_end=limit
	glyph.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glyph)

func update_time(_hour:float,dark:float)->void:
	surface.set_shader_parameter("night",dark)
	glass.set_shader_parameter("night",dark)
	canopy.set_shader_parameter("night",dark)
	var rain:bool=world is Object and "weather" in world and world.weather==2
	surface.set_shader_parameter("wet",1.0 if rain else 0.0)

func stops()->Array:
	return [
		{"name":"朝天门大桥 · 钢桁拱","pos":Vector3(AXIS-PATH,58.094,-77.306),"look":Vector3(1545.0,94.413,61.833),"desc":"沿红色钢拱走向江心。桥头两侧的直梯可以往返桥面和滨江步道。"},
		{"name":"朝天门大桥 · 两江回望","pos":Vector3(1525.839,58.094,241.689),"look":Vector3(862.0,49.738,216.441),"desc":"倚着上游一侧的栏杆，回望朝天门码头、来福士和两江汇流处。"}
	]

func _entry(p:Vector3)->int:
	if absf(absf(p.x-AXIS)-PATH)>3.655:return -1
	if minf(absf(p.y-7.0),absf(p.y-WALK))>1.34:return -1
	for j in 2:
		var offset:float=(p.z-TOWERS[j])*(1.0 if j==0 else -1.0)
		if offset>2.23 and offset<10.617:return j
	return -1

func hint(p:Vector3)->String:
	var j:=_entry(p)
	if j<0:return ""
	if p.y>36.0:return BANKS[j]+"桥头  ·  下到滨江步道"
	return "朝天门长江大桥  ·  乘直梯上桥"

func interact(p:Vector3)->String:
	var j:=_entry(p)
	if j<0:return ""
	var side:=-1.0 if p.x<AXIS else 1.0
	var dir:=1.0 if j==0 else -1.0
	var up:=p.y<36.0
	teleport=Vector3(AXIS+side*PATH,WALK+0.079 if up else 7.081,TOWERS[j]+dir*8.361)
	_look=teleport+(Vector3(-side*13.611,10.839,dir*109.064) if up else Vector3(-11.836,1.389,dir*15.163))
	return "朝天门长江大桥  ·  沿人行道可步行过江" if up else BANKS[j]+"滨江步道"

func teleport_look()->Vector3:return _look

func _spans()->void:
	# The two main ties carry separate road and rail decks. Each eye bar on
	# the outside is picked out by a much narrower warm cove light.
	var mid:=(START+END)*0.5
	var length:=END-START
	g.b(0,ROAD-0.691,mid,30.38,1.202,length,BROWN,0,0.677)
	g.b(0,ROAD-0.119,mid,26.291,0.239,length,0x585a5c,3,0.102)
	g.b(0,ROAD+0.301,mid,0.657,0.637,length,GRAY,1,0.121)
	g.b(0,ROAD+0.713,mid,0.109,0.172,length,SLATE,2,0.231)
	g.b(0,LOWER-0.629,mid,30.35,1.227,length,BROWN,0,0.594)
	g.b(0,LOWER-0.078,mid,12.86,0.16,length,GRAY,1,0.219)
	for s:float in [-1.0,1.0]:
		g.b(s*12.983,ROAD+0.401,mid,0.622,0.842,length,LIMESTONE,1,0.219)
		g.b(s*12.978,ROAD+0.915,mid,0.274,0.184,length,STEEL,2,0.295)
		g.b(s*14.514,ROAD-0.297,mid,3.433,1.519,length,RED,0,0.922)
		g.b(s*16.235,ROAD-0.814,mid,0.171,0.156,length,0xff8545,11,1.593)
		g.b(s*14.509,LOWER-0.151,mid,1.646,1.865,length,RED,0,0.976)
		g.b(s*15.38,LOWER+0.563,mid,0.159,0.186,length,CORAL,11,1.405)
		for x in [3.149,4.575]:
			g.b(x*s,LOWER+0.116,mid,0.126,0.2,length,STEEL,2,0.164)
		g.b(s*10.217,LOWER+0.498,mid,0.289,0.941,length,GRAY,1,0.217)
		g.b(s*11.355,LOWER+6.977,mid,0.398,0.532,length,BROWN,0,0.467)
		g.b(s*14.279,LOWER+1.007,mid,0.166,0.134,length,STEEL,2,0.248)
		for offset in [2.2,7.75,12.4]:
			g.b(s*offset,LOWER-1.422,mid,0.413,0.572,length,BURGUNDY,0,0.392)
	# A lateral lattice continues through both side spans. On the approach
	# viaducts this changes to prestressed concrete beams and posts.
	for j in 3:
		var a:float=[START,CENTER-SPAN-SIDE,CENTER+SPAN+SIDE][j]
		var b:float=[CENTER-SPAN-SIDE,CENTER+SPAN+SIDE,END][j]
		var count:=roundi((b-a)/(12.0 if j==1 else 18.6))
		for i in range(count):
			var from:=lerpf(a,b,float(i)/count)
			var to:=lerpf(a,b,float(i+1)/count)
			var z:=(from+to)*0.5
			g.b(0,ROAD-1.318,from,37.478,0.842,0.542,RED if j==1 else GRAY,0 if j==1 else 1,0.455)
			g.b(0,LOWER-1.251,from,30.741,0.694,0.593,BROWN if j==1 else GRAY,0 if j==1 else 1,0.436)
			for s:float in [-1.0,1.0]:
				var x:=s*OFF
				if j==1:
					g.b(x,51.347,from,0.566,10.669,0.675,RED,0,0.839)
					g.beam(Vector3(x,45.984,from),Vector3(x,57.112,z),0.771,0.806,RED,0,1.088)
					g.beam(Vector3(x,57.112,z),Vector3(x,45.984,to),0.775,0.808,RED,0,1.088)
					g.b(s*14.884,46.688,from,0.227,1.916,1.681,ORANGE,0,0.993)
					if i%2==1:g.b(s*14.873,55.765,z,0.233,0.446,1.21,LIGHT,11,1.691)
				else:
					g.b(s*13.594,51.386,from,1.233,11.351,1.567,LIMESTONE,1,0.394)
					for y in [LOWER-0.32,ROAD-0.256]:
						g.b(s*14.226,y,z,2.911,2.073,to-from,LIMESTONE,1,0.312)
				if i%3==0:
					g.b(s*6.49,LOWER+3.81,from,0.25,7.636,0.242,STEEL,2,0.236)
					g.b(s*4.126,LOWER+6.497,from,4.827,0.133,0.194,STEEL,2,0.241)
	_emit("DoubleDeckTiedGirder")

func _lower(d:float)->float:
	var u:=absf(d)
	if u<=SPAN:
		return SPRING+128.0*(1.0-(u/SPAN)*(u/SPAN))
	var t:=minf(1.0,(u-SPAN)/84.0)
	return lerpf(SPRING,LOWER-0.328,1.0-(1.0-t)*(1.0-t))

func _upper(d:float)->float:
	var u:=absf(d)
	var top:=SPRING+142.0
	var cut:=221.0
	var drop:=0.001389
	if u<=cut:return top-drop*u*u
	# The upper chord reverses curvature just outside the main arch.
	var t:=clampf((u-cut)/121.0,0.0,1.0)
	var s:=1.0-t
	return lerpf(top-drop*cut*cut,ROAD-0.079,smoothstep(0.0,1.0,t))-2.0*drop*cut*121.0*t*s*s

func _crown()->void:
	var rungs:Array[float]=[]
	for i in range(-30,31):rungs.append(float(i)*12.0)
	for j in range(rungs.size()-1):
		var a:=rungs[j]
		var b:=rungs[j+1]
		var za:=CENTER+a
		var zb:=CENTER+b
		var ya:=_upper(a)
		var yb:=_upper(b)
		var la:=_lower(a)
		var lb:=_lower(b)
		for s:float in [-1.0,1.0]:
			var x:=s*OFF
			var p:=Vector3(x,la,za)
			var q:=Vector3(x,lb,zb)
			var u:=Vector3(x,ya,za)
			var v:=Vector3(x,yb,zb)
			var outdoor:=X*s*1.108
			var warm:=GOLD if absf(a)<249.0 else 0xff8053
			g.beam(p,q,2.081,2.286,RED,0,1.072)
			g.beam(u,v,2.131,2.337,ORANGE,0,1.183)
			g.beam(u+outdoor+Y*0.674,v+outdoor+Y*0.674,0.211,0.235,warm,11,2.739)
			g.beam(p+outdoor-Y*0.748,q+outdoor-Y*0.748,0.217,0.244,CORAL,11,2.129)
			g.beam(p,u,0.818,0.813,RED,0,1.035)
			if j%2==0:g.beam(p,v,1.082,1.132,RED,0,1.185)
			else:g.beam(u,q,1.082,1.132,RED,0,1.185)
			for point:Vector3 in [p,u]:
				g.b(x,point.y,point.z,2.362,2.805,2.628,RED,0,1.095)
				if j%2==0 and point==u:
					g.b(x+s*1.207,point.y+0.617,point.z,0.256,0.616,0.647,0xffda97,11,2.95)
			if la>ROAD+3.7:
				# The hangers terminate at the lower nodes, never through the
				# parapet or the public path beyond the truss.
				for side:float in [-1.0,1.0]:
					var z:=za+side*0.263
					var rod:=Vector3(x,ROAD+0.453,z)
					g.rod(rod,Vector3(x,la-0.495,z),0.138,BROWN,0,0.871,5)
					g.b(x,ROAD+1.447,z,0.269,2.197,0.278,RED,0,1.036)
				g.b(x,ROAD+0.583,za,1.166,1.101,1.593,RED,0,0.908)
				g.b(x,ROAD+2.622,za,0.57,0.269,0.976,GRAY,2,0.361)
				g.b(x,la-1.041,za,1.144,1.216,1.858,BROWN,0,0.897)
			if absf(absf(a)-SPAN)<0.1:
				g.b(x,SPRING-0.461,za,4.076,2.763,4.56,RED,0,0.982)
				g.b(x,SPRING-1.9,za,4.23,0.556,4.955,STEEL,2,0.473)
		if minf(ya,yb)>ROAD+7.2:
			g.b(0,ya-0.32,za,29.549,1.028,1.199,RED,0,0.919)
			for side:float in [-1.0,1.0]:
				var from:=Vector3(side*OFF,ya-0.31,za)
				var next:=Vector3(-side*OFF,yb-0.31,zb)
				g.beam(from,next,0.669,0.668,BROWN,0,0.781)
				if j%2==0:
					g.beam(from-Y*0.573,from-X*side*3.958-Y*0.573,0.262,0.242,LIGHT,11,1.769)
		if minf(la,lb)>ROAD+6.692 and j%2==1:
			g.b(0,la+0.324,za,29.87,1.108,1.269,RED,0,0.977)
			for s:float in [-1.0,1.0]:
				g.beam(Vector3(s*OFF,ya-0.521,za),Vector3(s*7.728,la+0.198,za),0.798,0.668,RED,0,0.851)
		if la<LOWER-2.1 and j%2==0:
			g.b(0,la+0.24,za,28.341,0.909,1.219,BROWN,0,0.627)
	for s:float in [-1.0,1.0]:
		g.b(s*OFF,SPRING+143.552,CENTER,0.816,0.918,0.915,BURGUNDY,2,0.419)
		g.b(s*OFF,SPRING+144.158,CENTER,0.481,0.631,0.492,0xff2519,11,-2.987)
		for end:float in [-1.0,1.0]:
			var z:=CENTER+end*SPAN
			for d:float in [-1.0,1.0]:
				g.beam(Vector3(s*OFF,SPRING+0.552,z),Vector3(s*OFF,ROAD-0.691,z+d*22.0),1.579,1.473,RED,0,0.982)
				g.beam(Vector3(s*OFF+s*0.827,SPRING+0.552,z),Vector3(s*OFF+s*0.827,ROAD-0.691,z+d*22.0),0.179,0.19,0xff6b32,11,1.665)
	_emit("ChaotianmenArch")
	# White characters on dark red plaques, one on each side of the bridge.
	for s:float in [-1.0,1.0]:
		g.b(s*16.031,51.297,CENTER,0.738,5.45,40.988,BURGUNDY,0,0.746)
		for edge in [-1.0,1.0]:
			g.b(s*16.482,51.297+2.622*edge,CENTER,0.088,0.142,41.063,BRASS,2,1.26)
		_inscription(Vector3(s*16.966,51.332,CENTER),X*s,"朝 天 门 长 江 大 桥",4.179,0xffebc2,1583.0)
	_emit("BridgeName",1725.0,false)
	# In distant views a cable pair is thinner than a pixel. Give each
	# pair a combined silhouette, retaining the real rods close to the path.
	for j in range(-18,19):
		var d:=12.0*j
		var y:=_lower(d)
		if y<=ROAD+3.7:continue
		for s:float in [-1.0,1.0]:
			var foot:=Vector3(s*OFF,ROAD+0.453,CENTER+d)
			var crown:=Vector3(s*OFF,y-0.385,CENTER+d)
			g.q(foot-Z*0.462,crown-Z*0.462,crown+Z*0.462,foot+Z*0.462,0x9b3121,0,1.073)
	var strands:=g.put(self,"DistantHangers",2034.0,false)
	strands.visibility_range_begin=207.0
	strands.visibility_range_begin_margin=14.0

func _cap(z:float,base:float,top:float,width:float,r:float,col:int)->void:
	# Rounded cutwaters at the waterline and above the navigation channel.
	var ring:Array[Vector3]=[]
	for s:float in [1.0,-1.0]:
		for i in range(10):
			var angle:=PI*(i/9.0-0.5)
			ring.append(Vector3(s*(width+cos(angle)*r),base,z+s*sin(angle)*r))
	for i in range(ring.size()):
		var a:=ring[i]
		var b:=ring[(i+1)%ring.size()]
		var up:=Y*(top-base)
		g.q(a,b,b+up,a+up,col,1,0.226)
		g.q(a+up,b+up,Vector3(0,top,z),Vector3(0,top,z),col,1,0.242)

func _gate_pier(z:float,top:float,chief:bool)->void:
	var r:=5.83 if chief else 4.522
	var thick:=6.7 if chief else 5.2
	var outer:=14.286
	var hole:=outer-thick*0.5
	_cap(z,-3.1,1.629,outer,r,0x908879)
	_cap(z,1.573,2.449,outer,r*0.926,GRAY)
	for s:float in [-1.0,1.0]:
		var h:=top-2.443
		g.b(s*outer,2.441+h*0.5,z,thick,h,r*1.481,LIMESTONE,1,0.31)
		g.b(s*outer,3.029,z,thick+1.285,1.42,r*1.753,0xa69681,1,0.231)
		g.b(s*outer,top-0.917,z,thick+1.496,1.834,r*1.896,GRAY,1,0.325)
		g.b(s*outer,top-0.256,z,thick+1.89,0.576,r*1.941,LIMESTONE,1,0.346)
		g.b(s*outer,top-0.601,z,thick+1.997,0.188,r*1.963,0xffb96a,11,1.618)
		for d:float in [-1.0,1.0]:
			var x:=s*(outer+thick*0.5+0.067)
			g.b(x,1.889+h*0.5,z+d*r*0.536,0.244,h-2.987,0.411,WHITE,1,0.353)
			g.b(x+s*0.153,1.968+h*0.5,z+d*r*0.542,0.091,h-3.017,0.171,LIGHT,11,1.809)
			g.b(x,top-3.405,z+d*0.731,0.236,3.028,0.584,0xac3723 if d>0 else WHITE,11,0.537)
		var beacon:=Vector3(s*(outer+thick*0.5+0.379),4.053,z)
		g.b(beacon.x,beacon.y,z,0.55,1.387,1.496,INK,2,0.209)
		g.b(beacon.x+s*0.292,beacon.y,z,0.158,1.107,1.117,0xf23b1e if z<CENTER else 0x45d793,11,2.149)
	var middle_height:=top-2.349
	var drop:=minf(middle_height-4.93,7.21)
	for i in range(15):
		var a:=PI*i/15.0
		var b:=PI*(i+1)/15.0
		var left:=Vector3(cos(a)*hole,middle_height-drop*(1.0-sin(a)),z)
		var right:=Vector3(cos(b)*hole,middle_height-drop*(1.0-sin(b)),z)
		var edge:=Z*r*0.46
		g.q(left-edge,right-edge,right+edge,left+edge,0x8b8b82,1,0.253)
		for s:float in [-1.0,1.0]:
			var p:=left+edge*s
			var q:=right+edge*s
			g.q(p,q,Vector3(q.x,top-0.241,q.z),Vector3(p.x,top-0.241,p.z),LIMESTONE,1,0.279)
			g.beam(p,q,0.259,0.205,GOLD,11,1.78)
	g.b(0,top-0.501,z,30.979,0.878,r*1.123,LIMESTONE,1,0.281)
	if not chief:
		for y in [12.335,26.962]:
			g.b(0,y,z,27.562,1.661,3.414,LIMESTONE,1,0.238)

func _supports()->void:
	for j in 2:
		var d:=-1.0 if j==0 else 1.0
		var start:=CENTER+(SPAN+SIDE)*d
		_gate_pier(CENTER+SPAN*d,SPRING-2.128,true)
		_gate_pier(start,LOWER-1.512,false)
		var count:=5 if j==0 else 7
		var end:float=TOWERS[j]
		for i in range(1,count):
			var z:=lerpf(start,end,float(i)/count)
			_cap(z,-3.052,1.921,9.21,4.246,0x918f80)
			g.b(0,43.189,z,30.467,2.981,3.871,LIMESTONE,1,0.219)
			g.b(0,43.43,z,30.569,0.167,4.015,LIGHT,11,1.337)
			for s:float in [-1.0,1.0]:
				var x:=s*9.186
				g.b(x,21.92,z,3.887,40.626,3.969,GRAY,1,0.214)
				g.b(x,2.518,z,4.661,1.446,4.69,SLATE,1,0.199)
				g.b(x,40.339,z,4.416,3.386,4.592,GRAY,1,0.204)
				g.beam(Vector3(x,34.895,z),Vector3(x+s*4.916,42.819,z),2.189,2.236,GRAY,1,0.276)
				g.beam(Vector3(x,34.895,z),Vector3(x-s*5.729,42.826,z),1.896,2.218,GRAY,1,0.293)
				for off in [-1.108,1.108]:
					g.b(x+s*1.966,22.791,z+off,0.134,36.974,0.217,0xffb56a,11,1.21)
	_emit("TriumphalPiers")

func _handrail(s:float,start:float,end:float)->void:
	var z:=(start+end)*0.5
	var length:=end-start
	var outside:=s*19.861
	var inside:=s*15.644
	g.wall(outside,WALK+0.86,z,0.193,1.813,length+0.128)
	g.wall(inside,WALK+0.916,z,0.363,1.937,length+0.128)
	g.b(outside,WALK+0.085,z,0.296,0.176,length,LIMESTONE,1,0.224)
	g.b(inside,WALK+0.165,z,0.315,0.341,length,GRAY,1,0.231)
	g.b(inside,WALK+0.897,z,0.144,0.169,length,RED,0,0.836)
	g.b(inside,WALK+0.811,z,0.074,0.068,length,0xff9050,11,1.286)
	g.b(inside,WALK+0.509,z,0.063,0.065,length,STEEL,2,0.239)
	g.rod(Vector3(outside,WALK+1.245,start),Vector3(outside,WALK+1.245,end),0.073,0xb3bbb6,2,0.362,8)
	g.b(outside,WALK+1.162,z,0.097,0.061,length,LIGHT,11,0.872)
	for y in [0.254,0.482,0.712,0.942]:
		g.b(outside,WALK+y,z,0.047,0.048,length,0xa4aba7,2,0.193)
	var n:=maxi(1,roundi(length/3.684))
	for i in n:
		var pos:=lerpf(start,end,float(i)/n)
		g.b(outside,WALK+0.651,pos,0.103,1.142,0.096,0xb5b5ac,2,0.378)
		if i%2==0:
			g.b(inside,WALK+0.593,pos,0.097,0.658,0.104,RED,0,0.633)
		if i%4==0:
			g.b(outside,WALK+0.297,pos,0.15,0.264,0.169,GRAY,2,0.383)
		if i%7==2:
			g.b(outside,WALK+0.971,pos,0.191,0.276,0.245,INK,2,0.237)
			g.b(outside-s*0.098,WALK+0.977,pos,0.052,0.16,0.154,LIGHT,11,1.449)

func _streetlight(side:float,z:float)->void:
	var x:=side*12.982
	var foot:=Vector3(x,ROAD+0.779,z)
	var apex:=foot+Y*8.37
	g.rod(foot,apex,0.147,0x968779,2,0.245,6,0.074)
	g.b(x,ROAD+1.372,z,0.423,1.091,0.425,BROWN,0,0.491)
	g.b(x,ROAD+2.107,z,0.268,0.282,0.269,BRASS,2,0.527)
	g.beam(apex-Y*1.143,apex-X*side*2.14+Y*0.557,0.129,0.139,STEEL,2,0.313)
	g.beam(apex,apex-X*side*2.147+Y*0.573,0.097,0.112,STEEL,2,0.253)
	g.b(x-side*2.567,apex.y+0.537,z,1.321,0.132,0.459,SLATE,2,0.392)
	g.b(x-side*2.579,apex.y+0.452,z,1.152,0.058,0.38,0xffedce,11,2.682)
	g.b(x-side*2.572,apex.y+0.397,z,0.815,0.039,0.241,0xfff6de,11,2.92)

func _promenade()->void:
	var a:float=ENDS[0]
	var b:float=ENDS[1]
	var z:=(a+b)*0.5
	var length:=b-a
	for s:float in [-1.0,1.0]:
		var x:=s*PATH
		g.b(x,WALK-0.269,z,4.649,0.538,length,0xb6ae9c,4,0.178)
		g.wall(x,WALK-0.425,z,4.671,0.85,length+0.123)
		g.b(x,WALK-0.871,z,4.463,0.862,length,0x99211b,0,0.796)
		g.b(s*20.036,WALK-0.397,z,0.248,0.699,length,RED,0,0.948)
		g.b(s*20.151,WALK-0.221,z,0.119,0.149,length,0xffba5e,11,1.941)
		g.b(s*16.476,WALK+0.011,z,0.341,0.022,length,0xb39151,11,0.272)
		for off in [-0.094,0.0,0.094]:
			g.b(s*(16.477+off),WALK+0.024,z,0.042,0.011,length,0xd8bb77,11,0.337)
		for i in range(74):
			var pos:=a+i*19.177
			g.b(s*19.339,WALK+0.009,pos,0.296,0.019,0.571,0x505a59,2,0.24)
			g.b(x,WALK+0.004,pos+2.667,4.539,0.011,0.049,0x60635b,2,0.191)
			g.beam(Vector3(14.671*s,ROAD-2.907,pos),Vector3(19.379*s,ROAD-0.811,pos),0.342,0.405,RED,0,0.921)
	_emit("PedestrianDeck")
	for j in range(9):
		var p:=lerpf(a,b,j/9.0)
		var q:=lerpf(a,b,(j+1)/9.0)
		for s:float in [-1.0,1.0]:_handrail(s,p,q)
		_emit("Parapets",1292.0,false)
	for s:float in [-1.0,1.0]:
		for i in range(-11,30):
			var pos:=float(i)*34.2
			var distance:=absf(pos-CENTER)
			if absf(distance-246.0)<23.0:continue
			_streetlight(s,pos)
	_emit("TrussLanterns",1450.0,false)

func _river_rail(z:float)->void:
	var x0:=1495.0-AXIS
	var x1:=1600.0-AXIS
	var mid:=(x0+x1)*0.5
	g.wall(mid,7.839,z,x1-x0+0.134,1.737,0.192)
	for y in [7.189,7.509,7.763,8.212]:
		g.b(mid,y,z,x1-x0+0.175,0.065,0.069,0xc4c5b9,2,0.297)
	g.b(mid,8.154,z,x1-x0+0.125,0.026,0.042,0xffcc85,11,1.259)
	for j in range(32):
		var x:=lerpf(x0,x1,j/31.0)
		g.b(x,7.589,z,0.103,1.221,0.106,0xa3a799,2,0.404)
		g.b(x,7.067,z,0.253,0.135,0.252,SLATE,2,0.288)

func _lifts()->void:
	_river_rail(-380.46)
	_river_rail(1000.48)
	for j in 2:
		var stop:float=TOWERS[j]
		g.push(Vector3(0,0,stop),0.0 if j==0 else PI)
		for s:float in [-1.0,1.0]:
			_lift(s*PATH,j)
		_interchange(j)
		g.pop()
	_emit("RiverfrontGates",992.0)

func _lift(x:float,j:int)->void:
	g.b(x,35.113,0,5.439,56.222,7.641,0x567678,5,0.11)
	g.wall(x,35.127,0,5.483,56.253,7.846)
	g.b(x,62.874,0,6.068,0.992,8.161,BROWN,0,0.685)
	g.b(x,63.339,0,6.306,0.122,8.326,CORAL,11,1.928)
	for d:float in [-1.0,1.0]:
		for s:float in [-1.0,1.0]:
			g.b(x+s*2.761,35.104,d*3.865,0.389,56.218,0.383,LIMESTONE,1,0.29)
			g.b(x+s*2.969,35.117,d*3.839,0.053,56.217,0.099,GOLD,11,1.206)
		g.b(x+d*2.772,35.063,0,0.201,55.444,0.213,STEEL,2,0.252)
		for i in range(10):
			var y:=11.683+i*4.554
			g.b(x+d*2.744,y,0,0.177,0.244,7.851,0x778783,2,0.192)
			g.b(x,y,d*3.874,5.739,0.276,0.126,0x88918b,2,0.247)
			if d*(1 if i%2 else -1)>0.0:
				g.beam(Vector3(x-2.629,y,3.882),Vector3(x+2.629,y+4.556,3.882),0.188,0.179,GRAY,2,0.198)
			else:
				g.beam(Vector3(x-2.629,y+4.556,3.882),Vector3(x+2.629,y,3.882),0.188,0.179,GRAY,2,0.198)
	g.b(x,33.689,3.983,0.147,45.442,0.158,STEEL,2,0.247)
	g.b(x,56.799,3.968,5.993,2.366,0.253,RED,0,0.94)
	_inscription(Vector3(x,56.786,4.119),Z,BANKS[j]+"  ·  桥 头",0.742,LIGHT,468.0,true)
	for y:float in [7.0,WALK]:
		g.b(x,y+2.156,3.913,4.733,4.31,0.183,LIMESTONE,1,0.34)
		g.b(x,y+1.381,4.039,2.885,2.719,0.138,INK,2,0.141)
		for side:float in [-1.0,1.0]:
			g.b(x+side*0.627,y+1.269,4.157,1.241,2.516,0.134,0xa6b3b2,2,0.416)
			g.b(x+side*0.634,y+1.623,4.239,0.731,1.341,0.048,0x233b41,5,0.083)
			g.b(x+side*0.629,y+1.195,4.271,0.731,0.098,0.021,GOLD,11,0.753)
			g.b(x+side*1.369,y+1.289,4.185,0.061,2.512,0.062,0xa4ffd6,11,-0.728)
		g.b(x+1.632,y+1.345,4.106,0.249,0.544,0.144,INK,2,0.119)
		for side in [-1.,1.]:
			g.b(x+1.632,y+1.354+side*0.116,4.187,0.118,0.118,0.028,0xb7ffe1 if side<0 else WHITE,11,-0.851)
		g.b(x,y+3.274,4.088,4.872,0.911,0.319,SIGN,11,0.422)
		g.b(x,y+4.169,4.954,5.817,0.27,2.461,RED,0,0.835)
		g.b(x,y+4.071,6.134,5.876,0.128,0.203,GOLD,11,1.55)
		g.b(x,y+4.004,5.227,4.209,0.072,0.306,LIGHT,11,1.733)
		var text:String="↑　朝天门长江大桥" if y<10.0 else "↓　"+BANKS[j]+"滨江步道"
		_inscription(Vector3(x,y+3.376,4.277),Z,text,0.391,WHITE,109.0)
		_inscription(Vector3(x,y+3.027,4.283),Z,"BRIDGE  LIFT" if y<10.0 else "RIVERSIDE  WALK",0.153,LIGHT,89.0)
		g.b(x,y+0.018,5.337,3.893,0.041,1.341,0xaca99f,4,0.227)
		for i in range(3):
			g.b(x,y+0.042,5.675+i*0.128,3.731,0.019,0.041,0xddaf45,11,0.476)

func _interchange(j:int)->void:
	# The bridge approaches end under a covered urban interchange. Traffic
	# can recycle in shadow between the portal and the rear concourse.
	var depth:=24.0 if j==0 else 12.74
	var front:=-2.34
	var rear:=front-depth
	var mid:=front-depth*0.5
	g.b(0,23.273,mid,30.9,32.553,depth,0x948979,1,0.267)
	g.wall(0,23.236,mid,30.946,32.582,depth)
	for k in range(6):
		var z:=lerpf(front,rear,float(k)/5.0)
		g.b(0,52.784,z,31.47,0.755,0.353,SLATE,2,0.339)
		g.b(0,64.653,z,33.491,0.972,0.395,SLATE,2,0.386)
		for s:float in [-1.0,1.0]:
			g.b(s*8.07,64.096,z,12.361,0.059,0.288,LIGHT,11,1.327)
			g.b(s*15.241,51.472,z,0.953,25.38,0.984,LIMESTONE,1,0.398)
	for k in range(6):
		var y:=9.807+k*4.921
		g.b(0,y,front+0.125,30.889,2.811,0.319,0x324b50,5,0.188)
		g.b(0,y+1.696,front+0.349,30.771,0.303,0.648,LIMESTONE,1,0.318)
		for i in range(11):
			g.b((i-5)*2.914,y,front+0.301,0.087,2.833,0.146,STEEL,2,0.34)
	for s:float in [-1.0,1.0]:
		g.b(15.619*s,51.616,mid,0.678,24.261,depth,SLATE,1,0.328)
		g.b(15.785*s,23.718,mid,0.846,33.49,depth,0x817767,9,0.121)
		g.b(13.607*s,25.687,front+0.484,1.162,37.296,1.234,LIMESTONE,1,0.432)
		g.b(13.274*s,25.687,front+1.114,0.116,36.293,0.152,LIGHT,11,1.353)
		g.b(8.037*s,62.887,front+0.224,11.323,1.71,0.268,GREEN,11,0.551)
		_inscription(Vector3(8.037*s,62.92,front+0.391),Z,"↑　"+("江北  ·  五里店" if j==0 else "南岸  ·  弹子石"),0.812,WHITE,267.0)
		g.b(s*16.482,51.932,mid,1.315,25.241,depth+0.159,LIMESTONE,1,0.279)
		g.b(s*17.183,51.937,mid,0.091,21.842,depth-1.116,0x54747d,9,0.173)
		g.b(s*17.184,64.48,mid,0.209,0.277,depth+1.117,GOLD,11,1.323)
		# Two ground-level seats and porcelain planters flank the river lift.
		for x:float in [24.8,37.36]:
			g.b(s*x,7.357,4.487,3.971,0.655,1.327,GRAY,1,0.331)
			g.b(s*x,7.691,4.487,4.185,0.151,1.499,LIMESTONE,1,0.341)
			g.b(s*x,7.767,4.487,3.961,0.086,1.251,0x5c603e,10,0.171)
			g.wall(s*x,7.34,4.487,4.072,0.721,1.412)
			world.tree(g.xf*Vector3(s*x,7.781,4.487),5.86 if x<30.0 else 8.97,5)
		g.b(s*31.063,7.399,4.407,4.731,0.521,0.584,0x896345,11,0.31)
		g.wall(s*31.063,7.337,4.407,4.731,0.693,0.584)
	g.b(0,40.836,mid,31.721,3.181,depth,GRAY,1,0.287)
	g.b(0,64.891,mid,34.287,1.196,depth+0.515,GRAY,1,0.286)
	g.b(0,65.481,mid,34.556,0.476,depth+1.019,RED,0,0.838)
	g.b(0,65.49,front+0.576,34.679,0.162,0.141,GOLD,11,1.449)
	g.b(0,52.984,rear-0.268,31.832,22.692,0.53,0x12171b,11,0.076)
	g.b(0,46.07,rear-0.649,32.141,38.247,0.349,0x93867b,9,0.176)

func _ring_line()->void:
	# Scale six-car ring-line trains run on the lower-level tracks. Each car
	# is built once and shared across both directions.
	var cars:Array[ArrayMesh]=[]
	for lead in [false,true]:
		g.b(0,1.621,0,2.993,2.736,18.971,0xe3e5df,11,0.373)
		g.b(0,3.164,0,2.783,0.489,18.39,0x859391,2,0.215)
		g.b(0,0.41,0,2.622,0.626,18.04,0x485155,2,0.163)
		for side:float in [-1.,1.]:
			var x:=side*1.502
			g.b(x,2.079,0,0.08,1.253,18.766,0xb4c6cd,7)
			g.b(x,1.212,0,0.092,0.326,18.96,0xf0bc40,11,0.799)
			g.b(x,2.837,0,0.084,0.143,18.792,0xc7c4b1,11,0.594)
			for pos in [-6.467,-2.203,2.203,6.467]:
				g.b(x,1.55,pos,0.126,2.406,0.137,SLATE,2,0.192)
		if lead:
			g.b(0,1.942,9.541,2.671,1.656,0.286,0x274046,5,0.145)
			g.b(0,0.804,9.563,2.737,0.492,0.286,0xd09b29,11,0.854)
			for s:float in [-1.0,1.0]:
				g.b(s*0.947,1.018,9.733,0.507,0.227,0.154,0xf5e7c6,11,-1.493)
		cars.append(g.mesh())
	for dir in 2:
		var unit:=Node3D.new()
		unit.name="RingLine"
		add_child(unit)
		for i in 6:
			var car:=MeshInstance3D.new()
			car.mesh=cars[1 if i==0 or i==5 else 0]
			car.name="EMULowerDeck"
			car.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.visibility_range_end=1494.0
			car.visibility_range_end_margin=34.0
			car.position.z=(2.5-i)*19.49
			if i==5:car.rotation.y=PI
			unit.add_child(car)
		_trains.append(unit)
	_process(0.0)

func _process(dt:float)->void:
	_time+=dt
	for j in _trains.size():
		var dir:=1.0 if j==0 else -1.0
		var unit:=_trains[j]
		var travel:=fposmod(_time*(16.37+j*0.281)+[529.0,1165.0][j],END-START+152.0)
		var center:float=(START-76.0+travel if j==0 else END+76.0-travel)
		unit.rotation.y=0.0 if j==0 else PI
		unit.position=Vector3(AXIS-dir*3.861,LOWER+0.148,center)
		for car:MeshInstance3D in unit.get_children():
			var z:=center+car.position.z*dir
			car.visible=z>=START+9.476 and z<=END-9.476

func _bend(x:float,j:int)->float:
	var base:=-380.0 if j==0 else 1000.0
	var d:=-1.0 if j==0 else 1.0
	var t:=maxf(0.0,x-1927.094)
	var bank:=smoothstep(0.0,212.0,t)*(79.0+68.0*sin(t*0.00314+j*PI*0.79)+30.0*sin(t*0.00916-j*0.58))
	return base+d*maxf(0.0,bank)

func _turnaround(j:int,x0:float,d:float,z0:float)->void:
	# The rideable public quays end on level turning courts. A light parapet
	# closes each promenade before the less detailed downstream shoreline.
	var depth:=80.0 if j==0 else 115.0
	var height:=23.0 if j==0 else 42.0
	var width:=1927.112-x0
	var x:=x0+width*0.5
	var z:=z0+d*depth*0.5
	g.b(x,3.22,z,width,7.493,depth,0xaca89f,1,0.278)
	g.b(x,6.917,z,width,0.166,depth,0xb4aa98,4,0.179)
	g.wall(x,3.0,z,width,8.0,depth)
	var first:=Vector3(x0,7,z0+d*0.459)
	var corner:=Vector3(x0+width-0.34,7,z0+d*0.459)
	var back:=Vector3(x0+width-0.34,7,z0+d*(depth-0.28))
	for couple in [[first,corner],[corner,back]]:
		var a:Vector3=couple[0]
		var b:Vector3=couple[1]
		var mid:=(a+b)*0.5
		g.wall(mid.x,7.929,mid.z,0.198,1.914,a.distance_to(b)+0.128,Basis.looking_at(b-a))
		for h in [0.141,0.44,0.777,1.165]:g.beam(a+Y*h,b+Y*h,0.064,0.071,WHITE,2,0.257)
		for i in range(19):
			var p:=a.lerp(b,float(i)/18.0)
			g.b(p.x,p.y+0.572,p.z,0.133,1.167,0.128,STEEL,2,0.337)
	var length:=930.0 if j==0 else 55.0
	var outer:=z0+d*depth
	g.b(x,(height-7.0)*0.5+7.0,outer+d*1.719,width,height-7.0,3.491,0x8a8479,1,0.166)
	g.wall(x,(height-7.0)*0.5+7.0,outer+d*1.721,width,height-7.0,3.49)
	g.wall(x0+0.106,height+0.913,outer+d*length*0.5,0.257,1.956,length)
	for h in [0.264,0.698,1.157]:g.b(x0+0.112,height+h,outer+d*length*0.5,0.069,0.066,length,WHITE,2,0.273)
	for i in range(8):
		var pos:=Vector3(x0+width-4.244,7.0,z0+d*(4.953+i*(depth-11.3)/7.0))
		g.b(pos.x,7.252,pos.z,2.309,0.535,2.314,GRAY,1,0.272)
		g.wall(pos.x,7.252,pos.z,2.332,0.526,2.309)
		world.tree(pos+Y*0.492,7.66+i*0.633,5 if i%2==0 else 1)
	for i in range(4 if j==0 else 1):
		var p:=Vector3(x0+3.587+i*14.245,7,z0+d*7.655)
		g.b(p.x,9.106,p.z,0.089,4.226,0.094,SLATE,2,0.316)
		g.b(p.x,11.313,p.z,0.292,0.459,0.31,0xffdfb0,11,2.183)
		g.b(p.x,11.621,p.z,0.476,0.151,0.485,SLATE,2,0.252)
		g.b(p.x+2.981,7.356,p.z,3.14,0.465,0.577,0x83532d,11,0.393)
		g.wall(p.x+2.981,7.288,p.z,3.199,0.607,0.606)

func _bank_section(x:float,j:int,d:float)->Array[Vector3]:
	var z:=_bend(x,j)
	var slope:=0.5+0.5*sin(0.0085*x+0.76*j)
	var ridge:=0.5+0.5*sin(x*0.00628+2.111*j)
	var head:=Vector3(x,0.0,z)
	return [
		head-Y*1.064,head+Z*d*7.5+Y*1.266,head+Z*d*16.22+Y*6.492,
		head+Z*d*17.24+Y*8.145,head+Z*d*29.71+Y*8.166,
		head+Z*d*51.21+Y*(21.556+4.636*slope),head+Z*d*79.891+Y*(32.024+2.058*slope),
		head+Z*d*173.114+Y*(44.152+13.176*slope),head+Z*d*251.723+Y*(55.183+18.91*slope),
		head+Z*d*368.535+Y*(81.516+44.591*ridge),head+Z*d*621.644+Y*(104.912+121.66*ridge),
		head+Z*d*902.648+Y*(135.866+102.614*ridge)
	]

func _shore(j:int)->void:
	var d:=-1.0 if j==0 else 1.0
	var edge:=1860.0 if j==0 else 1910.0
	var bank:=-380.0 if j==0 else 1000.0
	_turnaround(j,edge,d,bank)
	_emit("QuayTurnaround",2157.0)
	# The hills behind the city are stepped toward the water and kept
	# separate from the flyover and the navigable shipping channel.
	var col:=[0x7a7160,0x99896b,0x776e5e,0x8e8a79,0x556748,0x496745,0x6e7463,0x617354,0x54694b,0x476047,0x47594c]
	var kinds:=[8,8,1,1,10,10,8,10,10,10,10]
	var first:=_bank_section(1927.094,j,d)
	for i in range(48):
		var x:=1927.094+float(i+1)*39.62
		var last:=_bank_section(x,j,d)
		for k in range(first.size()-1):
			g.q(first[k],last[k],last[k+1],first[k+1],col[k],kinds[k],0.083,Vector2(x,0))
		g.beam(first[3]+Y*0.912,last[3]+Y*0.912,0.275,0.244,0xffb85a,11,1.462)
		g.beam(first[6]+Y*0.312,last[6]+Y*0.312,0.494,0.297,0xf4d7a7,11,1.339)
		if i<31:
			var p:=first[4].lerp(last[4],0.515)
			g.b(p.x,p.y+2.514,p.z,0.133,4.982,0.156,SLATE,2,0.228)
			g.b(p.x,p.y+5.178,p.z,0.603,0.617,0.674,0xffd188,11,2.212)
		first=last
	_emit("DownriverEmbankment",3714.0,false)
	var tones:=[0xafa89b,0x839598,0x7f7b74,0x849ba6,0xa7aeae,0x818486,0x967e65,0x9b9f98]
	for row in 3:
		for i in range(31):
			var x:=edge+102.416+i*51.724+rng.randf_range(-5.1,5.04)
			var offset:float=[77.0,163.72,268.743][row]
			var h0:float=[16.947,31.492,43.21][row]
			var z:=_bend(x,j)+(offset+rng.randf_range(-19.4,25.2))*d
			var high:=0.5+0.5*sin(x*0.02371+j*2.94+row)
			var h:=rng.randf_range(0.62,1.26)*(47.6+64.3*high+row*14.17)
			if row==1 and i%8==2:h+=38.96
			if (x>2857.0 and i%4==1) or (j==1 and row==2 and i%3==0):continue
			var w:=rng.randf_range(21.38,37.894)
			var dep:=rng.randf_range(18.624,36.488)
			var tint:int=tones[rng.randi()%tones.size()]
			var rot:=Basis(Y,rng.randf_range(-0.197,0.201))
			g.b(x,h0+h*0.5,z,w,h,dep,tint,9,0.083,rot)
			g.b(x,h0+h,z,w+1.089,1.638,dep+1.204,0x676d6b,2,0.189,rot)
			g.b(x,h0+h+3.96,z,w*0.627,6.661,dep*0.532,0x89877c,1,0.135,rot)
			if i%3==1 or h>108.0:
				g.b(x,h0+h-1.055,z,w+1.197,0.705,dep+1.211,LIGHT if i%2==0 else 0x7ccad3,11,1.417,rot)
				g.b(x+w*0.312,h0+h*0.366,z+d*dep*0.464,w*0.48,h*0.736,dep*0.529,tint,9,0.057,rot)
			if i%4==2 and row==0:
				g.b(x,h0+11.227,z-d*11.711,w+6.034,22.734,dep*1.222,tint,9,0.144,rot)
	_emit("DownriverTowers",3712.0,false)

func _terrace(z:float)->Array[Vector3]:
	# Meet the eastern foothills at x=1930 / y=38. At either end the
	# retaining wall folds around a level courtyard on the public bank.
	var span:=minf(smoothstep(-380.0,-254.0,z),1.0-smoothstep(861.0,1000.0,z))
	var bend:=89.0-43.0*cos((z-111.0)*0.00654)-18.0*sin(z*0.0159)
	var depth:=span*bend
	var x:=1927.426-depth
	var r:=0.5+0.5*sin(z*0.02616)
	var v:=0.5+0.5*cos(0.01436*z+2.731)
	var rise:=sin(0.00751*z)*3.634
	var bench:=7.0+span*(1.719+r)
	var trail:=20.614+rise+1.362*v
	return [
		Vector3(x,-2.334,z),Vector3(x+depth*0.074,1.168,z),Vector3(x+depth*0.147,3.867,z),
		Vector3(x+depth*0.159,bench,z),Vector3(x+depth*0.333,bench+0.066,z),
		Vector3(x+depth*0.491,trail-2.958+1.389*r,z),Vector3(x+depth*0.542,trail,z),
		Vector3(x+depth*0.628,trail+0.046,z),Vector3(x+depth*0.786,trail+6.921+3.54*r,z),
		Vector3(x+depth*0.962,42.631+rise+14.55*v,z),Vector3(1956.852,53.144+13.752*v+8.79*r,z),
		Vector3(2032.62,68.492+22.661*r+23.592*v,z)
	]

func _downstream()->void:
	# The downstream sweep is composed in depth, with two levels of
	# wharfs, wooded cuts, a street wall, several residential ridges and
	# the shared Nanshan backdrop. Keep the navigation channel clear.
	var colors:=[0x857766,0xb0a38d,0x887e6c,0x9a968c,0x647353,0x9c927e,0x7e796f,0x667b51,0x526a47,0x667853,0x51694a]
	var kinds:=[8,8,1,1,10,1,1,10,10,10,10]
	var a:=_terrace(-380.0)
	for i in range(75):
		var z:=lerpf(-380.0,1000.0,(i+1)/75.0)
		var b:=_terrace(z)
		for k in range(a.size()-1):
			g.q(a[k],b[k],b[k+1],a[k+1],colors[k],kinds[k],0.112,Vector2(z,k*9.46))
		# Most of the quay trim lies below the pixel threshold at the
		# upstream viewpoint. A narrow continuous strip keeps it legible.
		g.q(a[3]-Y*0.713,b[3]-Y*0.713,b[3]+Y*0.273,a[3]+Y*0.273,0xffb75a,11,1.283)
		var p:=a[3]*0.67+b[3]*0.33
		g.b(p.x,p.y+2.867,p.z,0.182,5.809,0.236,SLATE,2,0.133)
		g.b(p.x,p.y+5.916,p.z,0.879,0.767,1.392,0xffd889,11,2.287)
		if i>2 and i<72:
			g.q(a[6]-Y*1.061-X*0.073,b[6]-Y*1.061-X*0.073,b[6]+Y*0.157,a[6]+Y*0.157,0xf1b068,11,0.671)
		a=b
	# Superelevated green terraces beyond the playable ends seal the cut
	# between the low riverbank pavements and the eastern mountain tile.
	for j in 2:
		var z:float=-380.0 if j==0 else 1000.0
		var side:float=-1.0 if j==0 else 1.0
		var length:float=80.0 if j==0 else 115.0
		var edge:float=1860.0 if j==0 else 1910.0
		var h:float=23.0 if j==0 else 42.0
		var end:=z+side*length
		var cap:float=-1390.0 if j==0 else 2230.0
		g.b(1930.844,19.494,z+side*length*0.5,6.152,40.733,length+1.038,0x857e6d,1,0.184)
		g.b(1932.441,40.638,z+side*length*0.5,10.531,1.628,length+1.231,0x546a46,10,0.095)
		for i in range(9 if j==0 else 13):
			var p:=z+side*(4.0+8.636*i)
			g.b(1927.419,22.13,p,0.936,30.264,0.842,0x777164,1,0.176)
			g.b(1926.94,12.319,p,0.064,6.59,0.244,0xffbd6c,11,1.139)
		for k in range(32):
			var f:=lerpf(end,cap,k/32.0)
			var to:=lerpf(end,cap,(k+1)/32.0)
			var u:=Vector3(edge,h-0.088,f)
			var v:=Vector3(edge,h-0.088,to)
			var hill:=Vector3(1930.0,47.128+7.643*sin(f*0.031)+15.0*absf(sin(f*0.014)),f)
			var ridge:=Vector3(1930.0,47.128+7.643*sin(to*0.031)+15.0*absf(sin(to*0.014)),to)
			g.q(u,v,ridge,hill,0x607252,10,0.118,Vector2(f,0))
			g.q(hill,ridge,ridge+X*56.0-Y*23.945,hill+X*56.0-Y*23.945,0x4e6b4e,10,0.099,Vector2(f,46.0))
	_emit("HillsideQuays",3906.0,false)
	_skyline()

func _skyline()->void:
	var tints:=[0xa9a7a0,0x948f87,0x97a8aa,0x738894,0xb8afa2,0xb69a7c,0xa9a195,0x818883]
	for row in 3:
		for i in range(34):
			var z:=-307.54+37.913*i+row*4.936+rng.randf_range(-4.57,4.57)
			var a:=_terrace(z)
			var hill:=0.5+0.5*sin(z*0.01586-1.117)
			var group:=0.5+0.5*cos(z*0.0394+1.3*row)
			if group<0.146 and row!=0:continue
			if row==0 and (i%7==1 or i%9==2):continue
			var x:float=[a[7].x+14.87,1944.0,1997.76][row]+rng.randf_range(-3.71,7.876)
			var base:float=[a[7].y-1.855,33.661,42.22][row]
			var high:float=[17.374+22.56*group,35.671+47.56*hill+16.611*group,51.11+94.391*hill+29.65*group][row]
			var h:=high*rng.randf_range(0.78,1.117)
			var w:=rng.randf_range(19.061,28.795)
			var dep:=rng.randf_range(20.266,31.779)
			var rot:=Basis(Y,rng.randf_range(-0.243,0.261))
			var tint:int=tints[(floori(i/3.0)+row*2)%tints.size()]
			g.b(x,base+h*0.5,z,w,h,dep,tint,9,0.046,rot)
			g.b(x,base+h+0.831,z,w+0.783,1.778,dep+0.736,0x717774,2,0.197,rot)
			if row==0:
				g.b(x-3.642,base+7.583,z,w+6.548,15.293,dep+5.665,0x756d60,9,0.126,rot)
				if i%5==0:g.b(x-3.733,base+15.142,z,w+6.735,0.938,dep+5.759,0xffbe61,11,1.074,rot)
			else:
				var crown:=rng.randf_range(4.717,11.922)
				g.b(x,base+h+crown*0.5,z,w*0.702,crown,dep*0.648,tint,9,0.123,rot)
				if i%4==1 or hill>0.846:
					g.b(x,base+h-0.617,z,w+1.349,1.104,dep+1.123,LIGHT if row==1 else 0x92cce6,11,1.139,rot)
					g.b(x-w*0.343,base+h*0.441,z-dep*0.317,w*0.546,h*0.882,dep*0.525,tint,9,0.064,rot)
	_emit("YangtzeBend",3904.0,false)
	_river_woods()

func _river_woods()->void:
	# The downstream slopes are outside the walking volume. At this scale
	# each tree crown is three branching sprays in a single foliage batch.
	var leaves:=Kit.Batch.new()
	var greens:=[0x325237,0x465f37,0x374f38,0x566f38,0x636f3f,0x415b32,0x6d743f,0x655a31]
	for i in range(196):
		for belt in 4:
			var z:=-358.0+(i+rng.randf_range(0.03,0.95))*6.798
			if belt==1 and sin(z*0.075)+rng.randf()<0.381:continue
			var a:=_terrace(z)
			var step:int=[4,5,7,8][belt]
			var root:=a[step].lerp(a[step+1],rng.randf_range(0.02,0.76))
			var h:=rng.randf_range(7.639,14.356)*(0.65 if belt==1 else 1.0+0.097*belt)
			_canopy(leaves,root,h,greens[rng.randi()%greens.size()])
	for side in 2:
		for i in range(55):
			var z:float=-394.0-i*16.535 if side==0 else 1006.0+i*13.256
			var x:=1930.762+rng.randf_range(0.0,8.162)
			if side==0 and z< -460.0:x-=38.568
			var h:=rng.randf_range(10.872,21.362)
			_canopy(leaves,Vector3(x,40.639,z),h,greens[rng.randi()%greens.size()])
	var mesh:=ArrayMesh.new()
	leaves.add(mesh,canopy)
	var woods:=MeshInstance3D.new()
	woods.name="RiversideWoodland"
	woods.mesh=mesh
	woods.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	woods.visibility_range_end=2459.0
	woods.visibility_range_end_margin=44.0
	add_child(woods)

func _canopy(leaves:Kit.Batch,p:Vector3,h:float,rgb:int)->void:
	var axis:=rng.randf_range(-0.618,0.618)
	var col:=g.color(rgb)
	for k in 3:
		var angle:=axis+float(k-1)*0.963
		var reach:=Vector3(sin(angle),0.0,cos(angle))
		var skew:=Vector3(-reach.z,0.0,reach.x)
		var span:=reach*rng.randf_range(0.483,0.622)*h
		var direction:=reach*float(k-1)*rng.randf_range(0.223,0.348)*h
		var low:=p-Y*(0.193*h)
		var high:=p+direction+Y*h*(1.063 if k==1 else 0.772)
		var normal:=(skew+Y*0.564).normalized()
		var id:=rng.randi()%4
		var tile:=Vector2(id%2,id>>1)
		leaves.quad(low-span,high-span,high+span,low+span,normal,col,tile,Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN)
