extends Node3D
## A cut-paper shadow play written for the Qi'an theatre, 《盐船靠岸》.
## Each moving pin is a physical pivot. The screen and scenery stay in place.
const SHADOW=preload("res://shaders/huiguan_shadow.gdshader")
const INK:=Color("241321")
const PLUM:=Color("5c1a23")
const SANG:=Color("b22e19")
const SAFFRON:=Color("df7622")
const JADE:=Color("285145")
const AMBER:=Color("ffd173")
const SKIN:=Color("9c421b")
const LOOP:=25.6

class Cut:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var mat:ShaderMaterial
	var layer:=0.
	func _init(material:ShaderMaterial,depth:float):
		mat=material
		layer=depth
	func poly(points:Array,color:Color,z:float=0.)->void:
		var p:=PackedVector2Array()
		for i:int in range(0,points.size(),2):
			p.append(Vector2(points[i],points[i+1]))
		var start:=vertices.size()
		var tris:=Geometry2D.triangulate_polygon(p)
		assert(not tris.is_empty(),"Invalid puppet contour "+str(points))
		for q:Vector2 in p:
			vertices.append(Vector3(q.x,q.y,layer+z))
			colors.append(color.srgb_to_linear())
		for id:int in tris:indices.append(start+id)
	func rect(x:float,y:float,w:float,h:float,color:Color,z:float=0.)->void:
		poly([x,y,x+w,y,x+w,y+h,x,y+h],color,z)
	func disk(x:float,y:float,rx:float,ry:float,color:Color,z:float=0.,n:int=18)->void:
		var s:=[]
		for j:int in n:
			var a:=TAU*j/n
			s.append(x+rx*cos(a))
			s.append(y+ry*sin(a))
		poly(s,color,z)
	func line(ax:float,ay:float,bx:float,by:float,w:float,color:Color,z:float=0.)->void:
		var normal:=Vector2(by-ay,ax-bx).normalized()*w*.5
		poly([ax+normal.x,ay+normal.y,bx+normal.x,by+normal.y,bx-normal.x,by-normal.y,ax-normal.x,ay-normal.y],color,z)
	func rosette(x:float,y:float,r:float,edge:Color,color:Color,z:float)->void:
		disk(x,y,r,r,edge,z,12)
		for i:int in 6:
			var a:=TAU*i/6.
			disk(x+r*cos(a)*.632,y+r*sin(a)*.632,r*.18,r*.18,color,z+.001,6)
		disk(x,y,r*.28,r*.28,color,z+.001,6)
	func part(parent:Node3D)->MeshInstance3D:
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=vertices
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_INDEX]=indices
		var geo:=ArrayMesh.new()
		geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var item:=MeshInstance3D.new()
		item.mesh=geo
		item.material_override=mat
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.layers=2
		item.visibility_range_end=56.
		parent.add_child(item)
		return item

var mat:=ShaderMaterial.new()
var boat:Node3D
var sweep:Node3D
var upper:Node3D
var loadbeam:Node3D
var trays:Array[Node3D]=[]
var thighs:Array[Node3D]=[]
var calves:Array[Node3D]=[]
var flock:Node3D
var wings:Array[Node3D]=[]
var clouds:Node3D
var time:=5.8
var asleep:=false
var check_clock:=0.

func build()->void:
	mat.shader=SHADOW
	mat.set_shader_parameter("center",global_position)
	_scenery()
	_boat()
	_porter()
	_place(time)

func _scenery()->void:
	var art:=Cut.new(mat,0.)
	art.rect(-5.02,-2.261,10.04,4.522,Color("ffc673"))
	art.disk(2.73,1.226,.646,.646,Color("ef501f"),.005,54)
	art.disk(2.73,1.226,.624,.624,Color("ff6630"),.006,54)
	art.poly([-5.1,-1.,-5.1,.748,-4.6,.94,-4.3,1.24,-3.64,.83,-3.32,1.04,-2.31,.274,-1.53,1.12,-1.44,.99,-1.01,1.43,-.885,1.39,-.1,.564,.77,.98,1.42,.46,1.776,.66,2.93,.122,3.56,.617,3.934,.513,4.625,.985,5.1,.622,5.1,-1.],Color("e79952"),.009)
	art.poly([-5.1,-1.,-5.1,.23,-4.,.614,-3.12,.817,-2.13,.224,-1.876,.443,-.77,-.062,.365,.35,.624,.226,1.036,.39,1.707,.143,2.281,.26,3.456,-.247,4.235,.287,5.1,.197,5.1,-1.],Color("b05630"),.014)
	# Houses on slender stilts and a gate rising above the old port.
	for i:int in 10:
		var x:=-4.89+i*.451
		var h:=.682-.077*i+.11*sin(i*1.865)
		_house(art,x,h,.561,Color("833927"),.018+i*.0017)
	_house(art,-3.593,1.172,.844,Color("732322"),.036,3)
	_house(art,4.156,.531,.582,Color("733128"),.035,2)
	art.poly([-5.01,-1.31,-5.01,.091,-4.32,.108,-4.22,-.043,-3.73,-.032,-3.71,-.189,-2.896,-.221,-2.03,-.399,-.882,-.514,.51,-.511,1.932,-.449,3.369,-.575,3.45,-.271,5.01,.058,5.01,-1.31],Color("763522"),.043)
	art.rect(-5.02,-1.747,10.04,1.184,Color("dd7836"),.048)
	for i:int in 34:
		var x:=fmod(i*4.7284,9.49)-5.036
		var y:=-.613-.2*cos(i*43.17)-.448
		art.rect(x,y,.136+absf(.528*sin(float(i))),.017,Color("faab50"),.054)
	for i:int in 12:
		var y:=-.592-.064*i
		var r:=.17+sin(i*1.41)*.118+.009*i
		art.disk(2.712+sin(i*1.211)*.106,y,r,.018,AMBER,.056,10)
	art.part(self)
	# The walkway in front of the river has a raised stone lip and wooden piles.
	art=Cut.new(mat,.124)
	art.rect(-5.11,-2.26,10.22,.627,INK)
	art.rect(-5.11,-1.786,10.22,.061,PLUM,.002)
	for i:int in 13:
		var x:=-4.815+i*.81
		art.rect(x,-1.729,.063,.517,PLUM,.003)
		art.disk(x+.031,-1.215,.062,.052,PLUM,.004)
		art.line(x,-1.593,x+.82,-1.282,.033,PLUM,.005)
		art.line(x,-1.282,x+.82,-1.593,.033,PLUM,.005)
		art.poly([x,-1.891,x+.11,-1.961,x,-2.035,x-.11,-1.961],SAFFRON,.006)
	art.rect(-5.11,-1.321,10.22,.045,PLUM,.007)
	for side:int in [-1,1]:
		var x:=4.307*side
		art.poly([x-.061,-1.7,x-.031,.07,x-.183,.162,x-.333,.16,x-.489,.109,x-.625,.238,x-.293,.293,x-.121,.229,x,.135,x+.124,.228,x+.286,.295,x+.609,.244,x+.519,.108,x+.32,.167,x+.235,.166,x+.041,.071,x+.073,-1.7],INK,.011)
		for i:int in [-1,1]:
			var px:=x+.473*i
			art.rect(px-.012,-.412,.024,.623,INK,.012)
			art.disk(px,-.173,.221,.254,SANG,.013)
			art.disk(px,-.173,.126,.249,SAFFRON,.014)
			art.disk(px,-.173,.042,.247,AMBER,.015)
			art.rect(px-.076,-.44,.152,.045,INK,.016)
			art.rect(px-.076,.052,.152,.046,INK,.016)
			art.rect(px-.015,-.646,.03,.216,SANG,.017)
	art.part(self)
	art=Cut.new(mat,.007)
	for k:int in 4:
		var x:=-3.51+2.16*k
		var y:=1.74+.216*sin(5.21*k)
		art.disk(x,y,.556,.031,Color("ffe09b"))
		art.disk(x+.188,y+.082,.394,.021,Color("ffe09b"))
		art.disk(x+.159,y+.034,.198,.039,Color("ffe09b"))
	clouds=art.part(self)
	# A pale title slip keeps the brush lettering readable as the mast passes.
	art=Cut.new(mat,.226)
	art.rect(-4.674,.343,.527,1.692,PLUM)
	art.rect(-4.652,.366,.483,1.646,Color("ffdd96"),.004)
	art.rect(-4.693,.326,.563,.04,SAFFRON,.006)
	art.rect(-4.693,2.011,.563,.04,SAFFRON,.006)
	art.part(self)
	art=Cut.new(mat,.092)
	for k:int in 4:
		var x:=.324*k
		var y:=.098*k-.082*sin(k*1.45)
		art.poly([x-.135,y-.06,x-.097,y,x+.012,y+.022,x+.133,y+.018,x+.171,y+.048,x+.216,y+.038,x+.132,y,x+.028,y-.019],INK)
	flock=art.part(self)
	for k:int in 4:
		art=Cut.new(mat,.0)
		var x:=.324*k
		var y:=.098*k-.082*sin(k*1.45)
		art.poly([-.053,0.,-.129,.106,-.197,.143,-.133,.146,-.012,.111,.043,0.],INK)
		var wing:=art.part(flock)
		wing.position=Vector3(x,y,.095)
		wings.append(wing)

func _house(art:Cut,x:float,y:float,s:float,tone:Color,z:float,stories:int=1)->void:
	for i:int in stories:
		var w:=s*(.988-.128*i)
		var top:=y+(i+1-stories)*s*.47
		art.rect(x-w*.35,top-w*.58,w*.7,w*.535,tone,z)
		art.poly([x-w*.62,top+.038,x-w*.481,top,x-w*.254,top+.076,x-w*.133,top+.153,x+w*.125,top+.156,x+w*.273,top+.081,x+w*.481,top,x+w*.62,top+.041,x+w*.469,top-.059,x-w*.451,top-.068],tone,z+.0005)
		for j:int in 4:
			art.rect(x+w*(j*.146-.273),top-w*.351,w*.071,w*.134,SAFFRON,z+.001)
	for j:int in 4:
		art.rect(x+s*(j*.219-.346),-.736,.035,y+.537,tone,z+.001)


func _boat()->void:
	# The mast, battened sail, woven awning and boatman's scull rock separately.
	var art:=Cut.new(mat,.068)
	art.poly([-1.73,.446,-1.263,.321,-.788,.274,.587,.229,1.412,.323,1.57,.386,1.298,.058,.974,0.,-.979,0.,-1.286,.057],INK)
	art.line(-1.394,.232,-.618,.109,.035,SAFFRON,.002)
	art.line(-.619,.109,.836,.109,.035,SAFFRON,.002)
	art.line(.834,.109,1.368,.194,.035,SAFFRON,.002)
	art.rosette(-1.221,.233,.085,SANG,AMBER,.003)
	art.rect(-.368,.213,.052,1.959,INK,.004)
	art.line(-.336,2.092,1.343,.258,.019,PLUM,.004)
	art.line(-.334,2.093,-1.428,.281,.021,INK,.004)
	art.poly([-.925,.616,-1.016,.871,-1.029,1.436,-.818,1.918,-.351,2.078,.143,1.841,.336,.561,-.292,.699],SANG,.005)
	art.poly([-.346,2.068,-.821,1.904,-1.027,1.431,-1.011,.883,-.923,.621,-.328,.705],SAFFRON,.007)
	for i:int in 6:
		var a:=float(i)/5.
		var y:=.656+1.256*a
		art.line(-.928+.105*a-.163*sin(a*PI),y,.332-.192*a,y-.091,.035,INK,.008)
	art.line(-.343,.602,-.344,2.164,.047,INK,.009)
	art.poly([-.343,2.163,-.084,2.081,.263,2.137,.411,1.968,.128,1.998,-.078,1.917,-.343,1.99],SANG,.009)
	art.poly([.19,.278,.225,.456,.299,.586,.475,.709,.607,.764,.738,.781,.912,.746,1.103,.641,1.227,.486,1.27,.281],PLUM,.01)
	art.rect(.16,.241,1.112,.255,INK,.011)
	for i:int in 5:
		art.rect(.326+i*.162,.367,.094,.203,SAFFRON,.012)
	art.rect(.171,.574,1.118,.033,INK,.014)
	art.rect(.173,.275,1.036,.053,INK,.014)
	art.disk(-.784,.711,.104,.114,INK,.014)
	art.poly([-.971,.764,-.761,.887,-.576,.746],INK,.015)
	art.poly([-1.022,.258,-.862,.627,-.661,.636,-.546,.387,-.451,.273],INK,.014)
	art.line(-.713,.591,-1.112,.514,.074,INK,.014)
	art.rect(-.811,.425,.223,.042,SANG,.015)
	boat=art.part(self)
	art=Cut.new(mat,.087)
	art.line(-1.02,-.776,.116,.073,.054,INK)
	art.poly([-1.072,-.906,-1.173,-.796,-.906,-.631,-.817,-.676],INK)
	sweep=art.part(boat)
	sweep.position=Vector3(-1.041,.52,0.)

func _porter()->void:
	var art:=Cut.new(mat,.201)
	art.poly([-.205,.41,-.121,.645,.036,.731,.183,.642,.183,.562,.106,.534,.07,.442,.116,.087,.245,-.142,.028,-.218,-.247,-.084,-.162,.161],INK)
	art.poly([-.155,.508,-.115,.624,.043,.716,.151,.594,.021,.467,.011,.121,.184,-.111,.03,-.178,-.168,-.096,-.109,.209],JADE,.002)
	art.poly([-.168,.629,.021,.721,.157,.633,.363,.619,.329,.475,.183,.44,-.169,.516],SANG,.004)
	art.poly([.033,.693,.119,.772,.064,.866,.076,.982,.189,1.021,.266,.948,.307,.827,.352,.797,.31,.779,.284,.705,.19,.696,.172,.622],INK,.008)
	art.poly([.19,.925,.257,.911,.28,.823,.32,.798,.294,.781,.273,.742,.176,.745,.151,.842],SKIN,.009)
	art.disk(.246,.851,.021,.011,INK,.01,8)
	art.disk(.181,.804,.028,.033,SAFFRON,.01,9)
	art.poly([.259,.74,.298,.734,.307,.678,.342,.656,.292,.648,.255,.673],INK,.011)
	art.poly([-.161,.907,.048,.994,.153,1.154,.189,1.155,.333,1.013,.481,.912,.37,.886,.024,.891],INK,.012)
	art.poly([-.106,.928,.089,1.014,.159,1.122,.295,1.006,.445,.929],SAFFRON,.014)
	art.line(-.022,.966,.318,.964,.044,SANG,.015)
	art.poly([.087,.93,-.046,.884,-.127,.826,-.24,.853,-.419,.764,-.366,.742,-.205,.787,-.112,.754,.059,.844],SANG,.016)
	art.rosette(-.073,.51,.091,INK,SAFFRON,.012)
	art.rosette(-.019,.263,.093,SAFFRON,SANG,.013)
	art.line(-.161,.114,.091,.079,.078,PLUM,.011)
	art.line(-.169,.123,.095,.091,.025,SAFFRON,.012)
	art.line(.093,.477,.352,.539,.112,JADE,.012)
	art.line(.337,.537,.544,.729,.067,INK,.014)
	art.disk(.544,.725,.046,.053,INK,.015,8)
	upper=art.part(self)
	art=Cut.new(mat,.209)
	art.poly([-1.131,.124,-.76,.048,-.156,.023,.134,.022,.661,.047,1.116,.134,1.142,.094,.649,-.008,.177,-.047,-.246,-.036,-.769,.003,-1.141,.076],INK)
	art.line(-.683,.028,.421,.01,.019,SAFFRON,.002)
	loadbeam=art.part(upper)
	loadbeam.position=Vector3(.012,.679,0.)
	for k:float in [-1.,1.]:
		art=Cut.new(mat,.209)
		art.line(-.263,-.739,0.,0.,.022,INK)
		art.line(.263,-.739,0.,0.,.022,INK)
		art.line(0.,-.745,0.,0.,.016,PLUM)
		art.poly([-.263,-.807,-.234,-.621,-.107,-.576,-.032,-.609,.081,-.548,.203,-.598,.241,-.82],Color("e1a363"),.001)
		art.poly([-.329,-.68,.329,-.68,.231,-1.052,-.214,-1.052],INK,.002)
		art.poly([-.291,-.706,.285,-.706,.204,-1.006,-.179,-1.006],SANG,.004)
		for i:int in 5:
			art.line((i-2)*.093,-1.026,(i-2)*.129,-.694,.024,INK,.005)
		art.rect(-.271,-.833,.547,.024,SAFFRON,.006)
		art.rect(-.233,-.944,.491,.023,SAFFRON,.006)
		art.rosette(0.,-.858,.117,INK,AMBER,.008)
		var tray:=art.part(loadbeam)
		tray.position=Vector3(1.028*k,.095,0.)
		trays.append(tray)
		var level:=.165 if k<0. else .185
		art=Cut.new(mat,level)
		art.poly([-.137,.044,.085,.04,.136,-.08,.079,-.417,-.044,-.458,-.127,-.224],INK)
		art.poly([-.106,.034,.088,.01,.117,-.104,.076,-.367,-.014,-.36,-.117,-.127],PLUM if k<0. else JADE,.002)
		art.rosette(.004,-.358,.068,SANG,SAFFRON,.004)
		thighs.append(art.part(self))
		art=Cut.new(mat,level+.005)
		art.poly([-.081,-.014,.041,.042,.108,-.012,.042,-.31,.111,-.335,.178,-.322,.247,-.369,.211,-.398,-.061,-.394,-.042,-.268],INK)
		art.line(-.061,-.178,.066,-.151,.023,SAFFRON,.001)
		art.line(-.05,-.227,.061,-.198,.023,SANG,.001)
		art.line(-.056,-.381,.221,-.383,.018,SAFFRON,.001)
		calves.append(art.part(self))

func _place(seconds:float)->void:
	# Rock the scull from its pivot. A counter-swing keeps the load nearly level.
	var t:=seconds/LOOP
	var voyage:=fposmod(t+.208,1.)
	var boat_x:=7.306-14.612*voyage-.375*sin(voyage*TAU)
	boat.position=Vector3(boat_x,-.941+.046*sin(seconds*2.16),0.)
	boat.rotation.z=.048*sin(seconds*1.705)
	sweep.rotation.z=sin(seconds*2.36)*.237
	clouds.position.x=.466*sin(t*TAU)
	flock.position=Vector3(13.7*fposmod(t+.431,1.)-7.966,1.272+.182*cos(seconds*1.106),0.)
	for i:int in wings.size():wings[i].rotation.x=1.289+1.124*sin(seconds*6.442+i*.508)
	var x:=fposmod(t*2.+.026,1.)*14.-7.
	var phase:=seconds*TAU*.9375
	var base:=-1.641
	var hip:=Vector2(x,base+.722-.024*cos(phase*2.))
	upper.position=Vector3(hip.x,hip.y,0.)
	upper.rotation.z=-.074+.029*sin(phase+.76)
	loadbeam.rotation.z=.114+.048*sin(phase-.4)
	for i:int in 2:
		var a:=phase+i*PI
		trays[i].rotation.z=-upper.rotation.z-loadbeam.rotation.z+.091*sin(phase-.572+i*.494)
		# Flat stance, bent knee on recovery. The shin follows a two-link solution.
		var gait:=fposmod(a/TAU,1.)
		var carry:=clampf(gait*2.-1.,0.,1.)
		var shift:=.2916667-1.1666667*(gait-smoothstep(.0,1.,carry))
		var ankle:=Vector2(x+shift,base+.158*pow(sin(PI*carry),2.))
		var down:=ankle-hip
		var h:=sqrt(maxf(.0,.398*.398-.25*down.length_squared()))
		var bend:=(hip+ankle)*.5+Vector2(-down.y,down.x).normalized()*h
		thighs[i].position=upper.position
		thighs[i].rotation.z=(bend-hip).angle()+PI*.5
		calves[i].position=Vector3(bend.x,bend.y,0.)
		calves[i].rotation.z=(ankle-bend).angle()+PI*.5

func _process(delta:float)->void:
	check_clock-=delta
	if check_clock<.0:
		check_clock=.514
		var cam:=get_viewport().get_camera_3d()
		asleep=cam and cam.global_position.distance_squared_to(global_position)>62.*62.
	time=fposmod(time+delta,LOOP)
	if not asleep:_place(time)
