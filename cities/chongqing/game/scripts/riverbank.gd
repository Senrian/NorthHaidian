extends Node3D
## Continuous intertidal cross sections beneath four promenades.
const Craft=preload("res://scripts/craft.gd")
const Seed=preload("res://scripts/bank_flora.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const GOLD=Color("ffc274")
const BEIGE=Color("cbb594")
const DARK=Color("334148")
const RUST=Color("745047")
const PALE=Color("f7e6c1")
const SLATE=Color("88847a")
var w
var q:=Craft.new(self)
var flora:=Seed.new()
var noise:=FastNoiseLite.new()
var rnd:=RandomNumberGenerator.new()
var nodes:=[]
var cliffs:=0
var area:=[]
func build(world):
	w=world
	rnd.seed=19720327
	noise.seed=528175
	noise.frequency=.0291
	noise.fractal_octaves=4
	flora.build(self,w)
	for span in [[-2080.,620.,-36.,-1.,-210.,.91],[-2218.,1854.,-380.,1.,-42.5,1.71],[-2078.,620.,575.,1.,-4044.,1.48],[-2279.,1905.,1000.,-1.,483.,1.45]]:
		_river(span)
	_headland()
	_lookouts()
	_ledges()
	_headwaters()
	_understory()
	flora.finish()
	q.finish()
	print("[Banks] ",q.made," edge fittings and ",cliffs," beach strips")
func stops()->Array:return nodes
func update_time(_hour:float,dark:float):
	var wet:=1. if w.weather==2 else .131
	q.time(dark,wet)
	flora.wetness(wet)
func _river(row:Array):
	var x:float=row[0]
	while x<row[1]-.02:
		var x2:=minf(x+144.,row[1])
		_profile(Vector3(x,7,row[2]),Vector3(x2,7,row[2]),Z*row[3],row[5],row[4])
		x=x2
func _extent(p:Vector3,direction:Vector3,sc:float,port:float)->Vector2:
	var rhythm:=noise.get_noise_2d(p.x*.54,p.z*.56)
	var grit:=noise.get_noise_2d(p.x*3.83,p.z*4.1)
	var amplitude:=smoothstep(8.,31.,absf(p.x-port))
	if absf(port)>13000.:amplitude=1.
	var ledge:=clampf((.66+rhythm*1.63)*(.82+grit*.82),.03,1.3)
	var d:float=(7.1+ledge*14.2+rhythm*4.+grit*2.2)*sc
	if p.z< -345.:
		d=minf(d,21.6+grit*.75)
	if p.z> -64. and p.z<1.:d=minf(d,17.)
	if p.z>910.:d=minf(d,28.)
	return Vector2(lerpf(1.01,maxf(4.263,d),amplitude),amplitude*ledge)
func _profile(a:Vector3,b:Vector3,out:Vector3,sc:float,port:float):
	cliffs+=1
	var d:=a.distance_to(b)
	var steps:=ceili(d/2.676)
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var idx:=PackedInt32Array()
	var lean:=b-a
	lean.y=0.
	var green:=Color("adc384")
	var brown:=Color("dbbb9f")
	var light:=Color("f1dfc0")
	var rock:=Color("898071")
	var shadow:=Color("797774")
	var seams:=PackedVector3Array()
	for i in steps+1:
		var p:=a.lerp(b,float(i)/steps)
		var e:=_extent(p,out,sc,port)
		var s:=e.x
		var g:=e.y
		var y:=noise.get_noise_2d(p.x*1.71,p.z*1.71)
		var tone:=.84+.16*y
		var n:=rnd.randf()
		var lip:=p-out*.133-Y*(3.87-g*2.2)
		var flower:=p+out*(s*.254)-Y*(4.67-g*1.93-y*.466)
		var belt:=p+out*(s*.684)-Y*(5.54-g*.993-y*.67)
		var foot:=p+out*(s*.952)-Y*(6.658-y*.42)
		var wave:=p+out*(s*1.118)-Y*(7.346-y*.36)
		var end:=p+out*(s*1.44)-Y*8.54
		vertices.append_array(PackedVector3Array([lip,flower,belt,foot,wave,end]))
		for c:Color in [green,green.lerp(brown,.33),brown,light,rock,shadow]:colors.append(c*clampf(tone+rnd.randf_range(-.122,.078),.61,1.))
		seams.append(p+out*.462-Y*.56)
		if i>0:
			for j in 5:
				var u:=(i-1)*6+j
				idx.append_array(PackedInt32Array([u,u+1,u+6,u+6,u+1,u+7]))
		if i==steps or s<2.44 or absf(p.x-port)<15.:continue
		var prime:=p.x> -1520. and p.x<1450.
		if g>.49 and i%2==1 and s>6.46:
			var z:=flower.lerp(belt,.17)
			if n>.86 and (absf(p.z)>300. or absf(p.x)>118.):
				w.tree(z-Y*.63,rnd.randf_range(3.4,8.6),6 if i%3==1 else 5)
			elif n>.33:
				w.tree(z-Y*.49,rnd.randf_range(1.7,4.09),8)
			if prime:flora.sprout(z-Y*.269,rnd.randf_range(.74,1.6))
		if prime and g>.318 and i%2==0:
			flora.tuft(belt.lerp(flower,rnd.randf_range(.02,.53))-Y*.141,rnd.randf_range(.36,.66))
		if s>4.1:
			if rnd.randf()<.57:flora.rock(foot.lerp(wave,rnd.randf())-Y*.086,rnd.randf_range(1.13,3.7))
			if n<.487:flora.rock(flower.lerp(belt,rnd.randf())-Y*.21,rnd.randf_range(1.19,2.7))
			if prime and i%2==0:
				for k in 3:
					var r:=foot.lerp(belt,rnd.randf())+lean.normalized()*rnd.randf_range(-1.2,1.2)
					flora.rock(r,rnd.randf_range(.25,.91))
	var surface:=q.surface(vertices,idx,flora.bank,colors)
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Hide the exposed joint between revetment and promenade behind the stone cap.
	if "headland" not in area:
		q.beam(a+out*.49-Y*.708,b+out*.49-Y*.708,.151,.159,SLATE,"stone")
		q.beam(a+out*.557-Y*.661,b+out*.557-Y*.661,.068,.087,GOLD,"glow")
		q.beam(a+out*.36-Y*1.832,b+out*.36-Y*1.832,.29,.082,RUST,"metal")
		var n:=ceili(d/14.23)
		for i in n:
			var p:=a.lerp(b,(i+.39)/n)+out*.474
			if absf(p.x-port)<9.:continue
			q.box(p-Y*1.41,Vector3(.49,2.69,.38),BEIGE,"mason")
			q.box(p-Y*1.126+out*.231,Vector3(.206,.541,.186),GOLD,"lamp")
func _path_surface(poly:PackedVector2Array,h:float):
	var v:=PackedVector3Array()
	var c:=PackedColorArray()
	var idx:=Geometry2D.triangulate_polygon(poly)
	for p in poly:
		v.append(Vector3(p.x,h,p.y))
		c.append(Color("d9cdbc"))
	if idx.size()>0 and (v[idx[1]]-v[idx[0]]).cross(v[idx[2]]-v[idx[0]]).y>0.:idx.reverse()
	var top:=q.surface(v,idx,q.mat("tile"),c,true)
	top.layers=2
func _headland():
	# The plaza fans out from the original stairs instead of ending at a row of rectangular quays.
	var points:=[Vector2(620,-36),Vector2(709,-31),Vector2(774,-22),Vector2(829,-11),Vector2(886,-3),Vector2(934,27),Vector2(979,55),Vector2(1018,94),Vector2(1045,131),Vector2(1064,173),Vector2(1077,212),Vector2(1082,245),Vector2(1081,283),Vector2(1074,317),Vector2(1060,349),Vector2(1036,383),Vector2(1004,419),Vector2(971,446),Vector2(935,469),Vector2(891,492),Vector2(825,521),Vector2(763,542),Vector2(690,562),Vector2(620,575)]
	var poly:=PackedVector2Array(points)
	poly.append_array(PackedVector2Array([Vector2(620,462),Vector2(882,462),Vector2(882,364),Vector2(1006,364),Vector2(1006,320),Vector2(1046,320),Vector2(1046,156),Vector2(1006,156),Vector2(1006,96),Vector2(882,96),Vector2(882,0),Vector2(620,0)]))
	_path_surface(poly,7.)
	area.append("headland")
	for j in points.size()-1:
		var a:=Vector3(points[j].x,7.,points[j].y)
		var b:=Vector3(points[j+1].x,7.,points[j+1].y)
		var dir:=(b-a).normalized()
		var out:=Y.cross(dir)
		q.beam(a-Y*3.49,b-Y*3.49,1.,6.98,Color("95816a"),"mason",true)
		q.beam(a-Y*.422,b-Y*.422,1.28,.748,Color("dac6aa"),"stone")
		q.beam(a-Y*.493+out*.613,b-Y*.493+out*.613,.154,.116,GOLD,"glow")
		q.rail(a,b,2.791,true,BEIGE)
		for k in 2:
			var s:Vector3=a.lerp(b,(k+.29)*.5)
			var c:=s-out*7.
			if j in [10,11,12]:
				_post(c-out*1.1)
			elif k==0:
				w.district.treebox(c,rnd.randf_range(6.1,11.11),0 if j%2 else 5)
				_post(c+dir*3.89)
			q.beam(s+out*.491,s+out*.491-Y*7.3,1.23,.66,BEIGE,"wall")
		if j not in [10,11,12]:_profile(a,b,out,.881,-99999.)
		else:
			# Fan-shaped flood steps, outside the safety barrier.
			for k in 24:
				var drop:=.299*(k+1)
				var offset:=out*float(k+1)*1.23-Y*drop
				q.beam(a+offset-dir*k*.194,b+offset+dir*k*.19,1.34,.452,BEIGE.lerp(SLATE,k*.035),"stone")
				if k%4==1:q.beam(a+offset-Y*.08+out*.66,b+offset-Y*.08+out*.66,.05,.09,GOLD,"strip")
	area.clear()
	_square()

func _post(p:Vector3):
	w.district.lamp(p,Z,true)
	for j in 3:q.tube(p+Y*(.82+j*.19),p+Y*(.929+j*.19),.099,BRASS,"paint",113.)
const BRASS=Color("b88938")
func _square():
	var tip:=Vector3(1067.,7.013,237.)
	var p:=Vector3(937.,7.,224.)
	var rock:=p+X*14.-Z*23.
	# A fragment of the old city wall frames the way from Raffles City to the quay.
	q.box(rock+Y*2.36,Vector3(4.6,4.72,23.9),Color("997362"),"mason",true)
	q.box(rock+Y*4.83,Vector3(4.86,.27,24.29),Color("bface7").lerp(BEIGE,.81),"stone")
	for j in 19:
		var crest:=rock+Y*5.267+Z*(j-9)*1.252
		q.box(crest+X*1.987,Vector3(.642,.712,.866),Color("957b63"),"mason")
		q.box(crest+X*1.987+Y*.38,Vector3(.755,.11,.97),BEIGE,"slate")
	for s:float in [-1.,1.]:
		var wall:=rock+X*2.362*s
		q.box(wall+Y*2.77,Vector3(.218,2.276,9.921),Color("8e7661"),"wall")
		q.box(wall+X*s*.107+Y*2.77,Vector3(.122,2.02,9.72),Color("dfcca9"),"slate")
		q.signboard("古  渝  雄  关",wall+X*s*.175+Y*2.68,s*1.571,1.412,Color("822e18"),true,185.)
		for j in range(-5,6):
			var u:=wall+Z*j*2.047+X*s*.71
			q.tube(u,u+Y*.234,.125,DARK,"metal")
			q.tube(u+Y*.245,u+Y*.284,.119,GOLD,"lamp")
		_post(rock+Z*s*13.22)
		for j in range(9):
			for side:float in [-1.,1.]:
				var edge:Vector3=p+Z*(33.*side)+X*float(j)*10.1+Z*(abs(j-4)*.542*side)
				if side<0 and j<3:continue
				var mid:=edge+Z*side*1.7
				if s>0:
					if j%2==0:_planter(mid,8.9,3.85)
					else:
						w.district.bench(edge,PI if side<0. else 0.)
						_post(edge+X*3.26)
		for i in 5:
			var center:=tip-X*8.9+Z*s*(23.6+i*5.4)
			if i%2==0:_post(center)
	for x in range(900,1072,5):
		var t:=float(x-900)/172.
		for z in [-1.,1.]:
			var d:=20.-13.*t
			var pn:=Vector3(x,7.022,235.+z*d)
			var tn:=Vector3(x+5.05,7.022,235.+z*(d-.38))
			q.beam(pn,tn,.38,.022,Color("c7b282"),"stone",false,222.)
			if x%10==0:q.tube(pn+Y*.019,pn+Y*.048,.109,GOLD,"strip",146.)
	for k in range(64):
		var a:=k*TAU/64.
		var b:=(k+1)*TAU/64.
		var dir:=Vector3(cos(a),0,sin(a))
		var dir2:=Vector3(cos(b),0,sin(b))
		var ctr:=tip-X*55.23
		for d in [12.71,13.08,15.93]:
			q.beam(ctr+dir*d+Y*.016,ctr+dir2*d+Y*.016,.167,.029,BRASS,"paint",false,141.)
		q.beam(ctr+dir*13.24+Y*.022,ctr+dir*(15.62 if k%4==0 else 14.05)+Y*.022,.127,.03,GOLD if k%4==0 else RUST,"paint",false,128.)
	for k:float in [48.,76.,114.,141.,370.,398.,417.,446.]:
		var face:=1. if k>231. else -1.
		for x in range(905,992,21):
			var z:=k+face*(974.-x)*.291
			if (x>945 and absf(z-234.)>161.) or absf(z-234.)>183.:continue
			if _within(x,z):
				_planter(Vector3(x,7.,z),14.16,4.95)
	_guidepost(tip-X*9.34-Z*10.,PI*.5,"朝天门","嘉陵江      /      长  江")
	nodes.append({"name":"朝天门 · 古渝雄关","pos":rock+X*13.+Z*4.+Y*.065,"look":rock+Y*2.841,"desc":"从旧城墙旁的石刻出发，穿过广场去看两江交汇，转身能看到来福士的八座塔楼。"})
	w.district.q.finish()
func _within(x:float,z:float)->bool:
	if x<1000. and z>100. and z<356.:return true
	if x<932. and z>59. and z<440.:return true
	if x<973. and z>77. and z<405.:return true
	return false
func _guidepost(p:Vector3,angle:float,top:String,bottom:String):
	var r:=Basis(Y,angle)
	var dir:=r.z
	for s in [-1.,1.]:
		q.box(p+r.x*s*1.329+Y*1.112,Vector3(.13,2.224,.117),DARK,"metal",true,angle)
	q.box(p+Y*1.6,Vector3(2.921,1.278,.169),Color("22483d"),"paint",false,angle)
	q.box(p+Y*2.28,Vector3(3.16,.13,.31),BRASS,"metal",false,angle)
	for sign:float in [-1.,1.]:
		var rot:=angle if sign>0. else PI+angle
		q.signboard(top,p+dir*.091*sign+Y*1.77,rot,.405,PALE,true,118.)
		q.signboard(bottom,p+dir*.091*sign+Y*1.268,rot,.175,Color("f4ce91"),false,94.)
func _planter(p:Vector3,wide:float,d:float):
	q.box(p+Y*.32,Vector3(wide,.667,d),Color("bead91"),"stone",true)
	q.box(p+Y*.661,Vector3(wide+.216,.119,d+.236),BEIGE,"slate")
	q.box(p+Y*.729,Vector3(wide-.391,.054,d-.393),Color("8e844d"),"leaf")
	q.beam(p-X*wide*.49+Y*.554-Z*(d*.5+.039),p+X*wide*.49+Y*.554-Z*(d*.5+.039),.033,.054,GOLD,"strip",false,188.)
	w.tree(p+Y*.677,rnd.randf_range(6.,11.),0)
	var bushes:=ceili(wide*.857)
	for i in bushes:
		var t:=p+X*(rnd.randf_range(-.39,.39)*wide)+Z*rnd.randf_range(-.33,.33)*d+Y*.73
		w.tree(t-Y*.154,rnd.randf_range(.74,1.52),8)
		if i%3==1:flora.sprout(t,.94)
		if i%3==0:flora.flower(t+X*.276,.317)
func _lookouts():
	# Bands of planted public space behind the Jiangbeizui viewing edge.
	for x in range(-2057,1750,32):
		if x>=1482 and x<=1617:continue
		if absf(x+42.5)<26. or absf(x-190.)<27. or absf(x)<13. or absf(x+310.)<11. or absf(x-320.)<13.:continue
		var p:=Vector3(x,7.,-403.)
		_planter(p,17.,6.2)
		if absf(x)<421.:
			q.box(p+X*10.+Y*.61,Vector3(1.123,1.187,.65),DARK,"metal",true)
			q.box(p+X*10.+Y*1.274,Vector3(1.27,.146,.713),Color("ab8974"),"wood")
	for s:float in [-1.,1.]:
		for x in [-190.,-154.,103.,143.,242.,278.,380.,414.,687.,933.,-1277.,-1221.,-1177.]:
			var a:=Vector3(x+s*8.,7.,-398.)
			if absf(x)<377. and s>0.:w.district.bench(a,PI)
			q.box(a+Z*1.888+Y*.018,Vector3(7.9,.021,.319),SLATE,"slate",false,.0,144.)
	for x in range(-1451,1754,33):
		if x>=1482 and x<=1617:continue
		if absf(x-382.)<26. or absf(x-539.)<24. or absf(x-483.)<29. or absf(x+119.)<26. or absf(x-921.)<38.:continue
		_planter(Vector3(x,7.,1037.),19.7,6.8)
	w.district.q.finish()
	_guidepost(Vector3(57.,7.,-391.984),.0,"江北嘴","嘉陵江岸     ·     千厮门桥")
	_guidepost(Vector3(334.,7.,1019.763),PI,"南滨路","龙门浩    ·    长江索道")
	_guidepost(Vector3(-246.,7.,-29.),.0,"洪崖洞码头","两江游船     ·     观光步道")
func _ledges():
	for upper in [0,1]:
		var z:=465. if upper==0 else 1115.
		var sign:=1. if upper==0 else -1.
		var h:=53. if upper==0 else 42.
		for x in range(-1953,1669 if upper else 531,17):
			if upper==0 and (x>=376 or (x< -531 and x> -845) or absf(x+974.)<32. or absf(x+246.)<33. or absf(x-358.)<34.):continue
			if upper==1 and (x> -69 and x<335 or absf(x-380.)<27. or absf(x+119.)<29. or absf(x-921.)<24. or absf(x-539.)<42.):continue
			var p:=Vector3(x,h,z)
			if upper==0 and x> -1850.:w.tree(p+Z*5.1-Y*13.,rnd.randf_range(6.,13.),8 if x%2 else 5)
			for k in range(4):
				var c:=p+X*(k*4.)+Z*(sign*1.249)
				flora.rock(c-Y*rnd.randf_range(2.7,7.),rnd.randf_range(5.4,9.53))
				var pos:=c+Z*2.*sign-Y*rnd.randf_range(2.,5.)
				if k%2==1:w.tree(pos,rnd.randf_range(3.4,6.9),8)
				if k%2==0:flora.sprout(pos,2.)
				if k%3==1:
					var far:=p+X*(k*4.)+Z*sign*2.
					q.beam(far-Y*4.,far-Y*5.,1.26,3.47,Color("7a7568"),"stone",false,330.)
func _headwaters():
	# Fill in the shadow under the distant ridge and close the river beyond the mapped area.
	var bends:=[[-2280.,-1.]]
	if not w.modules.has("arch"):bends.append([1930.,1.])
	for pair in bends:
		var x:float=pair[0]
		var sign:float=pair[1]
		var v:=PackedVector3Array()
		var c:=PackedColorArray()
		var idx:=PackedInt32Array()
		for i in 171:
			var z:=-1480.+i*22.
			var a:=Vector3(x,39.,z)
			var hill:=noise.get_noise_2d(x*.356,z*.124)
			var b:=Vector3(x-sign*(53.+48.*hill),-11.,z)
			var ridge:=a+X*sign*56.+Y*(34.+hill*41.)
			v.append_array(PackedVector3Array([ridge,a,b]))
			c.append_array(PackedColorArray([Color("718366"),Color("7f865f"),Color("564d46")]))
			if i>0:
				var j:=(i-1)*3
				for k in 2:idx.append_array(PackedInt32Array([j+k,j+k+1,j+k+3,j+k+3,j+k+1,j+k+4]))
		q.surface(v,idx,flora.bank,c).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _understory():
	var m=w.hill
	for j in range(3,445):
		var p:Vector3=m.points[j]
		var v:Vector3=m.points[j+1]-m.points[j-1]
		var n:=v.cross(Y).normalized()
		for s:float in [-1.,1.]:
			var a:=p+n*s*rnd.randf_range(2.07,3.23)
			a.y=m.height(a.x,a.z)-.13
			if not m._clear(a.x,a.z,1.83):continue
			var y:=noise.get_noise_2d(a.x*2.133,a.z*1.461)
			var hill:=1.+y*.7
			if y<.14:flora.tuft(a,rnd.randf_range(.258,.689))
			if y>.12 and j%3==0:flora.sprout(a-Y*.14,rnd.randf_range(.692,1.704))
			if j%4==3:flora.flower(a+X*s*.289,rnd.randf_range(.167,.362))
			if j%2==0:flora.rock(a+X*s*.87-Y*.19,rnd.randf_range(.36,1.43))
			if y>.09 and j%3==0:
				var b:=a+X*s*rnd.randf_range(5.5,8.9)
				b.y=m.height(b.x,b.z)-.63
				if m._clear(b.x,b.z,4.2):flora.rock(b,3.47*hill)
