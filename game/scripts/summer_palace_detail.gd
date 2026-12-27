extends RefCounted
## The long stone foundation and the mirrored "八字" flights.
## https://www.visitbeijing.com.cn/article/4A8MUPlw9rw
## https://gygl.beijing.gov.cn/whgy/whgy_wsgc/201912/t20191206_885777.html
## Detail is decorative only. The palace module owns every collision shape.
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const S:=[-1.,1.]
var b
var g:Geo
var d:Geo
var f:Geo
var rng:=RandomNumberGenerator.new()

func build(maker)->void:
	b=maker
	g=b.g
	d=b.d
	f=b.f
	rng.seed=523918
	_materials()
	_dressed_walls()
	_cliff()
	b.batch("DrainageAndRetainingWalls",595.,221.,76.)

func _materials()->void:
	# Separate the material dictionary before replacing the ashlar. The
	# boat, Wisdom Hall and other users of the eaves kit keep their stone.
	b.m=b.m.duplicate()
	for part:Geo in [g,d,f]:part.mats=b.m
	for row in [["blocks",0],["stone",1],["marble",2],["stone_art",3],["lotus",4]]:
		var m:=ShaderMaterial.new()
		m.shader=preload("res://scripts/summer_palace_ashlar.gdshader")
		m.set_shader_parameter("finish",row[1])
		m.set_shader_parameter("calcite",preload("res://assets/surface/white_plaster_02_Diffuse.jpg"))
		m.set_shader_parameter("pores",preload("res://assets/yard/gravel_floor_02_Diffuse.jpg"))
		m.set_shader_parameter("grit",preload("res://assets/yard/gravel_floor_02_nor_gl.jpg"))
		m.set_shader_parameter("design",b.m.paint.get_shader_parameter("panels"))
		b.m[row[0]]=m
	var leaves:=ShaderMaterial.new()
	leaves.shader=preload("res://shaders/foliage_card.gdshader")
	leaves.set_shader_parameter("branch_map",preload("res://assets/crown/elm.png"))
	leaves.set_shader_parameter("detailed",true)
	leaves.set_shader_parameter("grace",.88)
	leaves.set_shader_parameter("wind_strength",.016)
	leaves.set_shader_parameter("evergreen",.27)
	leaves.set_shader_parameter("tint",Color("64753a"))
	b.m["creeper"]=leaves
	b._surface("tendrils","surface/bark_brown_02",Vector3.ONE*1.323,"726943",.91,.661)
	b._surface("waterline","yard/grey_stone_path",Vector3.ONE*1.358,"686452",.911,.821)
	b._surface("cliff_shade","yard/grey_stone_path",Vector3.ONE*.559,"aaa88d",.93,.754)

func _spout()->Mesh:
	# The upper surface of the mouth is an open flume. A dark throat, open
	# jaw and brow catch moving shadows, including when seen from the lake.
	var m:=Geo.new(b.m)
	m.box("stone",Vector3(.411,.381,.297),Vector3(0.,-.069,.013))
	m.box("marble",Vector3(.357,.301,.281),Vector3(.0,-.028,.19))
	m.box("waterline",Vector3(.254,.036,.589),Vector3(.0,.032,.318),.0,.041)
	for s:float in S:
		m.box("marble",Vector3(.081,.181,.563),Vector3(s*.151,.008,.311),.0,.042)
		m.blob("stone",Vector3(s*.174,-.136,.349),Vector3(.064,.123,.18),6,2)
		m.blob("marble",Vector3(s*.147,-.048,.527),Vector3(.092,.102,.117),7,3)
		m.blob("waterline",Vector3(s*.123,-.035,.613),Vector3(.038,.059,.031),6,2)
		m.blob("marble",Vector3(s*.118,-.007,.631),Vector3(.061,.027,.028),6,2)
		m.cyl_between("marble",Vector3(s*.112,.061,.488),Vector3(s*.173,.098,.275),.037,6)
		m.cyl_between("stone",Vector3(s*.127,-.17,.452),Vector3(s*.081,-.215,.312),.052,6)
	m.blob("waterline",Vector3(.0,-.112,.568),Vector3(.127,.069,.048),7,3)
	m.blob("marble",Vector3(.0,-.162,.541),Vector3(.146,.042,.143),8,3)
	m.blob("marble",Vector3(.0,-.042,.611),Vector3(.123,.062,.073),8,3)
	m.blob("stone",Vector3(.0,-.209,.294),Vector3(.113,.072,.164),6,2)
	return m.to_mesh()

func _drain(at:Vector3,a:float,k:float)->void:
	b.repeat("StoneScuppers",Transform3D(Basis(U,a)*Basis.from_scale(Vector3.ONE*k),at),_spout,216.)

func _pier(p:Vector3,w:float,height:float,turn:float)->void:
	b.begin(p,turn)
	# Slight batter at the root; courses alternate the face and return widths.
	var n:=maxi(2,roundi(height/.516))
	var step:=height/n
	for i in n:
		var depth:=.16+.106*(1.-i/float(n))
		var width:=w*(1. if i%2 else .762)
		var point:=Vector3(.0,step*(i+.5),depth*.342)
		d.box("stone" if i%7 else "marble",Vector3(width,step-.006,depth),point)
	d.box("marble",Vector3(w+.123,.136,.366),Vector3(.0,height-.024,.089))
	d.box("stone",Vector3(w+.063,.171,.312),Vector3(.0,height-.162,.084))
	d.box("stone",Vector3(w+.127,.267,.344),Vector3(.0,.154,.073))
	b.end()

func _weep(at:Vector3,angle:float,size:float)->void:
	b.begin(at,angle)
	d.box("waterline",Vector3(.273,.193,.073)*size,Z*.014)
	d.box("soot",Vector3(.162,.109,.018)*size,Z*.048)
	d.box("stone",Vector3(.365,.066,.257)*size,Vector3(.0,-.099,.081)*size,.0,.129)
	d.box("marble",Vector3(.323,.073,.085)*size,Vector3(.0,.092,.044)*size)
	b.end()

func _dressed_walls()->void:
	var landing1:=2.254+(25.982-2.254)/3.
	var landing2:=2.254+2.*(25.982-2.254)/3.
	for s:float in S:
		# Court facing the water, punctuated by spouts beneath the balustrade.
		for x:float in [5.963,10.631,15.713,18.077]:
			_drain(Vector3(x*s,1.839,35.681),.0,.685)
		for x:float in [5.311,18.163]:
			_pier(Vector3(x*s,.064,35.602),.618,1.556,.0)
		for z:float in [19.184,23.491,27.377,33.162,35.121]:
			_drain(Vector3(18.662*s,1.83,z),s*PI*.5,.686)
		for x:float in [6.67,9.25,12.117,16.901]:
			_weep(Vector3(x*s,.621,35.61),.0,.811)
		d.box("marble",Vector3(13.568,.081,.175),Vector3(s*11.783,.413,35.652))
		d.box("stone",Vector3(13.569,.177,.143),Vector3(s*11.783,.294,35.629))
		# Return walls are very close to the lower flight. Nothing here projects
		# as far as the adjacent handrail or into the walkway behind it.
		for j in 3:
			var depth:=21.462-j*3.016
			for k in 4:
				var u:=(k+.57)/4.
				var x:=lerpf(15.351,2.595,u) if j%2==0 else lerpf(2.595,15.351,u)
				var top:=2.254+(25.982-2.254)*(u+j)/3.
				var head:=Vector3(x*s,top-.931,depth+.144)
				_weep(head,.0,1.063)
				d.box("stone",Vector3(.613,.079,.161),head-U*.251)
				d.box("marble",Vector3(.522,.048,.124),head-U*.32)
			# Short reveal below the stair soffit, set in from the projecting trim.
			for i in 23:
				var x:=2.595+(i+.5)*12.756/23.
				var pc:=(x-2.595)/12.756
				var y:=2.254+(25.982-2.254)*(j+(pc if j%2 else 1.-pc))/3.
				var tilt:=atan2((25.982-2.254)/3.,12.756)*s*(1. if j%2 else -1.)
				d.box("stone",Vector3(.642,.106,.057),Vector3(x*s,y-.716,depth+.023),.0,.0,tilt)
		# Recessed panel lines run around the side landing without wrapping
		# blindly through a flight. Anchor drip stones on the angular returns.
		for z:float in [13.287,15.634,18.074]:
			_drain(Vector3(18.486*s,landing2-.465,z),PI*.5*s,.927)
		_drain(Vector3(s*17.483,landing2-.463,18.524),.0,.874)
		_pier(Vector3(s*18.417,8.267,15.643),.519,9.074,s*PI*.5)
		for z:float in [14.522,16.756]:
			for y:float in [9.721,12.284,15.779]:_weep(Vector3(18.421*s,y,z),s*PI*.5,1.173)
		for z:float in [-8.117,-2.847,2.325,7.487,11.943]:
			_drain(Vector3(s*15.086,25.521,z),PI*.5*s,.977)
		for z:float in [7.247,10.678]:
			_pier(Vector3(15.012*s,14.651,z),.692,10.578,s*PI*.5)
		for z:float in [.847,4.63,9.14,12.08]:
			_weep(Vector3(15.015*s,23.511,z),s*PI*.5,1.167)
		for x:float in [4.228,8.661,12.311,14.458]:
			_drain(Vector3(s*x,25.526,12.815),.0,.846)
		_drain(Vector3(s*1.977,25.511,15.64),.0,.953)
		_drain(Vector3(s*1.939,landing1-.492,21.584),.0,.89)
		for x:float in [1.231,2.148]:
			_weep(Vector3(s*x,23.847,15.527),.0,1.043)
			_weep(Vector3(s*x,8.32,21.527),.0,1.081)
		for x:float in [1.822,2.425]:
			_pier(Vector3(s*x,10.247,15.519),.453,14.869,.0)
	# Visually key the three exposed faces into the earth with a few old
	# horizontal courses and paired dressed corners.
	for tier in [[21.532,6.342],[21.532,9.096],[15.541,16.897],[15.541,20.342],[15.541,24.923]]:
		d.box("stone",Vector3(5.188,.121,.102),Vector3(0.,tier[1],tier[0]))
		d.box("marble",Vector3(5.201,.052,.168),Vector3(.0,tier[1]+.087,tier[0]))

func _vine()->Mesh:
	# Curving visible stem and paired little sprays in front of the stone.
	# Sharing the branch atlas keeps soft wind and self-shadowing with the trees.
	var m:=Geo.new(b.m)
	var p:=Vector3(0.,.05,-.063)
	for j in 10:
		var q:=Vector3(sin(j*1.39)*.063,-j*.179,.036+.042*sin(j*2.112))
		m.quad("tendrils",p-X*.009,p+X*.009,q+X*.007,q-X*.007)
		var length:=.227-.008*j
		for s:float in S:
			var angle:=s*(1.01-.038*j+.217*cos(4.387*j+s))
			var plane:=Basis(U,s*.21)*Basis(Z,angle)
			var v:=-plane.y
			m.card("creeper",q+v*(length*.861)+Z*(.033+.027*s),v,plane.x,length,length*.868)
		p=q
	return m.to_mesh()

func _patch(p:Vector3,yaw:float,spread:float,fall:float,count:int)->void:
	var side:=X.rotated(U,yaw)
	for i in count:
		var u:=2.*(i+rng.randf())/count-1.
		var lean:=rng.randf_range(-.093,.093)
		var scale_y:=fall*(1.-u*u*.638)*rng.randf_range(.51,1.13)/1.83
		var at:=p+side*(u*.5*spread)-U*rng.randf_range(.021,.146)
		var width:=rng.randf_range(.721,1.263)
		var basis:=Basis(U,yaw)*Basis(Z,lean)*Basis.from_scale(Vector3(width,scale_y,.736))
		b.repeat("WallCreeper",Transform3D(basis,at),_vine,187.)

func _ground(x:int,z:int)->Vector3:
	# Locations use integer metre samples of the existing hill, as in hd_west.
	var wx:=x-792.
	var value:=HdWest.hill_y(wx,z)
	var relief:=(.94*sin(wx*.32+z*.21)+.71*cos(z*.64)+.3*sin(wx*1.73+z))*smoothstep(.0,5.,value)
	return Vector3(x,-.19 if value<=.0 else value+relief,z)

func _plant(q:Vector3,kind:String,k:float,tilt:float)->void:
	var db:=preload("res://assets/crown/boughs.res")
	var j:=rng.randi_range(0,2)
	var group:Array=db.get_meta(kind)[j]
	var rot:=Basis(Z,tilt)*Basis(U,rng.randf()*TAU)
	var basis:=rot*Basis.from_scale(Vector3(k,k*rng.randf_range(.84,1.21),k))
	var pos:=q-U*(.28*k)
	b.repeat("Hill"+kind+str(j),Transform3D(basis,pos),func():return group[0],382. if kind=="pine" else 169.)

func _outcrop(q:Vector3,k:float)->void:
	# Short shelves, fractured along an oblique bedding plane. Their feet
	# penetrate the terrain so no stone hovers above the sampled hillside.
	var v:=Vector3(k*.834,k*.558,k*.613)
	var yaw:=rng.randf_range(-.342,.495)
	var pitch:=rng.randf_range(.18,.63)
	g.push_tr(q-U*k*.145,yaw,pitch,rng.randf_range(-.399,.309))
	var n:=9
	var top:=Vector3(.031,v.y*.795,-.233)
	var upper:=PackedVector3Array()
	var foot:=PackedVector3Array()
	for i in n:
		var u:=i*TAU/n
		var pt:=Vector3(sin(u),.0,cos(u))*v*rng.randf_range(.789,1.214)
		foot.append(pt*1.17-U*v.y*rng.randf_range(.93,1.31))
		upper.append(pt+U*v.y*rng.randf_range(.184,.839))
	for i in n:
		var j:=(i+1)%n
		g.quad("cliff_shade",foot[i],upper[i],upper[j],foot[j])
		g.tri("cliff_shade",upper[i],top,upper[j])
		g.tri("cliff_shade",foot[j],-U*v.y*1.182,foot[i])
	g.pop()

func _cliff()->void:
	# The crest above the last triangular flight, then the two returns.
	# Age the sheltered faces a little more strongly. Leave drains visible.
	_patch(Vector3(-9.431,25.58,12.776),.0,3.459,2.537,14)
	_patch(Vector3(13.118,25.58,12.776),.0,2.343,4.121,12)
	_patch(Vector3(10.641,25.58,12.776),.0,1.348,2.015,6)
	_patch(Vector3(-1.471,25.53,15.584),.0,1.096,1.603,4)
	_patch(Vector3(-17.162,16.09,18.507),.0,2.068,3.449,11)
	_patch(Vector3(16.213,10.071,18.514),.0,1.191,1.722,6)
	_patch(Vector3(11.719,19.742,15.476),.0,.664,1.512,4)
	_patch(Vector3(-7.461,21.998,15.486),.0,.924,2.312,5)
	_patch(Vector3(-16.265,1.894,35.677),.0,1.674,.932,6)
	_patch(Vector3(14.471,1.879,35.674),.0,1.121,1.038,5)
	for s:float in S:
		_patch(Vector3(s*18.479,16.095,14.736),s*PI*.5,2.974,3.221+s*.713,14)
		_patch(Vector3(s*18.487,10.066,17.197),s*PI*.5,1.432,2.664,7)
		_patch(Vector3(s*15.059,24.002,8.16+s*1.482),s*PI*.5,4.862,3.674,16)
		_patch(Vector3(s*15.062,18.503,10.67),s*PI*.5,3.193,2.862,13)
		_patch(Vector3(s*15.067,25.474,1.141-s*2.012),s*PI*.5,2.675,1.862,12)
	# Neighbouring groves take over beyond |x|=23.8. Restrict the roots
	# to the narrow side scarps, clear of the stairs and northern hill pass.
	for tree in [[-20,12,.746],[-22,7,.939],[-20,-3,.771],[21,11,1.044],[19,5,.747],[22,-5,.826]]:
		_plant(_ground(tree[0],tree[1]),"pine",tree[2],-signf(tree[0])*rng.randf_range(.049,.167))
	for s:int in [-1,1]:
		for i in 27:
			var x:=int(rng.randi_range(16,23))
			var z:=rng.randi_range(-6,12 if x<19 else 14)
			var q:=_ground(s*x,z)
			if i%3==0:_outcrop(q,rng.randf_range(.658,1.962))
			if i%2==0:_plant(q,"shrub",rng.randf_range(.481,.876),rng.randf_range(-.303,.303))
		for x:int in [16,17,19,20,22,23]:
			var q:=_ground(s*x,11 if x<19 else 14)
			_outcrop(q,rng.randf_range(.921,1.743))
			_plant(q+U*.279,"shrub",rng.randf_range(.621,.812),.112*s)
