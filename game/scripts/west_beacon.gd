extends Node3D
## A stone watch-post at the pass. The valley lane stays clear along Z.
const O:=Vector3(-7110.,246.,-1790.)
const C:=Vector3(-17.27,.0,-5.364)
const H:=3.87
const X:=4.785
const Z:=5.067
const STAIR:=Vector3(-15.573,.0,-.297)
const RUN:=8.347
const VIEW:=Vector3(-17.153,H,-9.294)
const Grass:=preload("res://scripts/habitat_plumes.gd")
var h
var land
var m:Dictionary
var rng:=RandomNumberGenerator.new()
var g:Geo
var walls:Geo
var details:Geo
var soft:Geo
var body:=StaticBody3D.new()
var grass:Array[Transform3D]=[]
var flowers:Array[Transform3D]=[]
var air:ShaderMaterial
var rain:=-1
var timer:=.0

static func install(hub,west)->void:
	if west.has_node("CliffBeacon"):return
	var post:=new()
	post.name="CliffBeacon"
	post.position=O
	post.h=hub
	post.land=west
	west.add_child(post)
	post._build()

func _build()->void:
	rng.seed=61519
	_palette()
	add_child(body)
	g=Geo.new(m)
	walls=Geo.new(m)
	details=Geo.new(m)
	soft=Geo.new(m)
	_plinth()
	_stairs()
	_gallery()
	_tumbled_wall()
	_scree()
	_grove()
	_batch(g,"TaperAndStairs",549.)
	_batch(walls,"RubbleAndArches",294.)
	_batch(details,"BrokenJoints",72.)
	_batch(soft,"FootingShade",81.,false)
	var seed:=Grass.new().mesh(0)
	seed.surface_set_material(0,air)
	_instances(seed,grass,"FeatherGrass",.0,63.)
	var daisy:=Grass.new().mesh(1)
	daisy.surface_set_material(0,air)
	_instances(daisy,flowers,"WhiteFlowers",.0,41.)
	h.action("beacon_view",O+VIEW+Vector3(.0,.874,-.466),1.894,"倚在残墙边看山口",_watch)
	g=null
	walls=null
	details=null
	soft=null

func _palette()->void:
	m=h.yard.mats.duplicate()
	for pair in [["field","b7afa3"],["ashlar","bfb8a9"],["grey","abaeaa"],["cap","c8c3b6"],["joint","847e73"]]:
		var stone:=ShaderMaterial.new()
		stone.shader=preload("res://scripts/west_beacon_stone.gdshader")
		stone.set_shader_parameter("slate",load("res://assets/farm_slate_floor_03_Diffuse.jpg"))
		stone.set_shader_parameter("veins",load("res://assets/farm_slate_floor_03_nor_gl.jpg"))
		stone.set_shader_parameter("rock",load("res://assets/yard/rock_09_rock_09_diff.jpg"))
		stone.set_shader_parameter("bump",load("res://assets/yard/rock_09_rock_09_nor_gl.jpg"))
		stone.set_shader_parameter("pigment",Color(pair[1]))
		stone.set_shader_parameter("facing",.72 if pair[0]=="field" else .36)
		m[pair[0]]=stone
	air=ShaderMaterial.new()
	air.shader=preload("res://shaders/habitat_plants.gdshader")
	air.set_shader_parameter("stable",true)
	air.set_shader_parameter("blades",true)
	air.set_shader_parameter("season",.442)
	air.set_shader_parameter("bend",.143)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://shaders/lake_shadow.gdshader")
	shade.set_shader_parameter("density",.595)
	m.shade=shade

func _batch(b:Geo,title:String,reach:float,cast:=true)->void:
	var mi:=b.commit(self,title,cast)
	if mi:
		mi.visibility_range_end=reach
		mi.visibility_range_end_margin=reach*.096

func _instances(mesh:Mesh,forms:Array,title:String,low:float,high:float)->void:
	if forms.is_empty():return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=forms.size()
	for i in forms.size():mm.set_instance_transform(i,forms[i])
	var mi:=MultiMeshInstance3D.new()
	mi.name=title
	mi.multimesh=mm
	mi.visibility_range_begin=low
	mi.visibility_range_end=high
	mi.visibility_range_end_margin=4.
	mi.visibility_range_begin_margin=4. if low>0. else .0
	mi.extra_cull_margin=.207
	if high>220.:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _box(p:Vector3,size:Vector3,yaw:=.0,pitch:=.0)->void:
	var hit:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	hit.shape=shape
	hit.transform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,.0)),p)
	body.add_child(hit)

func _shade(p:Vector3,w:float,l:float)->void:
	soft.card("shade",p+Vector3.UP*.011,Vector3.RIGHT,Vector3.FORWARD,w,l)

func _tuft(p:Vector3,sz:float,bloom:=false)->void:
	var k:=Vector3(sz,sz*rng.randf_range(.84,1.31),sz)
	var xf:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(k),p)
	if bloom:flowers.append(xf)
	else:grass.append(xf)

func _hue()->String:
	return ["field","ashlar","grey","field","ashlar"][rng.randi_range(0,4)]

func _block(b:Geo,tag:String,p:Vector3,w:float,hgt:float,depth:float,angle:=.0,roll:=.0)->void:
	# A shallow bevel, crooked end joint and a non-planar upper lip. The
	# mortar visible between stones belongs to a separate mass behind them.
	var xf:=Transform3D(Basis.from_euler(Vector3(.0,angle,roll)),p)
	var hw:=w*.5
	var hh:=hgt*.5
	var back:=-depth*.5
	var face:=depth*.5
	var bevel:=minf(.039,minf(hw,hh)*.213)
	var skew:=rng.randf_range(-bevel,bevel)
	var contour:=[Vector2(-hw+bevel,-hh),Vector2(hw-bevel,-hh),Vector2(hw,-hh+bevel),Vector2(hw+skew,hh-bevel),Vector2(hw+skew-bevel,hh),Vector2(-hw+bevel,hh),Vector2(-hw,hh-bevel),Vector2(-hw,-hh+bevel)]
	var rear:=PackedVector3Array()
	var mid:=PackedVector3Array()
	var front:=PackedVector3Array()
	for a:Vector2 in contour:
		rear.append(xf*Vector3(a.x,a.y,back))
		mid.append(xf*Vector3(a.x,a.y,face-bevel))
		var q:=a-a.normalized()*bevel*rng.randf_range(.419,1.199)
		front.append(xf*Vector3(q.x,q.y,face+rng.randf_range(-.006,.007)))
	var apex:=xf*Vector3(skew,.0,face+.008)
	for i in 8:
		var j:=(i+1)%8
		b.quad(tag,rear[i],mid[i],mid[j],rear[j])
		b.quad(tag,mid[i],front[i],front[j],mid[j])
		b.tri(tag,front[j],front[i],apex)
		if i>0 and i<7:b.tri(tag,rear[0],rear[i],rear[j])

func _plinth()->void:
	# The battered footing narrows by half a metre from the rock toe to
	# the exposed stone deck. Courses overlap the adjacent side at corners.
	for i in 4:
		var yaw:=i*PI*.5
		var out:=Vector3.BACK.rotated(Vector3.UP,yaw)
		var axis:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var r:=Z if i%2==0 else X
		var span:=X if i%2==0 else Z
		var a:=C+out*(r+.394)-axis*(span+.389)-Vector3.UP*.098
		var b:=C+out*(r+.394)+axis*(span+.389)-Vector3.UP*.098
		var c:=C+out*(r-.092)+axis*(span-.089)+Vector3.UP*(H-.082)
		var e:=C+out*(r-.092)-axis*(span-.089)+Vector3.UP*(H-.082)
		g.quad("joint",a,e,c,b)
		var lift:=H/15.
		for j in 15:
			var y:=(j+.5)*lift
			var swell:=.481*(1.-y/H)
			var half:=span+swell-.049
			var count:=roundi(half*2./(.653 if j<6 else .518))
			var start:=-half
			for k in count:
				var end:=lerpf(-half,half,(k+1.)/count)
				if k<count-1:end+=rng.randf_range(-.118,.118)
				var p:=C+out*(r+swell-.113+rng.randf_range(-.022,.015))+axis*(start+end)*.5+Vector3.UP*y
				_block(walls,_hue(),p,end-start-.012,lift-.008,.246,yaw,rng.randf_range(-.012,.012))
				if rng.randf()<.036 and j<13:_tuft(p+out*.117+Vector3.UP*(lift*.39),rng.randf_range(.146,.428))
				start=end
		# A slightly stepped collision follows the batter further down.
		_box(C+out*(r-.107)+Vector3.UP*(H*.5),Vector3(2.*span,.0+H,.203),yaw)
		_box(C+out*(r+.093)+Vector3.UP*.949,Vector3(2.*span+.423,1.914,.203),yaw)
		_box(C+out*(r+.279)+Vector3.UP*.277,Vector3(2.*span+.631,.592,.237),yaw)
	g.box("brickcap",Vector3(2.*X,.228,2.*Z),C+Vector3.UP*(H-.148))
	_box(C+Vector3.UP*(H*.5),Vector3(2.*X,H,2.*Z))
	# Individually worn paving slabs; no geometry is placed above the walking plane by more than 11 mm.
	var step:=Z*2./16.
	for j in 16:
		var l:=-X
		for k in 10:
			var r:=lerpf(-X,X,(k+1.)/10.)
			if k<9:r+=rng.randf_range(-.222,.254)
			var p:=C+Vector3((l+r)*.5,H-.036+rng.randf_range(-.007,.006),-Z+step*(j+.5))
			walls.box("cap" if k%3 else "ashlar",Vector3(r-l-.017,.075,step-.013),p)
			l=r
	_shade(C,8.503,8.922)

func _stairs()->void:
	var n:=23
	var depth:=RUN/n
	var rise:=H/n
	var slope:=atan2(H,RUN)
	var centre:=STAIR+Vector3(.0,H*.5,RUN*.5)
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,slope)
	var length:=Vector2(RUN,H).length()
	_box(centre-normal*.076,Vector3(2.347,.251,length+.059),.0,slope)
	for j in n:
		var y:=H-j*rise
		var z:=depth*(j+.5)
		g.box("joint",Vector3(2.717,y+.023,depth+.011),STAIR+Vector3(0.,y*.5-.067,z))
		var seam:=rng.randf_range(-.364,.365)
		for side:float in [-1.,1.]:
			var w:=1.133-side*seam
			_block(walls,"cap",STAIR+Vector3(seam+side*w*.5,y-.078,z+.012),w-.012,.144,depth+.041)
			var rim:=STAIR+Vector3(side*1.289,y+.048,z)
			_block(walls,"grey",rim,.323,.307,depth-.002,.0,rng.randf_range(-.022,.022))
			if j%3==0:
				_tuft(rim+Vector3(side*.122,.131,.117),rng.randf_range(.16,.311))
			if j%4==1:
				_tuft(STAIR+Vector3(side*.979,y-.006,z-.158),.129)
	for s:float in [-1.,1.]:
		_box(centre+Vector3(s*1.283,.157,.0),Vector3(.325,.345,length),.0,slope)
		for j in n:
			var y:=H-j*rise
			for k in range(floori(y/.312)):
				var p:=STAIR+Vector3(s*1.329,.156+k*.312,(j+.5)*depth)
				_block(walls,_hue(),p,depth-.012,.299,.108,-s*PI*.5,.009*sin(j+k))
	_shade(STAIR+Vector3.BACK*RUN*.5,2.731,RUN*.818)

func _arch(origin:Vector3,yaw:float,r:float,spring:float,depth:float)->void:
	var axis:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var out:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var center:=origin+Vector3.UP*spring
	var band:=.278
	var count:=15
	for j in count:
		var a:=PI*(j+.026)/count
		var b:=PI*(j+.977)/count
		var u:=axis*cos(a)+Vector3.UP*sin(a)
		var v:=axis*cos(b)+Vector3.UP*sin(b)
		var extent:=out*(depth*.5+rng.randf_range(-.012,.019))
		var p0:=center+u*r
		var p1:=center+v*r
		var extra:=.067 if j==count/2 else rng.randf_range(.0,.023)
		var q0:=center+u*(r+band+extra)
		var q1:=center+v*(r+band+extra)
		g.quad("grey",p0-extent,p1-extent,p1+extent,p0+extent)
		g.quad("field",q0+extent,q1+extent,q1-extent,q0-extent)
		for side:float in [-1.,1.]:
			var offset:=extent*side
			var lip:=offset-out*side*.023
			var finish:="cap" if j%4 else "ashlar"
			g.quad(finish,p0+lip,p1+lip,q1+lip,q0+lip)
			walls.quad("cap",p0+offset,p1+offset,p1+lip,p0+lip)
			walls.quad("field",p0+offset,p1+offset,q1+offset,q0+offset)
		g.quad("grey",p0-extent,p0+extent,q0+extent,q0-extent)
		g.quad("grey",p1+extent,p1-extent,q1-extent,q1+extent)
		if j in [2,10,13]:_tuft(q0+extent*.677,.224)
	_box(center+Vector3.UP*(r+.115),Vector3(r*2.+.231,.243,depth),yaw)

func _piece(start:Vector3,end:Vector3,base_h:float,peak_h:float,thick:float,castle:=false)->void:
	var length:=start.distance_to(end)
	var axis:=(end-start).normalized()
	var yaw:=atan2(-axis.z,axis.x)
	var out:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var n:=maxi(1,roundi(length/.613))
	var cell:=length/n
	var rise:=.204 if castle else .242
	var h0:=maxi(1,roundi(base_h/rise))
	var h1:=maxi(1,roundi(peak_h/rise))
	var counts:=PackedInt32Array()
	for j in n:
		var t:=(j+.5)/n
		var profile:=lerpf(h0,h1,t)+.483*cos(j*2.484)
		if not castle:profile+=.841*sin(j*1.362)+.516*cos(j*.71)
		var count:=maxi(1,roundi(profile))
		counts.append(count)
		var p:=start+axis*cell*(j+.5)
		g.box("joint",Vector3(cell+.009,rise*count-.091,thick-.153),p+Vector3.UP*(rise*count*.5-.046),yaw)
		_box(p+Vector3.UP*(rise*count*.5),Vector3(cell+.007,count*rise,thick-.024),yaw)
		if rng.randf()<.48:_tuft(p+Vector3.UP*(count*rise-.009),rng.randf_range(.164,.332))
	# Stagger joints continuously across the length of the standing runs.
	for k in range(maxi(h0,h1)+3):
		var first:=0
		while first<n:
			while first<n and counts[first]<=k:first+=1
			if first>=n:break
			var last:=first+1
			while last<n and counts[last]>k:last+=1
			var count:=last-first
			var bits:=count+1 if k%2 and count>1 else count
			var lo:=first*cell
			for j in bits:
				var hi:=last*cell if j==bits-1 else first*cell+(j+(.541 if bits>count else 1.))*cell+rng.randf_range(-.061,.063)
				var pt:=start+axis*((lo+hi)*.5)+Vector3.UP*((k+.5)*rise)
				pt+=out*rng.randf_range(-.024,.023)
				_block(walls,_hue(),pt,hi-lo-.012,rise-.009,thick+rng.randf_range(-.023,.057),yaw,rng.randf_range(-.024,.024))
				lo=hi
			first=last

func _gallery()->void:
	# The surviving east wall is visible from the lane. A low parapet
	# frames the long view north, with room to stand behind its notch.
	var c:=C+Vector3.UP*H
	var east:=c+Vector3(X-.412,.0,.014)
	var facing:=PI*.5
	var axis:=Vector3.FORWARD
	var light_a:=east+axis*1.346
	var light_b:=east-axis*1.342
	_arch(light_a+Vector3.UP*.617,facing,.587,1.216,.826)
	_arch(light_b+Vector3.UP*.617,facing,.587,1.216,.826)
	_piece(east+axis*4.937,east+axis*1.932,1.316,2.321,.697,true)
	_piece(east+axis*.759,east-axis*.755,2.198,2.282,.706,true)
	_piece(east-axis*1.929,east-axis*4.727,2.274,.482,.707,true)
	for light:Vector3 in [light_a,light_b]:
		_piece(light-axis*.587,light+axis*.587,.612,.612,.727,true)
		_block(walls,"cap",light+Vector3.UP*.637,1.387,.119,.783,facing)
		for side:float in [-1.,1.]:
			var q:=light+axis*.714*side
			for j in 5:
				_block(walls,"cap" if j==4 else "ashlar",q+Vector3.UP*(.802+.233*j),.267,.227,.827,facing)
	_piece(c+Vector3(-4.366,.0,4.92),c+Vector3(-4.366,.0,-4.886),.851,1.226,.713)
	_piece(c+Vector3(-4.084,.0,-4.687),c+Vector3(-1.342,.0,-4.687),1.383,.881,.728)
	_piece(c+Vector3(-1.342,.0,-4.687),c+Vector3(1.641,.0,-4.687),.517,.586,.728,true)
	_piece(c+Vector3(1.641,.0,-4.687),c+Vector3(4.05,.0,-4.687),.917,1.743,.728)
	_piece(c+Vector3(-4.011,.0,4.727),c+Vector3(.317,.0,4.727),.519,1.143,.619)
	_piece(c+Vector3(3.092,.0,4.727),c+Vector3(4.023,.0,4.727),.631,.572,.641,true)
	# Foundation footings of the collapsed inner bay.
	_piece(c+Vector3(-2.804,.0,-2.731),c+Vector3(-2.804,.0,2.211),.216,.754,.541)
	for i in 44:
		var side:=-1. if i%2 else 1.
		var x:=rng.randf_range(2.964,3.869)*side
		var z:=rng.randf_range(-4.,3.949)
		var p:=c+Vector3(x,.0,z)
		if side>0. and z>2.:continue
		_chip(p,rng.randf_range(.039,.178))
		if i%4==0:_tuft(p,.296)
	for i in 19:
		var p:=c+Vector3(-1.893+rng.randf_range(-.76,.79),.0,rng.randf_range(.146,2.759))
		_chip(p,rng.randf_range(.073,.217))
		if i%2==0:_tuft(p,.371)
	_shade(c+Vector3(-2.806,.013,.0),.984,3.671)

func _tumbled_wall()->void:
	# Courses gently change direction down both spurs and lose height
	# into the boulder scree at their ends.
	var path:=[Vector3(-18.492,.0,-10.816),Vector3(-18.178,.0,-15.747),Vector3(-15.758,.0,-19.391),Vector3(-15.16,.0,-24.582)]
	var heights:=[3.397,2.376,1.434,.352]
	for j in 3:_piece(path[j],path[j+1],heights[j],heights[j+1],1.41)
	path=[Vector3(-19.98,.0,-.187),Vector3(-20.682,.0,5.371),Vector3(-22.651,.0,10.042),Vector3(-22.229,.0,14.468),Vector3(-24.657,.0,20.764)]
	heights=[2.793,1.147,.449,1.178,.389]
	for j in 4:_piece(path[j],path[j+1],heights[j],heights[j+1],1.237)
	for i in 164:
		var x:=rng.randf_range(-11.461,-9.337)
		var z:=rng.randf_range(-10.497,-1.26)
		if i%3==0:
			x=rng.randf_range(-18.141,-16.718)
			z=rng.randf_range(2.237,7.723)
		var p:=Vector3(x,.0,z)
		if i%9==0:
			_block(details,_hue(),p+Vector3.UP*.076,.426,.196,.287,rng.randf()*TAU,rng.randf_range(-.47,.38))
		else:_chip(p,.031+rng.randf()*.167)
		if i%4==2:_tuft(p,rng.randf_range(.296,.823))

func _chip(p:Vector3,r:float)->void:
	var yaw:=rng.randf()*TAU
	var base:=p-Vector3.UP*(r*.176)
	var apex:=p+Vector3(.092*r,.597*r,-.061*r)
	var tint:=_hue()
	for i in 5:
		var a:=TAU*i*.2+yaw
		var b:=a+TAU*.2
		var u:=Vector3(cos(a)*r,.0,sin(a)*r*.751)
		var v:=Vector3(cos(b)*r,.0,sin(b)*r*.751)
		var left:=u*.746+Vector3.UP*(r*.32)
		var right:=v*.746+Vector3.UP*(r*.32)
		details.quad(tint,base+u,base+v,p+right,p+left)
		details.tri(tint,p+left,p+right,apex)
	if r>.122:_shade(p,1.432*r,r*1.281)

func _grove()->void:
	# Keep the view between the twin spurs open. Pin the tree bases to
	# the sampled ground, even if the approach road's shoulder changes.
	var forms:Dictionary={}
	var canopy:Resource=land.library
	for item in [[-24.962,-17.711,"pine",1.31],[-25.328,-10.344,"juniper",1.05],[-24.659,2.441,"pine",1.38],[-22.069,17.122,"pine",1.041],[-15.891,19.474,"juniper",.94],[-8.641,15.524,"pine",1.15],[-8.471,-17.263,"pine",.93],[-12.214,-22.621,"juniper",.62],[9.51,-16.748,"pine",1.437],[10.768,-8.473,"juniper",1.033],[7.048,6.245,"pine",1.2],[9.643,17.571,"pine",.934],[18.774,-9.646,"pine",1.184],[15.648,12.182,"juniper",.911],[22.018,20.38,"pine",1.331],[21.384,-19.505,"pine",.987]]:
		var x:float=item[0]
		var z:float=item[1]
		var id:String=item[2]
		var k:float=item[3]
		var p:=Vector3(x,land.height(O.x+x,O.z+z)-O.y-.066,z)
		if not forms.has(id):forms[id]=[]
		var xf:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3.ONE*k),p)
		forms[id].append(xf)
		_box(p+Vector3.UP*1.198,Vector3(.389*k,2.484,.389*k))
		_shade(p+Vector3.UP*.068,1.639,1.351)
	for code:String in forms:
		var mesh:Array=canopy.get_meta(code)[1]
		_instances(mesh[0],forms[code],code,.0,114.)
		_instances(mesh[1],forms[code],code+"Far",114.,583.)

func _crag(p:Vector3,height:float,part:int,turn:float)->void:
	var offset:=height*.328
	var model:Node3D=h.yard.model(self,"rock_moss_set_01",p-Vector3.UP*offset,height,turn,part,163. if height>1. else 72.)
	var span:Vector3=model.get_meta("span")
	if height>.734:
		_box(p+Vector3.UP*(height*.247),Vector3(span.x*.617,height*.536,span.z*.628),turn)
	_shade(p,span.x*.826,span.z*.814)

func _scree()->void:
	for item in [[-24.19,-7.262,3.04,3],[-23.884,-4.012,2.396,0],[-24.378,-1.99,1.82,2],[-19.792,-13.739,2.437,2],[-19.636,-18.038,2.064,0],[-16.571,-21.251,1.663,3],[-11.397,-12.146,1.789,3],[-11.272,-8.776,1.139,2],[-11.831,-6.367,.854,1],[-11.913,-2.649,1.379,2],[-21.824,6.668,1.931,3],[-20.406,11.687,1.147,2],[15.078,-5.861,3.022,2],[11.134,-2.813,2.467,3],[13.406,1.379,1.971,0],[18.687,5.891,2.431,3],[11.899,10.523,1.833,3],[9.927,-15.537,1.751,0],[8.047,20.726,1.497,2]]:
		var p:=Vector3(item[0],.0,item[1])
		var size:float=item[2]
		_crag(p,size,item[3],rng.randf()*TAU)
		for j in 19:
			var q:=p+Vector3(rng.randf_range(-.932,.972),.0,rng.randf_range(-1.18,1.25))*size
			if absf(q.x)<4.883:continue
			if j%3==0:_chip(q,rng.randf_range(.073,.373))
			else:_tuft(q,rng.randf_range(.397,1.249))
	# Scattered stems along the verge with breaks at the foot of the stairs.
	for i in 264:
		var x:=rng.randf_range(5.371,10.811)*(1. if i%2 else -1.)
		var z:=rng.randf_range(-24.755,24.686)
		if x<.0 and absf(z-(3.-.384*x))<1.24:continue
		var root:=Vector3(x,.0,z)
		_tuft(root,rng.randf_range(.373,1.236),i%7==0)
		if i%4==1:_chip(root+Vector3(.131,.0,.214),rng.randf_range(.042,.173))
	for j in 63:
		var t:=rng.randf()
		var side:=-1. if j%2 else 1.
		var p:=Vector3(-4.72-t*10.714,.0,2.861+6.643*t+side*rng.randf_range(.777,1.152))
		_chip(p,rng.randf_range(.027,.127))
		if j%3==0:_tuft(p,rng.randf_range(.239,.487))
	# A worn walk peels off the pass and bends round the foot of the steps.
	var floor_mat:=ShaderMaterial.new()
	floor_mat.shader=preload("res://scripts/west_beacon_trail.gdshader")
	for tile in [["earth","grass_path_3"],["stones","gravel_floor_02"]]:
		var prefix:String="res://assets/yard/"+tile[1]
		floor_mat.set_shader_parameter(tile[0],load(prefix+"_Diffuse.jpg"))
		floor_mat.set_shader_parameter(tile[0]+"_n",load(prefix+"_nor_gl.jpg"))
	m.trail=floor_mat
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(14.749,12.786)
	var floor_:=MeshInstance3D.new()
	floor_.position=Vector3(-11.38,.023,5.473)
	floor_.mesh=mesh
	floor_.material_override=floor_mat
	floor_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_.visibility_range_end=144.
	add_child(floor_)

func _watch()->String:
	h.sit(O+VIEW+Vector3.UP*1.558,O+VIEW+Vector3(19.,3.431,-68.))
	return ""

func _process(dt:float)->void:
	timer-=dt
	if timer>.0:return
	timer=.623
	var wet:=1 if h.world.weather==3 else 0
	if wet==rain:return
	rain=wet
	for id in ["field","grey","ashlar","cap","joint","trail"]:
		m[id].set_shader_parameter("wet",float(wet))
	air.set_shader_parameter("wet",float(wet))
