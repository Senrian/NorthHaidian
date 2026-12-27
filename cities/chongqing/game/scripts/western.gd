extends Node3D
## Two scenery bridges and a pair of enclosed landing stages at the west
## end of the walk. The bridge decks and shipping equipment are scenery.
##
## The west-bank apartments, freight crane and ferry landing are local
## scenery. Tunnel mouths and clock-driven deck traffic are compressed
## to fit the walk, without access to the elevated ramps or boarding.
## The five steel spans at Niujiaotuo are compressed from 68/80/88/80/68 m.
## https://zfcxjw.cq.gov.cn/cqcjdag/csjy/202503/t20250307_14381409.html
## https://dfz.cq.gov.cn/zqlswh/rwby_417819/202407/t20240704_13346821.html
## https://epaper.cqrb.cn/cqrb/2021-06/22/004/cqrb20210622004.pdf
## Shibanpo uses two separate decks. Its upstream companion retains the
## aligned piers except at the original sixth pier under the navigation span.
## https://dfz.cq.gov.cn/zqlswh/rwby_417819/202405/t20240516_13210280.html
## https://cbridge.com.cn/newsinfo/6068804.html
## https://m.fx361.com/news/2014/0209/19578723.html

const Kit=preload("res://scripts/transit_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const NORTH:=Vector3(-1769.0,0.0,-208.0)
const SOUTH:=Vector3(-1626.5,0.0,787.5)
const YAW:=-0.096
const STREET:=46.98
const JADE:=0x467877
const SEA:=0x518c92
const IRON:=0x365a64
const RED:=0x943c2c
const SLATE:=0x6b7173
const STEEL:=0x999e9f
const CHALK:=0xd8d1bf
const STONE:=0xb7afa0
const CLAY:=0x8d8273
const UMBER:=0x664c3c
const PALE:=0xb2c0c5
const GLASS:=0x536972
const INK:=0x202e34
const BRASS:=0xc2a668
const GOLD:=0xffc36d
const AZURE:=0x7dcaf7
const LAMP:=0xffe3ae

# One opaque pass for the far banks and bridges. The two painted trusses
# use indirect blue-white light, the T frames use a gentle amber wash.
const SURFACE:="""
shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float night=0.0;
uniform float wet=0.0;
uniform sampler2D concrete:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D granite:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wood:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 at;
varying vec3 tint;
void vertex(){
    // Road traffic uses an offset per vehicle, shared by every vertex.
    // Recycling happens inside the dark tunnel mouths at each end.
    if(UV2.x>10.5){
        bool jialing=VERTEX.z<200.0;
        vec3 axis=jialing?vec3(0.0,0.0,1.0):vec3(-0.095853,0.0,0.995396);
        float len=jialing?534.02:663.61;
        float velocity=jialing?12.131:14.752;
        float distance_m=mod(abs(UV2.y)+TIME*velocity,len)-0.5*len;
        VERTEX+=axis*((jialing?4.11:8.57)+sign(UV2.y)*distance_m);
    }
    at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    tint=pow(COLOR.rgb,vec3(2.18));
}
float window_seed(vec2 p){
    vec3 a=fract(vec3(p.x,p.y,p.y)*vec3(0.0972,0.1738,0.1152));
    a+=dot(a,a.zyx+25.319);
    return fract(a.z*(a.y+a.x));
}
void fragment(){
    int k=int(UV2.x+0.5);
    vec3 c=tint;
    vec3 n=FRONT_FACING?NORMAL:-NORMAL;
    vec3 emission=vec3(0.0);
    float power=UV2.y;
    float rough=0.79;
    float metal=0.0;
    float sky=smoothstep(-0.14,0.65,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n)).y);
    float damp=(1.0-smoothstep(0.32,4.31,at.y))*0.61;
    float haze=smoothstep(53.0,412.0,length(VERTEX));
    if(k==0 || k==1){
        float wall=texture(concrete,UV*vec2(0.239,0.178)).g;
        float age=texture(granite,UV*vec2(0.187,0.028)).r;
        c*=clamp(0.338+2.981*wall+0.466*age,0.327,1.264);
        vec2 line=abs(fract(UV/vec2(4.72,2.18)+0.5)-0.5);
        c*=1.0-0.173*(1.0-step(0.009,min(line.x,line.y)))*(1.0-haze);
        c*=1.0-damp;
        vec3 light=k==0?vec3(1.0,0.68,0.267):vec3(0.373,0.751,1.0);
        emission=c*light*power*night;
        rough=0.736;
    }else if(k==2 || k==3){
        c*=0.751+1.51*texture(concrete,UV*vec2(0.196,0.336)).g;
        rough=0.404;
        metal=0.347;
        vec3 light=k==2?vec3(0.232,0.54,0.994):c;
        emission=night*light*power;
    }else if(k==4){
        rough=0.491;
        emission=c*power*night;
    }else if(k==5){
        vec2 p=UV/vec2(2.911,3.165);
        vec2 edge=abs(fract(p+0.05)-0.5);
        vec2 aa=max(fwidth(p)*0.468,vec2(0.024));
        float band=step(0.863,fract(p.y))+0.5*step(0.797,fract(p.x*0.25));
        float suite=step(0.52,fract(floor(p.x)*0.252));
        vec2 half_size=mix(vec2(0.284,0.316),vec2(0.38,0.249),suite);
        vec2 field=1.0-smoothstep(half_size-aa,half_size+aa,edge);
        float hole=field.x*field.y;
        float id=window_seed(floor(p)+floor(at.xz/192.0)*47.3);
        float on=smoothstep(0.61,0.74,id);
        c*=0.657-0.16*band-0.088*suite;
        c=mix(c,vec3(0.056,0.098,0.127)*(0.27+0.65*sky+0.431*id),hole);
        emission=night*hole*on*mix(vec3(1.0,0.686,0.364),vec3(0.596,0.831,1.0),step(0.862,id))*power;
        rough=0.498;
        metal=0.213;
    }else if(k==6){
        c*=0.409+2.483*texture(granite,UV/23.1).g;
        c*=1.0-damp;
        rough=0.89;
        emission=night*c*power;
    }else if(k==7){
        float leaves=texture(grass,UV*vec2(0.068,0.057)).g;
        float patches=texture(granite,at.xz*0.011).g;
        c*=clamp(0.173+3.411*leaves+1.879*patches,0.407,1.412);
        rough=0.96;
        emission=night*c*power;
    }else if(k==8){
        c*=0.216+0.747*sky;
        rough=0.25;
        metal=0.389;
        emission=vec3(1.0,0.746,0.41)*power*night;
    }else if(k==9){
        c*=0.513+1.817*texture(wood,UV*vec2(0.319,0.982)).r;
        rough=0.725;
        emission=c*power*night;
    }else if(k==10){
        float rib=0.5+0.5*cos(UV.x*17.628);
        c*=0.789+0.201*rib*(1.0-haze);
        rough=0.48;
        metal=0.3;
        emission=c*power*night;
    }
    if(k>=11){
        rough=0.37;
        metal=0.31;
        if(k==12)c*=0.36+0.651*sky;
        if(k==13)emission=night*1.481*c;
        if(k==14)emission=night*0.973*c;
        if(k==15)emission=night*vec3(0.431,0.321,0.183);
    }
    float rain=wet*max(0.0,(mat3(INV_VIEW_MATRIX)*n).y);
    NORMAL=n;
    METALLIC=metal;
    ROUGHNESS=max(0.21,rough*(1.0-0.28*damp-0.36*rain));
    ALBEDO=c*(1.0-0.172*rain);
    EMISSION=emission+vec3(0.06,0.09,0.11)*rain*sky*(1.0-night);
}
"""

var g:Kit
var world
var skin:=ShaderMaterial.new()
var leaves:=Kit.Batch.new()
var woods:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var font:Font

func build(host)->void:
	world=host
	rng.seed=19660922
	var sh:=Shader.new()
	sh.code=SURFACE
	skin.shader=sh
	for p in [["concrete","concrete_wall_004"],["granite","concrete_pavement_02"],["wood","life_rough_wood"],["grass","leafy_grass"]]:
		skin.set_shader_parameter(p[0],load("res://assets/surface/"+p[1]+"_Diffuse.jpg"))
	woods.shader=load("res://shaders/transit_green.gdshader")
	woods.set_shader_parameter("flora",load("res://assets/crown/elm.png"))
	if ResourceLoader.exists("res://assets/sans.ttf"):font=load("res://assets/sans.ttf")
	g=Kit.new([skin,skin,skin])
	_niujiaotuo()
	_shibanpo()
	_landing(Vector3(-1497.3,0,-380.0),0.0,true)
	_landing(Vector3(-1366.9,0,1000.0),PI,false)
	_western_hills(false)
	_western_hills(true)
	_city_end()
	_finish_woods()
	update_time(13.0,0.0)

func update_time(_hour:float,dark:float)->void:
	skin.set_shader_parameter("night",dark)
	woods.set_shader_parameter("night",dark)
	skin.set_shader_parameter("wet",1.0 if world is Object and "weather" in world and world.weather==2 else 0.0)

func _emit(title:String,limit:float,details:=false)->void:
	var n:=g.put(self,title,limit,false)
	if details:n.layers=2

func _nameplate(at:Vector3,n:Vector3,text:String,size:float,limit:float)->void:
	var sign:=Label3D.new()
	sign.position=g.xf*at
	var axis:=g.xf.basis*n
	sign.rotation.y=atan2(axis.x,axis.z)
	sign.text=text
	sign.font=font
	sign.font_size=18 if size>2.0 else 65
	sign.pixel_size=size/sign.font_size
	sign.outline_size=1
	sign.outline_modulate=Color("ffedc3")
	sign.modulate=Color("fff6da")
	sign.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sign.double_sided=false
	sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.visibility_range_end=limit
	sign.layers=2
	add_child(sign)

func _cap(z:float,y0:float,y1:float,span:float,r:float,tint:int,cool:bool)->void:
	# Tangent half-circles cap the up- and downstream faces.
	var rim:Array[Vector3]=[]
	for side:float in [1.0,-1.0]:
		for i in range(7):
			var a:=PI*(i/6.0-0.5)
			rim.append(Vector3((span+r*cos(a))*side,y0,z+r*sin(a)*side))
	var up:=Y*(y1-y0)
	for j in rim.size():
		var a:=rim[j]
		var b:=rim[(j+1)%rim.size()]
		g.q(a,b,b+up,a+up,tint,1 if cool else 0,0.264)
		g.q(a+up,b+up,Vector3(0,y1,z),Vector3(0,y1,z),tint,0,0.153)

func _pier(z:float,top:float,steel:bool,old:=true)->void:
	var kind:=1 if steel else 0
	var light:=AZURE if steel else GOLD
	_cap(z,-2.71,1.264,6.795,3.758,0x837d70,steel)
	_cap(z,1.258,2.414,6.755,3.393,STONE,steel)
	if steel:
		_cap(z,2.32,top-1.677,5.722,2.677,STONE,true)
		_cap(z,top-1.906,top-0.672,6.57,3.105,CHALK,true)
		g.b(0,top-0.341,z,17.72,0.704,5.129,0x877b68,0,0.298)
		for side:float in [-1.0,1.0]:
			g.b(8.259*side,top*0.557,z,0.387,top-6.558,1.413,PALE,1,0.521)
			g.b(8.556*side,top*0.557,z,0.096,top-6.497,0.333,AZURE,4,0.785)
			g.b(9.689*side,top-1.274,z,0.148,0.367,2.861,LAMP,4,0.973)
			g.b(7.283*side,top+0.302,z,2.481,0.637,3.28,IRON,3,0.318)
	else:
		var thick:=2.621 if old else 1.218
		var offsets:Array=[0.0] if old else [-1.881,1.881]
		g.b(0,3.137,z,13.297,2.271,5.703,0x9f9487,0,0.159)
		for d in offsets:
			var turn:=z+float(d)
			g.b(0,(top+3.965)*0.5,turn,12.118,top-3.746,thick*1.56,CHALK if old else PALE,0,0.344)
			for s:float in [-1.0,1.0]:
				g.b(6.109*s,top*0.5+2.038,turn,0.339,top-4.064,thick*0.727,0x9c9387,0,0.317)
				g.b(6.321*s,top*0.5+2.184,turn,0.207,top-4.768,thick*0.408,light,4,0.58)
				g.beam(Vector3(5.657*s,top-5.604,turn),Vector3(8.484*s,top-0.207,turn),0.856,thick*1.536,STONE,0,0.421)
		g.b(0,top-0.369,z,16.76,1.486,6.221,CHALK,0,0.353)
		g.b(0,top-1.044,z,16.874,0.254,6.293,light,4,0.772)
	# Fluvial navigation marks and maintenance access bands.
	for s:float in [-1.0,1.0]:
		g.b(10.274*s,2.824,z,0.418,1.132,1.373,INK,kind,0.176)
		g.b(10.537*s,2.917,z,0.184,0.731,0.974,0xd94532 if z<0.0 else 0x4fe0a6,4,1.419)

func _road(a:float,b:float,wide:float,cool:bool)->void:
	var mid:=(a+b)*0.5
	var length:=b-a
	var rim:=wide*0.5
	var light:=AZURE if cool else GOLD
	var kind:=1 if cool else 0
	g.b(0,STREET-0.854,mid,wide-0.22,1.217,length,CHALK,kind,0.317)
	g.b(0,STREET-0.133,mid,wide-1.228,0.276,length,0x53595a,kind,0.082)
	g.b(0,STREET+0.354,mid,0.438,0.704,length,0xc3bdaa,kind,0.266)
	for s:float in [-1.,1.]:
		g.b(s*(rim-0.837),STREET-0.026,mid,1.697,0.468,length,STONE,kind,0.305)
		g.b(s*(rim-0.263),STREET+0.451,mid,0.475,0.932,length,STEEL,kind,0.361)
		g.b(s*(rim-0.243),STREET+1.185,mid,0.225,0.235,length,PALE,3,0.293)
		g.b(s*(rim-0.083),STREET-0.463,mid,0.282,0.352,length,light,4,1.061)
		g.b(s*(rim-0.388),STREET-1.217,mid,0.319,0.297,length,IRON if cool else UMBER,3,0.408)
		g.b(s*(rim-1.84),STREET+0.011,mid,0.133,0.014,length,0xf1edde,0,0.174)

func _small_works(a:float,b:float,half:float,cool:bool)->void:
	# Pack railings and raised pedestrian kerbs apart from the long view.
	var n:=roundi((b-a)/4.913)
	for i in range(n):
		var z:=lerpf(a,b,i/float(n))
		for side:float in [-1.0,1.0]:
			var post:=Vector3(side*(half-0.229),STREET+0.636,z)
			g.q(post-Z*0.076,post+Z*0.076,post+Z*0.076+Y*0.626,post-Z*0.076+Y*0.626,STEEL,3,0.309)
			if i%2==1:
				var c:=Vector3(side*4.394,STREET+0.015,z)
				g.q(c-X*0.074-Z*2.143,c+X*0.074-Z*2.143,c+X*0.074+Z*2.143,c-X*0.074+Z*2.143,CHALK,0,0.217)
			if i%3==0:
				g.b(side*(half-0.643),STREET-1.489,z,0.526,0.544,0.514,SLATE,0,0.243)
				g.beam(Vector3(side*(half-0.941),STREET-1.388,z),Vector3(side*(half-3.019),STREET-2.77,z),0.263,0.246,JADE if cool else STONE,3,0.287)
	var lamps:=roundi((b-a-26.0)/28.791)
	for j in range(lamps):
		var z:=lerpf(a+13.437,b-13.437,(j+0.5)/lamps)
		for side:float in [-1.,1.]:
			var x:=side*(half-1.044)
			g.b(x,STREET+4.242,z,0.153,8.426,0.164,SLATE,3,0.274)
			g.b(x,STREET+1.197,z,0.389,2.079,0.417,IRON,3,0.379)
			g.beam(Vector3(x,STREET+7.119,z),Vector3(x-side*2.472,STREET+8.516,z),0.163,0.134,STEEL,3,0.301)
			g.b(x-side*1.596,STREET+8.448,z,3.379,0.181,0.322,STEEL,3,0.274)
			g.b(x-side*2.811,STREET+8.323,z,1.588,0.169,0.483,LAMP,4,1.752)
			if cool:
				g.b(x,STREET+5.871,z,0.338,2.14,0.367,AZURE,4,0.874)
	_emit("QuaysideParapets",903.0,true)

func _portal(z:float,north:bool,cool:bool,elevated:bool)->void:
	# The arch mouths at the peninsula sit just below the high street.
	# The two far mouths rest on the higher bank behind the riverside path.
	g.push(Z*z,0.0 if north else PI)
	var w:=29.8 if cool else 25.5
	var level:=23.0 if cool else 42.0
	var shade:=JADE if cool else UMBER
	var light:=AZURE if cool else GOLD
	if elevated:
		var cap:=60.642 if cool else 58.731
		g.b(0,(level+cap)*0.5,-9.102,w,cap-level,18.218,0x8b887e,0,0.193)
		g.wall(0,(level+cap)*0.5,-9.109,w,cap-level,18.218)
		g.b(0,cap+0.207,-9.066,w+0.761,0.554,18.877,CHALK,0,0.281)
		g.b(0,cap+0.829,-9.041,w+0.451,0.913,18.681,0x536243,7,0.158)
		for h in range(4):
			var y:=lerpf(level+1.43,cap-1.262,h/3.0)
			g.b(0,y,-9.099,w+0.27,0.614,18.462,STONE,0,0.294)
		if cool:
			for i in range(8):
				g.b((i-3.5)*3.428,34.634,0.083,2.63,16.887,0.375,0x49575b,8,0.118 if i%3==1 else 0.044)
			for i in range(4):
				g.b(0,25.66+i*4.473,0.217,28.406,0.411,0.39,STONE,0,0.321)
	else:
		g.b(0,48.884,-1.848,w,7.348,3.724,STONE,0,0.312)
	g.b(0,STREET+2.602,0.291,w,5.722,0.926,0x776d5f,0,0.284)
	g.b(0,STREET+5.594,0.789,w+0.31,0.473,1.458,CHALK,0,0.28)
	g.b(0,STREET+5.676,1.559,w+0.483,0.139,0.107,light,4,1.047)
	g.b(0,STREET-1.338,0.314,w-2.0,2.642,0.77,STONE,0,0.273)
	for s:float in [-1.,1.]:
		var x:=s*4.389
		g.b(x,STREET+2.381,0.809,8.34,4.947,0.148,0x131819,3,0.028)
		g.b(x,STREET+4.989,0.889,8.934,0.327,0.369,STEEL,3,0.321)
		for i in [0,1]:
			g.b(x+(-1.977 if i==0 else 1.977),STREET+4.573,0.95,1.776,0.153,0.131,LAMP,4,1.361)
		g.b(9.792*s,STREET+2.483,0.891,1.672,5.118,0.616,shade,3,0.392)
		g.b(9.77*s,STREET+2.49,1.256,0.216,4.162,0.217,light,4,1.172)
		if elevated:
			g.b(11.66*s,STREET+6.733,0.798,1.517,12.881,1.927,STONE,0,0.337)
			g.b(11.66*s,STREET+9.508,1.811,0.566,5.815,0.194,LAMP,4,0.849)
	if elevated:
		g.b(0,STREET+8.09,0.802,20.19,3.468,1.271,shade,3,0.473)
		_nameplate(Vector3(0,STREET+8.107,1.652),Z,"嘉 陵 江 大 桥" if cool else "重 庆 长 江 大 桥",2.216,614.0)
	g.pop()

func _niujiaotuo()->void:
	g.push(NORTH)
	_road(-262.82,270.61,21.43,true)
	var cuts:Array[float]=[-160.0,-103.3333,-36.6667,36.6667,103.3333,160.0]
	var top:=STREET-2.112
	for i in range(cuts.size()):
		var z:=cuts[i]
		_pier(z,32.064,true)
		for s:float in [-1.0,1.0]:
			var x:=7.914*s
			g.b(x,37.934,z,2.163,10.478,2.091,JADE,2,0.186)
			g.b(x,32.883,z,2.684,1.083,3.037,IRON,3,0.341)
			g.b(x+s*1.149,36.748,z,0.154,7.183,0.528,AZURE,4,0.931)
		if i==cuts.size()-1:break
		var last:=cuts[i+1]
		var divisions:int=[8,8,10,8,8][i]
		for j in divisions:
			var a:=lerpf(z,last,j/float(divisions))
			var b:=lerpf(z,last,(j+1.0)/divisions)
			var u:=2.0*j/divisions-1.0
			var v:=2.0*(j+1)/divisions-1.0
			var y1:=36.758-3.407*u*u
			var y2:=36.758-3.407*v*v
			g.b(0,top+0.133,a,19.945,0.973,0.628,JADE,2,0.211)
			g.b(0,y1+0.339,a,15.971,0.577,0.493,IRON,2,0.162)
			for s:float in [-1.0,1.0]:
				var x:=s*7.914
				var upper:=Vector3(x,top,a)
				var next:=Vector3(x,top,b)
				var foot:=Vector3(x,y1,a)
				var end:=Vector3(x,y2,b)
				g.beam(upper,next,1.216,1.402,SEA,2,0.353)
				g.beam(foot,end,1.128,1.095,JADE,2,0.334)
				g.beam(foot,upper,0.671,0.743,JADE,2,0.244)
				if j%2==0:g.beam(foot,next,0.822,0.813,SEA,2,0.31)
				else:g.beam(upper,end,0.822,0.813,SEA,2,0.31)
				g.b(x,y1,a,1.539,1.693,1.627,IRON,2,0.214)
				g.beam(foot+X*s*0.598-Y*0.305,end+X*s*0.598-Y*0.305,0.116,0.264,AZURE,4,1.007)
				if j%2==0:g.beam(foot,Vector3(-x,y2,b),0.322,0.343,IRON,2,0.12)
	for s:float in [-1.0,1.0]:
		var to:=270.61 if s>0.0 else 262.82
		var mid:=(to+160.0)*0.5
		for x in [-7.11,-2.37,2.37,7.11]:
			g.b(x,STREET-2.017,mid*s,2.094,1.217,to-160.0,STONE,1,0.273)
		for f:float in [-1.0,1.0]:
			var x:=9.554*f
			g.b(x,STREET-1.38,mid*s,0.627,0.941,to-160.0,CHALK,1,0.271)
			g.b(x,STREET+3.242,160.0*s,2.248,6.597,2.652,STONE,0,0.295)
			g.b(x,STREET+6.644,160.0*s,2.683,0.626,3.087,CHALK,0,0.34)
			g.b(x,STREET+7.981,160.0*s,1.787,2.367,1.994,0x8f7262,3,0.374)
			g.b(x,STREET+9.172,160.0*s,2.093,0.292,2.264,BRASS,3,0.687)
			g.b(x,STREET+9.533,160.0*s,1.437,0.466,1.423,LAMP,4,1.159)
			g.b(x+1.168*f,STREET+3.854,160.0*s,0.207,4.91,1.176,SEA,2,0.537)
			g.b(x+1.276*f,STREET+3.854,160.0*s,0.196,4.964,0.267,AZURE,4,1.112)
		var sign_x:=s*8.863
		g.b(sign_x,40.87,0,0.641,4.345,24.331,0x17464a,3,0.438)
		for d:float in [-1.,1.]:
			g.b(sign_x+s*0.339,40.87+2.114*d,0,0.122,0.167,24.443,BRASS,3,0.705)
		_nameplate(Vector3(sign_x+s*0.685,40.882,0),X*s,"嘉 陵 江 大 桥",3.254,1098.0)
	_approach_pier(-226.21,true)
	_approach_pier(215.621,true)
	_emit("NiujiaotuoSteelTruss",2850.0)
	_portal(-262.82,true,true,true)
	_portal(270.61,false,true,false)
	_emit("ShangqingsiApproach",2204.0)
	_small_works(-262.82,270.61,10.71,true)
	_traffic(true,0.0)
	g.pop()

func _girder_profile(z:float,depth:float)->Array[Vector3]:
	return [
		Vector3(-8.433,STREET-1.132,z),
		Vector3(-6.22,STREET-depth+0.422,z),
		Vector3(-5.881,STREET-depth,z),
		Vector3(5.881,STREET-depth,z),
		Vector3(6.22,STREET-depth+0.422,z),
		Vector3(8.433,STREET-1.132,z)
	]

func _tframe(a:float,b:float,old:bool,left_edge:bool,right_edge:bool)->void:
	# A suspended midspan at the older T-frames. On the upstream deck
	# the two haunches join through a much longer steel box section.
	var distance:=b-a
	var long_span:=distance>100.0
	var steps:=20 if long_span else 12
	var main_depth:=12.94 if long_span else (9.636 if distance>52.39 else 8.458)
	var center:=0.316 if long_span else (0.231 if old else 0.123)
	var prev:Array[Vector3]=[]
	for i in range(steps+1):
		var u:=i/float(steps)
		var d:=2.0*u-1.0
		var fraction:=clampf((absf(d)-center)/(1.0-center),0.0,1.0)
		var edge:=(left_edge and d<0.0) or (right_edge and d>0.0)
		var depth:=3.143+(1.341 if edge else main_depth-3.143)*fraction*fraction
		var z:=lerpf(a,b,u)
		var points:=_girder_profile(z,depth)
		if i>0:
			for k in range(5):
				var tint:=PALE if long_span and absf(d)<0.326 else (0xcabfae if old else 0xb5beb9)
				if k==2:tint=0x827f79
				if k==1 or k==3:tint=0xbba676
				g.q(prev[k],points[k],points[k+1],prev[k+1],tint,0,0.386 if k!=2 else 0.146,Vector2(z,0))
			for s:float in [-1.0,1.0]:
				var v:=4 if s>0.0 else 1
				var offset:=X*0.034*s
				g.q(prev[v]+offset,points[v]+offset,points[v]+Y*0.468+offset+X*s*0.12,prev[v]+Y*0.468+offset+X*s*0.12,0xffb253 if old else 0xffde88,4,0.83)
		prev=points
		if old and (i==5 or i==7):
			g.b(0,STREET-2.189,z,13.491,2.339,0.266,SLATE,3,0.253)

func _shibanpo()->void:
	g.push(SOUTH,YAW)
	var cuts:Array[float]=[-194.5]
	for span:float in [86.5,138.0,138.0,138.0,138.0,156.0,174.0,104.5]:
		cuts.append(cuts.back()+span*(389.0/1073.0))
	for old:bool in [true,false]:
		var x:=12.5 if old else -12.5
		g.push(X*x)
		var start:=(-319.64-x*0.09585)/0.995395
		var finish:=(337.9-x*0.09585)/0.995395
		var w:=20.71 if old else 19.67
		_road(start,finish,w,false)
		var spans:=cuts.duplicate()
		if not old:spans.remove_at(6)
		for i in range(spans.size()):
			var z:float=spans[i]
			# At the combined span the deeper root still sits on the same
			# pier axes as the matching T-frame on the older bridge.
			var depth:=8.458
			if not old and (i==5 or i==6):depth=12.94
			if old and (i==5 or i==6 or i==7):depth=9.636
			if i==0 or i==spans.size()-1:depth=4.484
			_pier(z,STREET-depth+0.997,false,old)
			if i<spans.size()-1:_tframe(z,spans[i+1],old,i==0,i==spans.size()-2)
		for pair in [[start,spans.front()],[spans.back(),finish]]:
			var a:float=pair[0]
			var b:float=pair[1]
			for side:float in [-1.0,1.0]:
				g.b(6.375*side,STREET-2.537,(a+b)*0.5,3.821,2.369,b-a,CHALK,0,0.273)
				g.b(8.31*side,STREET-3.427,(a+b)*0.5,0.15,0.291,b-a,GOLD,4,0.657)
		if old:
			g.b(10.596,45.85,5.047,0.525,3.581,25.176,0x843626,3,0.642)
			_nameplate(Vector3(11.275,45.854,5.047),X,"重 庆 长 江 大 桥",2.796,1219.0)
		_approach_pier(-272.71,false)
		_approach_pier(285.39,false)
		_emit("ShibanpoTeeFrames" if old else "ShibanpoBoxGirders",3068.0)
		_portal(start,true,false,false)
		_portal(finish,false,false,true)
		_emit("ShibanpoAbutments",2038.0)
		_small_works(start,finish,w*0.5,false)
		_traffic(false,1.0 if old else -1.0)
		g.pop()
	g.pop()

func _landing(origin:Vector3,angle:float,public_dock:bool)->void:
	g.push(origin,angle)
	var paint:=JADE if public_dock else RED
	var tint:=0x558c81 if public_dock else 0xab5434
	var warm:=LAMP if public_dock else GOLD
	var depth:=42.6
	# The public promenade is at local z<0 and remains clear, including
	# the existing handrail. Both gated gangways start beyond that rail.
	g.b(0,4.831,2.251,52.481,4.303,4.524,CLAY,0,0.194)
	g.b(0,6.93,2.235,52.913,0.227,4.467,STONE,0,0.216)
	g.b(0,0.301,depth,83.833,3.742,15.431,0x463d33,3,0.213)
	g.b(0,2.263,depth,84.487,0.518,15.865,0x9d958b,0,0.316)
	g.b(0,1.889,50.398,84.583,0.292,0.403,0xdb9b48,4,0.399)
	g.b(0,1.117,50.399,84.346,0.779,0.197,paint,3,0.372)
	for s:float in [-1.,1.]:
		var xx:=18.547*s
		var p:=Vector3(xx,7.057,4.128)
		var q:=Vector3(xx,2.507,35.367)
		g.beam(p-Y*0.316,q-Y*0.316,4.279,0.596,SLATE,3,0.214)
		for side:float in [-1.,1.]:
			var off:=X*side*1.951
			g.beam(p+off,q+off,0.194,0.268,paint,3,0.475)
			g.beam(p+off+Y*3.111,q+off+Y*3.111,0.224,0.239,paint,3,0.55)
			g.beam(p+off+Y*1.022,q+off+Y*1.022,0.071,0.095,warm,4,1.044)
			for i in range(10):
				var a:=p.lerp(q,i/10.0)+off
				var b:=p.lerp(q,(i+1)/10.0)+off
				g.b(a.x,a.y+1.543,a.z,0.174,3.17,0.177,paint,3,0.523)
				g.beam(a,b+Y*3.062,0.164,0.158,tint,3,0.394)
				if i%2==1:g.beam(a+Y*3.031,a+Y*3.031-off,0.173,0.146,tint,3,0.426)
		g.beam(p+Y*3.344,q+Y*3.344,4.871,0.181,0x747a74,10,0.238)
		g.b(xx,8.359,4.103,3.611,2.608,0.152,0x425052,10,0.236)
		g.b(xx,8.869,4.031,3.835,0.643,0.164,paint,3,0.476)
		_nameplate(Vector3(xx,8.914,3.897),-Z,"内 部 通 道",0.294,64.0)
	# Glazed waiting shed or the cargo clerk's office under a folded roof.
	var length:=36.816 if public_dock else 24.906
	g.b(0,2.784,41.346,length,0.613,8.762,0x7d7665,0,0.287)
	g.b(0,5.461,41.326,length-0.402,4.864,8.583,CHALK,0,0.284)
	for side:float in [-1.,1.]:
		g.b(0,5.877,41.315+side*4.343,length-0.601,3.013,0.169,0x406171,8,0.249)
		g.b(0,3.994,41.315+side*4.399,length,0.602,0.19,paint,3,0.483)
		g.b(0,7.854,41.315+side*5.734,length+1.691,0.471,0.358,tint,3,0.512)
		g.b(0,7.621,41.315+side*5.761,length+1.702,0.11,0.364,warm,4,1.167)
		g.b(0,8.547,41.315+side*2.929,length+2.431,0.323,6.179,paint,10,0.384,Basis(X,side*0.216))
		g.b((length*0.5-0.103)*side,5.803,41.316,0.246,2.844,7.675,0x496272,8,0.151)
		g.b((length*0.5-0.136)*side,5.171,41.308,0.335,4.958,2.033,paint,3,0.323)
		g.b(37.723*side,4.497,44.761,0.614,7.246,0.593,INK,3,0.142)
		g.b(37.723*side,8.473,44.761,1.046,0.954,1.037,LAMP,4,1.495)
	g.b(0,9.184,41.331,length+2.71,0.34,0.513,SLATE,3,0.215)
	g.b(0,9.661,45.984,19.317,3.191,0.428,paint,3,0.436)
	_nameplate(Vector3(0,9.714,46.397),Z,"嘉 陵 江 渡 口" if public_dock else "南 滨 货 栈",2.514,589.0)
	g.b(0,6.927,36.764,15.853,1.018,0.214,paint,3,0.413)
	_nameplate(Vector3(0,6.93,36.598),-Z,"嘉 陵 江　·　轮 渡 码 头" if public_dock else "长 江　·　水 运 货 栈",0.733,193.0)
	if not public_dock:_crane()
	_emit("PassengerWharf" if public_dock else "FreightWharf",1904.0)
	# The removable work rail, winches, fenders and flags all cull well
	# before the central district. The floating landing keeps a solid hull.
	for side:float in [-1.,1.]:
		for j in range(13):
			var x:=lerpf(-length*0.5+0.179,length*0.5-0.179,j/12.0)
			g.b(x,5.211,41.312+side*4.487,0.167,4.947,0.218,CHALK,0,0.331)
			if j%2==0:g.b(x,5.167,41.337+side*5.678,0.146,5.228,0.154,tint,3,0.399)
		for y in [2.797,3.29,3.709]:
			g.b(42.041*side,y,42.669,0.108,0.09,15.34,CHALK,3,0.314)
			for x in [6.91,30.31]:
				g.b(x*side,y,50.116,13.721,0.09,0.108,CHALK,3,0.341)
		for i in range(10):
			g.b(side*(1.126+i*4.338),3.116,50.119,0.13,1.187,0.123,tint,3,0.383)
			g.b(side*42.041,3.116,35.356+i*1.616,0.121,1.177,0.134,tint,3,0.313)
		for i in range(8):
			var x:=side*(2.465+i*5.221)
			g.rod(Vector3(x,1.449,50.356),Vector3(x,1.449,50.883),0.684,INK,3,0.192,9,-1.0,true)
			g.b(x,1.469,50.91,0.463,0.466,0.088,SLATE,3,0.274)
		for i in range(4):
			var x:=side*(22.227+4.626*i)
			var high:=2.361 if public_dock else 2.744
			for y in range(2 if not public_dock and i%2==0 else 1):
				g.b(x,2.632+high*(y+0.5),39.863,4.328,high-0.11,5.122,[0xa65536,0x415350,0x60757b,0x946444][i],10,0.276)
				g.b(x,2.632+high*(y+1.0),39.86,4.431,0.117,5.228,STEEL,3,0.197)
			g.b(x,2.929,48.536,0.448,0.804,0.495,INK,3,0.257)
			g.b(x,3.408,48.537,0.624,0.187,0.714,BRASS,3,0.371)
	_emit("WharfDetails",573.0,true)
	g.pop()

func _crane()->void:
	# Compact cargo derrick, twin lattice boom, sheaves and hanging hook.
	g.push(Vector3(27.432,2.528,45.36))
	var ochre:=0xd49c42
	g.b(0,1.716,0,5.893,3.455,4.884,0x565d59,3,0.243)
	g.rod(Y*3.463,Y*9.372,2.237,ochre,3,0.479,12,1.516,true)
	g.b(0,9.614,0,7.348,1.285,3.743,0xb47832,3,0.401)
	g.b(2.782,11.112,0,4.089,2.437,3.576,SLATE,3,0.339)
	g.b(-2.376,11.841,0,2.731,3.512,3.028,ochre,3,0.477)
	g.b(-2.376,12.374,0,2.835,1.915,3.162,0x3f5357,8,0.229)
	var a:=Vector3(-3.6,10.26,0)
	var b:=Vector3(-22.46,26.34,5.13)
	for side:float in [-1.,1.]:
		var p:=a+Z*1.09*side
		var q:=b+Z*0.701*side
		var r:=Vector3(2.724,18.63,side*0.973)
		g.beam(p,r,0.311,0.307,ochre,3,0.467)
		g.beam(r,Vector3(3.96,10.395,side*1.57),0.379,0.372,ochre,3,0.437)
		g.beam(r,q+Y*2.07,0.117,0.134,INK,3,0.193)
		g.beam(p,q,0.334,0.338,ochre,3,0.537)
		g.beam(p+Y*1.622,q+Y*1.685,0.297,0.306,ochre,3,0.534)
		for i in range(8):
			var v:=p.lerp(q,i/8.0)
			var u:=p.lerp(q,(i+1)/8.0)
			g.beam(v,u+Y*1.672,0.182,0.187,ochre,3,0.439)
			g.beam(v,v+Y*1.617,0.134,0.144,ochre,3,0.405)
		g.beam(q,q-Y*11.38-Z*0.428*side,0.087,0.085,INK,3,0.201)
	g.b(b.x,b.y+1.142,b.z,1.364,2.411,1.814,ochre,3,0.519)
	g.b(b.x,b.y+2.554,b.z,0.372,0.467,0.313,0xe53423,4,1.459)
	g.b(b.x,b.y-11.881,b.z,0.76,1.146,0.856,INK,3,0.271)
	g.pop()

func _upland(z:float,south:bool)->Array[Vector3]:
	var r:=0.5+0.5*sin(z*0.01649-1.35)
	var chutes:=0.5+0.5*cos(z*0.0333+0.528)
	var saddle:=0.5+0.5*sin(z*0.0081+0.762)
	var texture:=sin(z*0.114)+cos(z*0.0556)
	var distance:=absf(z-(575.0 if south else -36.0))
	var opposite:=absf(z-(1000.0 if south else -380.0))
	var bend:=smoothstep(0.0,168.0,distance)
	var cut:=smoothstep(0.0,86.0,opposite)
	var x:=-2080.0-121.0*bend+cut*(75.37*chutes+21.8*r)*bend+texture*2.37*bend
	var road:=11.423+3.163*saddle+0.786*texture
	var ridge:=104.667+29.683*saddle+22.948*r
	return [
		Vector3(x,-1.665,z),Vector3(x-7.633,1.863+texture*0.224,z),
		Vector3(x-18.92-5.561*r,4.593+1.55*r,z),Vector3(x-24.297,road,z),
		Vector3(x-39.17,road+0.171,z),Vector3(x-50.41,24.0+7.199*chutes+texture*1.481,z),
		Vector3(x-53.09,30.316+8.652*chutes+0.753*texture,z),
		Vector3(x-57.642,30.499+8.652*chutes+0.753*texture,z),
		Vector3(x-62.96-3.393*chutes,50.873+11.622*r+1.411*texture,z),
		Vector3(lerpf(x-67.126,-2274.64,0.426),70.399+21.624*chutes+1.477*texture,z),
		Vector3(-2276.138,ridge+3.15*texture,z),Vector3(-2347.611,ridge+18.613+41.129*r+1.271*texture,z),
		Vector3(-2418.924,129.922+91.306*r+20.66*saddle,z),Vector3(-2562.813,117.329+76.727*saddle,z)
	]

func _western_hills(south:bool)->void:
	var from:=575.0 if south else -380.0
	var to:=1000.0 if south else -36.0
	var steps:=64 if south else 54
	var shades:=[0x817565,0x987e66,0x958675,0x938e84,0x5f7149,0x81725b,0x707576,0x4c6842,0x617554,0x607852,0x526a4a,0x506e54,0x4e6453]
	var kinds:=[6,6,0,0,7,6,0,7,7,7,7,7,7]
	var a:=_upland(from,south)
	for i in steps:
		var z:=lerpf(from,to,(i+1.0)/steps)
		var b:=_upland(z,south)
		for j in range(a.size()-1):
			g.q(a[j],b[j],b[j+1],a[j+1],shades[j],kinds[j],0.088,Vector2(z,j*19.628))
		g.q(a[3]-Y*0.321+X*0.036,b[3]-Y*0.321+X*0.036,b[3]+Y*0.224+X*0.036,a[3]+Y*0.224+X*0.036,0xffc073,4,0.686)
		if i%2==1:
			var p:=a[3].lerp(a[4],0.116)
			g.b(p.x,p.y+2.762,p.z,0.251,5.624,0.243,SLATE,3,0.163)
			g.b(p.x,p.y+5.526,p.z,0.876,0.614,0.884,LAMP,4,1.342)
		for belt in [4,7,8,9,10]:
			var location:=rng.randf_range(0.0,0.7)
			var base:Vector3=a[belt].lerp(a[belt+1],location)
			var next:Vector3=b[belt].lerp(b[belt+1],location)
			var origin:=base.lerp(next,rng.randf_range(0.051,0.919))
			var high:=rng.randf_range(9.21,19.387)
			_trees(origin,high)
			if belt>=8 and i%4!=1:
				var root:Vector3=a[belt].lerp(a[belt+1],1.0-location)
				_trees(root,rng.randf_range(11.33,23.733))
		a=b
	# Conceal the edge of the land profiles where the river turns behind
	# the high banks. Every apron stays outside the playable promenades.
	for edge:float in [from,to]:
		var p:=_upland(edge,south)
		for j in range(p.size()-1):
			var m:=p[j]
			var n:=p[j+1]
			g.q(Vector3(m.x,-2.776,edge),Vector3(n.x,-2.776,edge),n,m,0x787862,6,0.112)
	_ridge_link(from,south,-1.0)
	_ridge_link(to,south,1.0)
	_emit("WesternHills",3512.0)
	_west_skyline(from,to,south)

func _west_skyline(from:float,to:float,south:bool)->void:
	var colors:=[0x9f998e,0x8c968b,0x868276,0x969b97,0x967860,0x918d83,0x7b898e,0x9e9482]
	for tier in 3:
		var j:=15 if tier==0 else 10
		for i in j:
			var z:=lerpf(from+21.4,to-21.336,(i+0.282)/j)+rng.randf_range(-2.618,3.142)
			var mark:=sin(0.0397*z+tier*1.067)
			if tier==2 and (i%3==1 or mark<0.0):continue
			if tier==1 and i%4==0:continue
			if tier==0 and mark< -0.352:continue
			var profile:=_upland(z,south)
			var start:Vector3=profile[[4,7,9][tier]]
			var high:=rng.randf_range(12.7,23.936)*(1.0+tier*0.907+0.435*mark)
			var width:=rng.randf_range(11.893,16.862)+2.318*tier
			var len:=rng.randf_range(14.78,21.11)+3.657*tier
			var rot:=Basis(Y,rng.randf_range(-0.233,0.233))
			var tint:int=colors[rng.randi()%colors.size()]
			var x:=start.x-(5.67+tier*2.919)
			var y:=start.y-4.642-tier*1.823
			g.b(x,y+high*0.5,z,width,high,len,tint,5,0.447,rot)
			g.b(x,y+high+0.46,z,width+0.773,0.989,len+0.883,SLATE,0,0.178,rot)
			if tier>0:
				g.b(x,y+high+2.036,z,width*0.553,4.079,len*0.517,CLAY,0,0.123,rot)
			if tier==1 and i%2==1:
				g.b(x,y+high-0.318,z,width+0.792,0.478,len+0.893,LAMP,4,0.692,rot)
	_emit("WesternNeighborhoods",2957.0)

func _city_end()->void:
	# Tie a planted shoulder to the west face of the peninsula. The three
	# street ends keep their existing elevations and paths up to the kerb.
	var strips:=[[-36.0,63.0,7.0],[63.0,465.0,53.0],[465.0,575.0,7.0]]
	for strip in strips:
		var a:float=strip[0]
		var b:float=strip[1]
		var y:float=strip[2]
		var z:=(a+b)*0.5
		g.b(-2080.98,y*0.5-0.3,z,1.966,y+0.583,b-a,0x8f8879,0,0.176)
		g.wall(-2079.766,y+0.797,z,0.286,1.654,b-a+0.072)
		g.b(-2079.781,y+0.141,z,0.384,0.281,b-a,STONE,0,0.282)
		for h in [0.493,0.814,1.179]:
			g.b(-2079.721,y+h,z,0.085,0.094,b-a,0xb1ada2,3,0.383)
		var n:=ceili((b-a)/4.084)
		for i in range(n):
			var p:=Vector3(-2079.724,y+0.142,a+i*(b-a)/n)
			g.q(p-Z*0.078,p+Z*0.078,p+Z*0.078+Y*1.089,p-Z*0.078+Y*1.089,SLATE,3,0.314)
		var steps:=ceili((b-a)/7.169)
		var prev:Array[Vector3]=[]
		for i in range(steps+1):
			var p:=lerpf(a,b,i/float(steps))
			var d:=cos(0.01734*p)+sin(0.0428*p)
			var section:Array[Vector3]=[
				Vector3(-2080.33,y-0.066,p),Vector3(-2091.39,y+0.831,p),Vector3(-2106.175,y+8.487+3.993*d,p),
				Vector3(-2141.383,maxf(y+9.612,58.24)+d*9.382,p),Vector3(-2181.117,101.073+9.45*d,p),
				Vector3(-2240.17,130.992+14.04*d,p),Vector3(-2454.15,115.92+22.513*d,p)]
			if i>0:
				for k in range(section.size()-1):
					g.q(prev[k],section[k],section[k+1],prev[k+1],0x636d4e if k%2==0 else 0x50633e,7,0.088,Vector2(p,k*21.34))
				for k in [1,2,3,4]:
					_trees(section[k],rng.randf_range(8.28,18.96))
			if i==0 or i==steps:
				for k in range(section.size()-1):
					var u:=section[k]
					var v:=section[k+1]
					g.q(Vector3(u.x,-1,p),Vector3(v.x,-1,p),v,u,0x7e7a67,6,0.149)
			prev=section
	_emit("PeninsulaTail",2520.0)
	# Close the outer two quays just at their west ends.
	for row in [[-2219.76,-1390.0,-460.0,23.0],[-2219.76,-460.0,-380.0,7.0],[-2279.65,1000.0,1115.0,7.0],[-2279.65,1115.0,1170.0,42.0]]:
		var x:float=row[0]
		var lo:float=row[1]
		var hi:float=row[2]
		var h:float=row[3]
		g.wall(x,h+0.767,(lo+hi)*0.5,0.282,1.612,hi-lo+0.143)
		g.b(x,h+0.371,(lo+hi)*0.5,0.304,0.751,hi-lo,0x847861,0,0.194)
		g.b(x,h+0.79,(lo+hi)*0.5,0.47,0.121,hi-lo,CHALK,0,0.291)
		g.b(x,h+1.17,(lo+hi)*0.5,0.113,0.132,hi-lo,SLATE,3,0.328)
		var n:=ceili((hi-lo)/4.157)
		for i in n:
			var p:=Vector3(x,h+0.819,lo+i*(hi-lo)/n)
			g.q(p-Z*0.069,p+Z*0.069,p+Z*0.069+Y*0.349,p-Z*0.069+Y*0.349,SLATE,3,0.326)
	_emit("QuayEnds",886.0,true)

func _trees(p:Vector3,h:float)->void:
	var greens:=[0x4d6a3b,0x59753b,0x37543b,0x466b37,0x6b733e,0x476438,0x47613c]
	var color:=g.color(greens[rng.randi()%greens.size()])
	var axis:=rng.randf_range(-0.783,0.783)
	for j in 3:
		var angle:=axis+(j-1)*0.973
		var reach:=Vector3(sin(angle),0,cos(angle))
		var row:=reach*rng.randf_range(0.454,0.689)*h
		var normal:=Vector3(reach.z,0.45,-reach.x).normalized()
		var bottom:=p-Y*0.21*h
		var top:=p+reach*(j-1)*rng.randf_range(0.194,0.344)*h+Y*h*(1.085 if j==1 else 0.774)
		var id:=rng.randi()%4
		leaves.quad(bottom-row,top-row,top+row,bottom+row,normal,color,Vector2(id%2,id>>1),Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN)

func _finish_woods()->void:
	var mesh:=ArrayMesh.new()
	leaves.add(mesh,woods)
	var n:=MeshInstance3D.new()
	n.name="RiverbendForest"
	n.mesh=mesh
	n.visibility_range_end=2267.0
	n.visibility_range_end_margin=39.0
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.layers=2
	add_child(n)
	leaves=Kit.Batch.new()

func _ridge_link(edge:float,south:bool,direction:float)->void:
	# Blend the wooded cut into the existing inner peninsula and outer
	# mountain, carrying the silhouette around the corners of the bay.
	var inland:=edge< -100.0 or edge>800.0
	var count:=43 if inland else 23
	var base:=_upland(edge,south)
	var a:=base
	for i in range(count):
		var distance:=(i+1)*(13.854 if inland else 9.224)
		var z:=edge+distance*direction
		var variation:=sin(z*0.021315)+0.752*sin(z*0.00817)+cos(z*0.03781)*0.415
		var curve:=smoothstep(0.0,334.0 if inland else 183.0,distance)
		var b:Array[Vector3]=[]
		for k in base.size():
			var x:=base[k].x
			var y:=base[k].y
			if inland:
				var leading:float=[-2220.76,-2223.18,-2226.84,-2227.16,-2234.17,-2239.23,-2242.92,-2249.12,-2257.58,-2267.27,-2277.81,-2346.95,-2415.31,-2563.68][k]
				x=lerpf(x,leading,smoothstep(0.0,21.0+k*3.43,distance))
				var foot:float=[-1.633,8.31,13.972,21.614,24.763,33.22,41.371,46.473,57.674,79.107,84.621,99.736,115.371,87.69][k]
				y=lerpf(y,foot,curve)+variation*minf(1.0,distance/63.0)*maxf(0.0,k-4)*1.656
			else:
				x-=smoothstep(0.0,96.0,distance)*maxf(0.0,7.0-k)*2.556
				y=lerpf(y,5.664+10.351*k,curve)+maxf(0.0,k-4)*sin(z*0.0214)*smoothstep(0.0,65.0,distance)*1.242
			b.append(Vector3(x,y,z))
		for k in range(0 if inland else 5,b.size()-1):
			var tint:int=[0x877459,0x81836c,0x767361,0x737669,0x596b4d,0x5a6f42,0x4e693e,0x627455,0x64764e,0x566a4b,0x5a724d,0x52684b,0x566b4c][k]
			g.q(a[k],b[k],b[k+1],a[k+1],tint,6 if k<4 else 7,0.062,Vector2(z,k*18.88))
		for k in ([2,4,5,7,8,9,10,11] if inland else [6,7,8,9,10,11]):
			var pos:Vector3=a[k].lerp(b[k],rng.randf_range(0.0,1.0))
			_trees(pos,rng.randf_range(11.426,24.111))
			if i%2==1:_trees(b[k],rng.randf_range(9.64,16.773))
		a=b

func _traffic(jialing:bool,direction:float)->void:
	# All cars in one mesh per deck. No pathfinding or per-frame node work.
	var paint:=[0xdfdcd1,0x83959a,0x5b6d71,0xb4b7b6,0xbba689,0x992c19,0xe8af22,0x364554]
	for lane in 4:
		var lateral:float=[-5.794,-1.99,1.99,5.794][lane]
		var dir:=(1.0 if lateral>0.0 else -1.0) if jialing else direction
		var count:=7 if jialing else 8
		for i in count:
			var span:=534.02 if jialing else 663.61
			var phase:=dir*span*(i+rng.randf_range(0.091,0.887))/count
			var bus:=i==0 and (lane==0 or lane==3)
			var tint:int=paint[(i*3+lane*5)%paint.size()]
			var x:=lateral
			var len:=10.89 if bus else rng.randf_range(3.79,5.172)
			var half:=len*0.5
			var w:=2.438 if bus else 1.894
			var h:=1.46 if bus else 0.844
			g.b(x,STREET+0.598,0,w,h,len,0xb4532a if bus else tint,11,phase)
			g.b(x,STREET+0.521+h,0,w*0.933,1.344 if bus else 0.723,len*0.71 if not bus else len-0.041,0x394954,15 if bus else 12,phase)
			g.b(x,STREET+0.628+h*1.404,0,w*0.89,0.164,len*0.597 if not bus else len+0.222,CHALK if bus else tint,11,phase)
			for s:float in [-1.,1.]:
				g.b(x+s*w*0.331,STREET+0.76,dir*(half+0.041),0.453,0.206,0.126,LAMP,13,phase)
				g.b(x+s*w*0.301,STREET+0.759,-dir*(half+0.041),0.403,0.218,0.122,0xd33523,14,phase)
			if bus:
				for s:float in [-1.,1.]:
					for j in range(6):
						g.b(x+s*w*0.468,STREET+2.06,-half+(j+1.0)*len/7.0,0.101,1.306,0.127,0xcab781,11,phase)
				g.b(x,STREET+2.887,-1.184,1.514,0.434,2.769,STONE,11,phase)
	var n:=g.put(self,"WesternBridgeTraffic",1142.0,false)
	n.layers=2
	var center:=g.xf.origin
	var size:=Vector3(24.0,5.0,552.0) if jialing else Vector3(95.0,5.0,694.0)
	n.custom_aabb=AABB(center+Y*49.274-size*0.5,size)

func _approach_pier(z:float,cool:bool)->void:
	# Colonnades fit into the planting strips behind the river walk.
	var kind:=1 if cool else 0
	var light:=AZURE if cool else GOLD
	var height:=44.61 if cool else 43.614
	var h:=height-7.0
	g.b(0,height-0.879,z,18.967,1.928,3.831,STONE,kind,0.314)
	g.b(0,height-1.924,z,19.212,0.381,3.997,CHALK,kind,0.278)
	g.b(0,height-1.868,z,19.336,0.241,4.141,light,4,0.783)
	for s:float in [-1.,1.]:
		var x:=s*6.362
		g.b(x,6.925+h*0.5,z,2.373,h,2.873,0xb2aba0,kind,0.256)
		g.wall(x,7.0+h*0.5,z,2.368,h,2.876)
		g.b(x,7.728,z,3.173,1.573,3.658,CLAY,kind,0.238)
		g.b(x,8.571,z,3.372,0.249,3.824,STONE,kind,0.273)
		g.b(x+s*1.238,7.01+h*0.496,z,0.22,h-4.792,0.837,STEEL,3,0.217)
		g.b(x+s*1.354,7.118+h*0.492,z,0.123,h-6.72,0.269,light,4,0.662)
		for d:float in [-1.,1.]:
			g.beam(Vector3(x,height-8.217,z),Vector3(x,height-1.337,z+d*8.612),1.071,1.516,STONE,kind,0.322)
