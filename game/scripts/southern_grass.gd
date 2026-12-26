extends Node3D
## The original campus and its southern extensions are flat except Baiwang Shan.
## A once-built exclusion raster and the original DEM keep the vertex shader
## independent of CPU raycasts, per-frame instance uploads and moving tile seams.
const Hill=preload("res://scripts/baiwang.gd")
const River=preload("res://scripts/yuhe_shahe.gd")
const CORNER:=Vector2(-1810.,-2620.)
const GRID:=Vector2i(2320,3098)
# Footings of the two wooden landings and their shallow entry ramps.
const PIERS:=[Rect2(-927.1,-2115.721,2.72,5.38),Rect2(-1024.36,-1848.62,2.72,5.38)]
var weather_world:CampusWorld
var prior_weather:=-1
var rider:PlayerController
var raster:Image
var random:=RandomNumberGenerator.new()
var _verts:=PackedVector3Array()
var _shades:=PackedColorArray()
var _uv:=PackedVector2Array()
var _tri:=PackedInt32Array()
var _anchor:=PackedVector2Array()
var _root:=Vector2.ZERO
static var sprays:Texture2D
static var hill_samples:PackedByteArray
const HILL_GRID:=Vector2i(1285,1625)
var slope:ShaderMaterial

static func heights()->PackedByteArray:
	# Rasterised from the same 219,316 rendered triangles as the collider.
	# A half-metre spacing also follows changes around the path shoulders.
	if hill_samples.is_empty():
		var data:=FileAccess.get_file_as_bytes("res://assets/habitat_hill.bin")
		hill_samples=data.decompress(HILL_GRID.x*HILL_GRID.y*2,FileAccess.COMPRESSION_ZSTD)
	return hill_samples

# Twelve floats at each station describe centre XZ, fitted water level,
# the transverse unit axis, both margins, gradient, flow time, froth, speed
# and chainage in metres. The terrain and the spring share this footprint.
static func creek_profile()->PackedFloat32Array:
	var f:=FileAccess.open("res://assets/habitat_creek.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="HCK1":return PackedFloat32Array()
	var count:=f.get_32()
	if count<3 or f.get_length()!=8+48*count:return PackedFloat32Array()
	return f.get_buffer(48*count).to_float32_array()

func _stream_margin()->void:
	var stations:=creek_profile()
	if stations.is_empty():return
	for a in range(0,stations.size(),36):
		var center:=Vector2(stations[a],stations[a+1])
		var radius:=maxf(stations[a+5],stations[a+6])+.184
		_rect(Rect2(center-Vector2.ONE*radius,Vector2.ONE*(2.*radius)),.0)
	_rect(Rect2(-1541.94,21.49,1.42,6.21),.0)

static func fescue()->Texture2D:
	if sprays:return sprays
	var mask_data:=FileAccess.get_file_as_bytes("res://assets/habitat_fescue.bin").decompress(2097152,FileAccess.COMPRESSION_ZSTD)
	var windrows:=Image.create_from_data(1024,1024,false,Image.FORMAT_RG8,mask_data)
	windrows.generate_mipmaps()
	sprays=ImageTexture.create_from_image(windrows)
	return sprays

static func install(world:CampusWorld,player:PlayerController)->Node3D:
	var meadow:=new()
	meadow.name="SouthernMeadow"
	meadow.rider=player
	meadow.weather_world=world
	world.add_child(meadow)
	meadow._setup(world)
	return meadow

func _rect(box:Rect2,margin:=.32)->void:
	var lo:=(box.position-CORNER-Vector2.ONE*margin).floor().max(Vector2.ZERO)
	var hi:=(box.end-CORNER+Vector2.ONE*margin).ceil().min(Vector2(GRID))
	if lo.x<hi.x and lo.y<hi.y:
		raster.fill_rect(Rect2i(Vector2i(lo),Vector2i(hi-lo)),Color.WHITE)

func _oval(c:Vector2,r:Vector2,inside:=Vector2.ZERO)->void:
	var radii:=r+Vector2.ONE*.47
	var inner:Vector2=inside-Vector2.ONE*.48
	for j in range(floori(c.y-radii.y),ceili(c.y+radii.y)):
		var h:=absf(j+.5-c.y)
		var wide:=sqrt(maxf(0.,1.-h*h/(radii.y*radii.y)))*radii.x
		if wide<.01:continue
		var gap:=.0
		if inner.x>0. and h<inner.y:
			gap=inner.x*sqrt(maxf(0.,1.-h*h/(inner.y*inner.y)))
		if gap<=0.:
			_rect(Rect2(c.x-wide,j,2.*wide,1.),0.)
		else:
			_rect(Rect2(c.x-wide,j,wide-gap,1.),0.)
			_rect(Rect2(c.x+gap,j,wide-gap,1.),0.)

func _exclusions(world:CampusWorld)->void:
	raster=Image.create(GRID.x,GRID.y,false,Image.FORMAT_R8)
	raster.fill(Color.BLACK)
	_stream_margin()
	_rect(Rect2(-984.,-1231.,84.,4.),.35)
	_rect(Rect2(-773.,-1022.,84.,5.),.35)
	_rect(Rect2(-1074.,-889.,203.,102.),.51)
	_rect(Rect2(366.,204.,70.,65.),.37)
	_rect(Rect2(-953.61,-2153.67,37.12,19.89),.16)
	_rect(Rect2(-1017.,-1841.15,7.82,8.62),.48)
	_rect(Rect2(-1553.0,-88.8,8.6,7.9),.35)
	var data:=world.map_data
	for path in data.paths:
		var box:Rect2=path.rect
		if box.end.y<CORNER.y:continue
		var pad:=.28
		if path.kind=="road":
			if box.get_center().y< -1712.:pad=4.99
			elif box.get_center().y< -714.:pad=6.65
			else:pad=.56
		_rect(box,pad)
	for b in data.buildings:_rect(b.rect,.83)
	for c in data.courts:_rect(c,.48)
	for lake in data.waters:
		if lake.c.y>=CORNER.y:_oval(lake.c,lake.r,lake.get("island",Vector2.ZERO))
	for track in data.tracks:_oval(track.c,track.outer)
	for loop in data.ellipses:
		if loop.c.y>=CORNER.y:_oval(loop.c,loop.outer,loop.inner)
	for line in data.get("cycleways",[]):
		for j in range(1,line.size()):
			var a:Vector2=line[j-1]
			var b:Vector2=line[j]
			if maxf(a.y,b.y)<CORNER.y:continue
			var steps:=maxi(1,ceili(a.distance_to(b)/2.4))
			for i in steps:
				var p:=a.lerp(b,(i+.5)/steps)
				_rect(Rect2(p-Vector2.ONE*3.15,Vector2.ONE*6.3),0.)
	for i in GRID.x:
		var x:=CORNER.x+i
		var banks:=River._river_at(x+.5)
		_rect(Rect2(x,banks.x-1.,1.,banks.y-banks.x+2.),0.)
	for pad in Hill.PADS:_oval(Vector2(pad.x,pad.z),Vector2.ONE*pad.y)
	# Public viewing terraces and bridgeheads.
	_rect(Rect2(-479.,-2619.,43.,237.),.6)


func _setup(world:CampusWorld)->void:
	var begin:=Time.get_ticks_msec()
	_exclusions(world)
	Hill._read_grid()
	# Layer the pier masks only onto the grass copy. The shrub generator
	# filters the affected plants after scattering to preserve nearby seeds.
	var soil:=raster
	raster=soil.duplicate()
	for deck in PIERS:_rect(deck,.16)
	# Open irrigation channels flanking the paddy walk in cropland.gd.
	for x:float in [-1421.65,-1413.33]:_rect(Rect2(x-.455,-1091.5,.91,207.),.12)
	var mask:=ImageTexture.create_from_image(raster)
	raster=soil
	# One shared, geographic shade field for both ground response and blade
	# density. R8 samples are centred on metre cells, just like the mask.
	var packed:=FileAccess.get_file_as_bytes("res://assets/habitat_shade.bin")
	var shade:Texture2D
	var samples:=packed.decompress(GRID.x*GRID.y,FileAccess.COMPRESSION_ZSTD) if not packed.is_empty() else PackedByteArray()
	if samples.size()==GRID.x*GRID.y:
		var im:=Image.create_from_data(GRID.x,GRID.y,false,Image.FORMAT_R8,samples)
		im.generate_mipmaps()
		shade=ImageTexture.create_from_image(im)
		if world.north and world.north.meadow:world.north.meadow.set_shader_parameter("canopy",shade)
		var park:=world.get_node_or_null("BaiwangForestPark") as MeshInstance3D
		if park:
			slope=park.mesh.surface_get_material(0)
			slope.set_shader_parameter("canopy",shade)
	else:
		push_warning("Southern shade map unavailable")
	var dem:=ImageTexture.create_from_image(Image.create_from_data(HILL_GRID.x,HILL_GRID.y,false,Image.FORMAT_RG8,heights()))
	var trail:=ImageTexture.create_from_image(Image.create_from_data(Hill.WIDTH,Hill.DEPTH,false,Image.FORMAT_RF,Hill._distances.to_byte_array()))
	var wind:=Shader.new()
	wind.code=FIELD_SHADER
	for i in 4:
		var material:=ShaderMaterial.new()
		material.shader=wind
		material.set_shader_parameter("ban",mask)
		material.set_shader_parameter("canopy",shade)
		material.set_shader_parameter("sprays",fescue())
		material.set_shader_parameter("hill",dem)
		material.set_shader_parameter("footpath",trail)
		material.set_shader_parameter("kind",i)
		var grid:int=[68,94,36,84][i]
		material.set_shader_parameter("count",grid)
		material.set_shader_parameter("step_m",[.238,.532,.947,1.238][i])
		var mesh:=_tuft(i)
		mesh.surface_set_material(0,material)
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=grid*grid
		var buf:=PackedFloat32Array()
		buf.resize(batch.instance_count*12)
		for j in batch.instance_count:
			buf[j*12]=1.
			buf[j*12+5]=1.
			buf[j*12+10]=1.
		batch.buffer=buf
		batch.custom_aabb=AABB(Vector3(-1821.,-10.,-2623.),Vector3(2350.,201.,3120.))
		var field:=MultiMeshInstance3D.new()
		field.name=["Fescue","Meadow","Wildflowers","Drifts"][i]
		field.multimesh=batch
		field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		field.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(field)
	# Habitat also reads this exclusion raster for flowers and shrubs.
	print("[Meadow] southern grass ",Time.get_ticks_msec()-begin," ms")
	_process(0.)

func _process(_delta:float)->void:
	if weather_world.weather!=prior_weather:
		prior_weather=weather_world.weather
		if slope:slope.set_shader_parameter("damp",1. if prior_weather>=2 else .0)
		for group in get_children():
			var material:ShaderMaterial=group.multimesh.mesh.surface_get_material(0)
			material.set_shader_parameter("season",1. if prior_weather==1 else 0.)
			material.set_shader_parameter("wet",1. if prior_weather>=2 else 0.)
	var cam:=get_viewport().get_camera_3d()
	if not cam:
		visible=false
		return
	var p:=cam.global_position
	visible=p.z> -2654. and p.x> -1845. and p.x<545. and p.z<513. and p.y<Hill.height(p.x,p.z)+56.

func _point(p:Vector3,f:float,t:float,color:Color)->int:
	_verts.append(p)
	_shades.append(color)
	_uv.append(Vector2(f,t))
	_anchor.append(_root)
	return _verts.size()-1

func _leaf(base:Vector3,angle:float,h:float,w:float,lean:float,tint:Color,detail:bool)->void:
	var axis:=Vector3(cos(angle),0,sin(angle))
	var edge:=Vector3(-axis.z,0,axis.x)*w
	var tip:=base+axis*lean+Vector3.UP*h
	# Seedlets are already at the head of the main stem. Their bases bend
	# with that stem rather than starting another cycle from zero.
	var phase:=0. if detail else 1.
	var a:=_point(base-edge,phase,0.,tint)
	_point(base+edge,phase,1.,tint)
	if detail:
		var knee:=base+axis*lean*.281+Vector3.UP*h*.579
		_point(knee-edge*.83,.55,0.,tint)
		_point(knee+edge*.83,.55,1.,tint)
		_point(tip,1.,.48,tint)
		_tri.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3,a+2,a+4,a+3]))
	else:
		_point(tip,1.,.48,tint)
		_tri.append_array(PackedInt32Array([a,a+2,a+1]))

func _blade(root:Vector3,a:float,h:float,span:float,tint:Color)->void:
	# Three sections per isolated blade. The upper section bends back down
	# and twists about the stem instead of pointing vertically like a spike.
	var out:=Vector3(cos(a),0.,sin(a))
	var axis:=out.cross(Vector3.UP)
	_root=Vector2(root.x,root.z)
	var droop:=random.randf_range(.11,.61)
	var width:=random.randf_range(.0023,.0054)
	var turn:=random.randf_range(-1.1,.94)
	var begin:=_verts.size()
	for j in 3:
		var t:=j*.335
		var height:=h*(t*(1.94-.3*droop)-t*t*(.94+.7*droop))
		var p:=root+Vector3.UP*height+out*(span*t*t)
		var side:=axis.rotated(Vector3.UP,turn*t)*width*(1.-.64*t*t)
		_point(p-side,t,0.,tint)
		_point(p+side,t,1.,tint)
		if j:
			var v:=begin+(j-1)*2
			_tri.append_array(PackedInt32Array([v,v+2,v+1,v+1,v+2,v+3]))
	_point(root+out*span+Vector3.UP*h*(1.-droop),1.,.5,tint)
	_tri.append_array(PackedInt32Array([begin+4,begin+6,begin+5]))

func _spray(root:Vector3,a:float,h:float,w:float,tint:Color,distant:bool)->void:
	# A scatter of fine leaves follows a curved, world-fixed surface. Four
	# distinct blade silhouettes are shared with the northern grass bands.
	var out:=Vector3(cos(a),0.,sin(a))
	var edge:=out.cross(Vector3.UP)
	_root=Vector2(root.x,root.z)
	var lean:=random.randf_range(.087,.398)*h
	var twist:=random.randf_range(-.417,.41)
	var n:=1 if distant else 2
	tint.a=.185
	for j in n+1:
		var t:=float(j)/n
		var center:=root+Vector3.UP*h*t+out*(lean*t*t)
		var side:=edge.rotated(Vector3.UP,t*twist)*w*(.414+.12*t)
		var v:=_point(center-side,t,0.,tint)
		_point(center+side,t,1.,tint)
		if j:_tri.append_array(PackedInt32Array([v-2,v,v-1,v-1,v,v+1]))

func _tuft(kind:int)->ArrayMesh:
	_verts.clear()
	_shades.clear()
	_uv.clear()
	_anchor.clear()
	_tri.clear()
	random.seed=405412+kind
	if kind!=2:
		var count:int=[3,4,0,4][kind]
		for i in count:
			var a:=i*2.4+random.randf_range(-.24,.24)
			var r:=random.randf_range(.023,[.123,.352,.692,.679][kind])
			var foot:=Vector3(cos(a)*r,-.022,sin(a)*r)
			var h:=random.randf_range([.178,.236,.221,.364][kind],[.374,.53,.452,.689][kind])
			var w:=random.randf_range([.178,.473,.141,.794][kind],[.31,.719,.395,1.37][kind])
			var tint:=Color("526a2c").lerp(Color("8a994b"),random.randf())
			_spray(foot,a,h,w,tint,kind==3)
		if kind==0:
			for i in 9:
				var a:=i*2.4+random.randf_range(-.19,.231)
				var r:=random.randf_range(.028,.177)
				var foot:=Vector3(cos(a)*r,-.017,sin(a)*r)
				var h:=random.randf_range(.158,.372)
				var col:=Color("aa8d4c") if i==8 else Color("517130").lerp(Color("899449"),random.randf())
				_blade(foot,a+random.randf_range(-.85,.85),h,h*random.randf_range(.413,1.02),col)
	else:
		for i in 4:
			var theta:=i*2.402
			var base:=Vector3(cos(theta)*.136,-.028,sin(theta)*.136)
			_root=Vector2(base.x,base.z)
			var h:=random.randf_range(.238,.436)
			var stem:=Color("827f34")
			_leaf(base,theta,h,.0027,.054,stem,true)
			var top:=base+Vector3(cos(theta)*.054,h,sin(theta)*.054)
			if i<2:
				for j in 8:
					var p:=top-Vector3.UP*(j*.013)
					_leaf(p,theta+j*PI,.046,.0034,.021,Color("d5b66b"),false)
			else:
				var tint:=Color("fbdd8a") if i==2 else Color("e9e6d3")
				for j in 6:
					var a:=j*TAU/6.
					var dir:=Vector3(cos(a),0.,sin(a))
					var edge:=Vector3(-dir.z,0.,dir.x)*.013
					var v:=_point(top,1.,.48,Color("dc8b18"))
					var mid:=top+dir*.026+Vector3.UP*.011
					_point(mid-edge,1.,0.,tint)
					_point(mid+edge,1.,1.,tint)
					_point(top+dir*.038+Vector3.UP*.013,1.,.5,tint)
					_tri.append_array(PackedInt32Array([v,v+1,v+2,v+2,v+1,v+3]))
	var normals:=PackedVector3Array()
	normals.resize(_verts.size())
	normals.fill(Vector3.UP)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=_shades
	arrays[Mesh.ARRAY_TEX_UV]=_uv
	arrays[Mesh.ARRAY_TEX_UV2]=_anchor
	arrays[Mesh.ARRAY_INDEX]=_tri
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

const FIELD_SHADER:="""
shader_type spatial;
#include "res://shaders/habitat_contact.gdshaderinc"
uniform float season=0.;
uniform float wet=0.;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D ban : filter_nearest, repeat_disable;
uniform sampler2D sprays : filter_linear_mipmap, repeat_disable;
uniform sampler2D canopy : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D hill : filter_linear, repeat_disable;
uniform sampler2D footpath : filter_linear, repeat_disable;
uniform int kind;
uniform int count;
uniform float step_m;
varying vec3 leaf;
varying vec3 blade_n;
varying vec3 scatter;
vec3 hash_cell(vec2 v){
	vec3 p=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.xxy+p.yzz)*p.zyx);
}
void vertex(){
	vec2 unit=vec2(float(INSTANCE_ID%count),float(INSTANCE_ID/count));
	vec2 cell=unit+floor(CAMERA_POSITION_WORLD.xz/step_m)-float(count/2);
	vec3 r=hash_cell(cell+float(kind)*92.037);
	vec2 origin=(cell+.5+(r.xy-.5)*.896)*step_m;
	vec2 uv=(origin+vec2(1810.,2620.))/vec2(2320.,3098.);
	float distance_m=distance(origin,CAMERA_POSITION_WORLD.xz);
	bool skip=any(lessThan(uv,vec2(0.))) || any(greaterThanEqual(uv,vec2(1.)));
	skip=skip || textureLod(ban,uv,0.).r>.4;
	float fade=kind==0?1.-smoothstep(5.41,7.79,distance_m):1.-smoothstep(17.,24.72,distance_m);
	if(kind==3)fade=smoothstep(10.,18.,distance_m)*(1.-smoothstep(34.,51.,distance_m));
	if(kind==1)fade*=smoothstep(1.64,5.78,distance_m);
	if(kind==2)fade=1.-smoothstep(10.,16.,distance_m);
	float patchy=.5+.24*sin(origin.x*.74+origin.y*.985+sin(origin.x*1.73))+.18*cos(origin.y*1.19-origin.x*.54)+.08*sin(origin.x*.17-origin.y*.28);
	float crown=textureLod(canopy,uv,0.).r;
	float shade=smoothstep(.194,.948,crown);
	float root=smoothstep(.81,.982,crown+.048*(patchy-.5));
	// Keep moss and fine fescue where light still filters between trunks.
	float chance=fract(dot(r,vec3(4.71,3.247,1.383)));
	if(chance<.073*shade+.648*root)skip=true;
	if(kind==2 && r.y>(.055+.32*smoothstep(.29,.79,patchy))*(1.-.763*shade))skip=true;
	float size=(.57+.71*r.z)*(.65+.81*patchy)*fade*(1.-.128*shade-.565*root);
	float a=r.x*6.283185;
	vec2 dir=vec2(cos(a),sin(a));
	mat2 turn=mat2(dir,vec2(-dir.y,dir.x));
	vec2 d=turn*VERTEX.xz;
	float fan=fract(dot(UV2,vec2(26.351,19.82))+r.x*7.53);
	// Open up the distant sprays. Shorter, interlocking edges keep the
	// underlying slope visible between stands of taller seed heads.
	float meadow=smoothstep(6.4,24.6,distance_m);
	float spread=(.83+.41*r.y)*fade*(1.+.157*meadow);
	if(kind==3)size*=.791+.18*fan;
	vec2 pos=origin+d*spread;
	vec2 footpos=origin+turn*UV2*spread;
	vec2 hill_uv=(mix(pos,footpos,UV.x)+vec2(1790.25,382.25))*2./vec2(1285.,1625.);
	float height=0.;
	if(all(greaterThanEqual(hill_uv,vec2(0.))) && all(lessThan(hill_uv,vec2(1.)))) {
		vec2 foot=(footpos+vec2(1790.5,382.5))/vec2(643.,813.);
		float trail=textureLod(footpath,foot,0.).r;
		float verge=smoothstep(2.28,3.5,trail+(chance-.5)*.414);
		skip=skip || trail<2.29 || chance>(.19+.81*verge);
		height=dot(textureLod(hill,hill_uv,0.).rg,vec2(255.,65280.))/512.;
		height-=mix(.008,.023,smoothstep(4.,17.,distance_m));
		size*=(.51+.626*verge)*(.839+.376*fan);
	}
	float phase=origin.x*.636+origin.y*.579+TIME*(1.812+.44*wet);
	float motion=sin(phase)+.52*sin(phase*1.95+r.y*5.);
	pos+=vec2(.023,.011)*UV.x*UV.x*size*motion*(1.-.323*shade);
	float rise=VERTEX.y*size;
	if(!skip && kind!=3 && fade>.03 && stem_path[0].z>0.){
		vec3 contact=stem_contact(vec3(footpos.x,height,footpos.y),.064);
		pos+=contact.xy*max(.0,rise)*(.397+.514*UV.x);
		rise*=1.-.669*contact.z*contact.z*UV.x;
	}
	float y=height+rise;
	if(skip || fade<.031){
		VERTEX=vec3(origin.x,-8.,origin.y);
	}else{
		VERTEX=vec3(pos.x,y,pos.y);
	}
	float variant=floor(fan*4.);
	vec2 uv_shape=(vec2(mod(variant,2.),floor(variant*.5))+vec2(UV.y,UV.x)*.992+.004)*.5;
	scatter=vec3(uv_shape,COLOR.a<.5?mix(.478,.354,smoothstep(2.,38.,distance_m))-.049*UV.x:-1.);
	vec3 tint=mix(vec3(.76,.876,.713),vec3(1.248,1.179,.962),patchy);
	tint*=.73+.51*r.x;
	tint*=mix(vec3(1.),vec3(.647,.832,.814),shade);
	tint*=mix(vec3(1.),vec3(.656,.693,.605),smoothstep(3.5,18.4,distance_m));
	// Muted olive in the hill shadows, warmer tips in clearings. Shade
	// depends on the trees above each rooted plant, independent of camera.
	float herb=.5+.235*sin(origin.x*.379-origin.y*.313+fan)+.261*cos(origin.x*.472+origin.y*.286);
	tint*=mix(vec3(.825,.911,.817),vec3(1.07,1.022,.913),herb);
	tint*=1.-(.15+.309*meadow)*shade;
	if(kind==3)tint*=vec3(.771,.797,.729);
	if(r.z<.06 && kind!=2)tint*=vec3(1.46,.99,.72);
	if(kind==2 && COLOR.r>.75 && r.x<.32)tint*=vec3(.74,.77,1.36);
	float sunlit=sin(a*9.18+COLOR.g*31.8);
	float darken=mix(.184,1.053,pow(UV.x,.891));
	leaf=pow(COLOR.rgb,vec3(2.085))*tint*darken*(.971+.146*sunlit);
	leaf=mix(leaf,vec3(1.38,.976,.468)*dot(leaf,vec3(.35,.76,.11)),season*smoothstep(.07,.89,.74*patchy+.45*r.y))*(1.-.212*wet);
	blade_n=normalize(vec3(dir.x*.457+d.x*.959,1.,dir.y*.457+d.y*.959));
	NORMAL=blade_n;
}
void fragment(){
	vec3 color=leaf;
	if(scatter.z>0.){
		vec2 spray=texture(sprays,scatter.xy,-1.287).rg;
		if(spray.r<scatter.z) discard;
		float tone=spray.g/max(.07,spray.r);
		color*=.634+tone*.774;
		color*=mix(vec3(1.),vec3(1.52,1.07,.768),smoothstep(.69,.92,tone));
	}else{
		float mid=1.-smoothstep(.016,.11,abs(UV.y-.5));
		color*=.943+.284*mid+.066*sin(UV.y*41.+UV.x*3.);
	}
	ALBEDO=color;
	ROUGHNESS=.94-.158*wet;
	BACKLIGHT=color*.24;
	NORMAL=normalize((VIEW_MATRIX*vec4(blade_n,0.)).xyz);
}
"""
