extends Node3D
## A small open counter. The host chooses the site, actor and interactions.
## Local +Z faces customers. No colliders, timers or inventory state here.
const Cloth:=preload("res://scripts/pleated_fabric.gd")
const TITLES:=["湖 畔 小 铺","清 华 花 房","河 岸 驿 站"]
const PRICE:=[
	[["山苹果","收 3 元"],["松果","收 2 元"],["热饼","卖 5 元"]],
	[["野菊","收 4 元"],["松果","收 3 元"],["扎花","每束 18 元"]],
	[["山苹果","收 4 元"],["送件","每件 28 元"],["茶水","卖 3 元"]]]
const H:=.834
const POST:=1.189
# Load every counter arrangement before its first frame. Supports use a
# wider visibility range than the objects they carry, including hysteresis.
const SUPPORTS:=[
	"wok_props/wicker_basket_01","wok_props/wooden_cutting_board",
	"detail/planter_pot_clay","furniture/ceramic_vase_04",
	"furniture/binder_notebook"]
var hub
var mode:=0
var materials:Dictionary={}
var orders:Dictionary={}
var paths:Array[String]=[]
var active:Array[String]=[]
var scans:Array[Node3D]=[]
var shadow:Geo
var bulb:OmniLight3D
var _check:=.0
var _near:=false
var _request_index:=0

static func build(h,parent:Node3D,kind:int)->void:
	if parent.has_node("NeighbourStall"):return
	var stall:=new()
	stall.hub=h
	stall.name="NeighbourStall"
	stall.mode=clampi(kind,0,2)
	parent.add_child(stall)
	stall._construct()

func _construct()->void:
	_palette()
	shadow=Geo.new(materials)
	var g:=Geo.new(materials)
	_counter(g)
	_canopy(g)
	_signs(g)
	_pendant(g)
	_batch(g,"CounterAndCanvas",78.)
	match mode:
		0:_food(g)
		1:_flowers(g)
		2:_post(g)
	_batch(g,"Merchandise",28.)
	_batch(shadow,"Contact",27.,false)
	shadow=null
	_stock_counter()
	_check=mode*.057

func _batch(g:Geo,title:String,reach:float,cast:=true)->MeshInstance3D:
	var node:=g.commit(self,title,cast)
	node.visibility_range_end=reach
	node.visibility_range_end_margin=reach*.12
	return node

func _mat(key:String,tint:String,rough:=.78,metal:=.0)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.roughness=rough
	mat.metallic=metal
	materials[key]=mat
	return mat

func _scan_material(key:String,tint:String,file:String,ratio:float)->void:
	var mat:=_mat(key,tint)
	# These three surfaces are already used by the indoor joinery.
	var prefix:="res://assets/surface/"+file
	mat.albedo_texture=load(prefix+"_Diffuse.jpg")
	mat.normal_texture=load(prefix+"_nor_gl.jpg")
	mat.normal_enabled=true
	mat.normal_scale=.46
	mat.uv1_triplanar=true
	mat.uv1_scale=Vector3.ONE*ratio
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED

func _palette()->void:
	_scan_material("post","9e7050","life_rough_wood",.813)
	_scan_material("table","c19569","life_kitchen_wood",.862)
	_scan_material("plank","a0795f","life_old_wooden_floor_02",.48)
	_scan_material("canvas",["963e2f","436952","375769"][mode],"white_plaster_02",2.68)
	_scan_material("stripe",["e1bb79","c5c699","beac8d"][mode],"white_plaster_02",2.61)
	_scan_material("sign",["5f2c24","253e32","1f3947"][mode],"life_rough_wood",.8)
	_scan_material("parcel","c08b58","white_plaster_02",2.352)
	_mat("steel","353432",.445,.47)
	_mat("pin","b1894c",.404,.66)
	_mat("rope","cdb587",.934)
	_mat("china","e7e1cc",.273)
	_mat("jade","23483e",.297,.12)
	_mat("soil","493222",.978)
	_mat("ink","272c27",.934)
	_mat("stamp","922c1c",.82)
	_mat("honey","b97927",.521)
	_mat("leaf","4a672e",.78).cull_mode=BaseMaterial3D.CULL_DISABLED
	_mat("sprout","85833c",.84).cull_mode=BaseMaterial3D.CULL_DISABLED
	var lamp:=_mat("bulb","ffe0a3",.39)
	lamp.emission_enabled=true
	lamp.emission=Color("ffbb74")
	lamp.emission_energy_multiplier=.36
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://shaders/lake_shadow.gdshader")
	shade.set_shader_parameter("density",.513)
	materials["shade"]=shade

func _touch(p:Vector3,rx:float,rz:float)->void:
	shadow.card("shade",p+Vector3.UP*.002,Vector3.RIGHT,Vector3.FORWARD,rx,rz)

func _counter(g:Geo)->void:
	for s in [-1.,1.]:
		var x:float=s*POST
		for z in [-.527,.987]:
			var h:=2.529 if z<0. else 2.277
			g.box("post",Vector3(.089,h+.031,.087),Vector3(x,(h-.031)*.5,z))
			g.box("steel",Vector3(.099,.108,.097),Vector3(x,.052,z))
			_touch(Vector3(x,.011,z),.204,.174)
			var at:=Vector3(x,h-.106,z)
			for y in [-.019,.019]:g.box("steel",Vector3(.093,.017,.093),at+Vector3.UP*y)
			g.cyl_between("pin",at+Vector3.BACK*.045,at+Vector3.BACK*.053,.011,7)
		# Side braces are tucked behind the counter ends, not the worker.
		g.cyl_between("post",Vector3(x,1.917,-.53),Vector3(x,2.453,.083),.033,8)
		g.cyl_between("post",Vector3(x,1.911,.984),Vector3(x,2.379,.476),.029,8)
		g.cyl_between("table",Vector3(x,2.539,-.664),Vector3(x,2.246,1.134),.038,10)
		g.box("post",Vector3(.078,.77,.076),Vector3(x*.893,.379,.523))
		g.box("post",Vector3(.087,.096,.663),Vector3(x*.893,.726,.78))
		g.box("plank",Vector3(.066,.057,.564),Vector3(x*.893,.192,.774))
		g.box("post",Vector3(.069,.753,.073),Vector3(x*.886,.373,1.016))
		_touch(Vector3(x*.89,.011,.77),.298,.562)
	for i in range(6):
		var z:=.499+i*.106
		g.box("table",Vector3(2.252,.056,.103),Vector3(0.,H-.028,z))
	g.box("post",Vector3(2.263,.071,.053),Vector3(0.,H-.048,1.075))
	g.box("post",Vector3(2.263,.082,.063),Vector3(0.,.201,1.054))
	for i in range(15):
		var x:=(i-7)*.147
		g.box("plank",Vector3(.144,.556+.008*cos(i*3.51),.032),Vector3(x,.487,1.029))
		for y in [.268,.687]:
			g.cyl_between("steel",Vector3(x,y,1.042),Vector3(x,y,1.049),.006,6)
	for s in [-1.,1.]:
		g.box("table",Vector3(.061,.596,.052),Vector3(.98*s,.49,1.067))
		g.box("post",Vector3(1.043,.054,.034),Vector3(.485*s,.471,1.064),.0,.0,.438*s)
	# Tray below the worktop, large enough for the trader's stock.
	for j in 3:g.box("plank",Vector3(2.09,.024,.144),Vector3(0.,.226,.628+.15*j))
	_touch(Vector3(0.,.014,.89),1.317,.636)

func _canopy(g:Geo)->void:
	var weave:=[]
	var seams:={}
	for i in 57:
		var row:=[]
		var u:=i/56.
		var x:=(u-.5)*2.734
		var fold:=sin(PI*(i%8)/8.)
		if (mode==0 and i%8 in [0,1]) or (mode==1 and i%8<4) or (mode==2 and (i<2 or i>=54 or i%14==6)):
			seams[i]="stripe"
		for j in range(13):
			var t:=j/12.
			var sag:=.031*sin(t*PI)+.021*fold
			var flutter:=.005*sin(13.*u+7.*t)*sin(PI*t)
			var y:=lerpf(2.639,2.326,t)-sag+flutter
			row.append(Vector3(x,y,-.677+1.88*t))
		weave.append(row)
	# Continuous rain-shedding canvas and a scalloped, sewn front hem.
	Cloth.sew(g,weave,"canvas",seams)
	var lip:=[]
	for i in 57:
		var line:=[]
		var q:Vector3=weave[i][-1]
		var fold:=sin(PI*(i%8)/8.)
		for j in 4:
			var t:=j/3.
			line.append(q+Vector3(0.,-t*(.092+.061*fold),t*.023*cos(i*.321)))
		lip.append(line)
	Cloth.sew(g,lip,"canvas",seams)
	for z in [-.528,1.074]:
		var y:=2.555 if z<0. else 2.268
		g.cyl_between("table",Vector3(-1.343,y,z),Vector3(1.343,y,z),.046,10)
	for x in [-1.361,1.361]:
		g.cyl_between("rope",Vector3(x,2.625,-.668),Vector3(x,2.319,1.199),.009,6)

func _label(line:String,at:Vector3,height:float,tint:String,angle:=.0,face:="serif_bold")->void:
	var label:=Label3D.new()
	label.font=hub.mats.get_font(face)
	label.font_size=96
	label.pixel_size=height/96.
	label.text=line
	label.modulate=Color(tint)
	label.outline_size=0
	label.position=at
	label.rotation.x=angle
	label.double_sided=false
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end=clampf(height*238.,9.,46.)
	label.visibility_range_end_margin=1.4
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(label)

func _signs(g:Geo)->void:
	# Hang the title above the head. The separate slate faces the buyer.
	var beam:=Vector3(0,2.047,1.109)
	g.box("post",Vector3(1.392,.292,.084),beam)
	g.box("sign",Vector3(1.331,.244,.016),beam+Vector3.BACK*.047)
	for s in [-1.,1.]:
		g.box("pin",Vector3(1.293,.006,.004),beam+Vector3(0.,.108*s,.057))
		g.cyl_between("steel",beam+Vector3(.493*s,.124,0.),beam+Vector3(.493*s,.214,-.03),.009,8)
		g.cyl_between("pin",beam+Vector3(.617*s,0.,.055),beam+Vector3(.617*s,0.,.062),.013,10)
	_label(TITLES[mode],beam+Vector3.BACK*.066,.177,"f6dfac")
	var board:=Vector3(.781,H+.232,.948)
	const LEAN:=-.142
	g.push_tr(board,.0,LEAN)
	g.box("table",Vector3(.642,.437,.039),Vector3.ZERO)
	g.box("ink",Vector3(.59,.39,.009),Vector3.BACK*.022)
	for s in [-1.,1.]:
		g.box("rope",Vector3(.553,.002,.0015),Vector3(0,s*.059,.028))
	for i in 3:
		var y:=.118*(1-i)
		_label(PRICE[mode][i][0],g._cur()*Vector3(-.157,y,.032),.058,"f6eddb",LEAN,"sans_medium")
		_label(PRICE[mode][i][1],g._cur()*Vector3(.126,y,.032),.056,"ebc886",LEAN,"sans_bold")
	g.pop()
	for s in [-1.,1.]:
		var x:float=board.x+s*.222
		g.box("post",Vector3(.039,.027,.267),Vector3(x,H+.013,.897))
		g.cyl_between("post",Vector3(x,H+.02,.795),Vector3(x,H+.326,.917),.013,8)
	_touch(Vector3(board.x,H,.936),.343,.109)

func _pendant(g:Geo)->void:
	var p:=Vector3(-.757,1.981,.746)
	g.cyl_between("post",Vector3(-1.19,2.311,.746),Vector3(1.19,2.311,.746),.023,8)
	g.cyl("steel",.005,.005,.271,p+Vector3.UP*.057,8)
	g.cyl("pin",.026,.032,.069,p+Vector3.UP*.023,13)
	g.cyl("jade",.039,.123,.06,p+Vector3.DOWN*.023,19)
	g.torus("china",.121,.005,p+Vector3.DOWN*.023,Basis.IDENTITY,18,5)
	g.blob("bulb",p+Vector3.DOWN*.034,Vector3(.039,.056,.039),16,8)
	bulb=OmniLight3D.new()
	bulb.position=p+Vector3.DOWN*.147
	bulb.light_color=Color("ffce90")
	bulb.light_specular=.231
	bulb.light_energy=.129
	bulb.omni_range=2.947
	bulb.omni_attenuation=1.54
	bulb.distance_fade_enabled=true
	bulb.distance_fade_begin=12.
	bulb.distance_fade_length=9.
	bulb.shadow_enabled=false
	add_child(bulb)

func _prop(id:String,p:Vector3,height:float,yaw:=0.,part:=-1)->void:
	if not orders.has(id):orders[id]=[]
	orders[id].append([p,height,yaw,part])

func _stock_counter()->void:
	# Group repeated scans (the apples and the two clay pots). Only
	# standalone ground props can stream in or be unloaded on departure.
	var extras:Dictionary={}
	for id:String in orders:
		var path:="res://assets/"+id+".glb"
		if id in ["yard/wooden_crate_02","yard/watering_can_metal_01"]:
			paths.append(path)
			extras[path]=orders[id]
			continue
		var scene:=load(path) as PackedScene
		if not scene:
			push_error("Missing market prop "+path)
			continue
		var reach:=36. if id in SUPPORTS else 25.
		for item:Array in orders[id]:_place(scene,item,reach)
	orders=extras

func _place(scene:PackedScene,item:Array,fixed_reach:=.0)->void:
	var holder:=Node3D.new()
	var source:=scene.instantiate() as Node3D
	if not source:
		holder.free()
		return
	holder.add_child(source)
	var first:=true
	var bounds:=AABB()
	var parts:=source.find_children("*","MeshInstance3D",true,false)
	for i in parts.size():
		var mi:=parts[i] as MeshInstance3D
		if item[3]>=0 and item[3]!=i:
			mi.free()
			continue
		var xf:=mi.transform
		var ancestor:=mi.get_parent()
		while ancestor!=holder:
			if ancestor is Node3D:xf=ancestor.transform*xf
			ancestor=ancestor.get_parent()
		var b:=xf*mi.mesh.get_aabb()
		bounds=b if first else bounds.merge(b)
		first=false
		mi.visibility_range_end=fixed_reach if fixed_reach>0. else 25.
		mi.visibility_range_end_margin=2.
	if first or bounds.size.y<.0001:
		holder.free()
		return
	var centre:=bounds.get_center()
	centre.y=bounds.position.y
	source.position-=centre
	holder.position=item[0]
	holder.rotation.y=item[2]
	holder.scale=Vector3.ONE*(float(item[1])/bounds.size.y)
	if fixed_reach<=0.:scans.append(holder)
	add_child(holder)

func _process(dt:float)->void:
	_check-=dt
	if _check<=0.:
		_check=.286
		var cam:=get_viewport().get_camera_3d()
		var eye:Vector3=cam.global_position if cam else hub.player.global_position
		var dist:=eye.distance_squared_to(global_position)
		_near=dist<(106.*106. if _near else 76.*76.)
		if _near:
			var host=hub.get("main")
			var hour:float=host.daylight.hour if host and host.daylight else 14.
			var dusk:=maxf(1.-smoothstep(5.61,7.82,hour),smoothstep(16.1,18.61,hour))
			bulb.light_energy=.134+.92*dusk
			materials.bulb.emission_energy_multiplier=.317+1.07*dusk
		elif active.is_empty() and _request_index>0:
			for model in scans:model.queue_free()
			scans.clear()
			_request_index=0
	# No synchronous loads while walking. Drain in-flight ground props.
	if _near and _request_index<paths.size() and active.size()<2:
		var next:=paths[_request_index]
		_request_index+=1
		if ResourceLoader.load_threaded_request(next,"PackedScene",false)==OK:
			active.append(next)
	if active.is_empty():return
	var path:=active[0]
	var status:=ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	active.pop_front()
	if status==ResourceLoader.THREAD_LOAD_LOADED:
		var scene:=ResourceLoader.load_threaded_get(path) as PackedScene
		if scene and _near:
			for item:Array in orders[path]:_place(scene,item)

func _steam(p:Vector3)->void:
	var quad:=QuadMesh.new()
	quad.size=Vector2(.14,.212)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/lake_vapour.gdshader")
	quad.material=mat
	var mist:=MeshInstance3D.new()
	mist.mesh=quad
	mist.position=p+Vector3.UP*.103
	mist.visibility_range_end=9.
	mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.extra_cull_margin=.145
	add_child(mist)

func _cone(g:Geo,p:Vector3,yaw:float,tilt:float)->void:
	# Overlapping woody scales following the cone, with a blunt woody stem.
	g.push_tr(p,yaw,.0,tilt)
	g.cyl("soil",.005,.017,.062,Vector3.UP*-.029,8)
	for j in 31:
		var t:=j/31.
		var a:=j*2.39996
		var axis:=Vector3(cos(a),.0,sin(a))
		var side:=Vector3(-axis.z,.0,axis.x)*.0074
		var x:=.016+.008*sin(t*PI)-.013*t*t
		var root:=Vector3.UP*(.062*t-.029)
		var stem:=root+axis*.007
		var rim:=root+axis*x+Vector3.UP*.009
		var tip:=rim+Vector3.UP*.004+axis*.001
		g.quad("post",stem-side*.54,stem+side*.54,rim+side,rim-side)
		g.tri("table",rim-side,rim+side,tip)
	g.pop()

func _food(g:Geo)->void:
	# The apples rest inside the scanned wicker basket. A few cones from
	# today's exchange are kept on a separate low wooden tray.
	var basket:=Vector3(-.781,H,.765)
	_prop("wok_props/wicker_basket_01",basket,.148,-.116)
	_touch(basket,.321,.242)
	for j in 6:
		var a:=j*TAU/6.
		_prop("wok_props/food_apple_01",basket+Vector3(.122*cos(a),.033,.084*sin(a)),.086+.009*sin(j*1.78),a)
	_prop("wok_props/food_apple_01",basket+Vector3(.018,.099,.012),.101,-.492)
	var box:=Vector3(-.292,H,.841)
	_touch(box,.25,.203)
	g.box("table",Vector3(.319,.016,.268),box+Vector3.UP*.008)
	for s in [-1.,1.]:
		g.box("post",Vector3(.323,.047,.012),box+Vector3(.0,.032,.13*s))
		g.box("post",Vector3(.012,.047,.251),box+Vector3(.152*s,.032,.0))
	for i in 7:
		var a:=i*2.39996
		_cone(g,box+Vector3(.094*sin(a),.042,.083*cos(a)),a,1.66+.31*sin(a))
	_cone(g,box+Vector3(.014,.068,.016),.761,.578)
	var bread:=Vector3(.188,H,.755)
	_prop("wok_props/wooden_cutting_board",bread,.041,-.081)
	_touch(bread,.306,.203)
	var crust:=ShaderMaterial.new()
	crust.shader=preload("res://shaders/wok_bread.gdshader")
	crust.set_shader_parameter("baked",.957)
	crust.set_shader_parameter("part",1)
	var food:=Geo.new({"bread":crust})
	# The bread shader operates in local space around a radius of 172 mm.
	food.cyl("bread",.169,.17,.02,Vector3(.00013,-.01,.00017),36)
	food.torus("bread",.165,.008,Vector3.ZERO,Basis.IDENTITY,32,6)
	var loaf:=food.to_mesh()
	for i in 3:
		var disc:=MeshInstance3D.new()
		disc.mesh=loaf
		disc.position=bread+Vector3(-.044+.008*cos(i),.051+.018*i,.003*i)
		disc.scale=Vector3.ONE*.797
		disc.rotation.y=i*1.071
		disc.visibility_range_end=21.
		add_child(disc)
	_steam(bread+Vector3(-.037,.097,.012))
	_prop("yard/wooden_crate_02",Vector3(-.958,.012,-.058),.261,.082)
	_touch(Vector3(-.958,.012,-.058),.34,.49)

func _leaf(g:Geo,stem:Vector3,a:float,span:float,drop:float,shade:String)->void:
	var dir:=Vector3(cos(a),0.,sin(a))
	var wing:=Vector3(-dir.z,.0,dir.x)*span*.186
	var mid:=stem+dir*(span*.489)+Vector3.UP*(drop*.364+.013)
	var tip:=stem+dir*span+Vector3.UP*drop
	var fold:=mid+Vector3.UP*.006
	for side in [-1.,1.]:
		var outer:=mid+wing*float(side)
		g.tri(shade,stem,outer,fold)
		g.tri(shade,fold,outer,tip)

func _daisy(g:Geo,p:Vector3,j:int)->void:
	var axis:=Vector3(.39*cos(j*2.39),.804+.173*sin(j),.629+.223*sin(2.13*j)).normalized()
	var right:=axis.cross(Vector3.RIGHT).normalized()
	var up:=axis.cross(right)
	var breadth:=.022+.008*sin(1.231*j)
	for i in 14:
		var a:=i*TAU/14.
		var dir:=right*cos(a)+up*sin(a)
		var width:=(up*cos(a)-right*sin(a))*.0036
		var base:=p+dir*.0028-axis*.002
		var mid:=p+dir*(breadth*.62)+axis*(.0011+.0023*cos(i*1.674))
		var tip:=p+dir*(breadth+.002*cos(i*3.71))+axis*.0007
		g.tri("china",base,mid-width,mid+width)
		g.quad("china",mid-width,tip-width*.478,tip+width*.478,mid+width)
	g.blob("honey",p+axis*.0016,Vector3(.008,.007,.008),9,5)

func _flowers(g:Geo)->void:
	materials.china.cull_mode=BaseMaterial3D.CULL_DISABLED
	var pot:=Vector3(-.844,H,.757)
	_prop("detail/planter_pot_clay",pot,.212,.197)
	g.cyl("soil",.105,.102,.012,pot+Vector3.UP*.179,20)
	_prop("detail/flower_gazania",pot+Vector3.UP*.185,.142,.431,0)
	_touch(pot,.186,.178)
	var neck:=Vector3(-.413,H,.749)
	_prop("furniture/ceramic_vase_04",neck,.271,-.178)
	_touch(neck,.126,.119)
	for j in 13:
		var a:=j*2.39996
		var delta:=Vector3(.138*cos(a),0.,.112*sin(a))
		var root:=neck+Vector3.UP*.238+delta*.039
		var knot:=root+Vector3.UP*.108+delta*.216
		var bloom:=knot+Vector3.UP*(.123+.079*sin(a*1.77))+delta*(.694-.34*cos(a*2.02))
		g.cyl_between("leaf",root,knot,.0022,5)
		g.cyl_between("leaf",knot,bloom,.0018,5)
		_leaf(g,knot,a+.3,.094,.031,"sprout")
		_leaf(g,knot.lerp(bloom,.352),a-.63,.067,.023,"leaf")
		_daisy(g,bloom,j)
	_cone(g,Vector3(-.247,H+.025,.967),1.19,1.472)
	_cone(g,Vector3(-.164,H+.026,.923),.201,1.704)
	_prop("yard/garden_gloves_01",Vector3(.012,H,.736),.076,-.279)
	_touch(Vector3(.012,H,.736),.171,.204)
	# A nearly spent spool, the loose end of the binding cord and snips.
	var spool:=Vector3(.289,H,.643)
	g.cyl("post",.023,.023,.127,spool,11)
	g.cyl("rope",.05,.05,.087,spool+Vector3.UP*.012,15)
	for j in 8:g.torus("stripe",.049,.0034,spool+Vector3.UP*(.017+j*.01),Basis.IDENTITY,14,4)
	for i in 9:
		var a:=spool+Vector3(.036+.037*sin(i*.529),.003,.026+.021*i)
		var b:=spool+Vector3(.036+.037*sin((i+1)*.529),.003,.047+.021*i)
		g.cyl_between("rope",a,b,.0026,5)
	g.push_tr(Vector3(.207,H+.012,.929),.163)
	for s in [-1.,1.]:
		g.torus("stamp",.022,.006,Vector3(.073,.0,.024*s),Basis.IDENTITY,15,5)
		g.cyl_between("steel",Vector3(.064,0.,s*.024),Vector3(-.093,0.,-.017*s),.006,6)
		g.box("steel",Vector3(.068,.004,.017),Vector3(-.037,.001*s,-.008*s),-.194*s)
	g.cyl("pin",.008,.009,.021,Vector3.UP*-.009,9)
	g.pop()
	# Hanging planter braced from the outer side rail.
	var hook:=Vector3(1.187,2.411,.305)
	var bowl:=Vector3(1.122,1.497,.305)
	g.torus("pin",.029,.004,hook-Vector3.UP*.039,Basis(Vector3.RIGHT,PI*.5),13,5)
	for i in 3:
		var a:=i*TAU/3.
		var p:=bowl+Vector3(.113*cos(a),.104,.113*sin(a))
		g.cyl_between("rope",hook-Vector3.UP*.064,p,.0034,6)
		g.cyl_between("rope",p,bowl,.0034,6)
	_prop("detail/planter_pot_clay",bowl,.187,.973)
	g.cyl("soil",.097,.095,.015,bowl+Vector3.UP*.152,18)
	for i in 8:
		var a:=i*2.4
		var dir:=Vector3(cos(a),0.,sin(a))
		var p:=bowl+Vector3.UP*.16
		for j in 6:
			var v:=j/5.
			var tip:=bowl+dir*(.065+.091*sin(2.233*v))+Vector3.UP*(.17+.068*sin(v*4.1)-(.29+.096*cos(i*3.34))*v*v)
			# The first segment lies inside soil. Subsequent segments
			# arch over the clay rim before trailing down the outside.
			g.cyl_between("leaf",p,tip,.0023,5)
			_leaf(g,tip,a+(.796 if j%2 else -.822),.06,.026-v*.061,"leaf" if j%2 else "sprout")
			p=tip
	_prop("yard/watering_can_metal_01",Vector3(.946,.01,-.143),.247,.166)
	_touch(Vector3(.946,.008,-.143),.219,.348)

func _package(g:Geo,p:Vector3,size:Vector3,yaw:float)->void:
	g.push_tr(p,yaw)
	var half:=size*.5
	var high:=size.y
	g.box("parcel",size,Vector3.UP*half.y)
	# Folded flaps, unbleached tape and two turns of hemp twine.
	g.box("stripe",Vector3(size.x+.002,.003,.046),Vector3.UP*high)
	for s in [-1.,1.]:
		g.box("stripe",Vector3(.002,.047,.046),Vector3(s*half.x,high-.022,0))
		g.box("post",Vector3(.002,.002,size.z-.018),Vector3(s*(half.x-.018),high+.001,0))
		g.cyl_between("rope",Vector3(.022,.0,s*(half.z+.002)),Vector3(.022,high+.003,s*(half.z+.002)),.0033,6)
		g.cyl_between("rope",Vector3(s*(half.x+.003),0.,.048),Vector3(s*(half.x+.003),high+.003,.048),.0033,6)
	g.cyl_between("rope",Vector3(.022,high+.003,-half.z),Vector3(.022,high+.003,half.z),.0032,6)
	g.cyl_between("rope",Vector3(-half.x,high+.003,.048),Vector3(half.x,high+.003,.048),.0032,6)
	g.torus("rope",.012,.003,Vector3(.022,high+.005,.048),Basis.IDENTITY,11,4)
	g.box("china",Vector3(.121,.073,.003),Vector3(-.078,half.y,half.z+.002),.0,.0,-.071)
	for j in 4:
		g.box("ink",Vector3(.069-.008*j,.002,.001),Vector3(-.092,half.y+.021-j*.013,half.z+.004))
	g.box("stamp",Vector3(.021,.022,.002),Vector3(-.041,half.y-.012,half.z+.004),.0,.0,.163)
	g.pop()
	_touch(p,half.x*1.45,half.z*1.379)

func _post(g:Geo)->void:
	_package(g,Vector3(-.791,H,.756),Vector3(.539,.211,.374),-.067)
	_package(g,Vector3(-.839,H+.218,.741),Vector3(.371,.145,.296),.093)
	_package(g,Vector3(.903,.01,-.227),Vector3(.461,.324,.452),-.1)
	_package(g,Vector3(.872,.341,-.215),Vector3(.358,.208,.33),.114)
	_package(g,Vector3(-.857,.01,.054),Vector3(.462,.256,.426),.116)
	var register:=Vector3(-.179,H,.899)
	_prop("furniture/binder_notebook",register,.018,.102,0)
	_touch(register,.258,.14)
	g.cyl_between("stamp",register+Vector3(-.053,.023,.019),register+Vector3(.089,.023,-.063),.0047,8)
	g.cyl_between("pin",register+Vector3(.073,.023,-.054),register+Vector3(.094,.023,-.066),.005,8)
	_prop("wok_props/pot_enamel_01",Vector3(-.247,H,.629),.173,.233)
	_touch(Vector3(-.247,H,.629),.129,.106)
	# Ribbed green vacuum flask with a steel screw cap and folding bail.
	var p:=Vector3(.159,H,.661)
	g.cyl("jade",.082,.08,.268,p+Vector3.UP*.014,20)
	g.cyl("jade",.055,.082,.059,p+Vector3.UP*.281,20)
	g.cyl("steel",.081,.083,.016,p,20)
	g.cyl("pin",.058,.057,.012,p+Vector3.UP*.337,17)
	g.cyl("steel",.054,.055,.055,p+Vector3.UP*.349,17)
	for i in 5:g.torus("jade",.081,.003,p+Vector3.UP*(.058+i*.036),Basis.IDENTITY,19,5)
	for y in [.049,.256]:g.cyl_between("steel",p+Vector3(.077,y,.0),p+Vector3(.118,y,.0),.009,9)
	g.cyl("post",.012,.013,.21,p+Vector3(.118,.048,.0),11)
	_touch(p,.123,.131)
	var mug:=Vector3(.272,H,.916)
	g.cyl("china",.051,.042,.092,mug,21)
	g.torus("jade",.05,.0029,mug+Vector3.UP*.092,Basis.IDENTITY,19,5)
	g.torus("china",.028,.005,mug+Vector3(.059,.054,0.),Basis(Vector3.RIGHT,PI*.5),17,6)
	g.cyl("honey",.047,.046,.002,mug+Vector3.UP*.092,21)
	_touch(mug,.077,.071)
	_steam(mug+Vector3.UP*.093)
