extends Node3D
## City step-through electric scooter. Bike faces -Z. All dimensions in metres.
## The shell is lofted from superellipses. Wheels and steering are separate so
## the tyres roll to match distance actually travelled after collision response.
const RIDER=preload("res://shaders/ebike_rider.gdshader")
const R=.227
const FRONT=Vector3(0,R,-.558)
const REAR=Vector3(0,R,.556)
const PIVOT=Vector3(0,0,-.429)
const HEADSET=Vector3(0,1.141,-.373)
const PAIR=[-1.,1.]
const RUBBER="rubber"
var _materials:Dictionary={}
var _font:Font
var steering:=Node3D.new()
var front:MeshInstance3D
var rear:MeshInstance3D
var pilot:=Node3D.new()
var _rider_mat:ShaderMaterial
var _display:Label3D
var _gear:Label3D
var _brake:StandardMaterial3D
var lamp:=SpotLight3D.new()
var _last_speed:=-1
var _last_gear:=""
var _world:CampusWorld
var _tail_pool:=SpotLight3D.new()
var _cockpit:=Node3D.new()
var _speed_arc:=MultiMesh.new()
var _trip:Label3D
var _trip_metres:=0.
var _last_trip:=0
var _squeeze:=0.
var _braking:=false
var _brake_strip:MeshInstance3D
var _levers:Array[Node3D]=[]
var _finger_pairs:Array[Node3D]=[]
var _brake_icon:MeshInstance3D
var _beam_icon:MeshInstance3D
var _light_mode:=-1
var _night_pool:=false
var _pilot_tilt:=0.
const SEAT_HINGE:=Vector3(0.,.82,.185)

var _last_wheel:=0.
var _last_steer:=0.
var _bike_roll:=0.
var _liner:Node3D
var _gloves:Node3D
var _helmet:Node3D
var parked:=false
var muted:=false:
	set(v):
		muted=v
		if muted:silence()
var _motor:=AudioStreamPlayer.new()
var _wind:=AudioStreamPlayer.new()
var _rolling:=false
var _parking_stand:MeshInstance3D

func setup(materials:Mats)->void:
	name="ElectricMoped"
	visible=false
	_font=materials.get_font("sans_bold")
	_paint()
	steering.name="Fork"
	steering.position=PIVOT
	add_child(steering)
	front=_wheel(true)
	rear=_wheel(false)
	_body()
	_forks()
	_controls()
	_rider()
	_init_lights()
	_contact()
	_switch_off()
	pilot.visible=false
	_gloves.visible=false
	lamp.visible=false
	_display.text="00"
	_setup_sound()

func _mat(key:String,hex:String,rough:float,metallic:=0.,glow:=0.)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=rough
	m.metallic=metallic
	m.metallic_specular=.45
	if glow>0.:
		m.emission_enabled=true
		m.emission=Color(hex)
		m.emission_energy_multiplier=glow
	_materials[key]=m
	return m

func _paint()->void:
	var paint:=_mat("shell","acc7bc",.21,.24)
	paint.clearcoat_enabled=true
	paint.clearcoat=.78
	paint.clearcoat_roughness=.118
	_mat("rim","596669",.29,.69)
	_mat("alloy","c0c7c4",.255,.84)
	_mat("chrome","f2f5f3",.102,.96)
	_mat("dark","191f22",.53,.09)
	_mat("metal","283034",.331,.63)
	_mat("inset","111519",.35,.10)
	_mat("rubber","212124",.87)
	_mat("tread","2e3335",.72)
	_mat("saddle","382b23",.60)
	_mat("seam","9d7a56",.57)
	_mat("accent","d4853c",.325,.52)
	_mat("mirror","c5d6dc",.117,.95)
	_mat("seal","141619",.82)
	_mat("screen","060d11",.415,.22).metallic_specular=.25
	_mat("button","ac351c",.33,.13)
	_mat("stop","ff2811",.18,.08,4.9)
	_mat("stitch","6c8381",.74,.06)
	_mat("dial","96fede",.36,.15,1.17)
	_mat("lamp","fff4d5",.21,.22,2.32)
	_mat("led","d5f8ff",.18,.26,2.84)
	_mat("amber","ee880f",.29,.3)
	_brake=_mat("tail","f1200b",.171,.14,.85)
	_mat("tag","e7e9d2",.38,.09)
	_mat("visor","354345",.182,.63)
	_mat("helmet","e9e4d7",.187,.19)
	_mat("grip","23262a",.76)
	_mat("liner","31505c",.818)
	_mat("oilskin","986338",.86)
	_mat("canvas","af7949",.84)
	_mat("webbing","554937",.87)
	_mat("leather","4e3324",.61)
	_mat("reflect","e0d7ba",.396,.13,.16)
	_mat("bottle","48615e",.33,.28)
	_mat("glove","262a31",.71)
	_mat("glove_edge","414448",.65)

func _spow(n:float,k:float)->float:
	return signf(n)*pow(absf(n),k)

# Sweep a family of closed elliptical cross-sections. Ring rows are
# [plane coordinate, midpoint, half width, half height]. Plane Y for
# upright fairings, Z for horizontal sections, X for the seat cross rolls.
func _loft(g:Geo,m:String,rows:Array,power:=.66,vertical:=false,n:=32,sub:=2)->void:
	var cs:=PackedVector4Array()
	for r in rows:
		cs.append(Vector4(r[0],r[1],r[2],r[3]))
	var rings:Array[PackedVector3Array]=[]
	for j in (cs.size()-1)*sub+1:
		var i:=mini(floori(float(j)/sub),cs.size()-2)
		var t:=float(j)/sub-i
		var a:=cs[i]
		var b:=cs[i+1]
		var d1:=(b-cs[maxi(0,i-1)])*.5
		var d2:=(cs[mini(i+2,cs.size()-1)]-a)*.5
		var q:=a*(1.-3.*t*t+2.*t*t*t)+b*(3.*t*t-2.*t*t*t)+d1*(t-2.*t*t+t*t*t)+d2*(t*t*t-t*t)
		var ring:=PackedVector3Array()
		for k in n:
			var ang:=float(k)*TAU/n
			var x:=maxf(.00001,q.z)*_spow(cos(ang),power)
			var h:=q.y+maxf(.00001,q.w)*_spow(sin(ang),power)
			ring.append(Vector3(x,q.x,h) if vertical else Vector3(x,h,q.x))
		rings.append(ring)
	_grid(g,m,rings,not vertical,true)

func _grid(g:Geo,m:String,rings:Array[PackedVector3Array],flip:bool,caps:bool)->void:
	var n:int=rings[0].size()
	var end:=rings.size()-1
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	for j in rings.size():
		var ring:=rings[j]
		for i in n:
			var across:=ring[(i+1)%n]-ring[(i+n-1)%n]
			var along:=rings[mini(j+1,end)][i]-rings[maxi(j-1,0)][i]
			var normal:=across.cross(along).normalized()
			if normal.length_squared()<.2:normal=Vector3.UP
			verts.append(ring[i])
			normals.append(normal if flip else -normal)
			uv.append(Vector2(float(i)/n,float(j)/end))
			if j==end:continue
			var a:=n*j+i
			var b:=n*j+(i+1)%n
			if flip:idx.append_array(PackedInt32Array([a,a+n,b,b,a+n,b+n]))
			else:idx.append_array(PackedInt32Array([a,b,a+n,b,b+n,a+n]))
	if caps:
		for i in range(1,n-1):
			if flip:
				idx.append_array(PackedInt32Array([0,i,i+1,n*end,n*end+i+1,n*end+i]))
			else:
				idx.append_array(PackedInt32Array([0,i+1,i,n*end,n*end+i,n*end+i+1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	g.append_mesh(m,mesh)

func _badge(g:Geo,mat:String,p:Vector3,size:Vector3,power:=.42)->void:
	g.push_tr(p)
	var d:=size.z*.5
	var x:=size.x*.5
	var y:=size.y*.5
	var fillet:=minf(minf(y,x)*.25,d*.68)
	_loft(g,mat,[[-d,0,x-fillet,y-fillet],[-d+fillet,0,x,y],[d-fillet,0,x,y],[d,0,x-fillet,y-fillet]],power,false,28,2)
	g.pop()

# Parallel-transport a single continuous tube along each cable or curved seam.
# Joining cylinders with spheres left bead-shaped seams and hidden triangles.
func _rod(g:Geo,m:String,points:Array,radius:float,segments:=10)->void:
	var rings:Array[PackedVector3Array]=[]
	var path:=PackedVector3Array([points[0]])
	for j in range(1,points.size()-1):
		var p:Vector3=points[j]
		var before:Vector3=p-points[j-1]
		var after:Vector3=points[j+1]-p
		var incoming:=before.normalized()
		var outgoing:=after.normalized()
		var bevel:=minf(1.32*radius,minf(before.length(),after.length())*.33)
		if incoming.dot(outgoing)<.81 and bevel>radius*.31:
			path.append(p-incoming*bevel)
			path.append(p+(outgoing-incoming)*bevel*.25)
			path.append(p+outgoing*bevel)
		else:path.append(p)
	path.append(points[-1])
	var tangent:=(path[1]-path[0]).normalized()
	var lateral:=tangent.cross(Vector3.UP if absf(tangent.y)<.92 else Vector3.RIGHT).normalized()
	for i in path.size():
		var forward:=(path[mini(i+1,path.size()-1)]-path[i]).normalized()
		var incoming:=(path[i]-path[maxi(0,i-1)]).normalized()
		tangent=(incoming+forward).normalized()
		lateral=(lateral-tangent*lateral.dot(tangent)).normalized()
		var up:=tangent.cross(lateral)
		var ring:=PackedVector3Array()
		for j in segments:
			var a:=j*TAU/segments
			ring.append(path[i]+(lateral*cos(a)+up*sin(a))*radius)
		rings.append(ring)
	_grid(g,m,rings,true,true)

func _line(g:Geo,m:String,knots:Array,radius:float,steps:=5)->void:
	var pts:Array=[knots[0]]
	for i in range(1,knots.size()):
		var a:Vector3=knots[i-1]
		var b:Vector3=knots[i]
		for j in range(1,steps+1):
			pts.append(a.cubic_interpolate(b,knots[maxi(0,i-2)],knots[mini(knots.size()-1,i+1)],float(j)/steps))
	_rod(g,m,pts,radius,7)

func _label(parent:Node3D,txt:String,p:Vector3,rot:Vector3,h:float,color:String,lit:=false)->Label3D:
	var l:=Label3D.new()
	l.text=txt
	l.font=_font
	l.font_size=80
	l.pixel_size=h/67.
	l.outline_size=0
	l.double_sided=false
	l.shaded=not lit
	l.modulate=Color(color)
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position=p
	l.rotation=rot
	parent.add_child(l)
	return l

func _wheel(fwd:bool)->MeshInstance3D:
	var g:=Geo.new(_materials)
	var hub_axis:=Basis(Vector3.BACK,PI*.5)
	g.torus(RUBBER,.182,.045,Vector3.ZERO,hub_axis,60,16)
	g.torus("rim",.143,.015,Vector3.ZERO,hub_axis,48,10)
	g.cyl_between("metal",Vector3(-.048,0,0),Vector3(.048,0,0),.041 if fwd else .109,32)
	if not fwd:
		g.cyl_between("rim",Vector3(-.053,0,0),Vector3(.053,0,0),.081,36)
		g.cyl_between("dark",Vector3(-.056,0,0),Vector3(.056,0,0),.058,28)
	for side:float in PAIR:
		for r:float in [.167,.195]:
			g.torus("tread",r,.0019,Vector3(side*.042,0,0),hub_axis,54,6)
		g.torus("alloy",.141,.0046,Vector3(side*.029,0,0),hub_axis,48,7)
		g.torus("metal",.141,.011,Vector3(side*.019,0,0),hub_axis,48,8)
		for j in 42:
			g.push_tr(Vector3.ZERO,0.,TAU*j/42.)
			g.cyl_between("tread",Vector3(side*.004,.226,.003),Vector3(side*.034,.208,.026),.0024,5)
			g.pop()
	for j in 6:
		g.push_tr(Vector3.ZERO,0.,TAU*j/6.)
		g.box("rim",Vector3(.036,.102,.017),Vector3(0,.088,.013),0,.146)
		g.box("metal",Vector3(.028,.064,.011),Vector3(0,.112,-.011),0,-.522)
		g.cyl_between("alloy",Vector3(-.057,.029,0),Vector3(.057,.029,0),.004,6)
		g.pop()
	if fwd:
		g.cyl_between("alloy",Vector3(.036,0,0),Vector3(.043,0,0),.094,48)
		g.cyl_between("rim",Vector3(.043,0,0),Vector3(.045,0,0),.067,32)
		for j in 24:
			g.push_tr(Vector3.ZERO,0.,TAU*j/24.)
			g.cyl_between("dark",Vector3(.042,.081,0),Vector3(.044,.081,0),.0036,7)
			g.pop()
	var wheel:=g.commit(steering if fwd else self,"FrontTyre" if fwd else "RearMotor")
	wheel.position=FRONT-PIVOT if fwd else REAR
	return wheel

func _fender(g:Geo,center:Vector3,a0:float,a1:float,width:float,m:String)->void:
	var rings:Array[PackedVector3Array]=[]
	for j in 25:
		var ang:=lerpf(a0,a1,j/24.)
		var v:=Vector3(0,cos(ang),sin(ang))
		var section:=PackedVector3Array()
		for k in 16:
			var t:=k*TAU/16.
			var x:=width*_spow(cos(t),.82)
			var z:=.267+.006*sin(t)-.035*x*x/(width*width)
			section.append(center+v*z+Vector3.RIGHT*x)
		rings.append(section)
	_grid(g,m,rings,true,true)

func _body()->void:
	var g:=Geo.new(_materials)
	# Underbone, underfloor battery, textured footboard and kickstand.
	_loft(g,"metal",[[-.409,.231,.077,.025],[-.335,.191,.145,.051],[-.216,.166,.165,.049],[.075,.166,.164,.047],[.29,.201,.148,.063],[.382,.26,.075,.028]],.42)
	_loft(g,"shell",[[-.372,.215,.126,.039],[-.294,.165,.173,.035],[-.24,.156,.176,.038],[.103,.164,.175,.04],[.275,.205,.167,.061],[.401,.289,.092,.04]],.46)
	_loft(g,RUBBER,[[-.331,.221,.137,.014],[-.26,.199,.173,.012],[.097,.199,.174,.011],[.155,.211,.149,.016]],.38)
	for j in 11:
		g.cyl_between("tread",Vector3(-.134,.211,-.248+j*.033),Vector3(.134,.211,-.248+j*.033),.0028,6)
	for side:float in PAIR:
		g.cyl_between("rim",Vector3(side*.165,.206,-.25),Vector3(side*.165,.21,.127),.006,8)
		g.cyl_between("metal",Vector3(side*.102,.18,.112),Vector3(side*.094,.232,.56),.032)
		g.cyl_between("rim",Vector3(side*.104,.239,.422),Vector3(side*.104,.228,.632),.017)
		g.cyl_between("alloy",Vector3(side*.104,.227,.556),Vector3(side*.128,.227,.556),.018,8)
		var a:=Vector3(side*.104,.24,.531)
		var b:=Vector3(side*.117,.542,.477)
		g.cyl_between("metal",a,b,.019)
		g.cyl_between("alloy",a,a.lerp(b,.55),.012)
		for j in 12:
			g.torus("rim",.027,.0044,a.lerp(b,.21+j*.052),Basis(Vector3.RIGHT,-.18),14,6)
		# Fold-out passenger footrests.
		g.cyl_between("alloy",Vector3(side*.152,.291,.193),Vector3(side*.21,.292,.19),.022,12)
		g.cyl_between("grip",Vector3(side*.21,.292,.19),Vector3(side*.218,.295,.292),.017,10)
	_fender(g,REAR,-1.13,1.32,.069,"dark")
	g.push_tr(Vector3(0,.355,.826),0.,.174)
	_badge(g,"inset",Vector3.ZERO,Vector3(.187,.134,.028))
	_badge(g,"tag",Vector3(0,.004,.016),Vector3(.168,.106,.006))
	_label(self,"北 京\nD 82756",Vector3(0,.357,.849),Vector3(.174,0,0),.022,"192625")
	g.pop()
	# Painted rear cowling and faux leather two-place seat.
	_loft(g,"inset",[[.024,.498,.068,.068],[.066,.399,.133,.216],[.163,.411,.167,.241],[.28,.452,.176,.231],[.389,.545,.171,.134],[.581,.591,.155,.094],[.734,.626,.121,.048],[.791,.634,.065,.018]],.645)
	_loft(g,"shell",[[.025,.557,.081,.036],[.067,.49,.14,.157],[.163,.466,.176,.199],[.268,.49,.187,.182],[.388,.557,.19,.123],[.551,.593,.18,.106],[.715,.635,.151,.081],[.805,.658,.077,.025]],.66)
	_loft(g,"seal",[[.017,.651,.061,.015],[.112,.643,.147,.039],[.252,.655,.179,.037],[.495,.675,.169,.036],[.72,.694,.126,.024],[.756,.697,.082,.009]],.52)
	_loft(g,"saddle",[[.011,.681,.072,.012],[.052,.678,.108,.045],[.172,.68,.152,.051],[.29,.681,.164,.05],[.425,.701,.172,.051],[.586,.724,.171,.059],[.706,.731,.144,.047],[.749,.727,.102,.024],[.766,.723,.064,.005]],.683)
	for s:float in PAIR:
		_line(g,"seam",[Vector3(.078*s,.697,.021),Vector3(.149*s,.705,.176),Vector3(.165*s,.708,.297),Vector3(.169*s,.735,.476),Vector3(.166*s,.754,.604),Vector3(.139*s,.755,.701),Vector3(.069*s,.734,.758)],.0022)
		_line(g,"alloy",[Vector3(.157*s,.642,.463),Vector3(.192*s,.685,.579),Vector3(.186*s,.736,.758),Vector3(.134*s,.75,.827),Vector3(0,.76,.846)],.0135)
		_line(g,"metal",[Vector3(.176*s,.457,.178),Vector3(.187*s,.488,.297),Vector3(.189*s,.537,.424),Vector3(.169*s,.582,.603),Vector3(.142*s,.617,.718)],.005)
		_label(self,"云 迹   03",Vector3(.193*s,.572,.368),Vector3(0,s*PI*.5,-s*.13),.020,"243f3c")
		_badge(g,"amber",Vector3(.131*s,.626,.769),Vector3(.054,.023,.026),.86)
	_badge(g,"seal",Vector3(0,.646,.785),Vector3(.276,.082,.065),.75)
	_badge(g,"tail",Vector3(0,.65,.806),Vector3(.248,.054,.043),.69)
	_badge(g,"inset",Vector3(0,.651,.827),Vector3(.216,.024,.004),.72)
	g.commit(self,"BatteryAndTail")
	g=Geo.new(_materials)
	# Separate stop LEDs in the recess of the continuous tail-light ring.
	for j in 17:
		g.box("stop",Vector3(.0091,.0105,.003),Vector3((j-8)*.0116,.65,.830))
	_brake_strip=g.commit(self,"BrakeArray",false)
	g=Geo.new(_materials)
	g.cyl_between("metal",Vector3(-.158,.185,.087),Vector3(-.29,-.004,.156),.011)
	g.box("metal",Vector3(.038,.012,.047),Vector3(-.29,.001,.156))
	_parking_stand=g.commit(self,"Kickstand")
	_parking_stand.visible=false


func _forks()->void:
	var g:=Geo.new(_materials)
	# Lower leg shield, split inner tray and bag hook.
	_loft(g,"dark",[[.144,-.232,.095,.026],[.217,-.271,.156,.068],[.329,-.299,.174,.05],[.514,-.363,.173,.052],[.665,-.376,.191,.061],[.781,-.36,.174,.066],[.861,-.348,.141,.064],[.897,-.366,.088,.033]],.67,true)
	_loft(g,"shell",[[.134,-.251,.091,.019],[.209,-.293,.164,.068],[.297,-.312,.172,.057],[.414,-.362,.179,.051],[.532,-.429,.197,.061],[.616,-.473,.21,.099],[.731,-.47,.216,.099],[.811,-.451,.209,.088],[.89,-.424,.156,.066],[.923,-.421,.1,.047]],.72,true)
	_loft(g,"inset",[[.612,-.313,.114,.006],[.647,-.312,.145,.032],[.746,-.291,.136,.041],[.758,-.293,.122,.027]],.46,true)
	_badge(g,"dark",Vector3(0,.763,-.281),Vector3(.237,.012,.058))
	_rod(g,"metal",[Vector3(0,.851,-.298),Vector3(0,.816,-.262),Vector3(0,.838,-.241)],.007)
	_badge(g,"rim",Vector3(0,.708,-.566),Vector3(.051,.068,.015),.79)
	_badge(g,"accent",Vector3(0,.708,-.576),Vector3(.035,.046,.009),.72)
	g.cyl("metal",.072,.08,.128,Vector3(0,.871,-.421),32)
	g.cyl("rim",.079,.079,.012,Vector3(0,.949,-.421),32)
	for s:float in PAIR:
		g.push_tr(Vector3(.163*s,.685,-.545),-s*.48,.16)
		_badge(g,"rim",Vector3.ZERO,Vector3(.039,.207,.027),.68)
		_badge(g,"led",Vector3(0,.009,-.014),Vector3(.015,.133,.009),.79)
		_badge(g,"amber",Vector3(0,-.068,-.014),Vector3(.017,.03,.011),.75)
		g.pop()
		_line(g,"rim",[Vector3(s*.166,.213,-.282),Vector3(s*.177,.359,-.334),Vector3(s*.2,.527,-.414),Vector3(s*.213,.75,-.441),Vector3(s*.186,.851,-.448),Vector3(s*.097,.923,-.426)],.0055)
	g.commit(self,"Monocoque")
	g=Geo.new(_materials)
	g.push_tr(-PIVOT)
	_fender(g,FRONT,-1.053,1.324,.075,"shell")
	for s:float in PAIR:
		var a:=FRONT+Vector3(.074*s,0,0)
		var b:=Vector3(.076*s,.597,-.46)
		g.cyl_between("rim",a,a.lerp(b,.571),.0295,14)
		g.cyl_between("alloy",a.lerp(b,.571),b,.018,14)
		g.cyl_between("metal",a.lerp(b,.536),a.lerp(b,.618),.031,16)
		g.cyl_between("alloy",a+Vector3.RIGHT*s*.026,a+Vector3.RIGHT*s*.04,.013,6)
	g.box("metal",Vector3(.147,.046,.035),Vector3(0,.566,-.468))
	g.push_tr(Vector3(.067,.28,-.49),0,.55)
	_badge(g,"accent",Vector3.ZERO,Vector3(.031,.081,.041),.76)
	g.pop()
	g.pop()
	g.commit(steering,"ForkAndCalliper")

func _controls()->void:
	var g:=Geo.new(_materials)
	g.push_tr(-PIVOT)
	_loft(g,"shell",[[.954,-.424,.089,.066],[.975,-.448,.133,.114],[1.013,-.448,.152,.129],[1.079,-.45,.149,.123],[1.116,-.45,.118,.091],[1.131,-.442,.077,.055]],.712,true)
	g.push_tr(Vector3(0,1.047,-.558),0,-.125)
	for part in [["metal",.096,.001,.048],["chrome",.09,-.022,.023],["inset",.085,-.029,.025],["led",.079,-.031,.018],["dark",.068,-.034,.017],["chrome",.049,-.037,.014],["lamp",.041,-.041,.012]]:
		var r:float=part[1]
		var z:float=part[2]
		var d:float=part[3]
		g.cyl_between(part[0],Vector3(0,0,z+d*.5),Vector3(0,0,z-d*.5),r,40)
	g.blob("led",Vector3(0,0,-.048),Vector3(.033,.03,.009),24,12)
	g.pop()
	# Forward swept alloy handlebar. Angled grip axes mirror a slight wrist bend.
	for s:float in PAIR:
		var wrist:=Vector3(s*.292,1.044,-.328)
		_line(g,"chrome",[Vector3(.105*s,1.042,-.439),Vector3(.149*s,1.058,-.399),Vector3(.206*s,1.048,-.348),wrist],.013)
		_line(g,"rubber",[Vector3(.167*s,1.018,-.402),Vector3(.187*s,.974,-.395),Vector3(.124*s,.878,-.355),Vector3(.063*s,.864,-.36)],.004)
		g.push_tr(wrist,-s*.168,0.,s*-.045)
		g.cyl_between("seal",Vector3(-.066,0,0),Vector3(.067,0,0),.019,20)
		for i in 24:
			g.torus("grip",.019,.00135,Vector3(-.055+i*.0049,0,0),Basis(Vector3.BACK,PI*.5),16,5)
		g.cyl_between("metal",Vector3(.061*s,0,0),Vector3(.083*s,0,0),.021,18)
		g.cyl_between("alloy",Vector3(.07*s,0,0),Vector3(.075*s,0,0),.022,18)
		g.cyl_between("grip",Vector3(-.06*s,0,0),Vector3(-.066*s,0,0),.028,24)
		_badge(g,"dark",Vector3(-.091*s,0,0),Vector3(.052,.092,.069),.624)
		_badge(g,"metal",Vector3(-.091*s,0,.035),Vector3(.045,.074,.012),.55)
		for i in 3:
			_badge(g,("button" if s>0. else "amber") if i==0 else "grip",Vector3(-.09*s,.022-i*.021,.042),Vector3(.032,.014,.007),.623)
			if i==1:_badge(g,"alloy",Vector3(-.09*s,.002,.046),Vector3(.014,.002,.0014))
		_badge(g,"inset",Vector3(-.096*s,-.001,-.042),Vector3(.069,.05,.032),.653)
		var hinge:=Vector3(-.088*s,.004,-.049)
		g.cyl("alloy",.008,.008,.031,hinge+Vector3.UP*.007,8)
		var lever:=Geo.new(_materials)
		_rod(lever,"rim",[Vector3.ZERO,Vector3(.035*s,-.001,-.027),Vector3(.071*s,0.,-.031),Vector3(.152*s,.001,-.017)],.0067)
		lever.sphere("rim",.0104,Vector3(.154*s,.001,-.016),1.,14,6)
		var axle:=Node3D.new()
		axle.name="LeftLever" if s<0. else "RightLever"
		steering.add_child(axle)
		var grip_basis:=Basis.from_euler(Vector3(0.,-s*.168,-s*.045))
		axle.transform=Transform3D(grip_basis,wrist-PIVOT+grip_basis*hinge)
		_levers.append(lever.commit(axle,"Blade"))
		g.pop()
		# Stem, threaded locknut and softly rounded mirror shell.
		g.cyl("metal",.011,.017,.055,Vector3(s*.178,1.047,-.39),12)
		g.cyl("alloy",.013,.013,.013,Vector3(s*.178,1.088,-.39),6)
		var center:=Vector3(s*.356,1.253,-.441)
		var attitude:=Basis.from_euler(Vector3(-.221,-s*.315,-s*.22))
		# Put the ball joint on the outside of the shell, behind the glass.
		var ball:=center+attitude*Vector3(-s*.024,-.017,-.031)
		var stalk:=center+attitude*Vector3(-s*.068,-.054,-.041)
		_line(g,"metal",[Vector3(s*.178,1.085,-.39),Vector3(s*.184,1.148,-.409),Vector3(s*.205,1.173,-.416),stalk,ball],.0071)
		g.sphere("rim",.015,ball,1.,12,8)
		g.push(Transform3D(attitude,center))
		_loft(g,"dark",[[-.038,0,.017,.011],[-.028,0,.057,.034],[-.012,0,.072,.048],[.003,0,.074,.051],[.007,0,.072,.049]],.862)
		_badge(g,"rubber",Vector3(0,0,.007),Vector3(.142,.095,.005),.86)
		_badge(g,"mirror",Vector3(0,0,.009),Vector3(.133,.086,.003),.86)
		g.pop()
	# Labels update only when the readouts change. The speed arc is a
	# single MultiMesh with a varying visible count, with no extra viewport.
	var rot:=Vector3(-.672,0.,0.)
	var basis:=Basis.from_euler(rot)
	g.push_tr(HEADSET,0,rot.x)
	_loft(g,"dark",[[-.048,.009,.079,.042],[-.011,.0,.137,.071],[.017,0,.134,.068],[.025,0,.128,.065]],.535)
	_badge(g,"rim",Vector3(0,0,.026),Vector3(.249,.125,.008),.535)
	_badge(g,"screen",Vector3(0,0,.03),Vector3(.244,.12,.006),.535)
	g.pop()
	g.pop()
	g.commit(steering,"Controls")
	_cockpit.name="InstrumentPanel"
	steering.add_child(_cockpit)
	_cockpit.transform=Transform3D(basis,HEADSET-PIVOT)
	_display=_label(_cockpit,"00",Vector3(0.,-.003,.035),Vector3.ZERO,.049,"e8fff8",true)
	_label(_cockpit,"km/h",Vector3(.068,-.016,.035),Vector3.ZERO,.011,"c2e5df",true)
	_gear=_label(_cockpit,"D",Vector3(-.073,.0,.035),Vector3.ZERO,.018,"98ffbd",true)
	_trip=_label(_cockpit,"TRIP   0.00  km",Vector3(0.,-.039,.035),Vector3.ZERO,.009,"abd5d4",true)
	# Bezel ticks remain dim below a single instanced, coloured speed ribbon.
	g=Geo.new(_materials)
	var lens:=StandardMaterial3D.new()
	lens.vertex_color_use_as_albedo=true
	lens.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var tick:=BoxMesh.new()
	tick.material=lens
	tick.size=Vector3(.0056,.004,.0008)
	_speed_arc.transform_format=MultiMesh.TRANSFORM_3D
	_speed_arc.use_colors=true
	_speed_arc.mesh=tick
	_speed_arc.instance_count=25
	for j in 25:
		var a:=lerpf(-1.012,1.012,j/24.)
		var stretch:=1.45 if j%4==0 else 1.
		var pos:=Vector3(.099*sin(a),-.014+.061*cos(a),.034)
		var rot_z:=-a*.56
		g.box("dark",Vector3(.0056,.004*stretch,.0009),pos,0.,0.,rot_z)
		var b:=Basis(Vector3.BACK,rot_z).scaled_local(Vector3(1.,stretch,1.))
		_speed_arc.set_instance_transform(j,Transform3D(b,pos+Vector3.BACK*.00085))
		_speed_arc.set_instance_color(j,Color("ffc04a") if j>=19 else Color("8df2dc"))
	g.commit(_cockpit,"Graduations",false)
	_speed_arc.visible_instance_count=0
	var led_band:=MultiMeshInstance3D.new()
	led_band.name="SpeedRibbon"
	led_band.multimesh=_speed_arc
	led_band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cockpit.add_child(led_band)
	# Headlamp and brake telltales, drawn in physical millimetres.
	g=Geo.new(_materials)
	g.push_tr(Vector3(-.071,-.021,.035))
	_rod(g,"dial",[Vector3(0.,.005,0.),Vector3(.006,.005,0.),Vector3(.009,.002,0.),Vector3(.009,-.002,0.),Vector3(.006,-.005,0.),Vector3(0.,-.005,0.),Vector3(0.,.005,0.)],.00094,6)
	for j in 3:
		g.cyl_between("dial",Vector3(-.003,.005-j*.004,0.),Vector3(-.010,.002-j*.004,0.),.00089,6)
	g.pop()
	_beam_icon=g.commit(_cockpit,"DippedBeamIndicator",false)
	g=Geo.new(_materials)
	g.push_tr(Vector3(.068,.005,.035))
	g.torus("stop",.007,.0009,Vector3.ZERO,Basis(Vector3.RIGHT,PI*.5),18,5)
	g.box("stop",Vector3(.0019,.0054,.001),Vector3.UP*.0016)
	g.box("stop",Vector3(.0019,.0017,.001),Vector3.DOWN*.0031)
	g.pop()
	_brake_icon=g.commit(_cockpit,"BrakeIndicator",false)

func _rider()->void:
	pilot.name="Rider"
	add_child(pilot)
	var source:PackedScene=load("res://assets/people/asian-man.glb")
	var temp:=source.instantiate()
	var person:MeshInstance3D=temp.find_children("*","MeshInstance3D",true,false)[0]
	var rider:=MeshInstance3D.new()
	rider.mesh=person.mesh
	var fabric:StandardMaterial3D=person.mesh.surface_get_material(0)
	_rider_mat=ShaderMaterial.new()
	_rider_mat.shader=RIDER
	_rider_mat.set_shader_parameter("fabric",fabric.albedo_texture)
	_rider_mat.set_shader_parameter("detail",fabric.normal_texture)
	rider.material_override=_rider_mat
	rider.extra_cull_margin=.91
	pilot.add_child(rider)
	temp.free()
	var g:=Geo.new(_materials)
	for s:float in PAIR:
		var wrist:=Vector3(.292*s,1.044,-.328)-PIVOT
		var grip:=Basis.from_euler(Vector3(0.,-s*.168,-s*.045))
		g.push(Transform3D(grip,wrist))
		# Heel, cuff, thumb and the two fingers wrapped around the throttle.
		_loft(g,"glove",[[-.023,.022,.033,.012],[-.007,.021,.048,.022],[.011,.017,.051,.029],[.039,.013,.048,.033],[.062,.009,.039,.028],[.08,.008,.032,.022]],.78,false,18)
		_loft(g,"glove_edge",[[.049,.009,.041,.029],[.052,.008,.044,.031],[.069,.008,.041,.030],[.073,.008,.038,.027]],.74,false,16)
		g.blob("glove",Vector3(-.038*s,.002,.017),Vector3(.017,.021,.036),14,8)
		g.blob("glove",Vector3(-.036*s,-.014,-.001),Vector3(.014,.013,.026),12,6)
		for j in 4:
			var x:=s*(j-1.5)*.0216
			var outer:=maxf(0.,absf(x)-.011)
			# Raised protective pads on the knuckles.
			g.blob("glove_edge",Vector3(x,.039-outer*.26,.002),Vector3(.0107,.010,.018),14,7)
			g.blob("glove",Vector3(x,.045-outer*.26,.001),Vector3(.009,.005,.011),12,6)
			if j<3:
				g.cyl_between("stitch",Vector3(x,.047,.017),Vector3(x+s*.013,.047,.018),.00094,6)
			if j<2:continue
			var reach:=1. if j==2 else .841
			_rod(g,"glove",[Vector3(x,.026,.003),Vector3(x,.023,-.022*reach),Vector3(x,.002,-.033*reach),Vector3(x,-.017*reach,-.024*reach)],.011,9)
			g.blob("glove",Vector3(x,-.017*reach,-.020*reach),Vector3(.011,.010,.013),10,6)
		# Reflective piping follows the wrist, avoiding a flat oval palm.
		_rod(g,"stitch",[Vector3(-s*.032,.034,.047),Vector3(-s*.008,.043,.045),Vector3(s*.023,.041,.04),Vector3(s*.037,.032,.035)],.0015,7)
		g.pop()
		# Index and middle fingers rest on the lever. Their reach shortens
		# around the first joint as the lever moves toward the handlebar.
		var pair:=Geo.new(_materials)
		for j in 2:
			var x:=s*(j-.5)*.0216
			var end:=-.084-j*.002
			_rod(pair,"glove",[Vector3(x,.0,.0),Vector3(x,-.0005,-.035),Vector3(x,-.009,end+.009),Vector3(x,-.025,end),Vector3(x,-.038,end+.003)],.0109,10)
			pair.sphere("glove",.0108,Vector3(x,-.038,end+.003),1.,10,6)
			pair.blob("glove_edge",Vector3(x,.005,-.025),Vector3(.0098,.007,.019),12,6)
			pair.cyl_between("stitch",Vector3(x-.007,.006,end+.026),Vector3(x+.007,.006,end+.026),.00085,6)
		var base:=Node3D.new()
		base.name="LeftHand" if s<0. else "RightHand"
		base.transform=Transform3D(grip,wrist+grip*Vector3(-.0216*s,.032,-.010))
		steering.add_child(base)
		_finger_pairs.append(pair.commit(base,"BrakeFingers"))
	_gloves=g.commit(steering,"Gauntlets")
	g=Geo.new(_materials)
	# Jacket lining closes the open armpits where the original arms met the body.
	_loft(g,"liner",[[.765,.26,.127,.078],[.805,.246,.155,.124],[.954,.22,.154,.131],[1.099,.193,.16,.125],[1.192,.174,.179,.128],[1.282,.167,.156,.112],[1.333,.16,.109,.078]],.675,true)
	_pack(g)
	_liner=g.commit(pilot,"Lining")
	g=Geo.new(_materials)
	# Open face helmet with padded lining, chin strap and smoked visor.
	g.push_tr(Vector3(0,1.585,.171),0.,.04)
	g.blob("inset",Vector3(0,.02,.03),Vector3(.104,.108,.113),32,15)
	_loft(g,"helmet",[[-.068,.041,.093,.092],[-.046,.026,.128,.113],[.013,.007,.137,.149],[.054,.013,.132,.139],[.104,.02,.106,.112],[.134,.021,.062,.066],[.143,.024,.018,.017]],.896,true,40,3)
	g.blob("visor",Vector3(0,-.026,-.096),Vector3(.131,.061,.077),32,16)
	_line(g,"seal",[Vector3(-.122,-.005,-.069),Vector3(-.092,-.029,-.132),Vector3(0,-.041,-.166),Vector3(.092,-.029,-.132),Vector3(.122,-.005,-.069)],.005)
	for s:float in PAIR:
		g.cyl_between("rim",Vector3(.121*s,.003,.009),Vector3(.136*s,.003,.009),.024,24)
		g.cyl_between("chrome",Vector3(.136*s,.003,.009),Vector3(.14*s,.003,.009),.011,18)
		_line(g,"seal",[Vector3(s*.104,-.025,-.012),Vector3(s*.082,-.115,-.022),Vector3(0,-.145,-.028)],.011)
	_line(g,"seal",[Vector3(-.127,-.036,.048),Vector3(-.094,-.042,.113),Vector3(0,-.046,.142),Vector3(.094,-.042,.113),Vector3(.127,-.036,.048)],.006)
	for s:float in PAIR:
		_line(g,"metal",[Vector3(s*.035,.105,-.079),Vector3(s*.044,.145,.014),Vector3(s*.049,.104,.123),Vector3(s*.053,.079,.141)],.004)
		_line(g,"reflect",[Vector3(s*.028,-.015,.153),Vector3(s*.076,-.01,.133),Vector3(s*.112,-.004,.095)],.005)
	_badge(g,"metal",Vector3(0,.026,.159),Vector3(.083,.029,.008),.73)
	g.pop()
	_helmet=g.commit(pilot,"Helmet")

func _pack(g:Geo)->void:
	# Shoulder straps run over the pilot's coat and meet the side seams.
	for a:float in PAIR:
		_line(g,"webbing",[Vector3(a*.143,1.019,.347),Vector3(a*.167,1.065,.215),Vector3(a*.152,1.127,.09),Vector3(a*.132,1.279,.08),Vector3(a*.106,1.366,.156),Vector3(a*.096,1.317,.302)],.017,4)
	g.push_tr(Vector3(0,1.103,.378),.008,-.16,.018)
	_loft(g,"oilskin",[[-.196,-.001,.101,.055],[-.177,0,.14,.088],[-.039,.001,.147,.094],[.108,-.002,.138,.087],[.164,-.009,.12,.069],[.187,-.012,.081,.046],[.19,-.017,.045,.029]],.565,true,24)
	_loft(g,"leather",[[-.201,-.001,.1,.054],[-.19,0,.133,.08],[-.164,0,.145,.092],[-.147,0,.145,.093]],.585,true,24)
	_loft(g,"canvas",[[-.146,.079,.099,.035],[-.125,.086,.123,.044],[-.028,.084,.123,.045],[-.01,.08,.114,.032]],.54,true,22)
	_line(g,"webbing",[Vector3(-.12,-.029,.075),Vector3(-.089,-.035,.123),Vector3(.047,-.035,.13),Vector3(.109,-.029,.115),Vector3(.12,-.025,.075)],.0034)
	_line(g,"seam",[Vector3(-.107,-.129,.104),Vector3(-.08,-.136,.122),Vector3(.07,-.136,.123),Vector3(.107,-.129,.104)],.0017)
	_badge(g,"leather",Vector3(.074,-.055,.131),Vector3(.012,.04,.005))
	g.blob("alloy",Vector3(.074,-.035,.134),Vector3(.008,.006,.005),10,6)
	_line(g,"leather",[Vector3(-.047,.164,-.033),Vector3(-.037,.205,-.034),Vector3(.033,.21,-.03),Vector3(.047,.16,-.035)],.009)
	# A rolled flap, contrast stitching and two brass press studs.
	_loft(g,"canvas",[[.049,.062,.083,.044],[.062,.059,.127,.055],[.131,.018,.144,.088],[.169,-.006,.126,.086],[.196,-.012,.081,.046]],.654,true,24)
	for a:float in PAIR:
		_line(g,"webbing",[Vector3(a*.136,-.14,.018),Vector3(a*.146,.019,.024),Vector3(a*.132,.128,.021),Vector3(a*.084,.189,.017),Vector3(a*.07,.185,.055),Vector3(a*.068,.14,.101),Vector3(a*.068,.057,.11),Vector3(a*.067,.024,.099)],.011)
		g.blob("accent",Vector3(a*.069,.054,.119),Vector3(.009,.009,.003),12,6)
		g.box("reflect",Vector3(.06,.011,.003),Vector3(a*.054,-.106,.131))
		_line(g,"seam",[Vector3(a*.126,.069,.094),Vector3(a*.091,.055,.108),Vector3(a*.034,.053,.11),Vector3(0,.053,.11)],.0016,3)
	# Thermos in the left elastic side pocket.
	g.cyl("bottle",.033,.033,.156,Vector3(-.153,-.115,0.),18)
	g.cyl("alloy",.028,.032,.012,Vector3(-.153,.041,0.),18)
	g.cyl("dark",.028,.028,.018,Vector3(-.153,.053,0.),18)
	g.cyl("webbing",.041,.037,.103,Vector3(-.153,-.137,0.),16)
	g.cyl("leather",.042,.042,.011,Vector3(-.153,-.038,0.),16)
	g.pop()

func _contact()->void:
	# Orthographic contact shade follows uneven tarmac and stone paving.
	var tex:=Image.create(96,192,false,Image.FORMAT_RGBA8)
	for y in 192:
		var z:=(float(y)/191.-.5)*2.34
		for x in 96:
			var u:=(float(x)/95.-.5)*1.43
			var wheel:=absf(z)-.558
			var body:=.59*exp(-u*u*11.1-z*z*2.66)
			var tire:=.88*exp(-u*u*127.-wheel*wheel*33.)
			tex.set_pixel(x,y,Color(.042,.037,.032,minf(.93,body+tire)))
	tex.generate_mipmaps()
	var decal:=Decal.new()
	decal.name="WheelContact"
	decal.texture_albedo=ImageTexture.create_from_image(tex)
	decal.size=Vector3(1.43,.48,2.34)
	decal.position=Vector3(0.,-.084,0.)
	decal.normal_fade=.55
	add_child(decal)

func _init_lights()->void:
	# The lens belongs to the fork, not the chassis. Its vertical aim follows
	# the bike on slopes. No projector, reflection viewport or extra shadow map.
	lamp.name="LowBeam"
	lamp.position=Vector3(0,1.039,-.622)-PIVOT
	lamp.rotation.x=-.166
	lamp.light_color=Color("fff3dd")
	lamp.light_energy=0.
	lamp.light_specular=.46
	lamp.spot_range=26.
	lamp.spot_angle=21.5
	lamp.spot_attenuation=1.12
	lamp.spot_angle_attenuation=2.1
	lamp.shadow_enabled=false
	steering.add_child(lamp)
	_tail_pool.name="RearGlow"
	_tail_pool.position=Vector3(0.,.648,.848)
	_tail_pool.rotation=Vector3(-.563,PI,0.)
	_tail_pool.light_color=Color("ff2713")
	_tail_pool.light_specular=.67
	_tail_pool.spot_angle=43.
	_tail_pool.spot_range=2.67
	_tail_pool.spot_attenuation=.91
	_tail_pool.spot_angle_attenuation=1.16
	_tail_pool.shadow_enabled=false
	add_child(_tail_pool)

func _switch_off()->void:
	_cockpit.visible=false
	_tail_pool.visible=false
	lamp.visible=false
	_brake_strip.visible=false
	_beam_icon.visible=false
	_brake_icon.visible=false
	_brake.emission_energy_multiplier=0.
	_materials["lamp"].emission_energy_multiplier=0.
	_materials["led"].emission_energy_multiplier=0.
	_braking=false
	_light_mode=-1
	_set_pull(0.)

func _signals(braking:bool)->void:
	var phase:=0
	var weather:=0
	if is_instance_valid(_world):
		phase=_world.time_index
		weather=_world.weather
	var mode:=phase*8+weather
	if _light_mode==mode and braking==_braking:return
	if _light_mode!=mode:
		_light_mode=mode
		var rain:=weather==3
		var overcast:=weather>=2
		_night_pool=phase==2 or rain
		lamp.visible=phase!=0 or overcast
		lamp.light_energy=(21.8 if phase==2 else 10.7) if lamp.visible else 0.
		# In heavy rain widen and lower the near field for reduced sight lines.
		lamp.spot_angle=29.7 if rain else 27.5
		lamp.spot_range=20. if rain else 26.
		lamp.spot_attenuation=.72 if phase==2 else .82
		_materials["shell"].clearcoat_roughness=.071 if rain else .118
		_materials["saddle"].roughness=.365 if rain else .6
		_materials["tread"].roughness=.44 if overcast else .72
		_materials["lamp"].emission_energy_multiplier=3.91 if lamp.visible else .2
		_materials["led"].emission_energy_multiplier=1.85 if phase==2 else 2.28
		_beam_icon.visible=lamp.visible
	_braking=braking
	_brake.emission_energy_multiplier=4.7 if braking else .67
	_brake_strip.visible=braking
	_brake_icon.visible=braking
	_tail_pool.visible=_night_pool or (braking and lamp.visible)
	_tail_pool.light_energy=1.76 if braking else .22

func _set_pull(pull:float)->void:
	_squeeze=pull
	for i in 2:
		_levers[i].rotation.y=-PAIR[i]*.24*pull
		_finger_pairs[i].scale.z=1.-.174*pull
		_finger_pairs[i].rotation.x=-.063*pull

func mount(third:bool)->void:
	top_level=false
	transform=Transform3D.IDENTITY
	parked=false
	visible=true
	pilot.visible=true
	pilot.transform=Transform3D.IDENTITY
	_gloves.visible=true
	for fingers in _finger_pairs:fingers.visible=true
	_parking_stand.visible=false
	_bike_roll=0.
	_pilot_tilt=0.
	_last_steer=0.
	steering.rotation.y=0.
	_rider_mat.set_shader_parameter("turning",0.)
	_cockpit.visible=true
	_display.text="00"
	_last_speed=0
	_gear.text="D"
	_last_gear="D"
	_speed_arc.visible_instance_count=0
	_set_pull(0.)
	_world=null
	var owner_player:=get_parent()
	if owner_player and owner_player.get_parent():
		_world=owner_player.get_parent().get("world") as CampusWorld
	_signals(false)
	set_view_mode(third)

func set_view_mode(third:bool)->void:
	_rider_mat.set_shader_parameter("arms_only",not third)
	_helmet.visible=third
	_liner.visible=third

func park(p:Vector3,yaw:float)->void:
	silence()
	parked=true
	top_level=true
	global_position=p
	global_rotation=Vector3(0,yaw,.035)
	pilot.visible=false
	_gloves.visible=false
	for fingers in _finger_pairs:fingers.visible=false
	_parking_stand.visible=true
	steering.rotation.y=-.205
	_switch_off()
	visible=true

func stow()->void:
	silence()
	_switch_off()
	parked=false
	visible=false
	top_level=false
	transform=Transform3D.IDENTITY

func drive(dt:float,actual_distance:float,speed:float,steer:float,braking:bool,boost:bool,slope:float,seat_offset:float)->void:
	var amount:=1.-exp(-12.*dt)
	_last_wheel=wrapf(_last_wheel-actual_distance/R,-PI,PI)
	front.rotation.x=_last_wheel
	rear.rotation.x=_last_wheel
	_last_steer=lerpf(_last_steer,-steer*lerpf(.33,.065,smoothstep(1.,12.,absf(speed))),amount)
	steering.rotation.y=_last_steer
	_rider_mat.set_shader_parameter("turning",_last_steer)
	_bike_roll=lerpf(_bike_roll,-signf(speed)*steer*minf(.27,absf(speed)*.031),1.-exp(-6.5*dt))
	rotation=Vector3(lerpf(rotation.x,slope,amount),0.,_bike_roll)
	position.y=lerpf(position.y,seat_offset+absf(_bike_roll)*.009,amount)
	var readout:=roundi(absf(speed)*3.6)
	if readout!=_last_speed:
		_last_speed=readout
		_display.text="%02d"%readout
		_speed_arc.visible_instance_count=clampi(roundi(readout*25./60.),0,25)
	_trip_metres+=absf(actual_distance)
	var trip:=floori(_trip_metres*.1)
	if trip!=_last_trip:
		_last_trip=trip
		_trip.text="TRIP   %.2f  km"%(trip*.01)
	var gear:="R" if speed<-.06 else ("S" if boost else "D")
	if gear!=_last_gear:
		_last_gear=gear
		_gear.text=gear
	_signals(braking)
	var target:=1. if braking else 0.
	if target!=_squeeze:
		_set_pull(move_toward(_squeeze,target,dt*(9.6 if braking else 6.9)))
	var travel:=smoothstep(.4,12.,maxf(0.,speed))
	if lamp.visible:
		var dip:=.161-.073*travel+.029*_squeeze
		if lamp.spot_range<21.:dip+=.027
		lamp.rotation.x=lerpf(lamp.rotation.x,-dip,amount)
	# Modest movement about the saddle keeps the shoulders responsive
	# while the hands remain anchored to the fork. Purely cosmetic.
	_pilot_tilt=lerpf(_pilot_tilt,.114*_bike_roll,1.-exp(-5.2*dt))
	var pose:=Basis.from_euler(Vector3(-.022*_squeeze*travel,0.,_pilot_tilt))
	pilot.transform=Transform3D(pose,SEAT_HINGE-pose*SEAT_HINGE)


# Two short, phase-continuous mono loops. Pitch follows wheel rpm while
# airflow grows with road speed. No extra bus, callbacks or external files.
func _setup_sound()->void:
	var rate:=22050
	var tone:=PackedByteArray()
	var wind:=PackedByteArray()
	tone.resize(rate*2)
	wind.resize(rate*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=142701
	var low:=.0
	var high:=.0
	for i in rate:
		var a:=TAU*i/rate
		var phase:=137.*a+.39*sin(4.*a)+.09*sin(7.*a)
		var m:=.26*sin(phase)+.163*sin(phase*2.)+.12*sin(3.*phase)+.065*sin(6.*phase)+.022*sin(12.*phase)
		var sample:=rng.randf_range(-1.,1.)
		high=lerpf(high,sample,.182)
		low=lerpf(low,sample,.023)
		var edge:=smoothstep(0.,252.,minf(i,rate-1-i))
		var w:=(.62*low+1.31*(high-low)+.065*sample)*edge
		tone.encode_s16(2*i,roundi(m*29999.))
		wind.encode_s16(2*i,roundi(clampf(w,-1.,1.)*29999.))
	for player:AudioStreamPlayer in [_motor,_wind]:
		var sound:=AudioStreamWAV.new()
		sound.mix_rate=rate
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.data=tone if player==_motor else wind
		sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sound.loop_begin=0
		sound.loop_end=rate
		player.stream=sound
		player.volume_db=-80.
		add_child(player)

func silence()->void:
	if not _rolling:return
	_rolling=false
	_motor.stop()
	_wind.stop()
	_motor.volume_db=-80.
	_wind.volume_db=-80.

func update_sound(dt:float,v:float,under_power:bool)->void:
	if muted or v<.095:
		silence()
		return
	if not _rolling:
		_rolling=true
		_motor.play()
		_wind.play(.373)
	var r:=clampf(v/16.5,0.,1.)
	_motor.pitch_scale=.376+1.78*r
	_wind.pitch_scale=.66+.5*r
	var motor_gain:=(.033+.034*r)*smoothstep(0.,1.3,v)*(1. if under_power else .41)
	var air_gain:=.128*pow(r,1.48)
	var amount:=1.-exp(-dt*8.)
	_motor.volume_linear=maxf(.00001,lerpf(_motor.volume_linear,motor_gain,amount))
	_wind.volume_linear=maxf(.00001,lerpf(_wind.volume_linear,air_gain,amount))
