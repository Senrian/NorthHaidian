extends RefCounted
## A local fold, a scree fan and isolated short dry stone courses. The bank
## grows from the surveyed metre grid. Only the tall outcrops are collidable.
const Hill=preload("res://scripts/baiwang.gd")
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
const CLIFFS:=[
	[[22,41,1.42],[61,72,1.48],[101,116,2.17],[119,153,3.08],[158,174,1.73],
	 [184,215,2.23],[226,247,1.62],[268,301,2.66]],
	[[32,56,1.64],[73,92,1.97],[94,110,2.39],[117,151,2.87],[155,172,2.67],
	 [180,198,2.37],[200,214,2.72]]]
const WALLS:=[
	[[22,30],[53,64],[94,108],[120,128],[139,158],[186,196],[205,213],[266,287],[292,300]],
	[[36,51],[67,80],[98,108],[119,139],[147,162],[178,192],[207,214]]]
const PROFILE:=[
	Vector3(.0,-.207,.27),Vector3(.063,.076,.53),Vector3(.117,.211,.71),
	Vector3(.136,.336,.85),Vector3(.158,.373,.91),Vector3(.223,.391,.55),
	Vector3(.213,.479,.79),Vector3(.276,.525,.97),Vector3(.325,.539,.61),
	Vector3(.313,.71,.86),Vector3(.368,.775,.95),Vector3(.435,.801,.83),
	Vector3(.493,.932,.93),Vector3(.57,.978,1.),Vector3(.717,.875,.98),
	Vector3(.847,.614,.86),Vector3(.957,.247,.72),Vector3(1.,-.22,.45)]
var cuts:Dictionary={}
var walls:Dictionary={}
var rng:=RandomNumberGenerator.new()
var rough:=FastNoiseLite.new()
var outcrops:=0
var courses:=0
var pieces:=0

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _noise(p:Vector2)->float:return rough.get_noise_2dv(p)
func _ground(p:Vector2)->Vector3:return Vector3(p.x,Hill.height(p.x,p.y),p.y)
func _tile(p:Vector2,cache:Dictionary)->Surface:
	var code:=Vector2i((p/52.).floor())
	if not cache.has(code):cache[code]=Surface.new()
	return cache[code]

func build(root,line:PackedVector2Array,r:int)->void:
	rng.seed=6797429+r*787
	rough.seed=198420
	rough.frequency=.897
	rough.fractal_octaves=3
	var width:=1.65 if r else 2.13
	for section:Array in CLIFFS[r]:
		var i:int=section[0]
		while i<=section[1]:
			var p:=line[i]
			var t:=(line[i+1]-line[i-1]).normalized()
			var side:Vector2=root.uphill(p,t)
			if root.free_of_landmarks(p,4.21):
				var scale_y:float=section[2]*_rf(.68,1.103)
				_exposure(root,p,t,side,scale_y)
			i+=rng.randi_range(2,4)
	for section:Array in WALLS[r]:
		var a:int=section[0]
		var b:int=section[1]
		for i in range(a,b,2):
			var p:=line[i]
			var t:=(line[i+2]-p).normalized()
			var side:Vector2=root.uphill(line[i+1],t,3.44)
			var mid:=p.lerp(line[i+2],.5)
			if not root.free_of_landmarks(mid,3.67):continue
			var half_size:=p.distance_to(line[i+2])*.5
			# A missed footing makes a natural break in a wall, not a stone
			# balanced on the next lamp or crossing a boulder.
			var start:=-half_size
			var end:=half_size
			var base:=mid+side*(width+.632)
			while start<end-.72:
				if _legal(root,base,t,start,start+.66,width):break
				start+=.37
			while end>start+.72:
				if _legal(root,base,t,end-.66,end,width):break
				end-=.37
			if end-start<1.615 or not _legal(root,base,t,start,end,width):continue
			_retaining(root,base,t,side,start,end)

func _legal(root,base:Vector2,t:Vector2,start:float,end:float,width:float)->bool:
	var a:=base+t*start
	var b:=base+t*end
	if minf(Hill.path_distance(a.x,a.y),Hill.path_distance(b.x,b.y))<width+.382:return false
	return not root.survey._occupied(a,b,.285)

func _exposure(root,p:Vector2,t:Vector2,side:Vector2,scale_y:float)->void:
	var depth:=_rf(2.51,3.82)
	var span:=_rf(6.31,11.93)
	var q:=Vector2.ZERO
	var found:=false
	var rt:=t
	var outward:=side
	for attempt in 7:
		if attempt>0:
			span=maxf(2.65,span*.871)
			depth=maxf(1.67,depth*.892)
			scale_y=maxf(.931,scale_y*.934)
		q=p+t*_rf(-1.618,1.347)+side*(_rf(4.94,8.65)+depth*.5)
		rt=t.rotated(_rf(-.147,.147))
		outward=rt.orthogonal()*signf(side.dot(t.orthogonal()))
		var a:=q-rt*span*.447
		var b:=q+rt*span*.447
		if not root.free_of_landmarks(q,span*.52):continue
		if root.survey._occupied(a,b,depth*.485):continue
		if minf(Hill.path_distance(a.x,a.y),Hill.path_distance(b.x,b.y))<4.39+depth*.5:continue
		if Hill.path_distance(q.x,q.y)<4.39+depth*.5:continue
		found=true
		break
	if not found:return
	var s:=_tile(q,cuts)
	var first:=s.positions.size()
	var rows:=ceili(span/.287)+1
	var cols:=PROFILE.size()
	var patina:=_rf(.041,.978)
	var phase:=_rf(.0,TAU)
	for i in rows:
		var u:=i/float(rows-1)
		var station:=span*(u-.5)
		var crown:=pow(maxf(.0,sin(PI*u)),.486)
		var sample_at:=q+rt*station
		var fracture:=_noise(sample_at*.572+Vector2(3.14,1.71))
		var exposed:=scale_y*(.945+fracture*.272+.062*sin(phase+u*10.6))
		var elbow:=_noise(sample_at*.344)*.463
		for j in cols:
			var pt:Vector3=PROFILE[j]
			var delta:=pt.x-.5
			var seam:=sample_at+outward*delta*depth
			var plane:=_noise(seam*.76)
			var crag:=_noise(seam*2.87+Vector2(.16,float(j)*.133))
			var rib:=delta*depth*(.884+.317*plane+.177*fracture)
			rib+=elbow+.129*crag+sin(u*18.3+phase)*.079
			var loc:=sample_at+outward*rib+rt*(.071*crag+.123*plane)
			var lift:=crown*exposed*(pt.y+.133*plane+.045*crag)
			var pocket:=.073*(1.-pt.z)
			var pos:=_ground(loc)+U*(lift-.281*(1.-crown)-.132-pocket)
			var green:=clampf(.449+.239*plane+.431*crag+.21*fracture,.03,.99)
			s.vertex(pos,U,Vector2(station,rib),Color(patina,pt.z,green,.0))
			if j in [5,8,11,14] and pos.y>Hill.height(loc.x,loc.y)+.11 and rng.randf()<.079+green*.21:
				var kind:="briar" if j==14 and rng.randf()<.48 else ("fern" if j==11 else "blade")
				var span_m:=_rf(.16,.48) if kind!="briar" else _rf(.52,.98)
				var ink:=Color(_rf(.72,.979),rng.randf(),_rf(.67,.935))
				root.layers.place(kind,pos-U*.046,span_m,_rf(.72,1.14),rng.randf()*TAU,ink)
	# Numerically differentiate both directions on the deformed surface so
	# highlights follow bedding planes and the displaced contour.
	var flip:=signf(rt.orthogonal().dot(outward))
	for i in rows:
		for j in cols:
			var k:=first+i*cols+j
			var x:=s.positions[k+(cols if i<rows-1 else 0)]-s.positions[k-(cols if i>0 else 0)]
			var z:=s.positions[k+(1 if j<cols-1 else 0)]-s.positions[k-(1 if j>0 else 0)]
			var n:=x.cross(z).normalized()*flip
			s.normals[k]=n if n.length_squared()>.5 else U
	s.stitch(first,rows,cols)
	outcrops+=1
	for k in ceili(span)+1:
		var loc:=q+rt*(span*(k/float(ceili(span))-.5))
		root.survey._reserve(loc,depth*.469)
	for j in rng.randi_range(3,8):
		var loc:=q+rt*span*_rf(-.493,.493)-outward*(depth*.524+_rf(.19,.722))
		var w:=_rf(.229,.754)
		if Hill.path_distance(loc.x,loc.y)<3.9 or root.survey._occupied(loc-rt*.03,loc+rt*.03,w*.414):continue
		var tone:=Color(patina,_rf(.44,.91),rng.randf(),.718)
		root.layers.place("stone"+str(rng.randi_range(0,5)),_ground(loc)-U*.071,w,_rf(.367,.872),rng.randf()*TAU,tone)
		root.survey._reserve(loc,w*.415)

func _retaining(root,base:Vector2,t:Vector2,side:Vector2,start:float,end:float)->void:
	var s:=_tile(base,walls)
	var rows:=rng.randi_range(2,3)
	var height:=_rf(.212,.252)
	var a:=_ground(base+t*start)
	var b:=_ground(base+t*end)
	var heading:=Vector3(t.x,.0,t.y)
	var across:=Vector3(side.x,.0,side.y)
	var grade:=(b.y-a.y)/(end-start)
	var slope:=heading+U*grade
	for j in rows:
		var x:=start
		while x<end-.12:
			var size:=minf(end-x,_rf(.493,1.063))
			if end-x-size<.291:size=end-x
			var length:=size-.017
			var middle:=a+slope*(x-start+size*.5)+U*(j*height-.087)
			middle+=across*(.031*j+_rf(-.042,.026))
			var cap:=j==rows-1
			var depth:=_rf(.384,.434)+(.066 if cap else .0)
			_block(s,middle,slope,across,length,height-.008+_rf(-.012,.012),depth)
			if cap and rng.randf()<.219:
				var tuft:=middle+U*height-across*depth*.458-U*.046
				root.layers.place("fern",tuft,_rf(.134,.32),.72,rng.randf()*TAU,Color(.863,rng.randf(),.826))
			x+=size
	courses+=rows
	for k in ceili(end-start)+1:
		var q:=base+t*lerpf(start,end,k/float(ceili(end-start)))
		root.survey._reserve(q,.412)

func _block(s:Surface,p:Vector3,t:Vector3,side:Vector3,length:float,h:float,depth:float)->void:
	# Unequal split faces, rounded spalls and recessed joints. Each course
	# projects from the one below so that the sky cannot show through gaps.
	var first:=s.positions.size()
	var pale:=rng.randf()
	var moss:=_rf(.027,.787)
	var count:=12
	var offset:=_rf(-.012,.012)
	var rings:=[Vector3(.0,.038,.461),Vector3(.137,.008,.79),Vector3(.75,.0,.938),
		Vector3(.931,.013,.958),Vector3(1.,.042,1.)]
	var section:=[Vector2(-.84,-1.),Vector2(.03,-1.),Vector2(.89,-1.),Vector2(1.,-.772),
		Vector2(1.,.183),Vector2(1.,.794),Vector2(.827,1.),Vector2(.084,1.),Vector2(-.831,1.),
		Vector2(-1.,.766),Vector2(-1.,.048),Vector2(-1.,-.671)]
	for j in rings.size():
		var ring:Vector3=rings[j]
		for i in count+1:
			var f:Vector2=section[i%count]
			var x:=f.x*(length*.5-ring.y)
			var z:=f.y*(depth*.5-ring.y)+offset*f.x
			var y:=h*ring.x+_rf(-.006,.006)
			if i>0 and i<count:
				z+=_rf(-.009,.012)
				x+=_rf(-.009,.006)
			var n:=(t*pow(absf(f.x),5.)*signf(f.x)+side*pow(absf(f.y),5.)*signf(f.y)).normalized()
			n=(n+U*[-.815,-.194,.019,.422,1.862][j]).normalized()
			var ink:=Color(pale,ring.z,moss,1.)
			if i==count:
				var k:=s.positions.size()-count
				s.vertex(s.positions[k],s.normals[k],Vector2(x,z),ink)
			else:s.vertex(p+t*x+side*z+U*y,n,Vector2(x,z),ink)
	s.stitch(first,rings.size(),count+1)
	var top:=first+(rings.size()-1)*(count+1)
	var center:=s.positions.size()
	s.vertex(p+U*(h+.004),U,Vector2.ZERO,Color(pale,1.,moss,1.))
	for i in count:
		s.faces.append(center)
		s.faces.append(top+i)
		s.faces.append(top+i+1)
	pieces+=1

func emit(parent:Node3D,material:ShaderMaterial)->void:
	for tall:bool in [true,false]:
		var cache:=cuts if tall else walls
		for key in cache:
			var surface:Surface=cache[key]
			var mesh:=surface.finish(material)
			var mi:=MeshInstance3D.new()
			mi.name=("Bedding_" if tall else "Masonry_")+str(key.x)+"_"+str(key.y)
			mi.mesh=mesh
			mi.visibility_range_end=174. if tall else 93.
			mi.visibility_range_end_margin=7.
			mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			parent.add_child(mi)
			if tall:
				var body:=StaticBody3D.new()
				body.name="RockFace"
				var tri:=mesh.create_trimesh_shape() as ConcavePolygonShape3D
				tri.backface_collision=true
				var shape:=CollisionShape3D.new()
				shape.shape=tri
				body.add_child(shape)
				mi.add_child(body)
		cache.clear()
