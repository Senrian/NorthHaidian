extends RefCounted
## The wall is continuous from x=-960 to -604 on z=268. Join the public
## road at its south edge east of the wall, and approach the woods around it.
## All heights below are only a surface skin on the existing street collider.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
const SITE:=Rect2(-1144.,248.,746.,227.)
const HALL:=Rect2(-785.7,327.3,19.4,14.5)
const ENTRY:=Rect2(-780.8,339.,9.6,7.81)
const ROUTES:=[
	[[-590.,291.],[-637.,282.],[-689.,296.],[-732.,301.],[-772.,294.],
	 [-823.,282.],[-868.,296.],[-935.,289.],[-1001.,288.],[-1068.,305.],
	 [-1102.,341.],[-1105.,390.],[-1072.,421.],[-986.,447.],[-927.,435.],
	 [-882.,431.],[-824.,444.],[-759.,450.],[-707.,437.],[-639.,444.],
	 [-575.,421.],[-516.,423.],[-467.,403.],[-441.,358.],[-466.,314.],
	 [-518.,290.],[-553.,298.]],
	[[-592.,248.],[-592.,261.],[-589.,273.],[-590.,291.]],
	[[-1101.,339.],[-1089.,300.],[-1034.,274.],[-986.,265.],[-973.,248.]],
	[[-935.,289.],[-913.,313.],[-872.,330.],[-858.,351.],[-823.,367.],
	 [-778.,361.],[-735.,373.],[-703.,372.],[-667.,344.],[-630.,335.],[-590.,291.]],
	[[-776.,339.],[-776.,346.],[-778.,361.],[-785.,383.],[-775.,411.],[-759.,450.]],
	[[-1000.,289.],[-1029.,333.],[-1007.,368.],[-947.,381.],[-916.,398.],[-926.,435.]],
	[[-858.,351.],[-874.,382.],[-916.,398.]],
	[[-707.,437.],[-689.,406.],[-639.,389.],[-600.,367.],[-542.,364.],[-508.,396.],[-467.,403.]],
	[[-518.,290.],[-531.,328.],[-542.,364.]],
	[[-823.,282.],[-824.,313.],[-844.,338.],[-858.,351.]],
	[[-735.,373.],[-719.,344.],[-736.,323.],[-732.,301.]]]
const REST:=[
	[Vector2(-868.,289.2),.032,Vector2(-868.,311.)],
	[Vector2(-1008.,377.2),PI+.179,Vector2(-1003.,345.)],
	[Vector2(-797.,388.8),1.617,Vector2(-768.,382.)],
	[Vector2(-636.1,341.7),-.32,Vector2(-642.,367.)],
	[Vector2(-523.4,413.4),.12,Vector2(-517.,440.)]]
var lanes:Array[PackedVector2Array]=[]
var blocked:=Image.create(746,227,false,Image.FORMAT_R8)
var strip:=Image.create(746,227,false,Image.FORMAT_R8)
var under:=PackedByteArray()
var path_length:=.0
var cycle_length:=.0
var earth:ShaderMaterial
var trails:ShaderMaterial
var surface:=Surface.new()
var junctions:=PackedVector2Array()

func _rect(mask:Image,r:Rect2)->void:
	var from:=Vector2i((r.position-SITE.position).floor()).max(Vector2i.ZERO)
	var to:=Vector2i((r.end-SITE.position).ceil()).min(Vector2i(SITE.size))
	if from.x<to.x and from.y<to.y:mask.fill_rect(Rect2i(from,to-from),Color.WHITE)

func _reserve(q:Vector2,r:float,margin:float)->void:
	_rect(blocked,Rect2(q-Vector2.ONE*(r+margin),Vector2.ONE*(r+margin)*2.))
	_rect(strip,Rect2(q-Vector2.ONE*r,Vector2.ONE*r*2.))

func clear(q:Vector2,canopy:=true)->bool:
	if not SITE.has_point(q):return false
	var at:=Vector2i(q-SITE.position)
	return (blocked if canopy else strip).get_pixelv(at).r<.5

func _spline(keys:Array,loop:bool)->PackedVector2Array:
	var control:=PackedVector2Array()
	for item in keys:control.append(Vector2(item[0],item[1]))
	var line:=PackedVector2Array()
	var n:=control.size()
	for j in (n if loop else n-1):
		var a:=control[j]
		var b:=control[(j+1)%n]
		var before:=control[(j+n-1)%n] if loop or j>0 else a*2.-b
		var after:=control[(j+2)%n] if loop or j<n-2 else b*2.-a
		var count:=ceili(a.distance_to(b)/1.09)
		for i in count:line.append(a.cubic_interpolate(b,before,after,i/float(count)))
	line.append(control[0] if loop else control[-1])
	return line

func prepare(h)->void:
	under.resize(746*227)
	for group:String in ["paths","buildings"]:
		for row in h.world.map_data.get(group,[]):
			var area:Rect2=row.rect
			if SITE.grow(6.).intersects(area):_rect(blocked,area.grow(3.213))
	_rect(blocked,Rect2(-965.,249.,366.,24.6))
	_rect(blocked,Rect2(-607.,247.,7.,25.5))
	_rect(blocked,Rect2(-965.,247.,8.,25.5))
	_rect(blocked,HALL.grow(4.87))
	_rect(blocked,ENTRY.grow(4.67))
	_rect(strip,HALL.grow(.523))
	_rect(strip,ENTRY.grow(.173))
	for slot in REST:_reserve(slot[0],2.01,1.51)
	for i in ROUTES.size():
		var line:=_spline(ROUTES[i],i==0)
		lanes.append(line)
		if i>0:
			junctions.append(line[0])
			junctions.append(line[-1])
		var radius:=2.16 if i<3 else 1.26
		if i==4:radius=1.632
		for p in line:_reserve(p,radius+.183,1.87 if i<3 else 1.47)
	for i in lanes.size():_lane(lanes[i],i)
	if h.world.map_data.has("cycleways"):
		h.world.map_data.south_paths=[]
		for i in lanes.size():
			var overview:=PackedVector2Array()
			var line:=lanes[i]
			for k in range(0,line.size(),5):overview.append(line[k])
			overview.append(line[-1])
			if i<3:h.world.map_data.cycleways.append(overview)
			else:h.world.map_data.south_paths.append(overview)
	_mask_grass(h)

func _mask_grass(h)->void:
	# Preserve the old grass and habitat exclusions outside this strip.
	# This one byte per metre image is also used for footfall material.
	var meadow=h.world.get_node_or_null("SouthernMeadow")
	if not meadow or not meadow.raster:return
	var first:=Vector2i(SITE.position-Vector2(-1810.,-2620.))
	var raster:Image=meadow.raster
	var pixels:=strip.get_data()
	for j in pixels.size():
		if pixels[j]>0:raster.set_pixelv(first+Vector2i(j%746,j/746),Color.WHITE)
	if meadow.get_child_count()==0 or DisplayServer.get_name()=="headless":return
	var field:MultiMeshInstance3D=meadow.get_child(0)
	var mat:=field.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	if not mat:return
	var ban:=mat.get_shader_parameter("ban") as ImageTexture
	if not ban:return
	var image:=ban.get_image()
	if image and image.get_size()==raster.get_size():
		image.blit_rect(raster,Rect2i(first,Vector2i(SITE.size)),first)
		ban.update(image)

func _lane(line:PackedVector2Array,index:int)->void:
	var start:=surface.positions.size()
	var station:=.0
	var r:=2.16 if index<3 else (1.632 if index==4 else 1.26)
	var last:=line.size()-1
	var cross:=[-1.274,-1.023,-.875,.0,.875,1.023,1.274]
	for i in line.size():
		var p:=line[i]
		if i>0:station+=p.distance_to(line[i-1])
		var pre:=line[i-1] if i>0 else (line[-2] if index==0 else p)
		var next:=line[i+1] if i<last else (line[1] if index==0 else p)
		var section:=(next-pre).normalized().orthogonal()
		var junction:=.0
		for mark in junctions:
			junction=maxf(junction,1.-smoothstep(1.13,4.93,p.distance_to(mark)))
		for u:float in cross:
			var d:=r*u
			var q:=p+section*d
			var y:=.056-.009*absf(u)-.031*smoothstep(.913,1.31,absf(u))
			y+=.0026*(10-index)
			if q.y<248.:q.y=248.
			surface.vertex(Vector3(q.x,y,q.y),U,Vector2(d,station),Color(r*.25,1. if index<3 else .0,junction,1.))
	surface.stitch(start,line.size(),cross.size())
	path_length+=station
	if index==0:cycle_length=station

func shade(q:Vector2,r:float,amount:float)->void:
	var pos:=q-SITE.position
	var radius:=ceili(r)
	for y in range(maxi(0,floori(pos.y)-radius),mini(227,floori(pos.y)+radius+1)):
		for x in range(maxi(0,floori(pos.x)-radius),mini(746,floori(pos.x)+radius+1)):
			var dd:=Vector2(x+.5,y+.5).distance_squared_to(pos)
			if dd>=r*r:continue
			var val:=roundi(amount*(1.-smoothstep(.027,1.,dd/(r*r)))*255.)
			var k:=y*746+x
			under[k]=mini(255,under[k]+val)

func emit(parent:Node3D,h,layers)->void:
	var im:=Image.create_from_data(746,227,false,Image.FORMAT_R8,under)
	im.generate_mipmaps()
	var contact:=ImageTexture.create_from_image(im)
	earth=ShaderMaterial.new()
	earth.shader=preload("res://scripts/summer_outskirts_ground.gdshader")
	var n:ShaderMaterial=h.world.north.material
	var m:ShaderMaterial=h.world.north.meadow
	for key:String in ["grass","soil","scuff","litter","rock","road","bumps"]:
		earth.set_shader_parameter(key,n.get_shader_parameter(key))
	earth.set_shader_parameter("turf",m.get_shader_parameter("turf"))
	earth.set_shader_parameter("cloud",layers.noise)
	earth.set_shader_parameter("contact",contact)
	trails=earth.duplicate() as ShaderMaterial
	trails.set_shader_parameter("path",true)
	layers.weather.append(earth)
	layers.weather.append(trails)
	var bed:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=SITE.size
	plane.subdivide_width=16
	plane.subdivide_depth=7
	plane.material=earth
	bed.position=Vector3(SITE.get_center().x,.012,SITE.get_center().y)
	bed.mesh=plane
	bed.name="ForestFloor"
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(bed)
	var track:=MeshInstance3D.new()
	track.name="SouthGreenway"
	track.mesh=surface.finish(trails)
	track.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(track)
	surface=null
