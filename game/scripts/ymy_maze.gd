extends Node3D
## 黄花阵 / 万花阵. Compressed for the existing site; the four entrances,
## high central round terrace and octagonal tree courts follow these records.
## https://www.yuanmingyuanpark.cn/cgll/zyjd/ccy/201101/t20110105_231510.html
## https://www.mhymy.com/dasl/ysltd/7939.html
## https://s.visitbeijing.com.cn/gallery/22151
## The paths are original and symmetric, not a tracing of a historical plan.
const Eaves=preload("res://scripts/summer_eaves.gd")
const O:=Vector3(-426.,0.,-63.)
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const S:=[-1.,1.]
const STEP:=2.2
const FLOOR:=.078
const DECK:=1.016
const HEIGHT:=1.271
const GATES:=[Vector2i(0,9),Vector2i(6,0),Vector2i(0,-9),Vector2i(-6,0)]
# Each pair is a grid address in the southeast quarter. Mirroring it keeps
# an ordered formal garden from above and four competing routes at eye level.
const RUNS:=[
	"09 19 29 39 49 48 47 57 67 66 56 55 45 46 36 37 27 28 18 17 16 26 25 24 14 15 05 04 03 02",
	"49 59 69 68 67","60 61 62 63 64 65 66","36 35 34 33 23 13","35 45",
	"33 43 44 54 53 52 51 50 40 41 42 32 31 30 20","38 39","17 07 06","07 08"
]
var host
var b:=Eaves.new()
var g:Geo
var d:Geo
var f:Geo
var paths:Dictionary={}
var joints:Dictionary={}
var rng:=RandomNumberGenerator.new()
var guide:MultiMeshInstance3D
var gate_index:=-1
var watch:=.0
var glow:StandardMaterial3D
var lights:Array[OmniLight3D]=[]

func install(h)->void:
	host=h
	name="HuanghuaGarden"
	position=O
	rng.seed=157813
	b.install(self,h)
	b.body.name="CarvedBrickWalls"
	g=b.g
	d=b.d
	f=b.f
	_finishings()
	_routes()
	_court()
	_outer_paths()
	_partitions()
	b.batch("WanFretMasonry",483.,163.,78.)
	for j in 4:
		_gate(j)
	_trees()
	b.batch("CourtsAndGatehouses",537.,165.,78.)
	_pavilion()
	b.batch("OctagonalStonePavilion",687.,196.,84.)
	_lanterns()
	b.finish()
	if h.has_method("action"):
		for j in 4:
			var rot:=Basis(U,j*PI*.5)
			var anchor:=_point(GATES[j])+rot*Vector3(1.634,1.231,1.711)
			h.action("maze_lotus_"+str(j),O+anchor,2.364,"点亮莲花灯引路",_toggle.bind(j))
		h.action("maze_pavilion",O+Vector3(.0,DECK+1.173,.039),2.291,"登亭看花阵",_overlook)
	_update_light()
	g=null
	d=null
	f=null
	b=null

func _finishings()->void:
	# Interlocking four-way key fret, rasterized once with a rolled bevel.
	# The shader projects it in site coordinates, continuous across the joints.
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" fill="none" stroke-linecap="square"><path d="M0 0H256V256H0Z" fill="#070707"/>'
	for stroke in [[32,"303030"],[27,"666666"],[22,"a0a0a0"],[17,"d9d9d9"],[13,"f3f3f3"]]:
		svg+='<g stroke="#%s" stroke-width="%d">'%[stroke[1],stroke[0]]
		for key:Vector2i in [Vector2i(0,0),Vector2i(256,0),Vector2i(128,128),Vector2i(0,256),Vector2i(256,256)]:
			svg+='<path transform="translate(%d %d)" d="M-64 64V0H64V-64M-64 -64H0V64H64"/>'%[key.x,key.y]
		svg+='</g>'
	svg+='</svg>'
	var press:=Image.new()
	if press.load_svg_from_string(svg)==OK:press.generate_mipmaps()
	var fired:=ShaderMaterial.new()
	fired.shader=preload("res://scripts/ymy_maze_brick.gdshader")
	fired.set_shader_parameter("key_fret",ImageTexture.create_from_image(press))
	fired.set_shader_parameter("firing",preload("res://assets/yard/gravel_floor_02_Diffuse.jpg"))
	fired.set_shader_parameter("grain",preload("res://assets/yard/grey_stone_path_Diffuse.jpg"))
	fired.set_shader_parameter("grit",preload("res://assets/yard/gravel_floor_02_nor_gl.jpg"))
	b.m["wan"]=fired
	var coping:=fired.duplicate() as ShaderMaterial
	coping.set_shader_parameter("solid_course",true)
	b.m["grey_cap"]=coping
	for row in [
		["alabaster",Vector3(.641,.614,.571),.383],
		["quoin",Vector3(.532,.486,.403),.672],
		["dome_blush",Vector3(.591,.554,.491),.481]]:
		var marble:=ShaderMaterial.new()
		marble.shader=preload("res://scripts/ymy_maze_marble.gdshader")
		marble.set_shader_parameter("marble",preload("res://assets/surface/white_plaster_02_Diffuse.jpg"))
		marble.set_shader_parameter("mineral",preload("res://assets/yard/grey_stone_path_Diffuse.jpg"))
		marble.set_shader_parameter("inclusions",preload("res://assets/yard/gravel_floor_02_nor_gl.jpg"))
		marble.set_shader_parameter("chalk",row[1])
		marble.set_shader_parameter("age",row[2])
		b.m[row[0]]=marble
	b._surface("petal_cup","surface/white_plaster_02",Vector3.ONE*1.598,"cf7731",.651,.427,.156,.282)
	b._surface("petal_tip","surface/white_plaster_02",Vector3.ONE*1.541,"ffd866",.539,.244,.034,.719)
	b._surface("garden_path","yard/gravel_floor_02",Vector3.ONE*.417,"d5c5a7",.836,.848)
	b._surface("grey_setts","yard/brick_pavement_03",Vector3(.652,.394,.649),"aaa498",.886,.972)
	b._surface("bark_maze","surface/bark_brown_02",Vector3.ONE*.961,"b09076",.931,.671)
	b._surface("mulch","yard/brown_mud_leaves_01",Vector3.ONE*.921,"997955",.918,.551)
	b._surface("lotus_leaf","surface/white_plaster_02",Vector3.ONE*2.61,"587452",.616,.237)
	glow=b.m.petal_tip

func _point(c:Vector2i)->Vector3:
	return Vector3(c.x*STEP,.0,c.y*STEP)

func _join(a:Vector2i,c:Vector2i)->void:
	if not paths.has(a):paths[a]=[]
	if not paths.has(c):paths[c]=[]
	if not paths[a].has(c):
		paths[a].append(c)
		paths[c].append(a)

func _routes()->void:
	for i in range(-2,3):
		for j in range(-2,3):
			var c:=Vector2i(i,j)
			if i<2:_join(c,c+Vector2i.RIGHT)
			if j<2:_join(c,c+Vector2i.DOWN)
	for sx:int in [-1,1]:
		for sy:int in [-1,1]:
			for row:String in RUNS:
				var last:=Vector2i(-99,-99)
				for code in row.split(" "):
					var at:=Vector2i(sx*int(code[0]),sy*int(code[1]))
					if last.x!=-99:_join(last,at)
					last=at

func route(start:Vector2i,goal:=Vector2i.ZERO)->Array[Vector2i]:
	var queue:Array[Vector2i]=[start]
	var seen:={start:start}
	var path:Array[Vector2i]=[]
	if not paths.has(start):return path
	var i:=0
	while i<queue.size():
		var curr:=queue[i]
		i+=1
		if curr==goal:
			while curr!=start:
				path.push_front(curr)
				curr=seen[curr]
			path.push_front(start)
			return path
		for neighbour:Vector2i in paths[curr]:
			if not seen.has(neighbour):
				seen[neighbour]=curr
				queue.append(neighbour)
	return path

func _court()->void:
	g.box("garden_path",Vector3(31.944,.119,45.398),U*(FLOOR-.0695))
	g.box("grey_setts",Vector3(28.813,.094,42.179),U*(FLOOR-.047))
	g.cyl("flag",5.224,5.224,.061,U*.028,48)
	for side:float in S:
		g.box("grey_setts",Vector3(2.286,.041,3.629),Vector3(0.,.068,21.332*side))
		g.box("grey_setts",Vector3(3.583,.043,2.144),Vector3(14.676*side,.064,0.))
		g.box("flag",Vector3(3.767,.044,1.784),Vector3(18.337*side,.033,0.))
	for j in 48:
		var a:=j*TAU/48.
		var v:=Vector3(sin(a),0.,cos(a))
		d.box("grey_cap",Vector3(.686,.052,.19),v*5.191+U*.076,a)
	for i in 170:
		var p:=Vector3(rng.randf_range(-14.,14.),FLOOR+.005,rng.randf_range(-20.68,20.68))
		if p.length_squared()<27.:continue
		var side:=X.rotated(U,rng.randf()*TAU)
		var across:=side.cross(U)
		var k:=rng.randf_range(.028,.081)
		var mat:="lotus_leaf" if rng.randf()>.641 else "mulch"
		f.tri(mat,p-side*k,p+across*k*.481+U*.003,p+side*k)
		f.tri(mat,p+side*k,p-across*k*.461+U*.005,p-side*k)

func _outer_paths()->void:
	# Short runs of worn paving lead back to the park walk. Offsetting the
	# slabs keeps the meeting with the lawn irregular at all four sides.
	for side:float in S:
		var n:=22 if side<0. else 12
		for j in n:
			var t:=(j+.5)/n
			var x:=side*(16.298+(j+.5)*.808)
			var z:=sin(t*PI)*(.892 if side<0. else 1.764)
			if side>0.:z+=1.388*t
			var angle:=rng.randf_range(-.072,.072)
			var root:=Vector3(x,.0,z)
			for i in 2:
				var at:=root+Z*(i-.5)*.887+Z*rng.randf_range(-.041,.038)
				d.box("grey_setts" if j%5==2 else "flag",Vector3(.792,.084,.874),at+U*rng.randf_range(.009,.021),angle)
				b.shade(at+U*.037,.787,.796)
				if j%3==0:
					var leaf:=at+Vector3(.354,.061,(i-.5)*.929)
					for k in 6:
						var axis:=X.rotated(U,k*1.119)
						var tip:=leaf+axis*rng.randf_range(.043,.129)+U*rng.randf_range(.08,.216)
						f.tri("lotus_leaf",leaf-axis*.016,tip,leaf+axis*.024)
	for i in 54:
		var x:=rng.randf_range(-15.164,15.472)
		var z:=-22.682 if i%2==0 else 22.712
		if absf(x)<4.124:continue
		var p:=Vector3(x,.038,z)
		for j in 4:
			var at:=p+Vector3(rng.randf_range(-.131,.145),.0,rng.randf_range(-.124,.126))
			var tip:=at+Z*rng.randf_range(-.079,.079)+U*rng.randf_range(.061,.231)
			f.tri("lotus_leaf",at-X*.014,tip,at+X*.018)

func _partitions()->void:
	for c:Vector2i in paths:
		for move:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
			var other:=c+move
			var outer:=absi(other.x)>6 or absi(other.y)>9
			if outer:
				if (abs(other.x)>6 and c.y==0) or (abs(other.y)>9 and c.x==0):continue
			else:
				if move.x+move.y<0 or paths[c].has(other) or not paths.has(other):continue
			var pivot:=c+other
			var perp:=Vector2i(move.y,move.x)
			_wall(pivot-perp,pivot+perp)
	for joint:Vector2i in joints:
		var p:=_vertex(joint)
		var n:int=joints[joint]
		_course(p,.553,.553,n>=3)
		if n==1:
			d.box("grey_cap",Vector3(.604,.071,.604),p+U*(HEIGHT+.026))
			d.box("wan",Vector3(.571,.063,.571),p+U*(HEIGHT+.084))

func _vertex(v:Vector2i)->Vector3:
	var p:=_point(v)*.5
	# Flare the two cut ends of each outer gate without moving a side passage.
	if abs(v.x)==1 and abs(v.y)==19:p.x=signf(p.x)*1.674
	if abs(v.y)==1 and abs(v.x)==13:p.z=signf(p.z)*1.674
	return p

func _wall(a:Vector2i,c:Vector2i)->void:
	var start:=_vertex(a)
	var end:=_vertex(c)
	var run:=start.distance_to(end)
	var p:=(start+end)*.5
	var angle:=.0 if a.y==c.y else PI*.5
	joints[a]=int(joints.get(a,0))+1
	joints[c]=int(joints.get(c,0))+1
	b.begin(p,angle)
	_course(Vector3.ZERO,run-.553,.522,false)
	# Cover the corner half-posts with the same wall collider. No phantom
	# barrier reaches into a corridor or the open sides of a tree court.
	b.box(U*HEIGHT*.5,Vector3(run+.551,HEIGHT,.554))
	b.shade(U*(FLOOR-.004),2.074,.912)
	for s:float in S:
		d.box("grey_cap",Vector3(run-.549,.067,.074),Vector3(0.,.184,s*.257))
		d.box("grey_cap",Vector3(run-.552,.052,.066),Vector3(0.,1.078,s*.266))
		if rng.randf()>.648:
			var root:=Vector3(rng.randf_range(-.261,.261)*run,FLOOR,.303*s)
			for j in 9:
				var axis:=U.rotated(Z,rng.randf_range(-.85,.85)).rotated(U,rng.randf()*TAU)
				var foot:=root+Vector3(rng.randf_range(-.094,.094),0.,s*rng.randf_range(.0,.048))
				f.tri("lotus_leaf",foot-X*.014,foot+axis*rng.randf_range(.064,.241),foot+X*.017)
	b.end()

func _course(p:Vector3,length:float,w:float,pier:bool)->void:
	g.box("wan",Vector3(length,1.149,w),p+U*.562)
	g.box("wan",Vector3(length-.006,.143,w+.041),p+U*1.201)
	if pier:d.box("grey_cap",Vector3(.608,.092,.608),p+U*1.314)

func _stone_urn(p:Vector3,k:float)->void:
	var profile:=[[.0,.17],[.056,.172],[.079,.119],[.138,.093],[.197,.171],[.318,.202],[.359,.216],[.432,.151],[.459,.142],[.5,.091],[.547,.073],[.62,.012]]
	for i in profile.size()-1:
		var a:Array=profile[i]
		var c:Array=profile[i+1]
		d.cyl("alabaster",k*c[1],k*a[1],k*(c[0]-a[0]),p+U*k*a[0],13)
	for j in 9:
		var r:=TAU*j/9.
		var normal:=Vector3(sin(r),0.,cos(r))
		f.cyl_between("marble",p+k*(U*.168+normal*.142),p+k*(U*.319+normal*.197),.017*k,6)

func _rosette()->Mesh:
	var m:=Geo.new(b.m)
	m.cyl("quoin",.618,.622,.109,-U*.0545,24,.0,PI*.5)
	for layer in 2:
		for j in 8:
			var a:=(j+.5*layer)*TAU/8.
			var v:=U.rotated(Z,a)
			var tangent:=X.rotated(Z,a)
			var last:=[]
			for row in 6:
				var t:=row/5.
				var bell:float=pow(maxf(.0,sin(t*PI)),.581)
				var width:=(.021+.292*bell)*(.67+.53*t)
				var centre:=v*(.132+.876*t)+Z*(.126+.159*bell-.047*t)
				var now:=[]
				for col in 5:
					var u:=(col-2.)*.5
					var y:float=.046*cos(PI*u)+.053*pow(absf(u),3.)
					var point:Vector3=centre+tangent*width*u+Z*(y*bell)
					if layer==1:point=point*.688+Z*.168
					now.append(point)
					if row>0 and col>0:
						m.quad("alabaster",last[col-1],now[col-1],now[col],last[col])
					if row>0 and col==2 and layer==0:
						var ridge:=tangent*.019
						var z:=Z*.012
						m.quad("marble",last[2]-ridge+z,now[2]-ridge+z,now[2]+ridge+z,last[2]+ridge+z)
				if row>0 and layer==0:
					m.quad("quoin",last[0],last[0]-Z*.131,now[0]-Z*.131,now[0])
					m.quad("quoin",now[4],now[4]-Z*.131,last[4]-Z*.131,last[4])
				last=now
	m.torus("quoin",.238,.022,Z*.423,Basis(X,PI*.5),19,5)
	m.blob("alabaster",Z*.431,Vector3(.227,.228,.104),14,7)
	for k in 7:
		var a:=k*TAU/7.
		m.blob("quoin",Vector3(.13*sin(a),.13*cos(a),.521),Vector3(.031,.031,.024),6,3)
	return m.to_mesh()

func _flower(p:Vector3,r:float,reverse:=false)->void:
	var pose:=Basis(U,PI if reverse else .0)*Basis.from_scale(Vector3.ONE*r)
	b.repeat("AcanthusRose",Transform3D(pose,p),_rosette,65.)

func _volute(p:Vector3,r:float,s:float)->void:
	var prev:=p-U*r
	for i in 24:
		var t:=(i+1.)/24.
		var a:=TAU*1.534*t
		var next:=p+Vector3(s*sin(a),-cos(a),.063*t)*r*(1.-.898*t)
		f.cyl_between("marble",prev,next,r*(.092+.034*t),6)
		prev=next
	f.blob("alabaster",prev,Vector3(.139,.152,.186)*r,8,4)

func _arch()->void:
	var p:=U*2.327
	# Four concentric mouldings and recessed wedge joints around a true opening.
	for i in 23:
		var left:=(i/23.-.5)*PI
		var right:=((i+1)/23.-.5)*PI
		var a:=Vector3(sin(left),cos(left),0.)
		var c:=Vector3(sin(right),cos(right),0.)
		var outs:=[1.306,1.364,1.401,1.544,1.596,1.668]
		var front:=[.374,.428,.359,.359,.419,.369]
		if i==11:
			outs=[1.238,1.314,1.398,1.544,1.632,1.733]
			front=[.466,.486,.477,.484,.491,.461]
		for sign_z:float in S:
			for j in 5:
				var q:Vector3=p+Z*sign_z*front[j]
				var w:Vector3=p+Z*sign_z*front[j+1]
				var key:="quoin" if j==2 and i%4==0 else "alabaster"
				g.quad(key,q+a*outs[j],q+c*outs[j],w+c*outs[j+1],w+a*outs[j+1])
			var base:=p+Z*sign_z*.372
			f.cyl_between("grey_cap",base+a*1.398,base+a*1.563,.007,5)
			if i%2==0:_flower(p+(a+c).normalized()*1.469+Z*.387*sign_z,.08,sign_z<0.)
		g.quad("marble",p+a*outs[0]-Z*front[0],p+c*outs[0]-Z*front[0],p+c*outs[0]+Z*front[0],p+a*outs[0]+Z*front[0])
		g.quad("quoin",p+c*outs[5]-Z*front[5],p+a*outs[5]-Z*front[5],p+a*outs[5]+Z*front[5],p+c*outs[5]+Z*front[5])
	b.box(Vector3(0.,4.096,.0),Vector3(2.785,.799,.768))
	# Split crown and carved cartouche, a condensed nod to the old Garden Gate.
	for s:float in S:
		for k in 16:
			var t:=k/16.
			var v:=(k+1.)/16.
			var a:=Vector3(s*(.677+t*1.398),4.143-1.351*smoothstep(.0,1.,t),.0)
			var c:=Vector3(s*(.677+v*1.398),4.143-1.351*smoothstep(.0,1.,v),.0)
			var low_a:=maxf(2.419,2.286+sqrt(maxf(.0,1.672*1.672-a.x*a.x)))
			var low_c:=maxf(2.419,2.286+sqrt(maxf(.0,1.672*1.672-c.x*c.x)))
			for face:float in S:
				var edge:=Z*(face*.294)
				g.quad("quoin",a+edge,c+edge,Vector3(c.x,low_c,.0)+edge,Vector3(a.x,low_a,.0)+edge)
			b._span(g,"quoin",a,c,.183,.612)
			b._span(d,"marble",a+U*.083,c+U*.083,.09,.751)
		for side:float in S:
			_volute(Vector3(1.728*s,2.748,.373*side),.279,s)
			_volute(Vector3(1.089*s,3.688,.375*side),.236,-s)
		d.box("marble",Vector3(.697,.187,.718),Vector3(1.804*s,2.467,.0))
		_stone_urn(Vector3(1.911*s,2.814,.0),.841)
	g.blob("alabaster",U*4.101,Vector3(.897,.471,.421),26,11)
	g.box("alabaster",Vector3(1.688,.442,.861),U*4.114)
	for k:float in S:
		d.box("marble",Vector3(1.781,.063,.946),U*(4.128+k*.251))
		_flower(Vector3(0.,3.739,k*.487),.197,k<0.)
	d.box("bronze",Vector3(1.492,.411,.069),Vector3(0.,4.128,.451))
	for s:float in S:
		d.box("quoin",Vector3(1.453,.019,.022),Vector3(0.,4.128+s*.183,.489))
	b.text(Vector3(0.,4.126,.492),"黄 花 阵",.287,"ffe8b7").outline_size=0
	_stone_urn(U*4.496,.817)

func _gate(j:int)->void:
	var yaw:=PI*.5*j
	var gate:=_point(GATES[j])+Z.rotated(U,yaw)*(STEP*.5)
	b.begin(gate,yaw)
	for s:float in S:
		var base:=X*1.683*s
		var tall:=2.29 if j==0 else 1.833
		g.box("quoin",Vector3(.711,tall,.767),base+U*tall*.5)
		b.box(base+U*(tall*.5+.032),Vector3(.821,tall+.116,.888))
		for row in [[.178,.853,.238],[.382,.796,.137],[.479,.756,.066],[tall-.187,.759,.078],[tall-.083,.833,.123],[tall+.059,.918,.132]]:
			d.box("alabaster",Vector3(row[1],row[2],row[1]+.03),base+U*row[0])
		for sign_z:float in S:
			var center:=base+Z*.372*sign_z
			for sign_x:float in S:
				d.box("alabaster",Vector3(.083,tall-.631,.173),center+Vector3(.289*sign_x,tall*.5+.137,.0))
			for k in 4:
				d.box("stone",Vector3(.492,.016,.093),center+U*(.558+k*(tall-.832)*.25))
			_flower(center+Vector3(.0,tall-.522,.067*sign_z),.182,sign_z<0.)
		b.shade(base+U*FLOOR,1.106,1.279)
		if j!=0:_stone_urn(base+U*(tall+.117),1.051)
	if j==0:
		_arch()
		_sign()
	# A standing lotus outside each jamb marks where the optional trail starts.
	var rest:=Vector3(1.643,.0,.681)
	d.cyl("alabaster",.144,.206,.144,rest+U*.082,10)
	d.cyl("bronze",.067,.099,.776,rest+U*.222,10)
	d.cyl("gold",.116,.092,.05,rest+U*.915,10)
	d.cyl("bronze",.224,.079,.163,rest+U*.968,12)
	b.cylinder(rest,.182,1.171)
	b.repeat("FestivalLotus",Transform3D(Basis.from_scale(Vector3.ONE*1.31),rest+U*1.102),_lotus,98.)
	_light(rest+U*1.414,.789,3.124)
	b.end()

func _sign()->void:
	b.begin(Vector3(-5.182,.0,.977),.203)
	b.box(Vector3(.0,.751,.0),Vector3(2.449,1.479,.404))
	for s:float in S:
		d.box("grey_cap",Vector3(.217,.229,.347),Vector3(s*.873,.153,.0))
		d.box("bronze",Vector3(.113,1.172,.138),Vector3(s*.873,.716,.0))
	g.box("bronze",Vector3(2.472,1.021,.11),U*1.168)
	d.box("pine",Vector3(2.394,.963,.063),Vector3(0.,1.168,.076))
	for s:float in S:
		d.box("inlay",Vector3(2.296,.017,.016),Vector3(.0,1.168+s*.438,.114))
		d.box("inlay",Vector3(.017,.883,.016),Vector3(1.151*s,1.168,.114))
	b.text(Vector3(0.,1.432,.124),"黄花阵    万花阵",.154,"ffdfa4").outline_size=0
	b.text(Vector3(0.,1.134,.122),"四门相望，槐荫入阵。中秋夜里，\n宫人曾手提莲花灯，竞相赶往阵心。",.094,"f4e6cc").outline_size=0
	b.text(Vector3(.0,.876,.124),"在门边点亮莲花灯，可循灯找到八方亭。",.081,"f2cd8c").outline_size=0
	b.end()

func _trees()->void:
	var db:=preload("res://assets/crown/boughs.res")
	var elm:Mesh=db.get_meta("round")[0][0]
	var leaflet:Material
	for k in elm.get_surface_count():
		if elm.surface_get_name(k)=="card_green":leaflet=elm.surface_get_material(k)
	for sx:float in S:
		for sz:float in S:
			var center:=Vector3(5.*STEP*sx,.0,8.*STEP*sz)
			b.begin(center)
			var angle:=rng.randf()*TAU
			# Octagonal tree court. Root buttresses and broad leaflets on a
			# weeping framework give the low umbrella habit of a dragon-claw tree.
			g.cyl("wan",1.131,1.185,.617,U*.033,8)
			d.cyl("grey_cap",1.212,1.182,.096,U*.614,8)
			d.cyl("mulch",1.077,1.077,.047,U*.682,8)
			b.cylinder(Vector3.ZERO,1.157,.707)
			for i in 8:
				var v:=X.rotated(U,PI*.25*i+angle)
				d.cyl_between("bark_maze",v*.793+U*.684,U*1.153,.136,8)
				d.cyl_between("bark_maze",v*.772+U*.693,v*.934+U*.647,.088,6)
				var at:=v*.736+U*.71
				_foliage(db,"shrub",center+at,Vector3(.209,.172,.194),null,false)
			b.end()
			var size:=rng.randf_range(.677,.796)
			_foliage(db,"willow",center+U*.653,Vector3(size*1.054,size,size*1.063),leaflet,true)
			b.begin(Vector3(sx*18.107,.0,sz*9.634))
			b.cylinder(Vector3.ZERO,.192,2.79)
			b.shade(U*.062,1.412,1.474)
			b.end()
			_foliage(db,"round",Vector3(sx*18.107,.0,sz*9.634),Vector3(.791,.871,.818),null,true)
			for j in 5:
				var p:=Vector3((17.11+rng.randf()*.843)*sx,.0,sz*(12.251+j*1.563))
				_foliage(db,"shrub",p,Vector3(.734,.513,.638),null,false)

func _foliage(db:Resource,kind:String,at:Vector3,size:Vector3,leaflet:Material,distant:bool)->void:
	var rot:=rng.randf()*TAU
	var set:Array=db.get_meta(kind)[rng.randi()%3]
	for j in (2 if distant else 1):
		var tree:=MeshInstance3D.new()
		tree.mesh=set[j]
		tree.position=at
		tree.rotation.y=rot
		tree.scale=size
		tree.visibility_range_begin=.0 if j==0 else 137.
		tree.visibility_range_end=137. if j==0 else 501.
		tree.visibility_range_end_margin=7.
		if j==1:
			tree.visibility_range_begin_margin=7.
			tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if leaflet:
			var m:=set[j] as ArrayMesh
			for k in m.get_surface_count():
				if m.surface_get_name(k)=="card_willow":tree.set_surface_override_material(k,leaflet)
		add_child(tree)

func _column()->Mesh:
	var m:=Geo.new(b.m)
	# Fluted shafts, convex torus bases and paired Ionic volutes.
	var profile:=[[.0,.314],[.083,.319],[.14,.269],[.221,.268],[.259,.237],[.34,.226],
		[.398,.202],[2.415,.173],[2.468,.214],[2.554,.221],[2.613,.262],[2.667,.277]]
	for i in profile.size()-1:
		var a:Array=profile[i]
		var c:Array=profile[i+1]
		m.cyl("alabaster",c[1],a[1],c[0]-a[0],U*a[0],23)
	m.box("quoin",Vector3(.642,.08,.642),U*.041)
	m.box("alabaster",Vector3(.604,.119,.627),U*2.728)
	m.box("alabaster",Vector3(.674,.082,.658),U*2.808)
	for ring in [[.194,.267,.041],[.321,.239,.019],[.396,.204,.019],[2.439,.212,.017],[2.509,.219,.026]]:
		m.torus("marble",ring[1],ring[2],U*ring[0],Basis.IDENTITY,21,5)
	for i in 16:
		var v:=X.rotated(U,i*TAU/16.)
		m.cyl_between("alabaster",v*.193+U*.411,v*.165+U*2.395,.017,7)
		m.blob("marble",v*.219+U*2.56,Vector3(.037,.067,.037),6,4)
	for j in 4:
		m.push_tr(U*2.632,j*PI*.5)
		for side:float in S:
			var center:=Vector3(side*.185,.0,.226)
			var last:=center-U*.091
			for i in 16:
				var t:=(i+1.)/16.
				var a:=TAU*t*1.408
				var point:=center+Vector3(side*sin(a),-cos(a),.0)*(.091-.069*t)
				m.cyl_between("alabaster",last,point,.017,6)
				last=point
		m.pop()
	return m.to_mesh()

func _baluster()->Mesh:
	var m:=Geo.new(b.m)
	var profile:=[[.0,.085],[.048,.083],[.084,.059],[.139,.052],[.235,.091],[.302,.093],[.375,.064],[.441,.048],[.492,.062],[.521,.089],[.554,.089]]
	for i in profile.size()-1:
		var a:Array=profile[i]
		var c:Array=profile[i+1]
		m.cyl("alabaster",c[1],a[1],c[0]-a[0],U*a[0],10)
	return m.to_mesh()

func _parapet(start:float,stop:float)->void:
	var last:=Vector3(sin(start)*2.853,DECK,cos(start)*2.853)
	for i in 7:
		var a:=lerpf(start,stop,i/6.)
		var next:=Vector3(sin(a)*2.853,DECK,cos(a)*2.853)
		if i in [0,6]:
			g.box("alabaster",Vector3(.248,.754,.255),next+U*.374,a)
			d.box("quoin",Vector3(.273,.137,.277),next+U*.73,a)
			d.blob("alabaster",next+U*.817,Vector3(.131,.084,.136),9,4)
		else:b.repeat("MazeBaluster",Transform3D(Basis(U,a),next+U*.116),_baluster,124.)
		if i>0:
			var delta:=next-last
			var mid:=(last+next)*.5
			var yaw:=atan2(-delta.z,delta.x)
			g.box("quoin",Vector3(delta.length()+.051,.128,.241),mid+U*.069,yaw)
			g.box("alabaster",Vector3(delta.length()+.052,.113,.216),mid+U*.724,yaw)
			d.box("marble",Vector3(delta.length()+.045,.042,.245),mid+U*.794,yaw)
			b.box(mid+U*.39,Vector3(delta.length()+.074,.817,.214),yaw)
		last=next

func _cupola()->void:
	# Segmented limestone cupola, ribs over each column, shallow lead joints
	# along the curved profile. The soffit is visible from the central rosette.
	var profile:=[[2.255,4.451],[2.193,4.673],[2.146,4.704],[2.11,4.81],[2.065,5.034],
		[1.981,5.265],[1.866,5.52],[1.716,5.763],[1.516,5.974],[1.252,6.168],
		[.963,6.337],[.658,6.448],[.334,6.517],[.138,6.528]]
	for i in profile.size()-1:
		var a:Array=profile[i]
		var c:Array=profile[i+1]
		g.cyl("dome_blush",c[0],a[0],c[1]-a[1],U*a[1],48)
		if i>2:d.torus("quoin",a[0],.013,U*a[1],Basis.IDENTITY,48,4)
		for j in 16:
			var angle:=(j+.0)*TAU/16.
			var dir:=X.rotated(U,angle)
			var start:Vector3=U*a[1]+dir*a[0]
			var stop:Vector3=U*c[1]+dir*c[0]
			var r:=.074 if j%2!=0 else .026
			d.cyl_between("alabaster",start,stop,r,8)
			d.sphere("alabaster",r,start,1.,8,4)
	var base:=U*6.467
	g.cyl("alabaster",.33,.46,.132,base,24)
	d.torus("quoin",.393,.047,base+U*.107,Basis.IDENTITY,21,6)
	_stone_urn(U*6.571,1.452)
	g.cyl("bronze",.013,.038,.333,U*7.421,9)
	d.blob("gold",U*7.58,Vector3(.064,.087,.064),10,6)
	# The recessed ceiling medallion is a series of cast leaves rather than
	# a flat painted disk. Local Y of the roof is relative to the plinth.
	g.cyl("quoin",2.058,2.067,.119,U*3.801,32)
	g.cyl("marble",1.743,1.679,.065,U*3.749,32)
	for r:float in [.354,.614,1.18,1.536,1.811]:
		d.torus("alabaster",r,.033,U*3.746,Basis.IDENTITY,34,6)
	for j in 24:
		var a:=TAU*j/24.
		f.push_tr(U*3.742,a)
		f.blob("alabaster",Z*.918,Vector3(.073,.057,.263),9,4)
		f.blob("quoin",Z*1.347,Vector3(.098,.049,.147),8,4)
		f.pop()
	d.blob("alabaster",U*3.712,Vector3(.271,.133,.271),15,6)

func _pavilion()->void:
	# Four stairs meeting the circular foundation and the four paths.
	g.cyl("blocks",3.016,3.081,.932,U*.048,48)
	g.cyl("quoin",3.134,3.116,.138,U*(DECK-.139),48)
	g.cyl("alabaster",3.153,3.139,.083,U*(DECK-.083),48)
	b.cylinder(Vector3.ZERO,3.108,DECK)
	for k in 4:
		var angle:=PI*.5*k
		var v:=Z.rotated(U,angle)
		b.stairs(v*5.207,v*3.041+U*DECK,1.649,6,false)
		_parapet(angle+.367,angle+PI*.5-.367)
		b.begin(Vector3.ZERO,angle)
		for side:float in S:
			var p:=Vector3(.851*side,.0,4.121)
			g.box("quoin",Vector3(.182,.423,2.303),p+U*.436,.0,.443)
			d.box("alabaster",Vector3(.224,.081,2.349),p+U*.692,.0,.443)
		b.end()
	for j in 8:
		var a:=TAU*(j+.5)/8.
		var v:=Z.rotated(U,a)
		var p:=v*2.169+U*DECK
		g.cyl("alabaster",.159,.179,2.865,p,13)
		b.repeat("MazeIonicColumns",Transform3D(Basis(U,a),p),_column,179.)
		b.cylinder(p,.229,2.911)
		b.shade(p,.582,.609)
	# Octagonal entablature above the stone capitals.
	for i in 8:
		b.begin(Vector3.ZERO,PI*.25*i)
		g.box("alabaster",Vector3(1.993,.318,.583),Vector3(.0,3.992,2.054))
		g.box("marble",Vector3(2.066,.097,.712),Vector3(.0,4.156,2.069))
		g.box("quoin",Vector3(2.1,.089,.727),Vector3(.0,3.851,2.106))
		g.box("alabaster",Vector3(2.184,.142,.768),Vector3(.0,4.337,2.154))
		g.box("marble",Vector3(2.244,.078,.837),Vector3(.0,4.436,2.133))
		d.box("quoin",Vector3(2.089,.142,.161),Vector3(.0,4.242,2.337))
		for j in 13:
			d.box("alabaster",Vector3(.084,.149,.113),Vector3((j-6.)*.153,4.217,2.447))
		for j in 5:
			var p:=Vector3((j-2.)*.347,4.007,2.354)
			_flower(p,.104)
			if j<4:_volute(p+X*.167,.071,1.)
		b.end()
	g.cyl("alabaster",2.358,2.326,.443,U*4.016,32)
	_cupola()
	var p:=U*(DECK+.008)
	d.torus("bronze",.917,.012,p,Basis.IDENTITY,32,4)
	d.torus("quoin",1.086,.013,p,Basis.IDENTITY,32,4)
	for j in 16:
		var v:=X.rotated(U,TAU*j/16.)
		var side:=v.cross(U)
		d.tri("quoin",p,p+v*.826,p+v*.373+side*.087)
		d.tri("bronze",p,p+v*.373-side*.087,p+v*.826)
	_light(U*3.312,2.718,5.148)

func _lotus()->Mesh:
	var m:=Geo.new(b.m)
	for layer in 3:
		for j in 7:
			var a:=TAU*(j+.5*layer)/7.
			var dir:=Z.rotated(U,a)
			var across:=X.rotated(U,a)
			var last:=[]
			for row in 6:
				var t:=row/5.
				var curve:=maxf(.0,sin(PI*t))
				var radius:=.01+.163*t-(.057*t)*layer+.02*curve
				var rise:=t*(.067+.065*layer)+curve*.014
				var mid:=dir*radius+U*rise
				var now:=[]
				for col in 5:
					var q:=.5*(col-2.)
					var p:Vector3=mid+across*q*(.002+.064*pow(curve,.674))+(U-dir)*(.018*q*q*curve)
					now.append(p)
					if col!=0 and row!=0:
						var mat:="lotus_leaf" if layer==0 else ("petal_cup" if row<3 else "petal_tip")
						m.quad(mat,last[col-1],now[col-1],now[col],last[col])
				last=now
	m.cyl("bronze",.076,.039,.053,-U*.041,9)
	m.blob("petal_tip",U*.116,Vector3(.048,.097,.048),9,5)
	return m.to_mesh()

func _light(p:Vector3,watts:float,r:float)->void:
	var l:=OmniLight3D.new()
	l.position=g._cur()*p
	l.light_color=Color("ffc06b")
	l.omni_range=r
	l.light_specular=.311
	l.distance_fade_enabled=true
	l.distance_fade_begin=31.
	l.distance_fade_length=13.
	l.set_meta("watts",watts)
	add_child(l)
	lights.append(l)

func _lanterns()->void:
	guide=MultiMeshInstance3D.new()
	guide.name="LanternTrail"
	guide.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guide.visibility_range_end=71.
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=_lotus()
	guide.multimesh=mm
	guide.visible=false
	add_child(guide)

func _toggle(index:int)->String:
	if gate_index==index:
		_clear()
		return "莲花灯熄了，可以自己探路。"
	var line:=route(GATES[index])
	if line.is_empty():return ""
	var mm:=guide.multimesh
	mm.instance_count=line.size()
	for j in line.size():
		var p:=_point(line[j])
		var k:=1.106
		if j>0 and j<line.size()-1:
			var outgoing:=_point(line[j+1])-p
			var incoming:=p-_point(line[j-1])
			if absf(incoming.dot(outgoing))<.1:k=1.416
		var r:=p.length()
		p.y=FLOOR+.044
		if r<3.167:p.y=DECK+.054
		elif r<5.221:p.y=DECK*(5.231-r)/2.177+.176
		mm.set_instance_transform(j,Transform3D(Basis.from_scale(Vector3.ONE*k),p))
	if gate_index!=-1:_clear()
	gate_index=index
	if host.has_method("label"):host.label("maze_lotus_"+str(index),"熄灭引路灯")
	guide.visible=true
	_update_light()
	return "沿着地上的莲花灯走。灯到转弯处，会大一圈。"

func _clear()->void:
	guide.visible=false
	if gate_index!=-1 and host.has_method("label"):host.label("maze_lotus_"+str(gate_index),"点亮莲花灯引路")
	gate_index=-1
	_update_light()

func _overlook()->String:
	if gate_index!=-1:_clear()
	host.sit(O+Vector3(.0,DECK+1.689,-.918),O+Vector3(.0,1.311,10.738))
	return "槐树守在四角，南门就在面前两根石柱之间。"

func _update_light()->void:
	var hour:=11.
	if host.get("main")!=null:hour=host.main.daylight.hour
	var dusk:=maxf(1.-smoothstep(5.2,7.46,hour),smoothstep(17.53,19.863,hour))
	for l in lights:l.light_energy=float(l.get_meta("watts"))*(.038+dusk)
	glow.emission_energy_multiplier=(1.842 if gate_index!=-1 else .319)+dusk*1.318

func _process(dt:float)->void:
	watch-=dt
	if watch>.0 or host==null:return
	watch=.276 if gate_index!=-1 else 1.15
	if host.get("player")==null:return
	var p:Vector3=host.player.camera.global_position-O
	if gate_index!=-1 and (Vector2(p.x,p.z).length_squared()<5.193 or absf(p.x)>19.433 or absf(p.z)>26.381):_clear()
	if p.length_squared()<180.*180.:_update_light()
