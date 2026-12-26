extends Node3D
## The 12 low islets are part of the baked Yuhe park mesh. Follow its exact
## original forty-sided profile, adding a continuous relief above the old
## triangles and gently returning below Yu Lake's animated water surface.
const Ground=preload("res://shaders/habitat_islets.gdshader")
const Thatch=preload("res://shaders/habitat_islet_grass.gdshader")
const Understory=preload("res://scripts/habitat.gd")
const Meadow=preload("res://scripts/southern_grass.gd")
const Panicle=preload("res://scripts/habitat_panicles.gd")
const UP:=Vector3.UP
const WATER:=.102
const PAVILION:=Vector2(-996.,-1974.)
# Fractions below 1 follow the old 84% crest and 100% toe. The last
# stations are proportions of the new, independently varying apron.
const PROFILE:=[.0,.182,.371,.518,.639,.726,.795,.84,.889,.932,.976,1.,1.244,1.496,1.696,1.85,2.]
const ROW:=17
const TILTS:=[.91,.987,.746,.382,.733,.536,.256,.338,.231,.231,.38,.0,.944]
const TYPES:=["LowerMeadow","Shale","Fieldstone","Dogwood","Fern","Bloom","Rush","Sedge","Reed","LastAutumn","Iris","LilyPads","Driftwood"]
enum {GRASS,SHINGLE,BOULDER,BUSH,FERN,FLOWER,OVERHANG,SEDGE,REED,STRAW,IRIS,PAD,BRANCH}
var hub
var grove
var beds:Array=[]
var bank:=ShaderMaterial.new()
var grass:=ShaderMaterial.new()
var herbs:Array[ShaderMaterial]=[]
var surfaces:Array[ShaderMaterial]=[]
var weather:=-1
var last_eye:=Vector3.INF
var forms:Array=[]
var rng:=RandomNumberGenerator.new()
var rough:=FastNoiseLite.new()
var patches:=FastNoiseLite.new()
var leaves:=FastNoiseLite.new()
var sizes:=PackedInt32Array()
var _origin:=Vector2.ZERO
var _station:=0
var _n:=0
var _points:=PackedVector3Array()
var _normals:=PackedVector3Array()
var _shades:=PackedColorArray()
var _index:=PackedInt32Array()
var _buffers:Array[PackedFloat32Array]=[]
var _rafts:=PackedVector3Array()
var _unit:Node3D
var _sites:=0

static func install(host)->Node3D:
	var layer:=new()
	layer.hub=host
	layer.name="Islets"
	host.add_child(layer)
	layer._build()
	return layer

func _build()->void:
	var stamp:=Time.get_ticks_msec()
	grove=hub.world.get_node_or_null("Habitat")
	beds=hub.world.map_data.get("yuhe_islands",[])
	if beds.is_empty():
		set_process(false)
		return
	rough.seed=63583
	rough.frequency=.061
	rough.fractal_octaves=3
	patches.seed=58945
	patches.frequency=.162
	patches.fractal_octaves=3
	leaves.seed=46641
	leaves.frequency=.53
	leaves.fractal_octaves=2
	rng.seed=718423
	_materials()
	sizes.resize(TYPES.size())
	for j in beds.size():
		var island:Array=beds[j]
		_make(j,island[0],island[1])
	_points.clear()
	_normals.clear()
	_shades.clear()
	_index.clear()
	_buffers.clear()
	_process(.0)
	print("[Islets] ",beds.size()," shores, ",_sites," bank vertices, plants ",sizes," · ",Time.get_ticks_msec()-stamp," ms")

func _materials()->void:
	bank.shader=Ground
	for job in [["humus","yard/brown_mud_leaves_01"],["shingles","yard/gravel_floor_02"],["clover","surface/leafy_grass"]]:
		var prefix:String="res://assets/"+job[1]
		bank.set_shader_parameter(job[0],load(prefix+"_Diffuse.jpg"))
		bank.set_shader_parameter(job[0]+"_n",load(prefix+"_nor_gl.jpg"))
	if hub.world.north and hub.world.north.meadow:
		bank.set_shader_parameter("canopy",hub.world.north.meadow.get_shader_parameter("canopy"))
	grass.shader=Thatch
	grass.set_shader_parameter("sprays",Meadow.fescue())
	surfaces=[bank,grass]
	forms.resize(TYPES.size())
	var blades:=Meadow.new()
	forms[GRASS]=[blades._tuft(1),grass,1.,Vector3.ZERO,94.]
	blades.free()
	forms[SHINGLE]=[_shingle(),bank,1.,Vector3.ZERO,126.]
	if grove:
		for pair in [[BOULDER,Understory.STONE,87.],[BUSH,Understory.BRUSH,93.],
				[BRANCH,Understory.FALLEN,61.],
				[FERN,Understory.FERN,84.],[FLOWER,Understory.BLOSSOM,62.],[SEDGE,Understory.MARSH,104.]]:
			var form:Array=grove.forms[pair[1]].duplicate()
			var mat:ShaderMaterial=form[1].duplicate()
			if pair[0]==SEDGE:mat.set_shader_parameter("lakeside",true)
			else:mat.set_shader_parameter("reach",pair[2])
			form[1]=mat
			form[4]=pair[2]
			forms[pair[0]]=form
			herbs.append(mat)
		var droop:ShaderMaterial=grove.forms[Understory.TALL][1].duplicate()
		droop.set_shader_parameter("reach",72.)
		droop.set_shader_parameter("bend",.039)
		forms[OVERHANG]=[_trailing(),droop,1.,Vector3.ZERO,72.]
		herbs.append(droop)
	for i in [REED,STRAW]:
		var k:=Panicle.DRY if i==STRAW else Panicle.GREEN
		var mat:=ShaderMaterial.new()
		mat.shader=Understory.SeedShader
		mat.set_shader_parameter("habitat",k)
		mat.set_shader_parameter("lakeside",true)
		herbs.append(mat)
		forms[i]=[Panicle.new().build(k,mat),mat,1.,Vector3.ZERO,112.]
	# Reuse the original lake's flower and pad surfaces. Their shared material
	# retains morning opening, rain response and the waterline displacement.
	var inlet:Node=hub.get_node_or_null("YuLakeEdge/Inlet0")
	if inlet:
		for n in inlet.get_children():
			if not n is MeshInstance3D or not n.mesh:continue
			if n.name=="Marsh":forms[IRIS]=[n.mesh,null,1.,Vector3.ZERO,65.]
			if n.name=="LilyPads":forms[PAD]=[n.mesh,null,1.,Vector3.ZERO,48.]
	surfaces.append_array(herbs)

func _process(_delta:float)->void:
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	var on:=absf(eye.x+978.)<546. and absf(eye.z+1980.)<468.
	if visible!=on:visible=on
	if not on:return
	if weather!=hub.world.weather:
		weather=hub.world.weather
		for mat in surfaces:
			mat.set_shader_parameter("wet",1. if weather>=2 else .0)
			mat.set_shader_parameter("season",1. if weather==1 else .0)
	if last_eye.distance_squared_to(eye)>.0576:
		last_eye=eye
		for mat in herbs:mat.set_shader_parameter("eye",eye)

func _make(idx:int,center:Vector2,radii:Vector2)->void:
	_origin=center
	_station=idx
	rng.seed=182947+idx*733
	var pieces:=clampi(ceili((radii.x+radii.y)*.121),4,10)
	_n=40*pieces
	_sites+=_n*ROW
	_points.resize(_n*ROW)
	_normals.resize(_n*ROW)
	_shades.resize(_n*ROW)
	_index.clear()
	_buffers.clear()
	for i in TYPES.size():_buffers.append(PackedFloat32Array())
	_unit=Node3D.new()
	_unit.position=Vector3(center.x,0.,center.y)
	_unit.name="Isle%02d"%idx
	add_child(_unit)
	for piece in 40:
		var a:=TAU*piece/40.
		var b:=TAU*(piece+1)/40.
		var left:=_old_edge(a,idx,radii)
		var right:=_old_edge(b,idx,radii)
		var lh:=.64+.18*sin(4.*a+idx)
		var rh:=.64+.18*sin(4.*b+idx)
		for j in pieces:
			var t:=float(j)/pieces
			_profile(piece*pieces+j,left.lerp(right,t),lerpf(lh,rh,t))
	_finish_bank()
	if grove:
		for i in _n:_scatter(i)
		_lilies()
		_edging()
	_place()

func _old_edge(a:float,salt:int,radii:Vector2)->Vector2:
	var width:=.969+.078*sin(5.*a+salt)+.071*cos(3.*a-salt)
	return Vector2.from_angle(a)*radii*width

func _profile(i:int,v:Vector2,high:float)->void:
	var edge:=_origin+v
	var out:=v.normalized()
	# Southwest-facing shelves collect more afternoon light. Pockets behind
	# the wind on the eastern side retain deep wet soil and older reeds.
	var sun:=.5+.5*out.dot(Vector2(-.604,.797))
	var wind:=.5+.5*out.dot(Vector2(-.864,-.503))
	var arm:=rough.get_noise_2dv(edge)
	var grain:=patches.get_noise_2dv(edge)
	var fleck:=leaves.get_noise_2dv(edge)
	var flood:=clampf(.382-.387*arm+.526*grain+.232*fleck+.267*wind,.0,1.)
	var cliff:=smoothstep(.146,.894,flood)
	var extent:=clampf(1.546+1.473*arm+.737*grain+.534*fleck+.416*(1.-wind),.457,2.918)
	var toe:=.178+.212*cliff+.064*grain+.046*fleck
	var shoulder:=.142+.139*arm+.068*grain+.102*cliff
	for j in ROW:
		var f:float=PROFILE[j]
		var p:=v*f if f<=1. else v+out*(extent*(f-1.))
		var q:=p+_origin
		var earth:=rough.get_noise_2dv(q)
		var moss:=patches.get_noise_2dv(q)
		var grit:=leaves.get_noise_2dv(q)
		var hood:=.0
		if _station==5:
			var offset:=(q-PAVILION).abs()
			hood=1.-smoothstep(3.61,5.58,maxf(offset.x,offset.y))
		var y:=.0
		if f<=.84:
			var u:=f/.84
			var cover:=clampf(.154+.204*earth+.179*moss+.136*grit,.021,.426)
			var relief:=lerpf(cover,shoulder,smoothstep(.592,.84,f))
			y=lerpf(.94,high,u)+.036+maxf(.0,relief)*(1.-.973*hood)
		elif f<=1.:
			var u:=(f-.84)/.16
			y=lerpf(high+.036+maxf(.0,shoulder),toe,u)+(.063+.178*moss+.061*grit)*sin(PI*u)
		else:
			var u:=f-1.
			y=lerpf(toe,-.188,smoothstep(-.043,1.024,u))+sin(u*PI)*(.071*grit+.046*moss)
		var plant:=clampf(.553+earth*.631+.539*moss+.279*grit-.24*cliff+.159*(1.-sun),.0,1.)
		var gravel:=clampf(.119+.802*cliff+.382*moss+.216*grit,.0,1.)
		var id:=i*ROW+j
		_points[id]=Vector3(p.x,y,p.y)
		var rim:=smoothstep(.046,.748,f)
		_shades[id]=Color(plant+.24*cliff*(1.-rim),gravel*rim,lerpf(.524,sun,rim),.0)

func _finish_bank()->void:
	for i in _n:
		var left:=((i+_n-1)%_n)*ROW
		var right:=((i+1)%_n)*ROW
		var here:=i*ROW
		_normals[here]=UP
		for j in range(1,ROW):
			var radial:=_points[here+mini(ROW-1,j+1)]-_points[here+j-1]
			var tangent:=_points[right+j]-_points[left+j]
			var normal:=tangent.cross(radial).normalized()
			_normals[here+j]=normal
			var a:=here+j-1
			var b:=right+j-1
			_index.append(a)
			_index.append(a+1)
			_index.append(b+1)
			if j>1:
				_index.append(a)
				_index.append(b+1)
				_index.append(b)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=_points
	a[Mesh.ARRAY_NORMAL]=_normals
	a[Mesh.ARRAY_COLOR]=_shades
	a[Mesh.ARRAY_INDEX]=_index
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,bank)
	var part:=MeshInstance3D.new()
	part.name="Silt"
	part.mesh=mesh
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	part.visibility_range_end=347.
	part.visibility_range_end_margin=21.
	_unit.add_child(part)

func _scatter(i:int)->void:
	var here:=i*ROW
	var next:=((i+1)%_n)*ROW
	var radius:=Vector2(_points[here+11].x,_points[here+11].z)
	var yaw:=-radius.angle()
	var tide:=_shades[here+11]
	var exposed:=tide.g
	var turf:=tide.r
	var shore:=_origin+radius
	var shelter:=patches.get_noise_2d(shore.x+805.,shore.y-527.)
	var reeds:=smoothstep(-.278,.539,shelter+.257*turf-.28*exposed)
	var old:=smoothstep(-.316,.331,rough.get_noise_2d(shore.x+107.,shore.y+83.)+.169*tide.b)
	for j in range(ROW-1):
		var i0:=here+j
		var a:=_points[i0]
		var b:=_points[i0+1]
		var c:=_points[next+j+1]
		var d:=_points[next+j]
		var area:=absf((c-a).cross(d-b).y)*.5
		var n:=(_normals[i0]+_normals[i0+1]+_normals[next+j+1]+_normals[next+j]).normalized()
		var unit:=_shades[i0+1]
		var value:=unit.r
		var sun:=unit.b
		var beach:=j>=10
		var foot:=j>=12
		var high:=j<6
		# Variable coverage, including gaps of exposed soil and quieter
		# areas in the grove. All stems are set on the emitted triangle.
		var density:=(.383+1.64*value)*(.571 if high else 1.036)
		if beach:density*=.477+1.09*reeds
		if foot:density=.013+reeds*reeds*2.26
		var probes:=floori(area*density+rng.randf())
		for k in probes:
			var p:=_touch(a,b,c,d)
			if _terrace(p):continue
			var height:=p.y-WATER
			if height<-.115:continue
			var scale0:=rng.randf_range(.697,1.28)
			var h:=scale0*(.459+value*.651)
			var select:=rng.randf()
			if height<.127:
				if select<.62 and reeds>.227:
					_seed(STRAW if rng.randf()<old*.834 else REED,p,n,scale0*.858,rng.randf_range(.737,1.139))
				elif height>-.04:
					_seed(SEDGE,p,n,scale0*.779,1.13)
				continue
			if beach and select<.279+.159*reeds:
				_seed(OVERHANG,p,n,scale0*.903,.947,yaw+rng.randf_range(-.814,.814))
			elif beach and select<.544 and reeds>.251:
				_seed(SEDGE,p,n,scale0*.937,.964)
			else:
				var width:=scale0*(1.032+.414*value)
				var hue:=Color(.739+.153*sun+.084*value,rng.randf(),.193+.26*sun+.115*(1.-value),1.)
				_seed(GRASS,p,n,width,h/width,-99.,hue)
		# Small wooded hollows sit further uphill than flowers and rushes.
		if not foot and rng.randf()<area*(.072 if high else .184)*(1.-.57*exposed):
			var p:=_touch(a,b,c,d)
			if _terrace(p):continue
			var roll:=rng.randf()
			if roll<.232 and not beach and value>.261:
				_seed(BUSH,p,n,rng.randf_range(1.041,2.357),rng.randf_range(.737,1.092))
			elif roll<.568 and not beach:
				_seed(FERN,p,n,rng.randf_range(.715,1.688),.858)
			elif beach and rng.randf()<.61:
				_seed(OVERHANG,p,n,rng.randf_range(.941,1.318),.898,yaw+rng.randf_range(-.47,.47))
			elif sun>.344 and value>.287:
				_seed(FLOWER,p,n,rng.randf_range(.764,1.217),1.272)
			elif value>.296:
				_seed(FERN,p,n,rng.randf_range(.633,1.253),.759)
		if beach and reeds>.433 and rng.randf()<area*(.196+reeds*.469):
			var p:=_touch(a,b,c,d)
			if p.y>WATER-.093:
				if p.y>WATER+.014 and rng.randf()<.195 and forms[IRIS]:
					_seed(IRIS,p,n,rng.randf_range(.681,1.06),.912)
				else:
					_seed(REED if rng.randf()>.47*old else STRAW,p,n,rng.randf_range(.598,.993),.946)
		if j<7 or j>14:continue
		# Gravel collects in coves, behind larger exposed blocks and below
		# the roots of the leaning sedges. Suppress the continuous necklace.
		var group:=smoothstep(.33,.926,exposed+.297*shelter+.164*(1.-value))
		if group>.438 and rng.randf()<area*.179*group:
			var p:=_touch(a,b,c,d)
			if p.y>WATER-.116:_seed(BOULDER,p,n,rng.randf_range(.58,1.774),rng.randf_range(.579,.884))
		var gravel_count:=floori(area*group*group*(3.721 if beach else 1.157)+rng.randf())
		for k in gravel_count:
			var p:=_touch(a,b,c,d)
			if p.y<WATER-.084:continue
			var w:=rng.randf_range(.052,.172)+pow(rng.randf(),3.)*.458
			var hue:=Color("5d554c").lerp(Color("a89f93"),rng.randf()).srgb_to_linear()
			_seed(SHINGLE,p,n,w,rng.randf_range(.6,1.32),-99.,hue)

func _touch(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->Vector3:
	# The shared diagonal is A-C, as in _finish_bank.
	var r:=rng.randf()
	var s:=rng.randf()
	if s<r:return a+(b-a)*r+(c-b)*s
	return a+(d-a)*s+(c-d)*r

func _terrace(p:Vector3)->bool:
	if _station!=5:return false
	var d:=(Vector2(p.x,p.z)+_origin-PAVILION).abs()
	return d.x<4.271 and d.y<4.64

func _edging()->void:
	# Sedges colonise broken seams in the upper shelf, not the entire bank.
	# A few branches lodged tangent to the water add scale at boat level.
	var gap:=rng.randf_range(2.,17.)
	for i in _n:
		var start:=i*ROW
		var next:=((i+1)%_n)*ROW
		var v:=_points[start+11]
		var radius:=Vector2(v.x,v.z)
		var root:=_origin+radius
		var along:=_points[next+11]-v
		var n:=_normals[start+11]
		var depth:=along.length()
		var stretch:=rough.get_noise_2d(root.x+431.,root.y-98.)
		var drift:=patches.get_noise_2d(root.x-257.,root.y+731.)
		var wet:=leaves.get_noise_2dv(root)
		var seam:=smoothstep(-.29,.492,.51*stretch+.64*drift+.32*wet+.06)
		var height:=.58+.376*seam+.179*wet
		var face:=-radius.angle()
		gap-=depth
		if gap<.0:
			var mean:=(v+_points[next+11])*.5
			if n.y>.867 and seam>.281 and mean.y>.174:
				_seed(BRANCH,mean,n,rng.randf_range(1.341,2.126),.882,atan2(along.x,along.z)+rng.randf_range(-.652,.652))
				gap=rng.randf_range(16.2,53.)
		var n0:=floori((2.266+seam*6.717)*depth*seam+rng.randf())
		for k in n0:
			var j:=rng.randi_range(6,12)
			var a:=start+j
			var b:=next+j
			var p:=_touch(_points[a],_points[a+1],_points[b+1],_points[b])
			var up:=(_normals[a]+_normals[b+1]).normalized()
			var vigor:=rng.randf_range(.697,1.321)
			var pick:=rng.randf()
			if pick<.29 and j>=9:
				_seed(OVERHANG,p,up,vigor*.829,.949,face+rng.randf_range(-.49,.49))
			elif pick<.47 and j>=10:
				_seed(SEDGE,p,up,vigor*.657,.836)
			elif pick>.892 and j<10:
				_seed(FERN,p,up,vigor*.817,.822)
			else:
				var col:=Color(.664+.183*seam,.26+.472*rng.randf(),.231+.43*wet,1.)
				_seed(GRASS,p,up,vigor*1.086,height,-99.,col)

func _lilies()->void:
	if not forms[PAD]:return
	for i in _n:
		if rng.randf()>.021:continue
		var idx:=i*ROW+ROW-1
		var anchor:=_points[idx]
		var edge:=_shades[idx]
		if edge.g>.739:continue
		var radial:=Vector3(anchor.x,0.,anchor.z).normalized()
		var along:=Vector3(-radial.z,.0,radial.x)
		var count:=rng.randi_range(1,4)
		for j in count:
			var p:=anchor+radial*rng.randf_range(.659,1.972)+along*(j-1.5)*rng.randf_range(1.361,1.78)
			p.y=WATER
			var spot:=p+Vector3(_origin.x,0.,_origin.y)
			var free:=true
			for other in _rafts:
				if other.distance_squared_to(spot)<2.592:
					free=false
					break
			if not free:continue
			_rafts.append(spot)
			var w:=rng.randf_range(.772,1.164)
			_seed(PAD,p,UP,w,1./w)

func _seed(k:int,p:Vector3,n:Vector3,width:float,height_scale:float,yaw:=-99.,col:=Color.TRANSPARENT)->void:
	var model:Array=forms[k]
	var scale0:float=width/model[2]
	if yaw< -6.3:yaw=rng.randf_range(-PI,PI)
	var tilt:float=TILTS[k]
	var pitch:=UP.lerp(n,tilt).normalized()
	var pose:=Basis(Quaternion(UP,pitch))*Basis(UP,yaw)
	var b:=pose.scaled_local(Vector3(scale0,scale0*height_scale,scale0))
	if k==SHINGLE:p.y-=width*.083
	elif k==BRANCH:p.y-=width*.051
	elif k==BOULDER:p.y-=width*.071
	elif k!=PAD:p.y-=minf(.064,width*(.022+.154*(1.-n.y)))
	if k in [REED,STRAW]:
		# Different runs of Phragmites along the shoreline ripen together.
		var ripeness:=.612+.257*sin((p.x+_origin.x)*.217+(p.z+_origin.y)*.711)
		var mix0:=clampf(ripeness+.13*sin(p.z*1.75),.151,.951)
		b=b.scaled_local(Vector3(1.,.643+.336*mix0,1.))
	var loc:Vector3=p-b*model[3]
	if col.a<.5:col=Color(rng.randf_range(.687,1.049),rng.randf(),rng.randf_range(.814,1.),1.)
	if k in [REED,STRAW]:
		var reed_age:=.44+.363*sin((p.x+_origin.x)*.217+(p.z+_origin.y)*.711)
		col.g=clampf(.29*col.g+.72*reed_age,.0,1.)
	_buffers[k].append_array(PackedFloat32Array([
		b.x.x,b.y.x,b.z.x,loc.x,b.x.y,b.y.y,b.z.y,loc.y,b.x.z,b.y.z,b.z.z,loc.z,
		col.r,col.g,col.b,col.a]))
	sizes[k]+=1

func _place()->void:
	for k in TYPES.size():
		if _buffers[k].is_empty():continue
		var model:Array=forms[k]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=model[0]
		mm.use_custom_data=true
		mm.instance_count=_buffers[k].size()/16
		mm.buffer=_buffers[k]
		var mi:=MultiMeshInstance3D.new()
		mi.name=TYPES[k]
		mi.multimesh=mm
		if model[1]:mi.material_override=model[1]
		var r:Vector2=beds[_station][1]
		mi.visibility_range_end=float(model[4])+maxf(r.x,r.y)
		mi.visibility_range_end_margin=6.
		mi.lod_bias=.378 if k in [BOULDER,BRANCH,FERN,BUSH] else .507
		mi.extra_cull_margin=.312
		mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		if k not in [BOULDER,BUSH]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_unit.add_child(mi)

func _shingle()->ArrayMesh:
	# An asymmetrical, water-worn fragment with a broad top and a stepped
	# broken edge. Pitch, width, height and mineral colour vary per pebble.
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tints:=PackedColorArray()
	var indices:=PackedInt32Array()
	for j in 4:
		var r:float=[.47,1.,.877,.519][j]
		var y:float=[-.161,-.027,.139,.213][j]
		for i in 8:
			var a:=TAU*(i+.138*j)/8.
			var p:=Vector3(cos(a)*.518,y,sin(a)*.392)
			var f:=r*(1.+.148*sin(a*3.+.46)+.097*sin(a*5.9+1.27))
			var h:=y+.033*cos(a*2.28+.83)+.036*p.x
			vertices.append(Vector3(p.x*f+.027*j,h,p.z*f-.025*j))
			var up:float=[-.96,-.227,.64,1.82][j]
			normals.append(Vector3(p.x*1.98,up,p.z*2.62).normalized())
			tints.append(Color.WHITE)
			var u:=i+j*8
			var v:=(i+1)%8+j*8
			if j>0:indices.append_array(PackedInt32Array([u-8,v-8,u,u,v-8,v]))
			if j==3 and i>0 and i<7:indices.append_array(PackedInt32Array([24,u,v]))
	return _mesh(vertices,normals,tints,indices)

func _trailing()->ArrayMesh:
	# The bog sedge arches over the eroded face of a bank. Its tip may
	# hang lower than its root. Shared geometry points along local +X.
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tints:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for i in 39:
		var a:=rng.randf_range(-1.635,1.598)
		var axis:=Vector3(cos(a),0.,sin(a))
		var lateral:=axis.cross(UP)
		var fall:=rng.randf_range(.139,.567)
		var rise:=rng.randf_range(.132,.493)
		var span:=rng.randf_range(.246,.851)
		var dye:=Color("657027").lerp(Color("b3b651"),rng.randf())
		if i%8==1:
			dye=Color("b08c4d")
			fall*=1.28
		if i%5==2:
			rise*=1.21
			span*=.64
			fall*=.19
		dye=dye.srgb_to_linear()
		var root:=Vector3(rng.randf_range(-.057,.081),-.022,rng.randf_range(-.161,.161))
		var w:=rng.randf_range(.006,.016)
		var twist:=rng.randf_range(-.727,.813)
		for j in 5:
			var t:=float(j)/4.
			var p:=root+axis*span*t*(.438+.562*t)+UP*(rise*3.73*t*(1.-t)-fall*t*t)
			var side:=lateral.rotated(axis,twist*t)*w*(1.-.981*t*t)
			var normal:=(axis*(1.27*t-.62)+UP*.649).normalized()
			var head:=dye.lerp(Color(.436,.287,.093),t*t*.29)
			var first:=vertices.size()
			for k in 2:
				vertices.append(p+side*(2.*k-1.))
				normals.append(normal)
				tints.append(head)
				uv.append(Vector2(float(k),clampf(t*1.177,0.,1.)))
			if j:indices.append_array(PackedInt32Array([first-2,first,first-1,first-1,first,first+1]))
	return _mesh(vertices,normals,tints,indices,uv)

func _mesh(vertices:PackedVector3Array,normals:PackedVector3Array,tints:PackedColorArray,indices:PackedInt32Array,uv:=PackedVector2Array())->ArrayMesh:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=tints
	arrays[Mesh.ARRAY_INDEX]=indices
	if not uv.is_empty():arrays[Mesh.ARRAY_TEX_UV]=uv
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

