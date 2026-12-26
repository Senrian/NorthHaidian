extends Node3D
## A seasonal spring in a shallow saddle beside the Baiwang ascent.
## All work is additive. Heights are sampled from the same hill triangles
## as the player's ground, with no change to collision or the trail network.
const Meadow = preload("res://scripts/southern_grass.gd")
const Herbs = preload("res://scripts/habitat.gd")
const Shores = preload("res://scripts/islets.gd")
const Current = preload("res://shaders/habitat_creek_water.gdshader")
const Sediment = preload("res://shaders/habitat_creek_bed.gdshader")
const Basalt = preload("res://shaders/habitat_creek_stone.gdshader")
const ORIGIN:=Vector3(-1540.,88.,20.)
const SEAT:=Vector3(-1541.29,89.02,21.29)
const VIEW:=Vector3(-1544.92,89.22,16.86)
const STRIDE:=12
const WET_HALF:=13
const DRY_HALF:=22
const UP:=Vector3.UP
const CHIPS:=15
const BENT:=16
const ROCK:=17
const BLOCKS:=[
	# chainage, signed bank fraction, length, height ratio, scan, rotation
	[.0,.02,1.76,1.36,3,-.73],[.14,1.52,1.27,1.18,0,.246],[.36,-1.54,1.46,1.02,2,-.47],
	[.75,-.55,.49,1.21,1,2.6],[1.46,.81,1.03,1.24,4,2.14],[1.61,-.78,.63,1.18,2,-.05],
	[2.53,1.56,.68,.91,5,.97],[2.93,-.73,.83,1.27,0,-.81],[3.24,-1.29,.54,1.35,3,1.17],
	[3.77,.84,.87,1.14,2,1.74],[4.14,-.68,.54,.78,0,.83],[4.26,.39,.33,.88,1,-.47],
	[5.78,-1.33,1.09,1.17,5,1.12],[6.21,-.88,.56,1.02,2,-1.18],[6.79,-.61,.32,1.03,4,1.48],
	[7.03,.974,.56,1.11,0,-.22],[8.33,1.37,.46,1.14,3,-.62],[8.66,.95,.68,1.12,1,-.73],
	[9.06,-.84,.89,1.47,0,1.87],[9.34,-.347,.412,.936,5,-.67],[9.42,.81,.51,.86,2,1.28],
	[10.025,.88,.66,.99,5,1.24],[10.38,.386,.34,.84,3,-1.16],[10.74,-1.28,.51,1.07,1,2.01],
	[11.12,-.89,.371,1.11,2,.94],[11.87,-.97,.82,1.51,0,1.34],[12.21,-1.42,.498,1.16,4,-.67],
	[12.67,.96,.73,1.27,1,1.12],[12.85,-.643,.53,1.13,2,-1.01],[13.36,.76,.29,.85,0,2.12],
	[14.63,-.84,.61,1.24,5,2.89],[14.96,-1.05,.38,1.06,3,.74],[15.11,.932,.37,1.11,4,2.03],
	[16.61,1.03,.53,.86,2,1.71],[16.86,1.53,.43,1.12,5,-.25],[17.45,-.74,.64,.94,0,.93],
	[17.763,-1.126,.44,1.21,2,.01],[18.43,-.87,.46,1.067,1,.42],[19.52,.89,.561,1.04,4,.88],
	[19.71,-.81,.349,1.08,3,2.12],[20.61,-.927,.586,1.1,2,.34],[20.88,1.183,.83,1.06,0,-.62],
	[21.247,.04,.924,.94,5,-.16],[21.06,-1.052,.639,1.235,1,1.96]
]
var hub
var grove
var islands
var stream:=ShaderMaterial.new()
var gravel:=ShaderMaterial.new()
var rock:=ShaderMaterial.new()
var shingle:=ShaderMaterial.new()
var herbs:Array[ShaderMaterial]=[]
var stations:=PackedFloat32Array()
var heights:=PackedByteArray()
var count:=0
var step:=0.
var seed0:=RandomNumberGenerator.new()
var wear:=FastNoiseLite.new()
var forms:Array=[]
var batches:Array[PackedFloat32Array]=[]
var occupied:=PackedVector3Array()
var weather:=-1
var sound:Array[AudioStreamPlayer3D]=[]
var sprays:Array[AudioStreamPlayer3D]=[]
var foot_audio:=0
var wash_time:=.0
var sounding:=false
var tracker:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var contact:=false
var previous:=Vector3.INF
var stride:=.0
var foot:=1.
var last_eye:=Vector3.INF
var litter:MultiMesh
var elapsed:=0.
var floating:=false
var darter:MeshInstance3D
var right_wing:MeshInstance3D
var left_wing:MeshInstance3D
var perches:=PackedVector3Array()
var flight:=Vector3.ZERO

static func install(h)->Node3D:
	var layer:=new()
	layer.hub=h
	layer.name="Creek"
	h.add_child(layer)
	layer._build()
	return layer

func _build()->void:
	var start:=Time.get_ticks_msec()
	grove=hub.world.get_node_or_null("Habitat")
	islands=hub.get_node_or_null("Islets")
	stations=Meadow.creek_profile()
	if stations.is_empty() or not grove or not islands:
		visible=false
		set_process(false)
		return
	count=stations.size()/STRIDE
	step=stations[stations.size()-1]/(count-1)
	heights=Meadow.heights()
	seed0.seed=284621
	wear.seed=2683
	wear.frequency=1.827
	wear.fractal_octaves=3
	_materials()
	_profile()
	_watercourse()
	_access()
	_dress()
	_beaches()
	_install_instances()
	_drifters()
	_summer_visitor()
	_install_audio()
	hub.action("creek_watch",Vector3(-1541.28,88.72,21.67),2.18,"蹲下听泉",_kneel)
	_process(.0)
	print("[Creek] ",count," sections, ",BLOCKS.size()," moss rocks · ",Time.get_ticks_msec()-start," ms")

func _kneel()->String:
	hub.sit(SEAT,VIEW)
	return ""

func _materials()->void:
	var atlas:=FileAccess.get_file_as_bytes("res://assets/habitat_creek_current.bin").decompress(262144,FileAccess.COMPRESSION_ZSTD)
	var ripples:=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,atlas)
	ripples.generate_mipmaps()
	var ripple_tex:=ImageTexture.create_from_image(ripples)
	stream.shader=Current
	gravel.shader=Sediment
	rock.shader=Basalt
	shingle.shader=Basalt
	for mat:ShaderMaterial in [stream,gravel,rock,shingle]:
		mat.set_shader_parameter("current_map",ripple_tex)
	stream.set_shader_parameter("rings",tracker)
	for key in ["humus","shingles","clover"]:
		gravel.set_shader_parameter(key,islands.bank.get_shader_parameter(key))
		gravel.set_shader_parameter(key+"_n",islands.bank.get_shader_parameter(key+"_n"))
	shingle.set_shader_parameter("chips",true)
	shingle.set_shader_parameter("rock_pigment",gravel.get_shader_parameter("shingles"))
	shingle.set_shader_parameter("rock_normal",gravel.get_shader_parameter("shingles_n"))
	for model in grove.forms:forms.append(model)
	forms.append([islands.forms[Shores.SHINGLE][0],shingle,1.,Vector3.ZERO,56.])
	var drape:Array=islands.forms[Shores.OVERHANG].duplicate()
	drape[0]=_wood_sedge()
	drape[1]=drape[1].duplicate()
	drape[1].set_shader_parameter("bend",.018)
	grove.motion.bind(drape[1])
	herbs.append(drape[1])
	forms.append(drape)
	var source:Node3D=load("res://assets/detail/rock_moss_set_01.glb").instantiate()
	for child in source.find_children("*","MeshInstance3D",true,false):
		var mesh:Mesh=child.mesh
		var box:=mesh.get_aabb()
		if forms.size()==ROCK:
			var scan:StandardMaterial3D=mesh.surface_get_material(0)
			rock.set_shader_parameter("rock_pigment",scan.albedo_texture)
			rock.set_shader_parameter("rock_normal",scan.normal_texture)
		forms.append([mesh,rock,maxf(box.size.x,box.size.z),box.get_center(),84.])
	source.free()
	for k in forms.size():batches.append(PackedFloat32Array())

func _ground(p:Vector2)->float:
	var uv:=(p+Vector2(1790.,382.))*2.
	var cell:=Vector2i(uv)
	uv-=Vector2(cell)
	var idx:=(cell.x+cell.y*1285)*2
	var a:=lerpf(heights.decode_u16(idx),heights.decode_u16(idx+2),uv.x)
	var b:=lerpf(heights.decode_u16(idx+2570),heights.decode_u16(idx+2572),uv.x)
	return lerpf(a,b,uv.y)/512.

func _profile()->void:
	# Width is graded to the terrain. The extra small scale scallops break
	# up each margin independently without bending the flow backwards.
	for i in count:
		var a:=i*STRIDE
		var s:=stations[a+11]
		stations[a+5]*=1.+.071*wear.get_noise_2d(s,8.7)+.068*sin(s*6.25)
		stations[a+6]*=1.+.116*wear.get_noise_2d(7.4,s)+.057*sin(s*5.76+1.7)

func _width(a:int,t:float)->float:
	var radius:=stations[a+(5 if t<.0 else 6)]
	var extra:=minf(.537+.164*radius,1.617-radius)
	if absf(t)<=1.:return t*radius
	return signf(t)*(radius+extra*(absf(t)-1.)*1.44444444)

func _point(a:int,t:float)->Vector2:
	var d:=_width(a,t)
	return Vector2(stations[a]+d*stations[a+3],stations[a+1]+d*stations[a+4])

func _bed(a:int,t:float,p:Vector2)->float:
	var floor0:=_ground(p)
	if absf(t)>=1.6923:return floor0-.071
	var gravel0:=wear.get_noise_2d(p.x,p.y)
	var knoll:=wear.get_noise_2d(p.y*.48,p.x*.48)
	var wet_edge:=.176*smoothstep(.49,1.114,absf(t)+.134*knoll)
	var desired:=stations[a+2]-.114+wet_edge+(.037+.028*absf(t))*gravel0
	# Even the lowest cut in the rim rises above the stream mesh.
	desired=maxf(desired,stations[a+2]-.147+.181*smoothstep(.787,1.,absf(t)))
	var material:=maxf(floor0+.023+.014*gravel0,desired)
	var length0:=minf(stations[a+11],stations[-1]-stations[a+11])
	var finish:=(1.-smoothstep(1.117+knoll*.14,1.69,absf(t)))*smoothstep(.0,.282,length0)
	return lerpf(floor0-.071,material,finish)

func _wakes(s:float,a:int)->PackedVector4Array:
	# The water rises against the upstream face. Two diverging streaks
	# leave the flanks of a stone and thin downstream. Work once per row
	# so the shader has no obstacle loop or second velocity texture.
	var affected:=PackedVector4Array()
	for block in BLOCKS:
		var along:float=s-block[0]
		var radius:float=block[2]*.351
		if along< -radius-.097 or along>radius*3.116:continue
		var stone:=_station(block[0])
		var lateral:=_width(stone,block[1])
		var width:=stations[a+5] if lateral<.0 else stations[a+6]
		if absf(lateral)>radius+width+.096:continue
		var downstream:=smoothstep(-radius,.12*radius,along)
		var fade:=1.-smoothstep(.213*radius,3.116*radius,along)
		var r:=radius*sqrt(clampf(1.-pow(minf(.0,along)/radius,2.),.01,1.))
		r+=maxf(.0,along)*.212
		var strength:=fade*(.611+.389*downstream)*smoothstep(-radius-.059,-radius+.059,along)
		affected.append(Vector4(lateral,r,strength,.046+.053*downstream))
	return affected

func _watercourse()->void:
	var row:=2*DRY_HALF+1
	var wet:=2*WET_HALF+1
	var bed_pos:=PackedVector3Array()
	var water_pos:=PackedVector3Array()
	var soil_uv:=PackedVector2Array()
	var bed_flow:=PackedVector2Array()
	var current_uv:=PackedVector2Array()
	var axes:=PackedVector2Array()
	var paint:=PackedColorArray()
	for i in count:
		var a:=i*STRIDE
		var across:=Vector2(stations[a+3],stations[a+4])
		var center:=Vector2(stations[a],stations[a+1])
		var head:=stations[a+2]
		var s:=stations[a+11]
		var rapid:=stations[a+9]
		var disturbances:=_wakes(s,a)
		var length0:=minf(s,stations[-1]-s)
		var bank_lip:=smoothstep(.011,.334,length0)
		for j in range(-DRY_HALF,DRY_HALF+1):
			var t:=float(j)/WET_HALF
			var lateral:=_width(a,t)
			var p:=center+across*lateral
			var y:=_bed(a,t,p)
			var uv:=Vector2(lateral,stations[a+8])
			bed_pos.append(Vector3(p.x,y,p.y)-ORIGIN)
			soil_uv.append(Vector2(t,y-head))
			bed_flow.append(uv)
			if absi(j)>WET_HALF:continue
			var rise:=.0063*rapid*sin(14.21*lateral+5.14*s)
			var depth:=clampf((head+rise-y)*7.4,.0,1.)*bank_lip
			depth*=smoothstep(.0,.079,1.-absf(t))
			var wake:=.0
			for stone in disturbances:
				var edge:=absf(absf(lateral-stone.x)-stone.y)
				wake=maxf(wake,stone.z*(1.-smoothstep(.0,stone.w,edge)))
			uv.y-=.041*wake
			var energy:=maxf(rapid,wake*.379)
			var foam:=clampf((energy*.933+wake*.271)*(.824+.261*wear.get_noise_2d(p.x*.53,p.y*.53)),.0,1.)
			water_pos.append(Vector3(p.x,head+rise+.0043*wake,p.y)-ORIGIN)
			paint.append(Color(depth,foam,stations[a+10]*.5,wake))
			current_uv.append(uv)
			axes.append(across)
	_surface("GravelRun",gravel,bed_pos,row,soil_uv,bed_flow)
	_surface("SpringWater",stream,water_pos,wet,current_uv,axes,paint)

func _track(z:float)->float:
	var s:=z-21.53
	return -1541.32+.156*sin(s*1.59)+.147*sin(s*1.014)+.043*s

func _tread(p:Vector2,t:float)->float:
	var s:=p.y-21.541
	var taper:=smoothstep(.0,.96,minf(s,6.314-s))
	var noise:=wear.get_noise_2d(p.x,p.y)
	var thickness:=taper*(1.-smoothstep(.519+noise*.257,1.,absf(t)))
	return _ground(p)+lerpf(-.061,.023+.015*noise,thickness)

func _access()->void:
	# Faint worn soil between the marked route and the two open footholds.
	var pts:=PackedVector3Array()
	var tex:=PackedVector2Array()
	for i in 78:
		var s:=i*.082
		var z:=21.541+s
		var center:=_track(z)
		for j in range(-9,10):
			var t:=j/9.
			var x:=center+t*(.566+.087*sin(s*2.15)+.066*sin(s*3.81))
			var h:=_tread(Vector2(x,z),t)
			pts.append(Vector3(x,h,z)-ORIGIN)
			tex.append(Vector2(t,3.))
	_surface("WornTread",gravel,pts,19,tex,tex,PackedColorArray(),true)

func _surface(label:String,mat:Material,points:PackedVector3Array,row:int,tex:PackedVector2Array,aux:PackedVector2Array,tints:=PackedColorArray(),reversed:=false)->void:
	var idx:=PackedInt32Array()
	var normals:=PackedVector3Array()
	normals.resize(points.size())
	var last:=points.size()-row
	for off in range(0,points.size(),row):
		var prev:=maxi(0,off-row)
		var next:=mini(last,off+row)
		for j in row:
			var a:=off+j
			var tangent:=points[next+j]-points[prev+j]
			var radial:=points[off+mini(row-1,j+1)]-points[off+maxi(0,j-1)]
			var n:=radial.cross(tangent).normalized()
			normals[a]=-n if reversed else n
			if j+1>=row or off==last:continue
			var b:=a+row
			if reversed:idx.append_array(PackedInt32Array([a,a+1,b+1,a,b+1,b]))
			else:idx.append_array(PackedInt32Array([a,b,b+1,a,b+1,a+1]))
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=points
	arr[Mesh.ARRAY_NORMAL]=normals
	arr[Mesh.ARRAY_TEX_UV]=tex
	arr[Mesh.ARRAY_TEX_UV2]=aux
	arr[Mesh.ARRAY_INDEX]=idx
	if not tints.is_empty():arr[Mesh.ARRAY_COLOR]=tints
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.surface_set_material(0,mat)
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=mesh
	part.position=ORIGIN
	part.visibility_range_end=84.
	part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func _station(metres:float)->int:
	return clampi(roundi(metres/step),0,count-1)*STRIDE

func _normal(p:Vector2)->Vector3:
	var dx:=Vector2(.121,.0)
	var dz:=Vector2(.0,.121)
	return Vector3(_ground(p-dx)-_ground(p+dx),.242,_ground(p-dz)-_ground(p+dz)).normalized()

func _place(kind:int,p:Vector3,n:Vector3,width:float,height_scale:float,yaw:float,color:Color)->void:
	var model:Array=forms[kind]
	var scale0:float=width/model[2]
	var turn:=Basis(Quaternion(UP,n))*Basis(UP,yaw)
	var b:=turn.scaled_local(Vector3(scale0,scale0*height_scale,scale0))
	var loc:Vector3=p-b*model[3]
	batches[kind].append_array(PackedFloat32Array([
		b.x.x,b.y.x,b.z.x,loc.x,b.x.y,b.y.y,b.z.y,loc.y,b.x.z,b.y.z,b.z.z,loc.z,
		color.r,color.g,color.b,color.a]))

func _tide(a:int)->Color:
	var before:=maxi(0,a-STRIDE*4)
	var after:=mini((count-1)*STRIDE,a+STRIDE*4)
	var downhill:=(stations[before+2]-stations[after+2])/(stations[after+11]-stations[before+11])
	return Color(stations[a+2]-ORIGIN.y,stations[a+4]*downhill,-stations[a+3]*downhill,seed0.randf())

func _rock(row:Array)->void:
	var a:=_station(row[0])
	var t:float=row[1]
	var p:=_point(a,t)
	var width:float=row[2]
	var center:=maxf(_ground(p),_bed(a,t,p))+.039*width
	var n:=UP.lerp(_normal(p),.612).normalized()
	var tilt:=Vector3(seed0.randf_range(-.211,.211),0.,seed0.randf_range(-.176,.176))
	n=(n+tilt).normalized()
	var at:=Vector3(p.x,center,p.y)
	_place(ROCK+row[4],at,n,width,row[3],row[5],_tide(a))
	occupied.append(Vector3(p.x,p.y,width*.314))

func _stone_overlap(p:Vector2,r:float)->bool:
	for b in occupied:
		var d:=r+b.z
		var dx:=p.x-b.x
		if absf(dx)>d:continue
		var dz:=p.y-b.y
		if dx*dx+dz*dz<d*d:return true
	return false

func _on_trail(p:Vector2,r:float)->bool:
	if p.y>21.012 and absf(p.x-_track(p.y))<.481+r:return true
	if p.distance_squared_to(Vector2(SEAT.x,SEAT.z))<pow(.83+r,2.):return true
	if p.distance_squared_to(Vector2(-1536.48,22.82))<pow(.738+r,2.):return true
	return false

func _chip(a:int,t:float,w:float)->void:
	var p:=_point(a,t)
	if _stone_overlap(p,w*.084):return
	var y:=maxf(_ground(p),_bed(a,t,p))-.023*w
	var n:=_normal(p)
	n=(n+Vector3(seed0.randf_range(-.322,.322),0.,seed0.randf_range(-.34,.34))).normalized()
	_place(CHIPS,Vector3(p.x,y,p.y),n,w,seed0.randf_range(.576,1.518),seed0.randf_range(-PI,PI),_tide(a))

func _plant(kind:int,p:Vector2,y:float,width:float,proportion:float,yaw:=-99.)->void:
	if _on_trail(p,width*.279) or _stone_overlap(p,width*.034):return
	if p.distance_squared_to(Vector2(-1546.12,20.58))<.239:return
	if p.distance_squared_to(Vector2(-1542.41,15.24))<.187:return
	if p.distance_squared_to(Vector2(-1538.57,24.10))<.273:return
	if kind==Herbs.BRUSH and p.y>18.64 and p.x> -1546.:return
	var tilt:=.67 if kind in [Herbs.FERN,Herbs.FALLEN] else .381
	var n:=UP.lerp(_normal(p),tilt).normalized()
	if kind in [Herbs.VIOLET,Herbs.NETTLE]:
		width*=.347 if kind==Herbs.VIOLET else .607
		proportion*=.899
		n=(n+Vector3(.197*sin(p.x*31.72),.0,.137*sin(p.y*21.621))).normalized()
	elif kind==Herbs.GOLD:
		width*=.646
	var rooted:=y-width*(.056 if kind==Herbs.FALLEN else .028)
	var pose:=Vector3(p.x,rooted,p.y)
	if yaw< -6.3:yaw=seed0.randf_range(-PI,PI)
	var color:=Color(seed0.randf_range(.772,1.049),seed0.randf(),seed0.randf_range(.794,.947),1.)
	if kind in [Herbs.VIOLET,Herbs.GOLD]:
		color.r*=.681
		color.g*=.371
	elif kind==BENT:
		color.r*=.811
		color.g*=.616
	_place(kind,pose,n,width,proportion,yaw,color)

func _dress()->void:
	for row in BLOCKS:_rock(row)
	# Small gravel fans collect on inside bends and downstream of each
	# obstruction. Isolated fragments on the bed stay visible through water.
	for j in 126:
		var location:=seed0.randf_range(.148,stations[-1]-.178)
		var side:=1. if seed0.randf()<.51 else -1.
		var shelf:=side*seed0.randf_range(.318,1.289)
		if j%4==0:shelf=seed0.randf_range(-.34,.41)
		var size:=seed0.randf_range(.063,.217)
		for k in seed0.randi_range(6,17):
			var t:=shelf+seed0.randfn(0.,.192)
			var a:=_station(location+seed0.randfn(0.,.168))
			_chip(a,t,size*seed0.randf_range(.309,1.033))
	for drop in [1.576,3.01,4.21,9.278,10.252,12.907,17.534,19.708]:
		for j in 10:
			var t:=seed0.randf_range(-.815,.815)
			if absf(t)<.136:continue
			_chip(_station(drop+seed0.randfn(.03,.114)),t,seed0.randf_range(.154,.398))
	# Sedge roots lean inward. Taller shrubs favour the shaded upper bank
	# and leave a clear sight line to the drops from the two lower bends.
	for j in 236:
		var a:=_station(seed0.randf_range(.1,stations[-1]-.273))
		var side:=1. if seed0.randf()<.47 else -1.
		var t:=seed0.randf_range(.899,2.076)*side
		var p:=_point(a,t)
		var y:=maxf(_ground(p),_bed(a,t,p))
		var vigor:=.54+.212*sin(stations[a+11]*1.84+side*1.39)+.499*wear.get_noise_2d(p.x*.69,p.y*.69)
		if seed0.randf()>vigor+.198:continue
		if absf(t)<1.265:
			var inward:=-side*Vector2(stations[a+3],stations[a+4])
			var yaw:=-inward.angle()+seed0.randf_range(-.539,.539)
			_plant(BENT,p,y,seed0.randf_range(.305,.714),.661,yaw)
		elif seed0.randf()<.452:
			_plant(Herbs.FERN,p,y,seed0.randf_range(.417,1.126),seed0.randf_range(.752,.931))
		else:
			_plant(Herbs.TALL,p,y,seed0.randf_range(.551,.947),seed0.randf_range(.552,.866))
	# Small colonies of flowers, rather than an even row of identical dots.
	for group in [[1.96,1.42,Herbs.VIOLET,6],[4.36,-1.164,Herbs.BLOSSOM,6],
			[5.22,1.59,Herbs.FERN,3],[7.35,-1.38,Herbs.NETTLE,4],[8.27,1.38,Herbs.BLOSSOM,5],
			[9.758,-1.412,Herbs.GOLD,6],[10.68,1.217,Herbs.VIOLET,7],
			[11.274,-1.36,Herbs.BLOSSOM,5],[12.653,-1.49,Herbs.FERN,4],
			[14.07,1.41,Herbs.GOLD,6],[15.727,-1.55,Herbs.VIOLET,7],
			[16.722,-1.136,Herbs.BLOSSOM,6],[19.06,1.25,Herbs.NETTLE,5],
			[19.518,-1.53,Herbs.FERN,4],[20.479,-1.37,Herbs.BLOSSOM,5]]:
		for j in group[3]:
			var kind:int=group[2]
			var a:=_station(group[0]+seed0.randfn(.0,.312))
			var t:float=group[1]+seed0.randfn(.0,.147)
			var p:=_point(a,t)
			var scale0:=seed0.randf_range(.318,.588)
			if kind in [Herbs.BLOSSOM,Herbs.FERN]:scale0*=1.668
			_plant(kind,p,maxf(_ground(p),_bed(a,t,p)),scale0,seed0.randf_range(.78,1.02))
	for cluster in [[.972,2.013,1.38],[3.153,-2.357,1.57],[5.02,2.15,1.78],
			[6.84,-2.561,1.24],[8.67,-2.49,1.61],[10.526,-2.17,1.29],[12.98,-2.21,1.05]]:
		var p:=_point(_station(cluster[0]),cluster[1])
		_plant(Herbs.BRUSH,p,_ground(p),cluster[2],.864)
	for log0 in [[2.114,-1.258,1.103],[7.94,.974,1.279],[13.763,-1.304,1.17],[19.02,1.155,.934]]:
		var a:=_station(log0[0])
		var p:=_point(a,log0[1])
		var yaw:=atan2(stations[a+4],-stations[a+3])+.19
		_plant(Herbs.FALLEN,p,maxf(_ground(p),_bed(a,log0[1],p)),log0[2],.771,yaw)
	# The worn path only hints at a route. Scattered fragments on the
	# shoulder and a couple of fern beds dissolve its edge into the slope.
	for j in 106:
		var z:=seed0.randf_range(21.68,27.557)
		var side:=1. if seed0.randf()<.537 else -1.
		var p:=Vector2(_track(z)+side*seed0.randf_range(.157,.627),z)
		var w:=seed0.randf_range(.027,.096)
		var s:=z-21.541
		var t:=(p.x-_track(z))/(.566+.087*sin(s*2.15)+.066*sin(s*3.81))
		var y:=maxf(_ground(p),_tread(p,t))-.0028
		_place(CHIPS,Vector3(p.x,y,p.y),_normal(p),w,.719,seed0.randf_range(-PI,PI),Color(-7.,0.,0.,seed0.randf()))
		if j%2!=0:continue
		p.x+=side*seed0.randf_range(.371,.941)
		var kind:=Herbs.FERN if j%6==0 else Herbs.TALL
		_plant(kind,p,_ground(p),seed0.randf_range(.427,.986),.69)

func _install_instances()->void:
	for k in forms.size():
		if batches[k].is_empty():continue
		var model:Array=forms[k]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=model[0]
		mm.use_custom_data=true
		mm.instance_count=batches[k].size()/16
		mm.buffer=batches[k]
		var mi:=MultiMeshInstance3D.new()
		if k>=ROCK:mi.name="MossRock%d"%(k-ROCK+1)
		elif k==CHIPS:mi.name="Shingle"
		elif k==BENT:mi.name="WoodSedge"
		else:mi.name=Herbs.FORMS[k][0]
		mi.multimesh=mm
		mi.material_override=model[1]
		mi.visibility_range_end=float(model[4])+12.
		mi.visibility_range_end_margin=4.
		mi.lod_bias=.371 if k>=ROCK or k==Herbs.FERN else .489
		mi.extra_cull_margin=.323
		mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if k<ROCK and k!=Herbs.BRUSH:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	batches.clear()
	occupied.clear()

func _install_audio()->void:
	if hub.acoustics.silent:return
	var water:=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://assets/habitat_creek_sound.bin"))
	if not water:return
	water.loop=true
	for entry in [[3.54,1.14,-12.1],[10.137,.938,-11.9],[17.507,1.031,-13.1]]:
		var a:=_station(entry[0])
		var source:=AudioStreamPlayer3D.new()
		source.stream=water
		source.bus=&"Exterior"
		source.volume_db=entry[2]
		source.unit_size=2.42
		source.pitch_scale=entry[1]
		source.max_distance=17.7
		source.position=Vector3(stations[a],stations[a+2]+.133,stations[a+1])
		add_child(source)
		sound.append(source)
	var bank:=FileAccess.open("res://assets/habitat_creek_step.bin",FileAccess.READ)
	if not bank or bank.get_buffer(4).get_string_from_ascii()!="HSP1":return
	for i in bank.get_32():
		var spray:=AudioStreamPlayer3D.new()
		spray.stream=AudioStreamOggVorbis.load_from_buffer(bank.get_buffer(bank.get_32()))
		spray.bus=&"Exterior"
		spray.max_distance=6.
		spray.unit_size=1.86
		add_child(spray)
		sprays.append(spray)

func _listen(nearby:bool)->void:
	if sound.is_empty():return
	var live:bool=nearby and not hub.ambience.muted and not hub.ambience.aerial
	if live==sounding:return
	sounding=live
	if not live:
		for splash in sprays:splash.stop()
	for i in sound.size():
		if live:sound[i].play(seed0.randf_range(.0,13.61))
		else:sound[i].stop()

func _footfall(pos:Vector3,dir:Vector2,cycle:bool)->void:
	# Distance is tested at each actual stride, not against a rectangular
	# water trigger every physics frame. Feet must be below the local head.
	var p:=Vector2(pos.x,pos.z)+Vector2(-dir.y,dir.x)*(.0 if cycle else .083*foot)
	var chosen:=-1
	var best:=1.61
	for a in range(0,stations.size(),STRIDE*2):
		var dx:=stations[a]-p.x
		var dz:=stations[a+1]-p.y
		var d:=dx*dx+dz*dz
		if d<best:
			best=d
			chosen=a
	if chosen<0:return
	var head:=stations[chosen+2]
	if pos.y>head+.063 or pos.y<head-.421:return
	var across:=(p.x-stations[chosen])*stations[chosen+3]+(p.y-stations[chosen+1])*stations[chosen+4]
	var t:=across/stations[chosen+(5 if across<.0 else 6)]
	if absf(t)>.951 or _bed(chosen,t,p)>head-.018:return
	for k in range(3,0,-1):tracker[k]=tracker[k-1]
	tracker[0]=Vector4(p.x-ORIGIN.x,p.y-ORIGIN.z,0.,1.21 if cycle else .883)
	foot=-foot
	contact=true
	if sounding and wash_time<=.0 and not sprays.is_empty():
		var spray:=sprays[foot_audio]
		foot_audio=(foot_audio+1)%sprays.size()
		wash_time=.109
		spray.position=Vector3(p.x,head,p.y)
		spray.pitch_scale=seed0.randf_range(.889,1.181)
		spray.volume_db=-7.83 if cycle else -10.67
		spray.play()

func _wade(dt:float)->void:
	wash_time=maxf(.0,wash_time-dt)
	if hub.player and not hub.player.flying:
		var pos:Vector3=hub.player.global_position
		var displacement:=Vector2(pos.x-previous.x,pos.z-previous.z)
		var advance:=displacement.length()
		var cycle:bool=hub.player.riding
		if advance>3.:
			stride=.421
		elif advance>.0001:
			stride+=advance
			if stride>(.693 if cycle else .543):
				_footfall(pos,displacement/advance,cycle)
				stride=.0
		previous=pos
	else:previous=Vector3.INF
	if not contact:return
	for k in tracker.size():
		var event:=tracker[k]
		event.z+=dt
		if event.z>.94:event=Vector4.ZERO
		tracker[k]=event
	contact=tracker[0].w>.0
	stream.set_shader_parameter("rings",tracker)

func _process(dt:float)->void:
	var cam:=get_viewport().get_camera_3d()
	if not cam:
		if sounding:_listen(false)
		return
	var eye:=cam.global_position
	var d2:=eye.distance_squared_to(ORIGIN)
	var present:=d2<111.*111.
	if visible!=present:visible=present
	if d2>=24.*24. and floating:
		if darter:darter.visible=false
		floating=false
		litter.visible_instance_count=0
	if not present:
		if sounding:_listen(false)
		previous=Vector3.INF
		if contact:
			tracker.fill(Vector4.ZERO)
			contact=false
			stream.set_shader_parameter("rings",tracker)
		return
	if weather!=hub.world.weather:
		weather=hub.world.weather
		for mat:ShaderMaterial in [stream,gravel,rock,shingle,herbs[0]]:
			mat.set_shader_parameter("wet",1. if weather>=2 else 0.)
			mat.set_shader_parameter("season",1. if weather==1 else 0.)
	if eye.distance_squared_to(last_eye)>.0576:
		last_eye=eye
		for mat in herbs:mat.set_shader_parameter("eye",eye)
	if d2<24.*24.:
		_advect(dt)
		if darter:_hover(dt)
	_listen(d2<33.*33.)
	if d2<19.*19.:_wade(dt)
	elif contact:
		previous=Vector3.INF
		tracker.fill(Vector4.ZERO)
		contact=false
		stream.set_shader_parameter("rings",tracker)


func _drifters()->void:
	# One small folded, veined leaf shared by a handful of drifters.
	# Each instance follows water time, including the two pools.
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tints:=PackedColorArray()
	var coords:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var old_leaf:=Color("a16e2d").srgb_to_linear()
	var fresh_leaf:=Color("797331").srgb_to_linear()
	for i in 19:
		var u:=float(i)/18.
		var reach:=(u-.5)*.104
		var shoulder:=pow(maxf(.0,sin(u*PI)),.756)*(1.193-.482*u)
		var width:=.024*shoulder*(.936+.046*sin(i*2.841))
		if i==0:width=.0014
		if i==18:width=.00034
		for j in 5:
			var t:=(j-2)*.5
			var edge:=width*t*(1.+.167*t+.082*sin(6.51*u+2.*t))
			var curl:=.008*absf(t)*shoulder+.0031*cos(7.06*u)+.0025*sin(u*3.57+t)
			var pos:=Vector3(reach,curl,edge+.005*sin(u*3.73))
			var hue:=old_leaf.lerp(fresh_leaf,.278+.141*sin(9.18*u+4.51*t))
			hue*=.746+.183*shoulder+.117*sin(18.1*u+t+.961*cos(7.43*u-t))
			hue.a=.5
			points.append(pos)
			normals.append(Vector3(.196*sin(u*7.06),1.,-.381*t).normalized())
			tints.append(hue)
			coords.append(Vector2(t,u))
			if i>0 and j>0:
				var a:=i*5+j
				indices.append_array(PackedInt32Array([a-6,a-1,a,a-6,a,a-5]))
	# Narrow petiole, fading into the dark underside at the waterline.
	for j in 3:
		for side in [-1.,1.]:
			points.append(Vector3(-.0512-.009*j,.0032-.0013*j,.00086*side-.00117*j))
			normals.append(UP)
			tints.append(Color(.091,.057,.022,.5))
			coords.append(Vector2(side,.0))
		if j>0:
			var a:=points.size()-2
			indices.append_array(PackedInt32Array([a-2,a-1,a,a,a-1,a+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=tints
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	litter=MultiMesh.new()
	litter.transform_format=MultiMesh.TRANSFORM_3D
	litter.use_custom_data=true
	litter.mesh=mesh
	litter.instance_count=9
	litter.visible_instance_count=0
	for i in litter.instance_count:
		litter.set_instance_custom_data(i,Color(1.,seed0.randf(),seed0.randf_range(.727,1.193),1.))
	var leaves:=MultiMeshInstance3D.new()
	leaves.multimesh=litter
	leaves.custom_aabb=AABB(Vector3(-1551.,86.,9.),Vector3(20.,6.,16.))
	leaves.material_override=grove.forms[Herbs.LITTER][1]
	leaves.name="DriftingLeaves"
	leaves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	leaves.visibility_range_end=28.
	add_child(leaves)

func _advect(dt:float)->void:
	floating=true
	elapsed+=dt*(1.094 if weather>=2 else 1.)
	var total:=stations[-4]
	var amount:=9 if weather==1 else 5
	if litter.visible_instance_count!=amount:litter.visible_instance_count=amount
	for i in amount:
		var phase:=i*9.759
		var t:=fposmod(elapsed*(.77+.119*sin(phase*3.1))+phase,total)
		var lo:=0
		var hi:=count-1
		while hi>lo+1:
			var m:=(lo+hi)>>1
			if stations[m*STRIDE+8]>t:hi=m
			else:lo=m
		var a:=lo*STRIDE
		var b:=hi*STRIDE
		var f:=(t-stations[a+8])/(stations[b+8]-stations[a+8])
		var distance0:=step*(lo+f)
		var across:=Vector2(stations[a+3],stations[a+4])
		var along:=Vector2(across.y,-across.x)
		var pool:=1.-smoothstep(.469,.819,stations[a+10])
		var sweep:=sin(distance0*1.087+phase)*(.043+.126*pool)
		sweep+=.049*sin(distance0*1.811+phase*.352)
		# Bias the drift around the three partly submerged broken stones.
		for sill in [4.25,9.33,10.37]:
			var u:=smoothstep(.0,.798,absf(distance0-sill))
			sweep=lerpf(.129 if sill==9.33 else -.104,sweep,u)
		var p:=Vector2(lerpf(stations[a],stations[b],f),lerpf(stations[a+1],stations[b+1],f))+across*sweep
		var h:=lerpf(stations[a+2],stations[b+2],f)+.0018
		h+=.0063*stations[a+9]*sin(14.21*sweep+5.14*distance0)
		var scale0:=(.873+.213*sin(phase*1.817))*smoothstep(.252,.951,minf(distance0,stations[-1]-distance0))
		var grade:=(stations[a+2]-stations[b+2])/step
		var n:=Vector3(grade*along.x+.027*sin(phase+elapsed*6.),1.,grade*along.y).normalized()
		var yaw:=phase+distance0*.549+sin(t*1.368+phase)*(.361+pool*.836)
		var turn:=Basis(Quaternion(UP,n))*Basis(UP,yaw)
		var leaf_size:=Vector3(1.,.883,.896+.203*cos(phase*1.364))*maxf(.001,scale0)
		litter.set_instance_transform(i,Transform3D(turn.scaled_local(leaf_size),Vector3(p.x,h,p.y)))

func _summer_visitor()->void:
	# Reuse the red darter model already loaded by the pond wildlife.
	var wildlife:Node=hub.get_node_or_null("Wildlife")
	if not wildlife or not wildlife.has_method("_part"):return
	darter=wildlife._part("darter",self)
	right_wing=wildlife._part("wing",darter)
	left_wing=wildlife._part("wing_left",darter)
	darter.visible=false
	for waypoint in [[7.08,.281,.28],[7.49,.12,.229],[8.66,-.228,.401],[10.19,-.053,.367],
			[11.56,.17,.283],[12.16,.308,.314],[13.27,-.249,.492],[14.421,.166,.254],
			[14.82,.439,.317],[14.29,-.146,.184],[13.86,-.463,.346],[12.36,.207,.462],
			[11.17,.232,.378],[10.94,.149,.283],[9.82,.051,.337],[8.77,.356,.443],
			[7.36,-.16,.26],[6.71,-.259,.183],[6.32,.413,.37]]:
		var a:=_station(waypoint[0])
		var p:=_point(a,waypoint[1])
		perches.append(Vector3(p.x,stations[a+2]+waypoint[2],p.y))

func _hover(dt:float)->void:
	var active:bool=weather!=1 and weather!=3 and hub.world.time_index!=2
	darter.visible=active
	if not active:return
	var n:=perches.size()
	var key:=fposmod(.713*elapsed+3.17,float(n))
	var j:=floori(key)
	var u:=smoothstep(.073,.841,key-j)
	var p:=perches[j]
	var q:=perches[(j+1)%n]
	var here:=p.cubic_interpolate(q,perches[(j+n-1)%n],perches[(j+2)%n],u)
	var evade:=Vector3.ZERO
	if hub.player:
		var delta:Vector3=here-hub.player.global_position
		delta.y=.0
		var afraid:=1.-smoothstep(.279,1.786,delta.length())
		evade=afraid*(UP*.857+delta.normalized()*.397)
	flight=flight.lerp(evade,1.-exp(-dt*4.27))
	var flick:=Vector3(.016*sin(7.573*elapsed),.013*cos(8.76*elapsed),.019*cos(6.24*elapsed))
	darter.position=here+flight+flick
	var yaw:=atan2(p.z-q.z,q.x-p.x)
	darter.rotation.y=lerp_angle(darter.rotation.y,yaw,1.-exp(-dt*13.18))
	darter.rotation.z=.14*sin((u-.53)*PI)*sin(u*PI)
	darter.rotation.x=.166*sin(yaw-darter.rotation.y)
	right_wing.rotation.x=.379*sin(elapsed*127.631)+.043*sin(elapsed*9.865)
	left_wing.rotation.x=-right_wing.rotation.x

func _wood_sedge()->ArrayMesh:
	# Slender streamside Carex. Many blades grow from a common sheath.
	# The shaded interior has short, upright new leaves. Longer old blades
	# roll over their own axis and bow toward the water.
	var r:=RandomNumberGenerator.new()
	r.seed=278363
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var dyes:=PackedColorArray()
	var tex:=PackedVector2Array()
	var faces:=PackedInt32Array()
	for i in 52:
		var tier:=sqrt(r.randf())
		var az:=r.randf_range(-2.147,2.147)
		var dir:=Vector3(cos(az),0.,sin(az))
		var side:=dir.cross(UP)
		var root:=dir*tier*r.randf_range(.009,.076)+side*r.randf_range(-.054,.054)-UP*.034
		var length0:=r.randf_range(.279,.791)*(.548+.533*tier)
		var arch:=r.randf_range(.62,1.27)+tier*1.017
		var pitch:=r.randf_range(.029,.462)
		var half_width:=r.randf_range(.0029,.0076)
		var roll:=r.randf_range(-1.393,1.352)
		var bend0:=r.randf_range(-.153,.164)
		var stalk:=Color("324331").lerp(Color("79914a"),r.randf())
		if i%12==3:stalk=Color("8d7f4c")
		stalk=stalk.srgb_to_linear()
		for j in 7:
			var u:=j/6.
			var theta:=pitch+u*arch
			var reach:=(cos(pitch)-cos(theta))*length0/arch
			var rise:=(sin(theta)-sin(pitch))*length0/arch
			var pos:=root+dir*reach+UP*rise+side*bend0*u*u
			var tangent:=dir*sin(theta)+UP*cos(theta)
			var edge:=side.rotated(tangent,roll*(u-.136))
			var n:=edge.cross(tangent).normalized()
			if n.y<.0:n=-n
			var wide:=half_width*(1.-.986*pow(u,1.727))
			var tip:=stalk.lerp(Color(.219,.214,.078),pow(u,4.)*.338)
			var ix:=points.size()
			for k in 2:
				points.append(pos+edge*(2.*k-1.)*wide)
				normals.append(n)
				dyes.append(tip*(.536+.499*u))
				tex.append(Vector2(float(k),u))
			if j>0:faces.append_array(PackedInt32Array([ix-2,ix,ix-1,ix-1,ix,ix+1]))
	var attrs:=[]
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX]=points
	attrs[Mesh.ARRAY_NORMAL]=normals
	attrs[Mesh.ARRAY_TEX_UV]=tex
	attrs[Mesh.ARRAY_COLOR]=dyes
	attrs[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,attrs)
	return mesh

func _beaches()->void:
	# Low, broken islands of coarse sand, thin grass and rough stone at
	# the seam with the pre-existing terrain. Keep the stepping areas bare.
	for i in 90:
		var s:=seed0.randf_range(.141,stations[-1]-.162)
		var side:=1. if seed0.randf()>.478 else -1.
		var t0:=side*seed0.randf_range(.874,1.396)
		var scale0:=seed0.randf_range(.046,.161)
		for j in seed0.randi_range(4,9):
			var a:=_station(s+seed0.randfn(.0,.163))
			var t:=t0+seed0.randfn(.0,.124)
			_chip(a,t,scale0*seed0.randf_range(.386,1.018))
	for i in 92:
		var a:=_station(seed0.randf_range(.13,stations[-1]-.231))
		var side:=1. if seed0.randf()>.491 else -1.
		var t:=side*seed0.randf_range(1.064,1.676)
		var p:=_point(a,t)
		var y:=maxf(_ground(p),_bed(a,t,p))
		var inward:=-side*Vector2(stations[a+3],stations[a+4])
		if i%4==0:
			_plant(Herbs.FERN,p,y,seed0.randf_range(.296,.638),.769)
		elif i%3==1:
			_plant(Herbs.TALL,p,y,seed0.randf_range(.284,.576),.516)
		else:
			_plant(BENT,p,y,seed0.randf_range(.296,.891),.731,-inward.angle()+seed0.randf_range(-1.04,1.04))
