extends RefCounted
## Irregular pond margins and a more secluded understory on the two islands.
## Reference views for water, hanging willows and stone-to-bank transitions:
## https://bbs.zol.com.cn/dcbbs/d167_471225.html
## https://summerpalace.net.cn/laka_spot/detail/357.html
## https://commons.wikimedia.org/wiki/File:Nanhu_Island_in_Kunming_Lake,_Beijing_Summer_Palace.jpg
const Grove=preload("res://scripts/royal_gardens_grove.gd")
const Shore=preload("res://scripts/royal_shore.gd")
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const Iris=preload("res://scripts/royal_shore_iris.gd")
const U:=Vector3.UP
const LION:=Vector2(-527.,-6.)
const RAD:=Vector2(14.,9.)
const FUHAI:=Vector2(-468.,92.)
const ISLAND:=Vector2(-792.,128.)
const HALL:=Rect2(-803.62,120.9,23.24,12.2)
const ENTRY:=Rect2(-796.8,116.,9.6,6.7)
const SECTIONS:=282
var grove:Grove
var shore:Shore
var rng:=RandomNumberGenerator.new()
var ground:=FastNoiseLite.new()

func build(parent:Node3D,forest:Grove,coast:Shore)->void:
	grove=forest
	shore=coast
	rng.seed=144538
	ground.seed=42312
	ground.frequency=.433
	ground.fractal_octaves=3
	Iris.new().prepare(grove.batch)
	_bank(parent)
	_rockery()
	_lotus_pool()
	_blessings()
	_hanxu()

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _n(q:Vector2)->float:return ground.get_noise_2dv(q)
func _pos(q:Vector2,y:float)->Vector3:return Vector3(q.x,y,q.y)
func _q(a:float,d:=.0)->Vector2:return LION+Vector2.from_angle(a)*(RAD+Vector2.ONE*d)

func _bush(q:Vector2,y:float,size:float)->void:
	var s:=size*.5
	grove.batch.place("shrub"+str(rng.randi_range(0,1)),_pos(q,y-.047),s,_rf(.721,.947),
		rng.randf()*TAU,Color.WHITE)
	grove.shrub_count+=1

func _karst(q:Vector2,y:float,size:float,rise:float,angle:float,index:int,tilt:=Vector3.UP)->void:
	var tint:=Color(.62,_rf(.53,.87),_rf(.6,.93),rng.randf())
	grove.batch.place("karst"+str(index),_pos(q,y),size,rise,angle,tint,tilt.normalized())
	grove.karst_count+=1

func _water_stone(q:Vector2,y:float,size:float,ratio:float,angle:float)->void:
	var slant:=Vector3(.18*sin(angle),1.,.16*cos(angle)).normalized()
	var tone:=Color(_rf(.23,.72),_rf(.573,.946),rng.randf(),_rf(.23,.78))
	var key:="riprap" if size<1.135 else "stone"
	grove.batch.place(key+str(rng.randi_range(0,5)),_pos(q,y),size,ratio,angle,tone,slant)
	shore.stones+=1

func _iris(q:Vector2,y:float,diameter:float,golden:=true)->void:
	var c:=Color(_rf(.742,1.),rng.randf(),rng.randf(),1.)
	grove.batch.place("flag" if golden else "iris",_pos(q,y),diameter,_rf(.741,1.092),rng.randf()*TAU,c)
	grove.shrub_count+=1

func _spread(a:float)->float:
	var axis:=Vector2.from_angle(a)
	var g:=cos(3.*a-.714)*.35+sin(5.*a+1.2)*.18+cos(8.*a+.437)*.163+.227*sin(a*11.+1.22)
	var close:=_n(_q(a))
	var rough:=_n(_q(a)*2.826)
	return clampf(.824+g+.317*close+.124*rough+.272*maxf(.0,-axis.x),.203,1.793)

func _dry(a:float)->float:
	var p:=_q(a)
	var terrace:=1.-smoothstep(-521.,-517.,p.x)
	return .336+terrace*(1.05+.816*smoothstep(-.44,.63,_n(p*.709)))

func _height(a:float)->float:
	var shade:=_n(_q(a)*.53)
	var head:=smoothstep(-521.,-517.,_q(a).x)
	return lerpf(.283+.17*shade+.082*sin(3.*a-.94)+.147*_spread(a),.207+.061*shade,head)

func _bank(parent:Node3D)->void:
	var s:=Surface.new()
	for i in SECTIONS+1:
		var a:=TAU*i/SECTIONS
		var d:=Vector2.from_angle(a)
		var land:=_dry(a)
		var toe:=_spread(a)
		var top:=_height(a)
		# A low exposed mud shelf, fissured face and crest receding into the
		# same datum as the old promenade. The collider stays at radius+.35.
		var profile:=[
			Vector3(-toe-.48,.041,.0),Vector3(-toe-.21,.086,.02),
			Vector3(-toe,.123,.06),Vector3(-toe*.78,.156,.17),
			Vector3(-toe*.52,lerpf(.134,top,.49),.27),
			Vector3(-toe*.32,lerpf(.135,top,.76),.424),Vector3(-.061,top-.028,.611),
			Vector3(.057,top,.782),Vector3(land*.317,top*.86,.86),
			Vector3(land*.516,top*.596,.974),Vector3(land*.79,top*.341,.817),
			Vector3(land,.013,.716)]
		for j in profile.size():
			var pair:Vector3=profile[j]
			var q:=_q(a,pair.x)
			var crumb:=_n(q*3.71)
			var growth:=_n(q*.634)
			var y:=pair.y+crumb*.047*smoothstep(.0,3.,float(j))
			var local:=q+d*crumb*.047
			if j==profile.size()-1:y=.021
			var normal:Vector3=(U+Vector3(d.x,0.,d.y)*[-.17,-.41,-.33,-.56,-.646,-.591,-.368,-.037,.245,.43,.195,.04][j]).normalized()
			var occlusion:=clampf(.733+.14*growth+.213*pair.z,.441,1.)
			s.vertex(_pos(local,y),normal,Vector2(a,pair.x),Color(pair.z,occlusion,.45+.26*crumb,1.))
	s.stitch(0,SECTIONS+1,12)
	var shelf:=MeshInstance3D.new()
	shelf.name="LionGroveMudbank"
	shelf.mesh=s.finish(grove.batch.bank)
	shelf.visibility_range_end=264.
	shelf.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(shelf)
	for i in 91:
		var a:=TAU*(i+_rf(-.36,.36))/91.
		var toe:=_spread(a)
		var land:=_dry(a)
		var tall:=_height(a)
		var shade:=_n(_q(a)*.719)
		var close:=_q(a).x> -518.
		if rng.randf()<.639+.287*shade:
			var w:=_rf(.36,1.54)*(.641 if close else 1.)
			var q:=_q(a,-.663*toe)
			_water_stone(q,.131,w,_rf(.636,1.074),a+_rf(-1.25,1.16))
			for j in rng.randi_range(2,5):
				var pp:=_q(a+_rf(-.057,.053),-toe*_rf(.337,1.336))
				_water_stone(pp,.117,w*_rf(.166,.537),_rf(.614,1.139),a+.566*j)
		if rng.randf()<.523+.283*shade:
			for j in rng.randi_range(2,5):
				var q:=_q(a+_rf(-.041,.044),-toe*_rf(.92,1.35))
				var w:=_rf(.299,.664) if close else _rf(.426,.813)
				shore._sprig("rush" if j%2 else "drape",_pos(q,.074),w,_rf(.627,.951))
			if i%3==1:_iris(_q(a,-toe-.096),.086,_rf(.413,.933),i%2==0)
		if close:continue
		if i%4==2 and shade>.051:
			_bush(_q(a,land*.853),tall*.123,_rf(.463,1.053))
		for j in rng.randi_range(2,5):
			var phi:=a+_rf(-.067,.061)
			var q:=_q(phi,_dry(phi)*_rf(.46,.89))
			var kind:String=["blade","fern","violet","briar"][rng.randi_range(0,3)]
			grove.herb(kind,q,_height(phi)*.209,_rf(.363,.871),_rf(.633,.966))

func _rockery()->void:
	# Fill the former collision footprints with low, interlocking limestone.
	# Vary the dip and stretch so the fissures do not align in parallel.
	for row in [[-541.1,-11.5,2.61,.82,1.7,2],[-542.55,-9.39,3.08,.85,.07,0],
		[-538.67,-4.63,2.72,.789,1.786,1],[-539.54,-14.45,2.82,.81,2.55,2],
		[-538.87,-16.42,3.45,.74,.43,1],[-536.18,-15.42,2.265,.58,1.47,0],
		[-533.79,-16.78,2.44,.61,2.59,0],[-543.22,-18.57,2.94,.784,.63,2],
		[-546.1,-10.26,2.191,.727,-.38,1],[-540.4,-1.5,1.574,.87,1.31,2],
		[-537.8,-1.4,2.138,.586,1.49,1],[-533.64,-8.32,1.294,.756,1.08,0],
		[-528.85,-14.57,1.488,.76,-.57,2],[-523.97,1.96,1.451,.63,2.26,1]]:
		var at:Vector2=Vector2(row[0],row[1])
		var radius:float=row[2]
		var tilt:=Vector3(_rf(-.269,.31),1.,_rf(-.37,.25))
		_karst(at,.094,radius,row[3],row[4],row[5],tilt)
		for j in 7:
			var dir:=Vector2.from_angle(j*2.399963+row[4])
			var p:=at+dir*radius*_rf(.206,.522)
			if j<4:_water_stone(p,.115,radius*_rf(.191,.586),_rf(.46,1.146),rng.randf()*TAU)
			else:grove.herb("fern" if j%2 else "blade",p,.08,_rf(.387,.891),_rf(.634,.933))
	for row in [[-545.18,-7.13,"pine",.896],[-545.51,-15.93,"juniper",.817],[-540.46,-20.01,"pine",.697],
		[-533.8,-19.73,"poplar",.791],[-525.78,-18.18,"willow",.757],[-519.9,-19.38,"juniper",.653],
		[-538.91,3.88,"willow",.716],[-531.81,5.91,"blossom",.689],[-522.12,5.481,"pine",.761],
		[-511.68,-19.61,"blossom",.723]]:
		grove.tree(row[2],Vector2(row[0],row[1]),-.077,row[3],2.27,true)
	for i in 69:
		var p:=Vector2(_rf(-547.5,-522.2),_rf(-21.2,-16.51))
		if p.distance_to(Vector2(-537.1,-17.3))<2.:continue
		if i%8==5:_bush(p,.014,_rf(.53,1.23))
		else:grove.herb("briar" if i%2 else "fern",p,.008,_rf(.336,.916),_rf(.611,.917))

func _lotus_pool()->void:
	var perches:=PackedVector3Array()
	# Shorter leaves along the footpath, taller buds on the sheltered side.
	for row in [[56.,.92,3.4,3.19],[94.,.96,3.7,4.43],[137.,1.04,3.3,3.31],
		[213.,.825,2.45,2.64],[273.,.978,4.53,2.83],[313.,.682,3.15,2.43]]:
		var a:=deg_to_rad(row[0])
		var half:float=row[3]
		var n:=ceili(half/.784)
		for i in range(-n,n+1):
			var k:=i/float(n)
			var f:=sqrt(maxf(.0,1.-k*k))
			var t:=a+k*half/Vector2(RAD.x*sin(a),RAD.y*cos(a)).length()
			for j in ceili(f*row[2]/.728):
				if rng.randf()<.219:continue
				var theta:=t+_rf(-.027,.027)
				var q:=_q(theta,-_spread(theta)-_rf(.831,1.193)-.742*j)
				if q.distance_to(Vector2(-536.5,-8.91))<3.49:continue
				var index:int=[2,2,2,2,2,1,0,3,4,5][rng.randi_range(0,9)]
				var size:=_rf(.673,1.096)
				var rise:float=_rf(.689,1.087)*row[1]
				var yaw:=rng.randf()*TAU
				var p:=_pos(q,.109)
				var ink:=Color(1.,rng.randf(),1.,1.)
				grove.batch.place("lotus"+str(index),p,size,rise,yaw,ink)
				if index!=2 and j==1:
					var tip:=p+grove.batch.pegs[index].rotated(U,yaw)*Vector3(size,size*rise,size)
					if perches.is_empty() or perches[-1].distance_to(tip)>.941:perches.append(tip)
				shore.lotuses+=1
	if perches.size()>2:shore.perches.append(perches)

func _blessings()->void:
	# A dark background on the rear of the island permits the pavilion's
	# bright columns to read from the north quay without a tree at the door.
	for row in [[-483.6,98.07,"pine",.697],[-480.32,100.61,"juniper",.781],
		[-478.31,102.4,"poplar",.819],[-456.56,101.51,"round",.739],
		[-452.64,98.52,"pine",.795],[-449.82,89.36,"blossom",.476]]:
		grove.tree(row[2],Vector2(row[0],row[1]),.059,row[3],2.42,true)
	for side:float in [-1.,1.]:
		for j in 126:
			var delta:=Vector2(side*_rf(11.62,21.41),_rf(-11.16,11.17))
			if (delta/Vector2(21.29,13.32)).length()>1.:continue
			# Leave the two white screen walls and their circular doors clear.
			if absf(delta.x)<16.97 and absf(delta.y-1.41)<2.11:continue
			var q:=FUHAI+delta
			if j%17==0:_bush(q,.083,_rf(.516,1.328))
			elif j%11==1:_water_stone(q,.117,_rf(.476,1.682),_rf(.43,1.219),rng.randf()*TAU)
			else:grove.herb("aster" if j%7==3 else "fern",q,.082,_rf(.341,.936),_rf(.57,.87))
	for j in 102:
		var a:=TAU*(j+_rf(-.34,.34))/102.
		var dir:=Vector2.from_angle(a)
		var p:=FUHAI+dir*Vector2(84.,58.)
		if absf(p.x+468.)<12. and p.y<47.:continue
		if absf(p.x+442.)<5.32 and p.y<46.:continue
		if _n(p*.417)<-.037:continue
		for k in rng.randi_range(3,8):
			var u:=a+_rf(-.021,.021)
			var at:Vector2=FUHAI+Vector2.from_angle(u)*(Vector2(84.,58.)-Vector2.ONE*_rf(.53,1.49))
			if k==2:_iris(at,.071,_rf(.626,1.183),j%3!=1)
			elif k==0:_water_stone(at,.138,_rf(.574,1.28),_rf(.451,.91),u)
			else:shore._sprig("blade" if k%3 else "drape",_pos(at,.086),_rf(.369,.695),_rf(.667,.933))
	# A little marsh iris beside the actual visitor point, leaving the
	# centre of the composition open to the reflections.
	for row in [[-450.36,37.1,.78],[-449.11,36.73,.67],[-447.8,37.5,.564],
		[-440.15,38.46,.687],[-439.72,38.9,.87],[-438.85,39.16,.691]]:
		_iris(Vector2(row[0],row[1]),.075,row[2],row[2]<.76)

func _safe(q:Vector2,margin:float)->bool:
	if HALL.grow(margin).has_point(q) or ENTRY.grow(margin).has_point(q):return false
	var dock:=Geometry2D.get_closest_point_to_segment(q,Vector2(-779.,135.),Vector2(-789.,135.))
	return dock.distance_to(q)>1.57+margin

func _hanxu()->void:
	# Keep the north gate, the verandah, and the route from the bridge free.
	# A narrow juniper and a smaller willow occupy only the far west tip.
	grove.tree("juniper",Vector2(-777.54,126.87),.378,.634,1.,true)
	grove.tree("willow",Vector2(-806.43,128.41),.378,.371,1.,true)
	grove.tree("juniper",Vector2(-798.23,136.92),.387,.574,1.,true)
	for row in [[-805.09,123.91,1.754,.73],[-805.51,131.67,1.778,.86],
		[-799.61,119.97,1.023,.841],[-785.91,119.15,.814,.569],
		[-778.21,124.71,1.383,.87],[-777.91,129.46,1.147,.674],
		[-795.48,137.2,1.662,.646],[-802.21,135.47,1.378,.713]]:
		var q:=Vector2(row[0],row[1])
		if _safe(q,row[2]*.44):
			_water_stone(q,.438,row[2],row[3],rng.randf()*TAU)
			for i in 6:
				var at:Vector2=q+Vector2.from_angle(i*2.4)*row[2]*_rf(.27,.717)
				if _safe(at,.211):grove.herb("fern" if i%2 else "violet",at,.399,_rf(.251,.538),.752)
	for i in 173:
		var a:=i*2.39996
		var q:=ISLAND+Vector2.from_angle(a)*(Vector2(16.,11.)-Vector2.ONE*_rf(.6,1.93))
		if not _safe(q,.616):continue
		if i%7==1:_bush(q,.399,_rf(.39,.77))
		else:grove.herb("fern" if i%3==2 else "blade",q,.391,_rf(.361,.769),.873)
