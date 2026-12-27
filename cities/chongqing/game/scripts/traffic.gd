extends Node3D
const Factory=preload("res://scripts/taxi.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const Craft=preload("res://scripts/craft.gd")
var w
var pilot:=Factory.new()
var q:=Craft.new(self)
var dark:=.0
var roads:=[]
var fleet:=[]
var spare:=[]
var low:=[]
var random:=RandomNumberGenerator.new()
const SIGNAL=Color("333f49")
const EDGE=Color("f4e8bc")
const RADIO=Color("1c5945")
const FLEET:=[0,0,0,0,1,1,2,3,4,5]
const NEAR2:=130.*130.
const AWAY2:=148.*148.
func build(world):
	w=world
	random.seed=770129
	pilot.setup()
	for i in 6:spare.append([])
	_pair(Vector3(-2053.,7.058,-13.),Vector3(603.,7.058,-13.),2.88,34,12.62,true)
	_pair(Vector3(-2053.,53.068,77.),Vector3(520.,53.068,77.),2.666,25,11.87,true)
	_pair(Vector3(-2053.,7.058,552.),Vector3(601.,7.058,552.),2.79,31,13.36,true)
	for pair in [[-2110.,-131.],[-106.,362.],[398.,906.],[934.,1880.]]:
		_pair(Vector3(pair[0],7.058,1054.),Vector3(pair[1],7.058,1054.),3.33,ceili((pair[1]-pair[0])/69.5),10.44,true)
	for lane in [2.65,6.96]:
		_pair(Vector3(190.,53.143,63.2),Vector3(190.,23.143,-460.),lane,9,15.29 if lane<5. else 13.11,lane>5.)
		_pair(Vector3(539.,53.127,465.2),Vector3(539.,42.127,1115.),lane,10,14.43 if lane<5. else 12.59,lane>5.)
	if w.modules.has("arch"):
		for lane in [2.83,6.54,10.25]:
			_pair(Vector3(1545.,57.72,-438.),Vector3(1545.,57.72,1034.),lane,10,16.6 if lane<6. else 13.9,lane>8.)
	for j in 6:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pilot.small[j]
		var max_count:=0
		for unit in fleet:
			if unit.kind==j:max_count+=1
		mm.instance_count=max_count
		mm.visible_instance_count=0
		var node:=MultiMeshInstance3D.new()
		node.name="Road"+str(j)
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		low.append(mm)
	_details()
	q.finish()
	print("[Motor] ",fleet.size()," vehicles, ",roads.size()," carriageways")
func _pair(a:Vector3,b:Vector3,side:float,n:int,v:float,bus:bool):
	for s:float in [-1.,1.]:
		var dir:=(b-a).normalized()*s
		var right:=dir.cross(Y).normalized()
		var origin:=(a if s>0. else b)+right*side
		var rot:=Basis.looking_at(dir)
		var length:=a.distance_to(b)
		var road:={"origin":origin,"rot":rot,"dir":dir,"right":right,"length":length,"family":[]}
		for i in n:
			var k:int=FLEET[random.randi_range(0,9 if bus else 8)]
			var u:=i+random.randf_range(.21,.79)
			var ref:={"kind":k,"x":u*length/n,"goal":v*random.randf_range(.972,1.027),"speed":v,"roll":random.randf_range(.0,5.2),"id":fleet.size(),"car":{},"half":5.36 if k==5 else 2.415,"pitch":random.randf_range(.846,1.06),"brake":false,"decel":false}
			road.family.append(ref)
			fleet.append(ref)
		roads.append(road)
func _details():
	for x in [-1286.,-1223.,-412.,-218.,-89.,-6.,69.,166.,354.,456.]:
		_crossing(Vector3(x,7.058,-13.),12.77)
	for x in [-622.,-378.,-176.,11.,123.,349.,489.]:_crossing(Vector3(x,53.058,77.),11.99)
	for x in [-208.,-5.,338.,485.]:_crossing(Vector3(x,7.058,552.),12.89)
	for x in [56.,195.,361.,490.,852.]:
		if x>364. and x<395.:continue
		_crossing(Vector3(x,7.058,1054.),14.58)
	for row in [[-1321.,7.,-13.,1.,"李子坝","2号线换乘"],[-51.,7.,-13.,1.,"洪崖洞","千厮门大桥"],[119.,7.,-13.,-1.,"嘉滨路","洪崖洞"],[-441.,7.,-13.,-1.,"临江门","轨道交通 2号线"],[173.,7.,1054.,1.,"龙门浩","上新街"],[453.,7.,1054.,-1.,"长江索道","南山古道"]]:
		_stop(row)
func _crossing(p:Vector3,width:float):
	for k in range(13):
		var pt:=p+Z*width*(float(k)/13.-.463)
		q.box(pt,Vector3(4.039,.011,width*.041),Color("e6e5da"),"base",false,.0,310.)
	for s:float in [-1.,1.]:
		var v:=p-X*4.42*s+Z*(width*.243*s)
		q.box(v,Vector3(.284,.011,width*.356),Color("f0efdc"),"base",false,.0,270.)
		var mast:=p-X*2.54*s+Z*width*.584*s
		q.tube(mast,mast+Y*3.03,.048,SIGNAL)
		q.box(mast+Y*2.47,Vector3(.173,.548,.291),SIGNAL,"metal",false,.0,134.)
		var lamp:=mast+Y*2.341-X*.094*s
		q.tube(lamp,lamp-X*s*.033,.085,Color("6cff85"),"lamp",137.)
		q.tube(lamp+Y*.253,lamp-X*s*.033+Y*.253,.085,Color("ac3625"),"paint",118.)
		q.box(mast+Y*3.33,Vector3(.09,.764,.764),Color("2e6fa2"),"paint",false,.0,112.)
		q.signboard("行人",mast+Y*3.33-X*.057*s,-s*PI*.5,.22,Color("ffffdc"),false,74.)
func _stop(row:Array):
	var side:float=row[3]
	var p:=Vector3(row[0],row[1],row[2])+Z*side*(8.21 if row[2]!=1054. else 9.)
	var rot:=PI if side>0. else .0
	for j in [-3.9,.1,3.9]:
		q.box(p+X*j+Y*1.37,Vector3(.131,2.74,.148),SIGNAL,"metal")
	q.box(p+Y*2.75,Vector3(9.06,.175,2.45),SIGNAL,"metal")
	q.box(p+Y*2.66,Vector3(8.81,.092,1.176),EDGE,"strip")
	q.box(p+Y*2.88,Vector3(9.12,.129,2.49),RADIO,"paint")
	q.box(p+Y*2.41,Vector3(8.111,.46,.215),RADIO,"metal")
	q.box(p+Y*1.47+Z*side*.12,Vector3(7.86,1.308,.124),Color("436a65"),"glass",true)
	q.signboard(row[4]+"   /   "+row[5],p+Y*2.416-Z*side*.12,rot,.28,EDGE,true,99.)
	for s:float in [-1.,1.]:
		var poster:=p+X*s*1.982+Y*1.431
		q.box(poster,Vector3(3.25,1.163,.172),Color("dfd5bf"),"window",false,.0,144.)
		var text_:String="两 江 游  ·  夜 航\n停靠洪崖洞码头" if side*s>0. else "山 城 观 光 线\n朝天门   —   上新街"
		q.signboard(text_,poster-Z*side*.097,rot,.198,Color("155546"),false,63.)
		q.box(p+X*s*1.97-Z*side*.334+Y*.469,Vector3(3.11,.109,.53),Color("c89369"),"wood")
		for j in [-1.,1.]:q.box(p+X*(s*1.97+j)-Z*side*.334+Y*.211,Vector3(.164,.429,.43),SIGNAL,"metal")
func update_time(_hour:float,dark_level:float):
	dark=dark_level
	pilot.light(dark_level)
	q.time(dark_level)
func _release(ref:Dictionary):
	var obj:Dictionary=ref.car
	if obj.is_empty():return
	obj.sound.stop()
	obj.body.hide()
	spare[ref.kind].append(obj)
	ref.car={}
func _full(ref:Dictionary,pose:Transform3D,dist:float):
	var obj:Dictionary=ref.car
	var bus:bool=ref.kind==5
	if obj.is_empty():
		if spare[ref.kind].is_empty():
			obj=pilot.full(ref.kind,ref.id)
			add_child(obj.body)
		else:obj=spare[ref.kind].pop_back()
		obj.body.show()
		ref.car=obj
		obj.body.reset_physics_interpolation()
	obj.body.transform=pose
	obj.stop.visible=ref.brake and not bus
	var spin:=Basis(X,ref.roll)
	for i in 4:
		var b:Basis=spin*Basis(Y,PI if i%2==0 else 0.)
		if bus:b=b.scaled_local(Vector3.ONE*1.306)
		obj.wheels[i].basis=b
	var sound:AudioStreamPlayer3D=obj.sound
	if not w.silent and not w.testing and dist<44.*44.:
		sound.pitch_scale=ref.pitch*(.658+.033*ref.speed)*(.76 if bus else 1.)
		sound.volume_db=-22.4 if bus else -24.7
		if not sound.playing:sound.play()
	elif sound.playing:sound.stop()
func _advance(dt:float):
	var viewer:Vector3=w.cam.global_position
	var walker:Vector3=w.player.global_position
	var counts:=PackedInt32Array([0,0,0,0,0,0])
	for road in roads:
		var length:float=road.length
		var cars:Array=road.family
		var line:Vector3=road.dir
		var user:Vector3=walker-road.origin
		var path:=user.dot(line)
		var lane:=user.dot(road.right)
		var clear:=absf(lane)>1.78 or path<.0 or path>length or absf(user.y-line.y*path)>1.85 or w.active!=null
		for j in cars.size():
			var ref:Dictionary=cars[j]
			var front:Dictionary=cars[(j+1)%cars.size()]
			var remaining:float=fposmod(float(front.x-ref.x),length)-front.half-ref.half
			var max_speed:float=ref.goal
			if not clear:
				var ahead:float=path-ref.x-ref.half
				if ahead>-.361 and ahead<33.:
					max_speed=minf(max_speed,sqrt(maxf(0.,ahead-2.16)*10.3))
			if remaining<21.:
				max_speed=minf(max_speed,minf(float(front.speed)+maxf(.0,remaining-8.)*.29,sqrt(maxf(0.,remaining-1.66)*13.1)))
			ref.speed=move_toward(ref.speed,max_speed,dt*(6.8 if ref.speed>max_speed else 2.43))
			ref.brake=max_speed<ref.goal-.35
			var travel:float=minf(dt*ref.speed,maxf(.0,remaining-1.6))
			if not clear and path-ref.x>=ref.half:travel=minf(travel,maxf(.0,path-ref.x-ref.half-1.03))
			ref.x=fposmod(ref.x+travel,length)
			var here:Vector3=road.origin+line*float(ref.x)
			var dist:=viewer.distance_squared_to(here)
			if dist>(NEAR2 if ref.car.is_empty() else AWAY2):
				if not ref.car.is_empty():_release(ref)
				if dist>1244.*1244.:continue
				low[ref.kind].set_instance_transform(counts[ref.kind],Transform3D(road.rot,here))
				counts[ref.kind]+=1
				continue
			ref.roll=fposmod(ref.roll-travel/(.441 if ref.kind==5 else .337),TAU)
			_full(ref,Transform3D(road.rot,here),dist)
	for i in counts.size():low[i].visible_instance_count=counts[i]
func _process(dt:float):
	_advance(minf(dt,.09))
