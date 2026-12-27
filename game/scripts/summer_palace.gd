extends Node3D
## Summer Palace, southern axis. Scope is the existing compressed park.
## Plans follow the game's shoreline and hill datum, not a surveyed site.
## Reference: Beijing Municipal Administration Center of Parks
## https://gygl.beijing.gov.cn/whgy/whgy_wsgc/201912/t20191206_885306.html
## https://gygl.beijing.gov.cn/mlgy/mlgy_gyjg01/201912/t20191211_1048116.html
## Paiyun Hall, stair sequences and plaques:
## https://www.visitbeijing.com.cn/article/47QkWhIqaRf
## https://www.visitbeijing.com.cn/article/4A8MUPlw9rw
## https://summerpalace.net.cn/longevity/detailqianshan/381.html
## https://summerpalace.net.cn/longevity/detailqianshan/382.html
const Art=preload("res://scripts/summer_eaves.gd")
const Paint=preload("res://scripts/summer_eaves_paint.gd")
const O:=Vector3(-792.,0.,0.)
const X:=Vector3.RIGHT
const UP:=Vector3.UP
const Z:=Vector3.BACK
const OCT:=.4142135623730951
const S:=[-1.,1.]
const SHORE:=.154
const COURT:=2.254
const TOP:=25.982
const TOWER:=Vector3(0.,27.064,-.412)
const HALL:=Vector3(0.,COURT,28.274)

var h
var b:=Art.new()
var g:Geo
var d:Geo
var f:Geo
var lamps:Array[OmniLight3D]=[]
var wait:=.0
var views:Array[Vector3]=[]

func install(hub)->void:
	h=hub
	name="SummerPalaceAxis"
	position=O
	b.install(self,hub)
	g=b.g
	d=b.d
	f=b.f
	preload("res://scripts/summer_palace_detail.gd").new().build(b)
	_terraces()
	_paiyun()
	_foxiang()
	_lakeside()
	b.finish()
	_actions()
	_light()
	g=null
	d=null
	f=null
	b=null

func _lamp(p:Vector3,distance:float,power:float)->void:
	var light:=OmniLight3D.new()
	light.position=g._cur()*p
	light.omni_range=distance
	light.omni_attenuation=1.406
	light.light_color=Color("ffd798")
	light.light_specular=.311
	light.distance_fade_enabled=true
	light.distance_fade_begin=27.5
	light.distance_fade_length=16.25
	light.set_meta("power",power)
	add_child(light)
	lamps.append(light)

func _light()->void:
	if not h.get("main"):return
	var hour:float=h.main.daylight.hour
	var evening:=maxf(1.-smoothstep(5.6,7.824,hour),smoothstep(16.97,19.377,hour))
	for lamp in lamps:lamp.light_energy=float(lamp.get_meta("power"))*(.165+.835*evening)

func _process(dt:float)->void:
	wait-=dt
	if wait>0.:return
	wait=.75
	if h.get("player") and h.player.camera.global_position.distance_squared_to(O)<250.*250.:_light()

func _shelter(p:Vector3,w:float,depth:float)->void:
	if not h.get("world") or not h.world is Node:return
	var rain=h.world.get_node_or_null("Showers")
	if rain:
		var z:=O+p
		rain._roof(Rect2(z.x-w*.5,z.z-depth*.5,w,depth),z.y)

func _actions()->void:
	if not h.has_method("action"):return
	for i in views.size():
		var p:=views[i]
		h.action("summer_corridor_"+str(i),O+p,2.157,"坐看昆明湖",_sit.bind(p))
	h.action("summer_hill",O+Vector3(3.764,TOP+.901,12.381),2.201,"倚栏望湖",_look)
	h.action("summer_throne",O+HALL+Vector3(0,1.292,-.826),2.393,"细看排云殿的陈设",_read)

func _sit(p:Vector3)->String:
	h.sit(O+p+UP*.797,O+p+Vector3(5.,.519,33.))
	return "湖风从挂落下吹进来。"

func _look()->String:
	h.sit(O+Vector3(3.762,TOP+1.694,11.878),O+Vector3(32.,5.8,130.))
	return "从万寿山向南，可以沿着长廊的屋脊找到湖岸。"

func _read()->String:
	if h.has_method("note"):
		h.note("排云殿","排云殿坐落在原大报恩延寿寺多宝殿的旧址上。清光绪年间重建后，这里是慈禧太后寿辰时接受朝贺的地方。殿内的宝座、围屏和宫扇沿着中轴排列。廊外铜缸用于贮水防火，俗称“门海”。\n\n从月台两侧绕到殿后，可以沿折返石阶登上佛香阁高台。")
		return ""
	return "宝座与围屏居中，宫扇和铜炉分列两边。"

func _platform(p:Vector3,w:float,depth:float,low:float,high:float,stone:="blocks")->void:
	var center:=p+UP*(low+high)*.5
	var span:=high-low
	g.box(stone,Vector3(w-.129,span-.139,depth-.129),center-UP*.07)
	g.box("stone",Vector3(w+.091,.158,depth+.091),p+UP*(high-.177))
	g.box("flag",Vector3(w,.115,depth),p+UP*(high-.058))
	d.box("marble",Vector3(w+.045,.081,depth+.045),p+UP*(high-.347))
	b.box(center,Vector3(w,span,depth))

func _portal_ramp()->void:
	# The riverside terrace connects to both halves of the gallery. Nothing
	# crosses the straight path pedestrians take on the north shore.
	var p:=Vector3(0.,0.,41.381)
	g.box("flag",Vector3(22.63,.211,3.861),p+UP*(SHORE-.106))
	b.box(p+UP*(SHORE-.105),Vector3(22.63,.21,3.869))
	for s:float in S:
		b.stairs(Vector3(0.,SHORE,41.381+1.924*s),Vector3(0.,-.015,41.381+2.623*s),22.29,1,false,-.093)
		for i in 5:
			var x:=s*(6.312+i*1.056)
			d.box("stone",Vector3(.067,.037,3.821),Vector3(x,SHORE-.017,41.381))
		b.stairs(Vector3(s*3.169,SHORE,39.536),Vector3(s*3.169,COURT,35.67),3.414,13,false)
		b.rail(Vector3(s*4.913,SHORE+.152,39.519),Vector3(s*4.913,COURT+.152,35.683),1.287,.88)
	# A broad, shallow relief slab between the two flights.
	var slope:=Vector3(0.,COURT-SHORE,-3.866)
	var pitch:=atan2(slope.y,-slope.z)
	var mid:=Vector3(0.,.5*(SHORE+COURT),37.603)
	var normal:=Basis(X,pitch)*UP
	var length:=slope.length()
	g.box("marble",Vector3(2.921,.307,length+.051),mid-normal*.112,.0,pitch)
	b.box(mid-normal*.112,Vector3(2.921,.307,length+.051),.0,pitch)
	for j in 3:
		var pt:=mid+slope*((j-1.)/3.)+normal*.059
		d.card("stone_art",pt,X,slope.normalized(),1.143,length*.152,Paint.region(10 if j==1 else 8))
		for s:float in S:
			var edge:=pt+X*s*1.265
			d.box("marble",Vector3(.117,.081,length*.342),edge,.0,pitch)
	for s:float in S:
		for i in 3:
			var x:=s*(5.82+2.313*i)
			d.box("stone",Vector3(1.994,.195,.738),Vector3(x,.198,39.016))
			d.box("marble",Vector3(2.102,.084,.828),Vector3(x,.337,39.016))
	# A pair of short stone causeways rising gently from the park paths.
	for s:float in S:
		b.stairs(Vector3(s*24.141,0.,30.281),Vector3(s*18.66,COURT,30.281),4.181,14,true)

func _terraces()->void:
	_portal_ramp()
	_platform(Vector3(0,0,25.581),37.32,20.178,-.093,COURT)
	for s:float in S:
		b.rail(Vector3(s*4.93,COURT,35.507),Vector3(s*18.495,COURT,35.507))
		b.rail(Vector3(s*18.495,COURT,35.507),Vector3(s*18.495,COURT,32.455))
		b.rail(Vector3(s*18.495,COURT,28.083),Vector3(s*18.495,COURT,18.739))
		for x in [7.349,12.981]:_vat(Vector3(x*s,.0,36.864))
	b.batch("PaiyunMoonTerrace")
	# The game hill is steeper than the real approach. Give the player two
	# mirror-image staircases with three traverses each and level landings.
	# Even under the final return the hill surface never reaches the steps.
	_platform(Vector3(0,0,.057),30.126,25.448,.0,TOP,"blocks")
	for s:float in S:
		b.rail(Vector3(2.634*s,TOP,12.503),Vector3(14.784*s,TOP,12.503))
		b.rail(Vector3(14.784*s,TOP,12.503),Vector3(14.784*s,TOP,-12.379))
		b.rail(Vector3(14.784*s,TOP,-12.379),Vector3(2.295*s,TOP,-12.379))
		for y:float in [11.267,18.476,23.981,25.469]:
			d.box("stone",Vector3(.178,.214,25.272),Vector3(s*15.067,y,.052))
		_return(s)
	# Hill access at the north edge. Meet the existing terrain, just before
	# the path towards the old Hall of Wisdom.
	b.stairs(Vector3(0.,24.203,-17.026),Vector3(0.,TOP,-12.641),4.415,11,false,21.902)
	var y1:=lerpf(COURT,TOP,1./3.)
	_platform(Vector3(0,0,18.711),5.191,5.735,COURT,y1)
	_platform(Vector3(0,0,14.12),5.191,2.924,y1-.146,TOP)
	_platform(Vector3(0,0,14.12),5.226,2.928,3.371,y1-.145)
	b.rail(Vector3(-2.599,y1,21.447),Vector3(2.599,y1,21.447),1.287,.911)
	b.rail(Vector3(-2.599,TOP,15.415),Vector3(2.599,TOP,15.415),1.287,.911)
	b.rail(Vector3(-2.551,y1,15.953),Vector3(2.551,y1,15.953),1.265,.91)
	for y in [4.023,8.728]:
		d.box("stone",Vector3(5.29,.135,.321),Vector3(0,y,21.429))
	b.batch("LongevityTerraces")
	_shelter(Vector3(0,15.29,HALL.z),25.,12.)

func _return(s:float)->void:
	var run:=12.756
	var width:=2.716
	var rise:=(TOP-COURT)/3.
	for level in 3:
		var start:=15.351 if level%2==0 else 2.595
		var stop:=2.595 if level%2==0 else 15.351
		var z:=20.188-level*3.016
		var y:=COURT+rise*level
		var a:=Vector3(start*s,y,z)
		var c:=Vector3(stop*s,y+rise,z)
		b.stairs(a,c,width,47,false,COURT-.332,true)
		# The high triangular cheeks are faced in coursed, dressed stone.
		# A moulding below the strings and narrow vertical piers carry the
		# structure to the ground, rather than stacking 47 full-height boxes.
		var face_offset:=Z*(width*.5-.084)
		for sign_z:float in S:
			var q:=face_offset*sign_z
			var aa:=a+q-UP*.112
			var cc:=c+q-UP*.112
			g.quad("blocks",aa,cc,Vector3(cc.x,.211,cc.z),Vector3(aa.x,.211,aa.z))
			b._span(g,"stone",aa-UP*.276,cc-UP*.276,.191,.245)
			b._span(d,"marble",aa-UP*.417,cc-UP*.417,.076,.193)
			for j in 4:
				var u:=aa.lerp(cc,(j+.57)/4.)
				var top:=u.y-.619
				var width_p:=.47 if j%2 else .622
				g.box("blocks",Vector3(width_p,top-.267,.279),Vector3(u.x,(top+.267)*.5,u.z))
				d.box("stone",Vector3(width_p+.074,.171,.333),Vector3(u.x,top,u.z))
		# The open end must also be sealed where it meets the landing.
		g.box("blocks",Vector3(.196,c.y-.336,width-.112),Vector3(c.x,(c.y-.21)*.5,c.z))
		for side:float in S:
			var offset:=Vector3(0,.169,side*width*.499)
			b.rail(a+offset,c+offset,1.757,.863)
		# Block the volume under the stair, retaining the exact smooth ramp
		# above. Do not leave a doorway into the sealed stone support.
		for j in 8:
			var t:=j/8.
			var top:=y+rise*t-.092
			var p:=a.lerp(c,(j+.5)/8.)
			b.box(Vector3(p.x,top*.5,z),Vector3(run/8.,top,width))
		if level>0:
			var o:=Vector3(8.968*s,0,z)
			g.box("blocks",Vector3(12.81,y-.243,2.984),o+UP*(y-.243)*.5)
			g.box("marble",Vector3(12.856,.151,2.989),o+UP*(y-.207))
	# Outer landing serves as the turn from the middle to upper flight.
	var y2:=COURT+2.*rise
	_platform(Vector3(s*16.917,0,15.639),3.132,5.746,1.18,y2)
	b.rail(Vector3(s*18.321,y2,12.897),Vector3(s*18.321,y2,18.359),1.557,.92)
	b.rail(Vector3(s*15.394,y2,12.897),Vector3(s*18.321,y2,12.897),1.557,.92)
	b.rail(Vector3(s*15.394,y2,18.359),Vector3(s*18.321,y2,18.359),1.557,.92)
	for y in [4.17,10.038,16.053]:
		d.box("stone",Vector3(3.302,.183,5.817),Vector3(s*16.917,y,15.639))
	# Stone pilasters and a glazed merlon lend scale to each turning wall.
	for dz:float in [13.233,18.069]:
		g.box("blocks",Vector3(.593,16.469,.714),Vector3(s*18.431,9.068,dz))
		d.box("stone",Vector3(.731,.295,.842),Vector3(s*18.431,17.312,dz))

func _vat_bowl()->Mesh:
	# Continuous raised shoulder, recurved lip and a little of the inner
	# wall above the water. Keep the cast body smooth between profiles.
	var m:=Geo.new(b.m)
	var lower:=PackedVector3Array()
	for row in [[.246,.531],[.323,.557],[.467,.678],[.641,.757],[.788,.786],
			[.904,.779],[1.064,.743],[1.203,.661],[1.282,.638],[1.357,.65],
			[1.387,.667],[1.387,.619],[1.296,.604],[1.193,.618],[1.049,.692]]:
		var upper:=PackedVector3Array()
		for i in 32:upper.append(UP*row[0]+Z.rotated(UP,i*TAU/32.)*row[1])
		if not lower.is_empty():
			for i in 32:
				var j:=(i+1)%32
				m.quad("bronze",lower[i],upper[i],upper[j],lower[j])
		lower=upper
	var st:=m._tool("bronze|raw")
	st.generate_normals()
	st.index()
	m.cyl("pine",.648,.649,.018,UP*1.154,32)
	m.torus("patina",.667,.054,UP*1.389,Basis.IDENTITY,32,7)
	for row in [[.354,.584],[1.246,.649],[1.298,.638]]:
		m.torus("bronze",row[1],.012,UP*row[0],Basis.IDENTITY,30,4)
	return m.to_mesh()

func _vat(p:Vector3)->void:
	b.begin(p)
	g.cyl("stone",.834,.873,.154,Vector3.ZERO,16)
	g.cyl("marble",.751,.813,.109,UP*.142,16)
	b.repeat("WaterVats",Transform3D.IDENTITY,_vat_bowl,168.)
	for s:float in S:
		d.blob("bronze",Vector3(s*.634,1.039,0),Vector3(.162,.201,.173))
		f.torus("patina",.169,.032,Vector3(s*.824,.908,0),Basis(Z,PI*.5),18,6)
		for t:float in S:f.sphere("inlay",.031,Vector3(s*.773,1.123,.064*t),1.,7,4)
	b.cylinder(Vector3.ZERO,.775,1.416)
	b.shade(Vector3.ZERO,1.38,1.257)
	b.end()

# Pierced wooden screens. Keep the lattice at centimetre scale in a high
# resolution sampler; genuine stiles, transoms, panels and hardware in front.
func _screen(p:Vector3,w:float,height:float,count:int,solid:bool,variant:int)->void:
	b.begin(p)
	var pitch:=w/count
	var bottom:=height*.316
	var head:=height*.896
	g.box("oxblood",Vector3(w,height,.127),UP*height*.5)
	if solid:b.box(UP*height*.5,Vector3(w,height,.155))
	for i in count:
		var x:=(i-.5*(count-1))*pitch
		var curb:=minf(.095,pitch*.086)
		var span:=pitch-curb*1.121
		g.box("nut",Vector3(span,head-bottom,.159),Vector3(x,(head+bottom)*.5,.0))
		d.box("red",Vector3(pitch-.05,bottom*.69,.192),Vector3(x,bottom*.413,0))
		d.box("red",Vector3(curb,height,.183),Vector3(x-pitch*.5,height*.5,.0))
		for s:float in S:
			for j in 3:
				var y:=lerpf(bottom,head,(j+.5)/3.)
				d.card("paint",Vector3(x,y,s*.087),X*s,UP,span*.493,(head-bottom)*.167,Paint.region(15,2+int(j==0)))
			if solid:
				f.card("paint",Vector3(x,bottom*.464,s*.103),X*s,UP,span*.386,bottom*.271,Paint.region(14,variant%4))
				f.card("paint",Vector3(x,.841*bottom,s*.107),X*s,UP,.422*span,.063*bottom,Paint.region(13))
		for zdiv in 2:
			var y:=lerpf(bottom,head,(zdiv+1)/3.)
			d.box("rouge",Vector3(span,.043,.203),Vector3(x,y,.0))
			f.box("inlay",Vector3(span,.009,.209),Vector3(x,y+.016,.0))
		for j:float in [bottom,head,height*.118]:
			d.box("rouge",Vector3(pitch-.019,.08,.231),Vector3(x,j,.0))
			if solid:f.box("inlay",Vector3(pitch-.111,.018,.241),Vector3(x,j+.014,.0))
		if solid:
			var u:=x+span*(.354 if i%2==0 else -.354)
			f.cyl_between("bronze",Vector3(u,bottom*.917,.091),Vector3(u,bottom*.917,.148),.071,12)
			f.torus("gold",.056,.012,Vector3(u,bottom*.877,.158),Basis(X,PI*.5),13,5)
			for r:float in [-.328,.328]:f.box("red",Vector3(.037,.54*bottom,.227),Vector3(x+span*r,bottom*.451,0))
	g.box("rouge",Vector3(w,.201,.291),UP*(height-.063))
	b.beam(Vector3(0,height-.19,0),w,.337,10+variant%2,.261)
	b.end()

func _arcade(half:float,bays:int,hpost:float,r:float,attic:bool,paint:int,k:float)->void:
	var span:=half*2./bays
	for i in bays:
		var x:=-half+span*i
		b.post(Vector3(x,0,0),hpost,r,"red",not attic)
		var mid:=Vector3(x+span*.5,hpost-.258*k,0.)
		b.beam(mid,span-.063*k,.564*k,paint+i%2,.373*k)
		b.dougong(Vector3(x,hpost+.071*k,0),k)
		b.dougong(Vector3(x+span*.5,hpost+.071*k,0),k*.923)
		for s:float in S:
			b.queti(mid+Vector3(s*(span*.5-r*.873),-.341*k,.037),-s,k*.963)
		d.box("jade",Vector3(span,.165*k,.211*k),mid+Vector3(0,1.266*k,.821*k))
		d.box("cerulean",Vector3(span,.164*k,.223*k),mid+Vector3(0,.939*k,.422*k))

func _paiyun()->void:
	b.begin(HALL)
	var post_height:=4.643
	var outer:=10.883
	var front:=4.897
	var width:=9.526
	var depth:=3.736
	var bay:=2.*width/5.
	# Five bays by three, two eaves. The centre opens to a ceremonial hall.
	# Walkways on either side lead to the turning flights under the tower.
	for j in 4:
		var long_side:=j%2==0
		var r:=front if long_side else outer
		var half:=outer if long_side else front
		var yaw:=PI*.5*j
		b.begin((Z*r).rotated(UP,yaw),yaw)
		_arcade(half,5 if long_side else 3,post_height,.274,false,8,1.083)
		b.end()
		var wp:=depth if long_side else width
		b.begin((Z*wp).rotated(UP,yaw),yaw)
		if long_side:
			for i in 5:
				var x:=(i-2.)*bay
				if i==2 and j==0:
					for s:float in S:
						b.begin(Vector3(s*(bay*.5-.136),0,-.813),s*PI*.5)
						_screen(Vector3.ZERO,1.463,4.147,2,true,1)
						b.end()
					b.beam(UP*4.336,bay,.493,9,.442)
					continue
				_screen(X*x,bay,4.368,4,true,i)
				d.box("oxblood",Vector3(.157,4.614,.226),Vector3(x-.5*bay,2.275,0))
		else:
			g.box("wall",Vector3(2.*depth,4.556,.341),UP*2.272)
			g.box("blocks",Vector3(2.*depth,.911,.432),UP*.44)
			b.box(UP*2.273,Vector3(2.*depth,4.578,.352))
			for t:float in S:_screen(Vector3(t*1.832,1.133,.161),2.718,2.563,4,false,1)
		g.box("rouge",Vector3(2.*(width if long_side else depth),.489,.343),UP*4.485)
		b.end()
	# Top storey and ridge. The crown is deliberately near the centreline,
	# rather than a flat repeated copy of the eave below.
	g.box("indigo",Vector3(22.051,.151,9.833),UP*4.713)
	g.box("rouge",Vector3(18.867,3.057,6.286),UP*6.271)
	for j in 4:
		var hfront:=j%2==0
		var r:=3.476 if hfront else 9.866
		var half:=9.866 if hfront else 3.476
		var yaw:=PI*.5*j
		b.begin((Z*r).rotated(UP,yaw)+UP*7.279,yaw)
		_arcade(half,5 if hfront else 2,1.519,.174,true,10,.792)
		for i in (5 if hfront else 2):
			var step:=half*2./(5. if hfront else 2.)
			var x:=-half+step*(i+.5)
			b.beam(Vector3(x,.514,-.071),step,.577,8+i%2,.186)
		b.end()
	b.hip(UP*6.117,13.087,6.492,1.419,"yellow",3.186)
	b.hip(UP*9.87,11.872,5.373,3.782)
	b.plaque(Vector3(0,4.019,5.196),"排雲殿",3.527,1.149)
	for s:float in S:
		b.plaque(Vector3(s*2.177,2.205,5.191),"苑啟宜春曈曨朝日麗" if s>0. else "宮開仁壽挹注醴泉甘",.349,3.143,true)
		_burner(Vector3(8.536*s,0,5.279),1.079)
	# Painted coffer panels are viewed from below. Their division aligns
	# to the dragon-carved cross beams, continuing below the front veranda.
	for j in 5:
		var z:=(j-2.)*1.839
		for i in 11:
			var x:=(i-5.)*1.92
			d.card("paint",Vector3(x,4.608,z),X,Z,.94,.907,Paint.region(14,(i+j)%4))
		d.box("jade",Vector3(21.41,.141,.086),Vector3(0,4.565,z-.925))
	for i in 12:d.box("oxblood",Vector3(.117,.142,9.653),Vector3((i-5.5)*1.92,4.534,0))
	for s:float in S:
		b.post(Vector3(s*5.743,0,.0),4.578,.219)
		b.post(Vector3(s*7.826,0,-2.712),4.578,.221)
		_lamp(Vector3(s*3.079,3.675,1.264),6.6,1.682)
		_lamp(Vector3(s*6.112,3.672,4.992),5.715,1.481)
	_interior()
	b.end()
	b.batch("HallOfDispellingClouds",711.,232.,92.)

func _burner(p:Vector3,k:float)->void:
	b.begin(p)
	b.cylinder(Vector3.ZERO,.518*k,1.633*k)
	g.box("stone",Vector3(1.341,.244,1.341)*k,UP*.122*k)
	g.box("marble",Vector3(1.226,.152,1.226)*k,UP*.318*k)
	for j in 3:
		var r:=(X*sin(j*TAU/3.)+Z*cos(j*TAU/3.))*k
		d.cyl_between("bronze",UP*.411*k+r*.351,UP*.967*k+r*.195,.076*k,8)
		f.blob("patina",UP*.429*k+r*.351,Vector3(.124,.087,.129)*k,8,5)
	d.cyl("bronze",.483*k,.216*k,.249*k,UP*.847*k,14)
	d.cyl("patina",.45*k,.483*k,.198*k,UP*1.092*k,14)
	d.torus("bronze",.443*k,.065*k,UP*1.29*k,Basis.IDENTITY,16,6)
	d.cyl("bronze",.239*k,.473*k,.234*k,UP*1.318*k,14)
	d.cyl("patina",.073*k,.244*k,.192*k,UP*1.549*k,14)
	for s:float in S:
		d.torus("bronze",.142*k,.033*k,Vector3(s*.534,1.358,0)*k,Basis(X,PI*.5),14,5)
	for j in 16:
		var a:=j*TAU/16.
		f.blob("soot",Vector3(.398*sin(a),1.407,.398*cos(a))*k,Vector3(.036,.04,.036)*k,7,4)
	d.blob("bronze",UP*1.787*k,Vector3(.121,.153,.119)*k,10,5)
	b.shade(Vector3.ZERO,1.271*k,1.271*k)
	b.end()

func _interior()->void:
	# A dark, polished hall with a stepped throne screen. Keep the front
	# aisle clear and let the player view the furnishings from the sides.
	g.box("slate",Vector3(18.735,.059,7.431),UP*.002)
	g.box("oak",Vector3(5.758,.325,2.57),Vector3(0,.169,-1.901))
	d.box("rouge",Vector3(5.434,.043,2.291),Vector3(0,.341,-1.913))
	b.box(Vector3(0,.927,-1.926),Vector3(5.747,1.868,2.631))
	for i in 5:
		var x:=(i-2.)*.908
		var y:=2.658-.195*absf(i-2.)
		b.begin(Vector3(x,.37,-2.871+.161*absf(i-2.)),(2.-i)*.135)
		d.box("nut",Vector3(.947,y,.116),UP*y*.5)
		d.box("gold",Vector3(.833,y-.171,.063),UP*y*.5+Z*.072)
		for j in 3:
			d.card("paint",Vector3(0,.46+j*(y-.153)/3.,.115),X,UP,.354,(y-.285)/6.,Paint.region(14,(j+i)%4))
		d.blob("gold",UP*y,Vector3(.463,.142,.073),10,5)
		b.end()
	b.plaque(Vector3(0,3.783,-3.469),"大圓寶鏡",2.945,.813)
	d.box("gold",Vector3(1.658,.249,.937),Vector3(0,.889,-1.882))
	d.box("rouge",Vector3(1.514,.112,.891),Vector3(0,1.019,-1.87))
	d.box("gold",Vector3(1.562,.865,.125),Vector3(0,1.391,-2.278),0,-.127)
	d.card("paint",Vector3(0,1.456,-2.169),X,UP,.701,.317,Paint.region(8))
	for s:float in S:
		d.box("gold",Vector3(.137,.353,.898),Vector3(s*.721,1.235,-1.863))
		for t:float in S:d.box("gold",Vector3(.125,.509,.13),Vector3(s*.737,.589,-1.87+t*.353))
		_burner(Vector3(3.796*s,.042,-1.952),.884)
		var staff:=Vector3(s*2.471,.363,-2.37)
		f.cyl("gold",.038,.042,2.513,staff,10)
		f.blob("gold",staff+UP*2.052,Vector3(.439,.646,.065))
		f.blob("rouge",staff+UP*2.052+Z*.029,Vector3(.391,.583,.065))
		f.card("paint",staff+UP*2.052+Z*.102,X,UP,.263,.351,Paint.region(14,1))
	_lamp(Vector3(0,3.241,-.194),5.681,3.032)

func _oct_solid(radius:float,base:float,height:float)->void:
	# Exact eight-sided footprint: the gaps around the corners are walkable.
	var vertices:=PackedVector3Array()
	for i in 8:
		var pt:=(X*radius*OCT+Z*radius).rotated(UP,i*PI*.25)
		vertices.append(pt+UP*base)
		vertices.append(pt+UP*(base+height))
	var shape:=ConvexPolygonShape3D.new()
	shape.points=vertices
	b._solid(shape,Vector3.ZERO,Basis.IDENTITY)

func _balcony(half:float,r:float)->void:
	var w:=half*2.
	g.box("red",Vector3(w,.147,.181),Vector3(0,.899,r))
	d.box("inlay",Vector3(w,.032,.177),Vector3(0,.819,r))
	g.box("jade",Vector3(w,.119,.145),Vector3(0,.321,r))
	d.box("red",Vector3(w,.165,.194),Vector3(0,.107,r))
	for i in 16:
		var x:=(i/16.-.5)*w
		if i%4==0:
			d.box("red",Vector3(.146,1.107,.146),Vector3(x,.54,r))
			d.blob("gold",Vector3(x,1.156,r),Vector3(.099,.129,.099),8,4)
		else:
			d.box("rouge",Vector3(.067,.823,.078),Vector3(x,.433,r))
			f.box("inlay",Vector3(.081,.057,.095),Vector3(x,.632,r))

func _foxiang()->void:
	b.begin(TOWER)
	var plinth:=9.809
	var ratio:=1./cos(PI*.125)
	g.cyl("stone",plinth*ratio,(plinth+.203)*ratio,.974,-UP*1.084,8,PI*.125)
	g.cyl("marble",(plinth+.109)*ratio,(plinth+.027)*ratio,.193,-UP*.217,8,PI*.125)
	g.cyl("flag",plinth*ratio,plinth*ratio,.132,-UP*.13,8,PI*.125)
	_oct_solid(plinth,-1.137,1.145)
	_oct_solid(6.498,.0,8.098)
	for i in 8:
		var yaw:=PI*.25*i
		b.begin(Vector3.ZERO,yaw)
		var z:=plinth-.129
		var half:=z*OCT
		if i%2==0:
			for s:float in S:b.rail(Vector3(s*1.65,.0,z),Vector3(s*half,.0,z),1.35,.96)
			b.stairs(Vector3(0,-1.082,11.887),Vector3(0,.0,9.791),3.226,7,false,-1.139)
		else:b.rail(Vector3(-half,.0,z),Vector3(half,.0,z),1.622,.961)
		b.end()
	var foot:=.0
	var shelves:=[
		[8.319,6.472,7.189,10.731,6.664,2.225,1.226,"雲外天香"],
		[7.699,6.246,15.139,9.926,6.131,2.125,1.133,"氣象昭回"],
		[7.14,5.798,22.814,9.283,5.863,2.081,1.084,"式延風教"],
		[6.739,5.468,28.191,8.942,.0,5.578,1.036,"佛香閣"]]
	for level in 4:
		var row:Array=shelves[level]
		var r:float=row[0]
		var core:float=row[1]
		var eave:float=row[2]
		var outer:float=row[3]
		var inner:float=row[4]
		var rise:float=row[5]
		var k:float=row[6]
		var hpost:=eave-foot-1.35*k
		# Three elevated floors plus the narrow top drum beneath the
		# pyramidal crown. All four plaques face the lake in their real order.
		g.cyl("oxblood",core*ratio,core*ratio,eave-foot+.432,UP*foot,8,PI*.125)
		if level>0:
			var shelf:=r+.444 if level<3 else r+.109
			g.cyl("rouge",shelf*ratio,(shelf-.326)*ratio,.527,UP*(foot-.489),8,PI*.125)
			g.cyl("peacock",shelf*ratio,shelf*ratio,.141,UP*(foot-.189),8,PI*.125)
		g.cyl("indigo",(r+.653*k)*ratio,(r+.659*k)*ratio,.169,UP*(foot+hpost-.122),8,PI*.125)
		for i in 8:
			b.begin(UP*foot,i*PI*.25)
			var half:=r*OCT
			for x:float in [-half,-.394*half,.394*half]:
				b.post(Vector3(x,.0,r),hpost,.228*k,"red",level==0)
				b.dougong(Vector3(x,hpost+.038*k,r),k)
			for j in 3:
				var x:float=[-.697,.0,.697][j]*half
				var w:=half*(.788 if j==1 else .606)
				var main:=Vector3(x,hpost-.313*k,r)
				b.beam(main,w,.672*k,8+(i+j)%2,.373*k)
				b.dougong(Vector3(x,hpost+.028*k,r),k*.92)
				for s:float in S:b.queti(main+Vector3(s*(w*.5-.172*k),-.478*k,.0),-s,.82*k)
			g.box("jade",Vector3(2.*half+.531*k,.194*k,.246*k),Vector3(0,hpost+1.018*k,r+.767*k))
			d.box("inlay",Vector3(2.*half+.516*k,.056*k,.25*k),Vector3(0,hpost+.944*k,r+.797*k))
			d.box("cerulean",Vector3(2.*half+.333*k,.133*k,.154*k),Vector3(0,hpost+.681*k,r+.461*k))
			if level==0:
				_screen(Vector3(0.,.0,core+.014),2.*core*OCT,hpost-.079,6,false,i)
				for j in 4:
					var cell:=Vector3((j-1.5)*half*.486,hpost-.144,(r+core)*.5)
					d.card("paint",cell,X,Z,half*.239,(r-core)*.481,Paint.region(14,i%4))
				for s:float in S:
					f.box("gold",Vector3(.262,.183,.047),Vector3(s*.204,1.309,core+.112))
					f.torus("bronze",.097,.017,Vector3(s*.204,1.204,core+.163),Basis(X,PI*.5),16,6)
			elif level<3:
				_balcony((r+.263)*OCT,r+.263)
				var window:=hpost-1.194
				for j in 6:
					var x:=(j-2.5)*core*OCT/3.
					var cell:=Vector3(x,.579+.5*window,core+.072)
					g.box("window",Vector3(core*OCT*.318,window,.184),cell)
					d.card("paint",cell+Z*.099,X,UP,core*OCT*.134,window*.489,Paint.region(15,2+(i+j)%2))
			else:
				b.beam(Vector3(0,.831,core+.068),2.*core*OCT,.824,10+i%2,.165)
			if i==0:
				var y:=hpost-.529 if level<3 else hpost*.571
				var pw:=3.483 if level<3 else 1.481
				var ph:=1.079 if level<3 else 3.153
				b.plaque(Vector3(0,y,r+.364),row[7],pw,ph,level==3)
				if level==0:
					for s:float in S:
						var line:="鑑映群形潤生萬物" if s>0. else "貫穿青瑣榮帶紫房"
						b.plaque(Vector3(s*half*.394,2.073,r+.292),line,.363,3.141,true)
			if level==0 and i%2==0:_lamp(Vector3(0,hpost-.645,r-.711),6.615,1.64)
			b.end()
		b.octagon(UP*eave,outer,inner,rise,"yellow","green",k)
		foot=eave+rise+.176
	b.finial(UP*(foot-.31),1.133)
	b.end()
	b.batch("BuddhistIncense",1368.,351.,88.)
	_shelter(TOWER+UP*33.,17.5,17.5)

# The park in this map is compressed. Follow the game shoreline exactly,
# keeping a clear 2.38 m central passage and alternating openings to the lake.
func _shore(x:float)->Vector3:
	return Vector3(x,SHORE,123.3-82.*sqrt(1.-pow(x/120.,2.)))

func _lakeside()->void:
	_gateway()
	for s:float in S:
		var points:=[10.976,21.193,31.9,45.74,56.41,65.41,74.8,81.,92. if s<0. else 86.]
		for i in points.size()-1:
			var a:=_shore(points[i]*s)
			var c:=_shore(points[i+1]*s)
			var forward:=(c-a).normalized()
			if i in [2,6]:a+=forward*2.716
			if i in [1,5]:c-=forward*2.716
			if s<0.:_gallery(c,a,i+11,i==1 or i==3)
			else:_gallery(a,c,i,i==1 or i==4)
			if i in [3,7]:b.batch("Lakeside"+str(i)+("East" if s>0. else "West"),502.,143.,54.)
		_pavilion(_shore(s*31.9),"寄瀾亭" if s>0. else "秋水亭")
		_pavilion(_shore(s*74.8),"留佳亭" if s>0. else "清遙亭")
		b.batch("SeasonPavilions"+("East" if s>0. else "West"),583.,164.,68.)

func _gate_wing(w:float,hgt:float,side:bool)->void:
	var k:=.786 if side else .963
	b.beam(Vector3(0,hgt-2.366*k,0),w,.467*k,8 if side else 9,.311*k)
	b.beam(Vector3(0,hgt-1.287*k,0),w,.461*k,10,.414*k)
	g.box("jade",Vector3(w,.731*k,.216*k),Vector3(0,hgt-1.869*k,0))
	for s:float in S:
		b.queti(Vector3(s*(w*.5-.216),hgt-2.681*k,0),-s,k*1.01)
		b.begin(Vector3.ZERO,.0 if s>0. else PI)
		for i in 5:
			var x:=(i-2.)*w*.217
			b.dougong(Vector3(x,hgt-1.01*k,0),k*.758)
			d.card("paint",Vector3(x,hgt-1.812*k,.124),X,UP,.36*k,.317*k,Paint.region(14,i%3))
		g.box("rouge",Vector3(w+.736,.158,.183),Vector3(0,hgt-.242*k,.572*k))
		b.end()
	b.hip(UP*hgt,w*.5+.61,1.377*k,1.02*k)

func _gate_drum()->Mesh:
	# A moulded drum above a short saddle. Clip the relief to its circular
	# rim before projection, so a square painted corner never crosses stone.
	var m:=Geo.new(b.m)
	m.box("marble",Vector3(.562,.452,.347),Vector3(0.,.272,.578))
	m.box("stone",Vector3(.638,.127,.383),Vector3(0.,.078,.583))
	m.box("stone",Vector3(.593,.093,.368),Vector3(0.,.408,.581))
	m.card("stone_art",Vector3(0.,.256,.755),X,UP,.251,.092,Paint.region(12))
	var p:=UP*.728
	m.cyl_between("stone",p+Z*.464,p+Z*.781,.342,28)
	m.cyl_between("marble",p+Z*.778,p+Z*.797,.303,28)
	m.torus("marble",.318,.024,p+Z*.779,Basis(X,PI*.5),28,6)
	m.torus("marble",.287,.012,p+Z*.798,Basis(X,PI*.5),28,5)
	var st:=m._tool("stone_art|raw")
	var region:=Paint.region(14,1)
	for i in 28:
		var a:=TAU*i/28.
		var c:=TAU*(i+1)/28.
		for q:Vector2 in [Vector2.ZERO,Vector2(sin(a),cos(a)),Vector2(sin(c),cos(c))]:
			st.set_normal(Z)
			st.set_uv(region.get_center()+Vector2(q.x,-q.y)*region.size*.475)
			st.add_vertex(p+Z*.8+(X*q.x+UP*q.y)*.282)
	return m.to_mesh()

func _gateway()->void:
	b.begin(Vector3(0,SHORE,43.054))
	for s:float in S:
		for x:float in [3.214,8.966]:
			var p:=X*s*x
			var high:=6.778 if x<5. else 5.346
			b.post(p,high,.269)
			g.box("stone",Vector3(.89,.994,1.087),p+UP*.497)
			g.box("marble",Vector3(.996,.179,1.173),p+UP*1.052)
			d.box("stone",Vector3(.805,.286,.898),p+UP*1.186)
			b.box(p+UP*.532,Vector3(.893,1.086,1.095))
			for t:float in S:
				b.repeat("CloudGateDrum",Transform3D(Basis(UP,.0 if t>.0 else PI),p),_gate_drum,153.)
		b.begin(X*s*6.09)
		_gate_wing(5.752,5.412,true)
		b.end()
	_gate_wing(6.428,6.837,false)
	b.plaque(Vector3(0,5.054,.312),"雲輝玉宇",3.071,.875)
	b.begin(Vector3(0,5.054,-.312),PI)
	b.plaque(Vector3.ZERO,"星拱瑤樞",3.071,.875)
	b.end()
	b.end()
	b.batch("CloudsAndJade",712.,231.,77.)

func _grille()->Mesh:
	var piece:=Geo.new(b.m)
	# A perforated repeating 工 motif with a returning square fret.
	piece.box("jade",Vector3(.047,.324,.077),UP*.16)
	for s:float in S:
		piece.box("jade",Vector3(.133,.043,.069),Vector3(s*.105,.159,0))
		piece.box("red",Vector3(.032,.165,.051),Vector3(s*.102,.161,0))
		piece.box("peacock",Vector3(.121,.039,.071),Vector3(0,.162+s*.117,0))
		piece.box("inlay",Vector3(.053,.057,.083),Vector3(0,.161,0))
	return piece.to_mesh()

func _bench_plank(mid:Vector3,w:float)->void:
	# The front corners of the long seats have a worn radius. Give every
	# plank its own metric coordinates so the wear follows the real edge,
	# including after the gallery turns and at diagonal pavilion benches.
	var profile:=[Vector2(-.234,.422),Vector2(-.234,.481),Vector2(-.226,.503),Vector2(-.207,.516),Vector2(-.169,.518),Vector2(-.069,.513),Vector2(.071,.511),Vector2(.173,.517),Vector2(.207,.514),Vector2(.225,.502),Vector2(.234,.486),Vector2(.234,.422)]
	var xf:=g._cur()
	var st:=g._tool("bench|raw")
	var origin:=(xf*mid).x+(xf*mid).z*.814
	var tangent:=Plane(xf.basis.x,1.)
	var span:=w*.5-.055
	for i in profile.size()-1:
		var a:Vector2=profile[i]
		var c:Vector2=profile[i+1]
		var dy:=c.y-a.y
		var dz:=c.x-a.x
		var normal:=xf.basis*Vector3(0,dz,-dy).normalized()
		for k in [0,3,2,0,2,1]:
			var r:=a if k==0 or k==3 else c
			var x:=span if k>1 else -span
			st.set_uv(Vector2(x+origin,r.x))
			st.set_normal(normal)
			st.set_tangent(tangent)
			st.add_vertex(xf*(mid+Vector3(x,r.y,r.x)))
	g.box("oxblood",Vector3(w-.106,.059,.436),mid+UP*.418)
	for s:float in S:
		g.box("rouge",Vector3(.027,.102,.456),mid+Vector3(span*s,.451,0))
		for z:float in [-.131,.131]:
			var p:=mid+Vector3(s*(span-.146),.514,z)
			f.cyl("bronze",.012,.012,.004,p,7)

func _square_profile(p:Vector3)->void:
	var corners:=[Vector2(-.107,-.089),Vector2(-.089,-.107),Vector2(.089,-.107),Vector2(.107,-.089),Vector2(.107,.089),Vector2(.089,.107),Vector2(-.089,.107),Vector2(-.107,.089)]
	var xf:=g._cur()
	var st:=g._tool("malachite|raw")
	for j in 8:
		var a:Vector2=corners[j]
		var c:Vector2=corners[(j+1)%8]
		var normal:=xf.basis*Vector3(c.y-a.y,.0,a.x-c.x).normalized()
		var tangent:=Plane(xf.basis*Vector3(c.x-a.x,0,c.y-a.y).normalized(),1.)
		for k in [0,3,2,0,2,1]:
			var q:=c if k>1 else a
			st.set_normal(normal)
			st.set_tangent(tangent)
			st.set_uv(Vector2(q.x,q.y))
			st.add_vertex(xf*(p+Vector3(q.x,3.327 if k in [1,2] else .153,q.y)))

func _square_post(p:Vector3)->void:
	g.box("marble",Vector3(.346,.199,.342),p+UP*.099)
	_square_profile(p)
	d.box("stone",Vector3(.319,.087,.318),p+UP*.186)
	f.box("pine",Vector3(.232,.126,.237),p+UP*.319)
	f.box("inlay",Vector3(.224,.026,.224),p+UP*.388)
	d.box("indigo",Vector3(.268,.121,.268),p+UP*2.751)
	d.box("peacock",Vector3(.305,.154,.294),p+UP*2.853)
	b.box(p+UP*1.586,Vector3(.228,3.183,.228))
	b.shade(p,.482,.487)

func _grilles(mid:Vector3,width:float,seat:bool,hanging:=.0)->void:
	var n:=maxi(2,roundi((width-.145)/.35))
	var spacing:=(width-.145)/n
	for i in n:
		var x:=spacing*(i-(n-1)*.5)
		var basis:=Basis.from_scale(Vector3(spacing/.35,1.,1.))
		b.repeat("HangingFret",Transform3D(basis,mid+Vector3(x,2.462+hanging,0)),_grille,72.)
		if seat:b.repeat("HangingFret",Transform3D(basis,mid+Vector3(x,.049,0)),_grille,72.)
	g.box("pine",Vector3(width,.074,.123),mid+UP*(2.482+hanging))
	d.box("inlay",Vector3(width,.013,.128),mid+UP*(2.498+hanging))
	if not seat:return
	_bench_plank(mid,width)
	d.box("jade",Vector3(width,.058,.143),mid+UP*.058)
	d.box("jade",Vector3(width,.059,.143),mid+UP*.369)
	b.box(mid+UP*.249,Vector3(width-.095,.505,.426))

func _crossing(x:float,art:int)->void:
	b.begin(X*x,PI*.5)
	b.beam(UP*2.956,2.799,.486,art%8,.161)
	for s:float in S:
		b.queti(Vector3(s*1.237,2.642,0),-s,.819)
		b._span(d,"jade",Vector3(s*1.157,3.214,0),Vector3(s*.152,3.846,0),.103,.094)
		b._span(f,"inlay",Vector3(s*1.156,3.214,.052),Vector3(s*.155,3.852,.052),.025,.022)
		d.box("red",Vector3(.128,.243,.179),Vector3(s*.784,3.394,0))
	b.beam(UP*3.498,1.598,.239,10+art%2,.142)
	d.box("cerulean",Vector3(.247,.342,.237),UP*3.774)
	b.end()

func _lip(mid:Vector3,width:float)->void:
	var pitch:=atan2(SHORE+.052,.718)
	var up:=Basis(X,pitch)*UP
	var center:=mid+Z*.343-UP*(SHORE+.052)*.5
	var length:=Vector2(.725,SHORE+.052).length()
	g.box("stone",Vector3(width,.115,length),center-up*.057,.0,pitch)
	b.box(center-up*.082,Vector3(width,.165,length+.074),.0,pitch)

func _gallery(a:Vector3,c:Vector3,seed:int,seat_view:bool)->void:
	var w:=a.distance_to(c)
	var half:=w*.5
	var mid:=(a+c)*.5
	var n:=maxi(1,roundi(w/2.993))
	var span:=w/n
	var yaw:=atan2(a.z-c.z,c.x-a.x)
	b.begin(mid,yaw)
	g.box("stone",Vector3(w+.316,.179,3.774),-UP*.119)
	g.box("flag",Vector3(w+.297,.087,3.551),-UP*.042)
	b.box(-UP*.089,Vector3(w+.365,.177,3.786))
	for s:float in S:
		var outside:=Z*1.811*s
		g.box("marble",Vector3(w+.265,.129,.188),outside-UP*.047)
		g.box("rouge",Vector3(w+.198,.188,.204),Vector3(0,3.296,1.331*s))
		g.box("cerulean",Vector3(w+.211,.123,.124),Vector3(0,3.613,.697*s))
		b.begin(Vector3.ZERO,0. if s>0. else PI)
		b.roof_face(half+.153,half+.153,2.123,2.123,3.457,.691,.0,"grey","grey",false,.743)
		_lip(Z*1.872,w+.218)
		b.end()
	g.cyl_between("grey",Vector3(-half-.166,4.142,0),Vector3(half+.166,4.142,0),.143,10)
	g.cyl_between("oxblood",Vector3(-half-.159,3.896,0),Vector3(half+.159,3.896,0),.137,10)
	for i in n:
		var start:=-half+i*span
		var x:=start+span*.5
		_crossing(start,seed*3+i)
		for s:float in S:
			var pt:=Vector3(x,0,1.337*s)
			var seat:=i!=n-1
			_square_post(Vector3(start,0,pt.z))
			b.beam(pt+UP*3.021,span-.101,.376,(i+seed+(5 if s>0. else 1))%8,.168)
			_grilles(pt,span,seat)
			if seat_view and i==0 and seat and s>0.:
				views.append(g._cur()*(pt+UP*.526+Z*.031))
			for t:float in S:b.queti(pt+Vector3(t*(span*.5-.115),2.808,0),-t,.618)
		_shelter(g._cur()*Vector3(x,4.029,0),span+.516,3.675)
	if seed%11 in [1,5,7]:
		for s:float in S:_square_post(Vector3(half,0,s*1.337))
		_crossing(half,seed+3)
	if seed%11 in [0,3,6]:_lamp(UP*2.937,4.832,.73)
	if seed%11==7:
		b.begin(X*half*(1. if seed<11 else -1.),PI*.5*(1. if seed<11 else -1.))
		_lip(Z*.114,3.613)
		b.end()
	b.end()

func _pavilion(p:Vector3,title:String)->void:
	var yaw:=atan2(_shore(p.x-1.).z-_shore(p.x+1.).z,2.)
	b.begin(p,yaw)
	var ratio:=1./cos(PI*.125)
	g.cyl("stone",3.09*ratio,3.255*ratio,.177,-UP*.206,8,PI*.125)
	g.cyl("flag",3.063*ratio,3.084*ratio,.063,-UP*.059,8,PI*.125)
	_oct_solid(3.109,-.213,.217)
	g.cyl("pine",2.647*ratio,2.637*ratio,.148,UP*4.176,8,PI*.125)
	g.cyl("jade",2.024*ratio,2.043*ratio,1.122,UP*5.591,8,PI*.125)
	for i in 8:
		b.begin(Vector3.ZERO,i*PI*.25)
		var w:=2.731*OCT
		b.post(Vector3(-w,0,2.731),4.141,.159,"jade")
		b.beam(Vector3(0,3.909,2.731),w*2.,.354,i,.191)
		for s:float in S:b.queti(Vector3(w*s*.88,3.678,2.731),-s,.69)
		b.dougong(Vector3(-w,4.104,2.731),.641)
		b.dougong(Vector3(0,4.104,2.731),.601)
		b.beam(Vector3(0,6.144,2.068),1.792,.381,10+i%2,.185)
		b.dougong(Vector3(-.84,6.31,2.089),.467)
		d.box("rouge",Vector3(.113,.936,.137),Vector3(-.822,5.994,2.119))
		if i%2==1:_grilles(Vector3(0,0,2.731),2.*w,true,.921)
		elif i%4==0:_lip(Z*3.063,2.46)
		d.cyl_between("inlay",Vector3(0,4.144,2.596),UP*4.144,.027,6)
		b.end()
	b.octagon(UP*4.972,3.622,1.993,1.008,"grey","grey",.759)
	b.octagon(UP*6.967,2.923,.0,1.778,"grey","grey",.744)
	b.finial(UP*8.721,.469,"green")
	for i in 3:
		for j in 3:
			d.card("paint",Vector3((i-1)*1.243,4.161,(j-1)*1.243),X,Z,.609,.609,Paint.region(14,(i+j)%4))
	b.plaque(Vector3(0,3.374,2.858),title,1.363,.477)
	_lamp(UP*3.578,6.164,1.53)
	b.end()
	_shelter(p+UP*5.392,5.53,5.53)
