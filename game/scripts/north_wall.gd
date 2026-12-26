extends RefCounted
## 明长城关沟段 · 居庸关、八达岭、岔道城
## Surveyed way centrelines from OpenStreetMap contributors.  The switchbacks
## are smoothed in plan; the walking surface is grade-limited between towers.
## The road passes freely beneath the three span arches.  No gates on the road.
const UP := Vector3.UP
const HALF := 2.66
const DECK := "ming_deck"
const BRICK := "ming_brick"
const STONE := "ming_stone"
const BAND := "ming_cap"
const GREEN := "ming_painted"
const BLUE := "ming_blue"
const RED := "ming_red"
const PALE := "ming_pale"
const TILE := "ming_glaze"
const GLYPH := Color(.99,.81,.42)
const CHALK := Color(.98,.95,.86)

var w:CampusWorld
var terrain
var paints:Dictionary
var root:Node3D
var triangles := PackedVector3Array()
var steps := 0
var towers := 0

static func build(world:CampusWorld, north)->void:
	var wall:=new()
	wall.w=world
	wall.terrain=north
	wall._build()

func _build()->void:
	var start:=Time.get_ticks_msec()
	root=Node3D.new()
	root.name="MingGreatWall"
	w.buildings_root.add_child(root)
	_paint()
	var data:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/great_wall.bin"))
	w.map_data.walls=[]
	for part:Array in data[0]:
		_section(part[0],part[2],int(part[1]))
	for q in [6007,6126,8230]:
		_gateway(q)
	_villages(data[1])
	_hit_commit("Gatehouses")
	print("[GreatWall] ",towers," watchtowers, ",steps," stone steps, ",Time.get_ticks_msec()-start," ms")

func _surface(k:String,filename:String,period:Vector2,tint:Vector3,strength:float,contrast:float=1.)->void:
	var shader:=ShaderMaterial.new()
	shader.shader=load("res://shaders/north_wall.gdshader")
	for suffix:String in ["Diffuse","nor_gl"]:
		var img:=Image.new()
		var bytes:=FileAccess.get_file_as_bytes("res://assets/"+filename+"_"+suffix+".bin")
		if img.load_jpg_from_buffer(bytes)!=OK:
			push_error("Cannot load wall material "+filename)
			continue
		img.generate_mipmaps()
		img.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_NORMAL if suffix=="nor_gl" else Image.COMPRESS_SOURCE_GENERIC)
		shader.set_shader_parameter("masonry" if suffix=="Diffuse" else "relief",ImageTexture.create_from_image(img))
	shader.set_shader_parameter("period",period)
	shader.set_shader_parameter("tint",tint)
	shader.set_shader_parameter("strength",strength)
	shader.set_shader_parameter("contrast",contrast)
	paints[k]=shader

func _paint()->void:
	paints=w.mats.d.duplicate()
	# Poly Haven CC0. Retain weathering and stone height, cool the kiln colour.
	_surface(BRICK,"brick_wall_11",Vector2(4.12,4.65),Vector3(.98,1.06,1.14),1.25,1.09)
	_surface(STONE,"old_stone_wall_02",Vector2(4.38,4.15),Vector3(.95,1.01,1.12),1.35,1.15)
	_surface(DECK,"baiwang_slate",Vector2(3.6,3.6),Vector3(1.25,1.19,1.1),.67,.86)
	paints[BAND]=paints[STONE].duplicate()
	paints[BAND].set_shader_parameter("tint",Vector3(.69,.74,.81))
	paints[PALE]=paints[STONE].duplicate()
	paints[PALE].set_shader_parameter("tint",Vector3(1.66,1.77,1.91))
	var palette:={GREEN:Color(.12,.36,.29),BLUE:Color(.13,.26,.36),RED:Color(.62,.145,.095),TILE:Color(.18,.29,.26)}
	for key:String in palette:
		var s:=StandardMaterial3D.new()
		s.albedo_color=palette[key]
		s.roughness=.53 if key==TILE else .74
		s.cull_mode=BaseMaterial3D.CULL_DISABLED
		paints[key]=s

func _mesh(g:Geo,id:String,distance:float,shadows:=true)->void:
	var node:=g.commit(root,id,shadows)
	if node:node.visibility_range_end=distance

func _hit(a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	triangles.append_array(PackedVector3Array([a,b,c,a,c,d]))

func _hit_commit(id:String)->void:
	if triangles.is_empty():return
	var body:=StaticBody3D.new()
	body.name="Wall"+id
	var cs:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	# Local coordinates preserve contact normals at the far end of the valley.
	body.position=triangles[0].round()
	for i in triangles.size():triangles[i]-=body.position
	shape.set_faces(triangles)
	cs.shape=shape
	body.add_child(cs)
	w.colliders_root.add_child(body)
	triangles=PackedVector3Array()

func _tag(text:String,p:Vector3,yaw:float,size:float,color:=GLYPH,dist:=140.)->void:
	var tag:=w._label(root,text,p,size,color,"serif_bold",yaw,3,Color(.12,.085,.04,.8))
	tag.visibility_range_end=dist

func _walk(row:Array)->Vector3:
	return Vector3(row[0],row[2],row[1])

func _side(row:Array)->Vector3:
	return Vector3(row[3],0,row[4])

func _at(p:Vector2)->Vector3:
	return Vector3(p.x,terrain.height(p.x,p.y),p.y)

func _bearing(dir:Vector3)->float:
	return atan2(-dir.z,dir.x)

func _gate_frame(q:int)->Transform3D:
	var center:Vector2=terrain.road[q]
	var axis:Vector2=(terrain.road[q-5]-terrain.road[q+5]).normalized()
	return Transform3D(Basis(UP,atan2(axis.x,axis.y)),_at(center))

# The tread is visual. One continuous collision ramp underneath prevents a
# camera bounce at every riser, and lets the same profile work in both directions.
func _flight(g:Geo,a:Vector3,b:Vector3,r:Vector3,s:Vector3)->void:
	# Narrower strips avoid a long diagonal seam under a walker at tight turns.
	_hit(a-r,b-s,b-s*.19,a-r*.19)
	_hit(a-r*.19,b-s*.19,b+s*.19,a+r*.19)
	_hit(a+r*.19,b+s*.19,b+s,a+r)
	if absf(a.y-b.y)<.24:
		g.quad(DECK,a-r,b-s,b+s,a+r)
		return
	var n:=ceili(absf(a.y-b.y)/.165)
	steps+=n
	var rise:=(b.y-a.y)/n
	for k in n:
		var u:=float(k)/n
		var v:=float(k+1)/n
		var c:=a.lerp(b,u)
		var d:=a.lerp(b,v)
		var rr:=r.lerp(s,u)
		var ss:=r.lerp(s,v)
		g.quad(DECK,c-rr+UP*rise*.5,d-ss-UP*rise*.5,d+ss-UP*rise*.5,c+rr+UP*rise*.5)
		var y0:=0. if k==0 else -rise*.5
		g.quad(BAND,c-rr+UP*y0,c+rr+UP*y0,c+rr+UP*rise*.5,c-rr+UP*rise*.5)
		if k==n-1:
			g.quad(BAND,d-ss,d+ss,d+ss-UP*rise*.5,d-ss-UP*rise*.5)

func _section(id:String,rows:Array,outside:int)->void:
	var line:=PackedVector2Array()
	var deck:=Geo.new(paints)
	var details:=Geo.new(paints)
	var tower_geo:=Geo.new(paints)
	var in_tower:={}
	for i in rows.size():
		var f:Array=rows[i]
		line.append(Vector2(f[0],f[1]))
		if int(f[5])!=0:
			for k in range(i-2,i+2):in_tower[k]=true
	w.map_data.walls.append(line)
	for i in rows.size()-1:
		var a:=_walk(rows[i])
		var b:=_walk(rows[i+1])
		var r:=_side(rows[i])
		var s:=_side(rows[i+1])
		_flight(deck,a,b,r*HALF,s*HALF)
		for edge:float in [-1.,1.]:
			var l:=a+r*HALF*edge
			var m:=b+s*HALF*edge
			# Battered foundation with a blue-brick breastwork and coping.
			var bottom0:=a+r*3.17*edge-UP*21.
			var bottom1:=b+s*3.17*edge-UP*21.
			# Qinglongqiao railway alignment passes through the ridge here.
			if id=="North" and i>=330 and i<335:
				bottom0=Vector3(l.x,127.31,l.z)
				bottom1=Vector3(m.x,127.31,m.z)
				deck.quad(BRICK,l+UP*.86,m+UP*.86,bottom1,bottom0)
			else:
				deck.quad(STONE,l-UP*3.55,m-UP*3.55,bottom1,bottom0)
				deck.quad(BRICK,l+UP*.86,m+UP*.86,m-UP*3.55,l-UP*3.55)
			_hit(l,m,bottom1,bottom0)
			var inner0:=a+r*2.21*edge
			var inner1:=b+s*2.21*edge
			_hit(inner0-UP*.15,inner1-UP*.15,inner1+UP*1.22,inner0+UP*1.22)
			if not in_tower.has(i):
				deck.quad(BRICK,inner0-UP*.12,inner1-UP*.12,inner1+UP*.86,inner0+UP*.86)
				deck.quad(BAND,inner0+UP*.86,inner1+UP*.86,m+UP*.86,l+UP*.86)
				if int(edge)==outside:
					_merlon(deck,details,l-r*edge*.22,m-s*edge*.22,i)
				else:
					var u:=a+r*2.064*edge+UP*.94
					var v:=b+s*2.064*edge+UP*.94
					details.cyl_between("steel_gray",u,v,.034,6)
					details.cyl_between("steel_gray",u,u-UP*.31,.026,6)
					details.cyl_between("steel_gray",u-UP*.29,u-UP*.29+r*edge*.22,.024,6)
		if int(rows[i][5])!=0:
			_beacon(tower_geo,details,a,_bearing(Vector3(r.z,0,-r.x)),int(rows[i][5]))
		if i%62==61 or i==rows.size()-2:
			_mesh(deck,id+"Rampart",1520.)
			_mesh(tower_geo,id+"Beacon",1520.)
			_mesh(details,id+"Ironwork",178.,false)
			deck=Geo.new(paints)
			details=Geo.new(paints)
			tower_geo=Geo.new(paints)
	if id in ["North","South"]:
		# Close the two terminal lookouts where the accessible route finishes.
		var p:=_walk(rows.back())
		var n:=_side(rows.back())
		var last:=p+Vector3(n.z,0.,-n.x)*.74
		_flight(deck,p,last,n*HALF,n*HALF)
		_mesh(deck,id+"Terminal",1450.)
		p=last
		var end:=Geo.new(paints)
		end.box(BRICK,Vector3(HALF*2.,21.98,.42),p-UP*9.95,_bearing(n))
		end.box(BAND,Vector3(HALF*2.+.08,.12,.53),p+UP*1.06,_bearing(n))
		_hit(p-n*HALF-UP*21.,p+n*HALF-UP*21.,p+n*HALF+UP*1.34,p-n*HALF+UP*1.34)
		_mesh(end,id+"End",1450.)
	if id=="North":_rail_vault()
	_hit_commit(id)

func _merlon(g:Geo,detail:Geo,a:Vector3,b:Vector3,phase:int)->void:
	var d:=b-a
	d.y=0.
	var width:=minf(d.length()*.64,1.3)
	var base:=(a+b)*.5+UP*.848
	var h:=.87+absf(a.y-b.y)*.34
	var yaw:=_bearing(d)
	g.push_tr(base,yaw)
	if absf(a.y-b.y)>.3:
		g.box(BRICK,Vector3(width,.66,.432),Vector3(0,-.315,0))
	if phase%2==0 and width>.82:
		for side:float in [-1.,1.]:
			g.box(BRICK,Vector3(width*.5-.085,h,.432),Vector3(side*(width*.25+.0425),h*.5,0))
		g.box(BRICK,Vector3(.17,h*.31,.432),Vector3(0,h*.155,0))
		g.box(BRICK,Vector3(.17,h*.31,.432),Vector3(0,h*.845,0))
	else:
		g.box(BRICK,Vector3(width,h,.432),Vector3(0,h*.5,0))
	g.pop()
	detail.box(BAND,Vector3(width+.045,.072,.481),base+UP*(h+.028),yaw)

# A true hollow barrel vault. Every arch has an intrados and two concentric
# rings of voussoirs, with the joints carried around the crown.
func _vault(g:Geo,wall:String,rim:String,r:float,spring:float,rise:float,top:float,depth:float,band:float,n:int=14,base:=0.)->void:
	var front:=Vector3.BACK*depth*.5
	g.box(wall,Vector3(2.*r,top-spring-rise,depth),UP*((top+spring+rise)*.5))
	for i in n:
		var a:=float(i)*PI/n
		var b:=float(i+1)*PI/n
		var v0:=Vector3(cos(a),sin(a),0.)
		var v1:=Vector3(cos(b),sin(b),0.)
		var lo0:=Vector3(r*v0.x,spring+rise*v0.y,0.)
		var lo1:=Vector3(r*v1.x,spring+rise*v1.y,0.)
		var hi0:=Vector3(lo0.x,spring+rise,0.)
		var hi1:=Vector3(lo1.x,spring+rise,0.)
		g.quad(wall,lo0+front,lo1+front,lo1-front,lo0-front)
		for face:float in [-1.,1.]:
			var f:=front*face
			g.quad(wall,lo0+f,lo1+f,hi1+f,hi0+f)
			var b0:=lo0.lerp(lo1,.013)
			var b1:=lo1.lerp(lo0,.013)
			var raised:=band*(1.24 if i==n/2 else 1.)
			var outer0:=b0+v0*raised
			var outer1:=b1+v1*raised
			var step:=Vector3.BACK*face*minf(band*.42,.124)
			g.quad(rim,b0+f+step,b1+f+step,outer1+f+step,outer0+f+step)
			g.quad(rim,b0+f,b1+f,b1+f+step,b0+f+step)
			g.quad(rim,outer0+f,outer1+f,outer1+f+step,outer0+f+step)
	if spring>base:
		for s:float in [-1.,1.]:
			g.box(rim,Vector3(band,spring-base,depth+minf(band*.84,.248)),Vector3((r+band*.5)*s,(spring+base)*.5,0))
			g.box(rim,Vector3(band*1.55,band*.44,depth+minf(band*1.52,.33)),Vector3((r+band*.58)*s,spring-band*.2,0))

func _beacon(g:Geo,d:Geo,p:Vector3,yaw:float,number:int)->void:
	towers+=1
	var upper:=number in [4,8,12,-4,-7,102,113,117,15,20]
	var height:=5.18 if upper else 4.61
	var z:=3.61 if upper else 3.26
	var width:=4.08 if upper else 3.78
	var door:=2.08 if number==8 else 1.38
	var n:=3 if upper or absi(number)%4 else 2
	var chapel:=number in [102,113,110,20,-11]
	g.push_tr(p,yaw)
	d.push_tr(p,yaw)
	g.box(STONE,Vector3(width*2.+.21,17.7,z*2.+.21),UP*(-10.34))
	g.box(BRICK,Vector3(width*2.,1.51,z*2.),UP*(-.77))
	g.box(BAND,Vector3(width*2.+.12,.16,z*2.+.12),UP*(-.22))
	# Central through gallery in the course of the wall.
	for side:float in [-1.,1.]:
		g.push_tr(Vector3((width-.43)*side,0.,0.),side*PI*.5)
		_vault(g,BRICK,STONE,door,1.99,1.11,height,.86,.185,11)
		for j:float in [-1.,1.]:
			g.box(BRICK,Vector3(z-door,height,.861),Vector3(j*(z+door)*.5,height*.5,0.))
		g.pop()
		var span:=(width-.86)*2./n
		g.push_tr(Vector3(0,0,(z-.43)*side),PI if side<0 else 0.)
		g.box(BRICK,Vector3(2.*(width-.86),.88,.86),UP*.44)
		for i in n:
			g.push_tr(Vector3(span*(i-(n-1)*.5),0,0))
			_vault(g,BRICK,STONE,.454,2.02,.48,height,.863,.105,7,.88)
			for j:float in [-1.,1.]:
				g.box(BRICK,Vector3(span*.5-.454,height-.88,.86),Vector3(j*(span*.25+.227),height*.5+.44,0))
			g.box(BAND,Vector3(1.21,.11,1.023),UP*.92)
			g.pop()
		g.pop()
		# Corbelled vault visible from within.
		for k in 3:
			g.box(BRICK,Vector3(width*2.-1.72,.26,.25*(k+1)),Vector3(0,height-1.13+k*.26,side*(z-.86-.125*(k+1))))
		if upper:
			d.box(BAND,Vector3(width*2.-.55,.13,.16),Vector3(0,3.18,z*side))
		w._add_box_collider(p+Basis(UP,yaw)*Vector3(0,1.7,side*(z+door)*.5),Vector3(width*2.,3.4,z-door),yaw)
	g.box(BRICK,Vector3(2.*width-.14,.47,z*2.-.15),UP*(height-.285))
	g.box(BAND,Vector3(2.*width+.26,.22,2.*z+.26),UP*height)
	g.box(STONE,Vector3(2.*width+.1,.095,2.*z+.1),UP*(height+.15))
	for k in 4:
		var l:=width if k%2==0 else z
		var inset:=z if k%2==0 else width
		g.push_tr(UP*(height+.15),PI*.5*k)
		g.box(BRICK,Vector3(l*2.,.59,.35),Vector3(0,.295,inset-.175))
		var parts:=roundi(l*1.47)
		for i in parts:
			var x:=2.*(l-.19)*float(i)/(parts-1)-l+.19
			var m:=.68 if i>0 and i<parts-1 else .42
			g.box(BRICK,Vector3(m,.62,.35),Vector3(x,.9,inset-.175))
		g.pop()
	if chapel:
		g.push_tr(UP*(height+.2))
		g.box(BRICK,Vector3(4.46,2.36,3.64),UP*1.18)
		for side:float in [-1.,1.]:
			g.box("wood_dark",Vector3(.95,1.74,.13),Vector3(0,.87,1.81*side))
			for x:float in [-1.41,1.41]:
				g.box("wood_mid",Vector3(.74,.88,.16),Vector3(x,1.25,1.81*side))
		_hip(g,2.84,2.38,2.33,1.51,.45,false)
		g.pop()
	if (number>-8 and number<0) or (number>0 and number<=12) or number==102:
		var label:String="西峰敌楼" if number==102 else ("北" if number>0 else "南")+["〇","一","二","三","四","五","六","七","八","九","十","十一","十二"][absi(number)]+"楼"
		for j:float in [-1.,1.]:
			var signp:=Vector3(width*j,3.79,0.)
			d.box(BAND,Vector3(.09,.65,1.92),signp)
			d.box(PALE,Vector3(.103,.53,1.82),signp)
			_tag(label,p+Basis(UP,yaw)*(signp+Vector3.RIGHT*.07*j),yaw+j*PI*.5,.31,Color(.21,.15,.095),65.)
	g.pop()
	d.pop()

# Swept hipped roof with rising corners. The barrel-tile runs follow the
# concave pitch and meet the four diagonal ridge caps at the eaves.
func _hip(g:Geo,hx:float,hz:float,y:float,rise:float,ridge:float,green:=true,flutes:=false)->void:
	var tile:=TILE if green else BAND
	var lip:=GREEN if green else BRICK
	for k in 4:
		var zface:=k%2==0
		var width:=hx if zface else hz
		var depth:=hz if zface else hx
		var cap:=hx*ridge
		var span:=cap if zface else 0.
		var dist:=0. if zface else cap
		var divisions:=maxi(10,roundi(width*5.25)) if flutes else 10
		g.push_tr(UP*y,k*PI*.5)
		var prev:=PackedVector3Array()
		for i in divisions+1:
			var fraction:=float(i)*2./divisions-1.
			var line:=PackedVector3Array()
			for u:float in [0.,.32,.67,1.]:
				var v:=u*(.59+.41*u)
				var lift:=(.105*rise+.135)*pow(absf(fraction),5.)*(1.-u)
				line.append(Vector3(fraction*lerpf(width,span,u),rise*v+lift,lerpf(depth,dist,u)))
			for j in 3:
				if i:
					if j==2 and not zface:g.tri(tile,prev[j],line[j],line[3])
					else:g.quad(tile,prev[j],line[j],line[j+1],prev[j+1])
				if i==0:
					g.cyl_between(lip,line[j],line[j+1],.145 if flutes else .102,7)
				elif flutes and i<divisions and (zface or j<2):
					g.cyl_between(tile,line[j],line[j+1],.052,5)
			if i:
				g.cyl_between(lip,prev[0],line[0],.099,7)
				g.cyl_between("wood_dark",prev[0]-UP*.156,line[0]-UP*.156,.112,6)
			prev=line
		if flutes:
			# Upturned hip finials and a short descending row of guardian beasts.
			var v:=Vector3(width,.105*rise+.135,depth)
			g.cyl_between(GREEN,v,v+Vector3(.14,.44,.14),.099,7)
			g.blob("gold_soft",v+Vector3(.14,.43,.14),Vector3(.075,.128,.115),7,4)
			for u:float in [.08,.14,.2,.26]:
				var p:=Vector3(lerpf(width,span,u),rise*u*(.59+.41*u)+(.105*rise+.135)*(1.-u),lerpf(depth,dist,u))
				g.blob(TILE,p+UP*.18,Vector3(.102,.203,.123),6,4)
		g.pop()
	g.box(lip,Vector3(hx*2.*ridge+.26,.24,.32),UP*(y+rise+.095))
	g.cyl_between(tile,Vector3(-hx*ridge-.17,y+rise+.23,0.),Vector3(hx*ridge+.17,y+rise+.23,0.),.134)
	g.box("wood_dark",Vector3(2.*hx-.32,.14,2.*hz-.32),UP*(y-.115))
	for s:float in [-1.,1.]:
		var p:=Vector3(s*hx*ridge,y+rise+.19,0)
		g.cyl_between(lip,p,p+Vector3(.25*s,.43,0),.173,8)
		if flutes:
			g.cyl_between(lip,p+Vector3(.25*s,.43,0),p+Vector3(.19*s,.85,0),.153,8)
			g.blob(lip,p+Vector3(.16*s,.55,0),Vector3(.36,.185,.18),8,5)

func _lamp(g:Geo,p:Vector3)->void:
	g.cyl("gold_soft",.018,.018,.33,p-UP*.33,6)
	g.cyl("gold_soft",.165,.127,.067,p-UP*.398,10)
	g.blob("lantern_red",p-UP*.65,Vector3(.326,.295,.326),12,6)
	g.cyl("gold_soft",.156,.122,.064,p-UP*.97,10)
	g.cyl(RED,.038,.075,.27,p-UP*1.235,8)

func _column(g:Geo,p:Vector3,h:float,scale:float=1.)->void:
	g.cyl(PALE,.33*scale,.37*scale,.22,p,12)
	g.cyl(STONE,.27*scale,.32*scale,.105,p+UP*.22,12)
	g.cyl(RED,.204*scale,.233*scale,h-.32,p+UP*.32,12)
	g.cyl("gold_soft",.254*scale,.254*scale,.061,p+UP*.33,12)
	g.cyl("gold_soft",.223*scale,.223*scale,.06,p+UP*(h-.35),12)
	g.box(GREEN,Vector3(.61,.18,.61)*scale,p+UP*(h-.21))
	g.box(BLUE,Vector3(1.02,.17,.5)*scale,p+UP*(h-.08))
	g.box(GREEN,Vector3(.55,.15,1.18)*scale,p+UP*(h+.045))

func _storey(g:Geo,hx:float,hz:float,h:float,bays:int,open:bool)->void:
	# Ridged polychrome beams, red pillars and timber lattice window leaves.
	for k in 4:
		var w2:=hx if k%2==0 else hz
		var depth:=hz if k%2==0 else hx
		var n:=bays if k%2==0 else 3
		var pitch:=2.*w2/n
		g.push_tr(Vector3.ZERO,k*PI*.5)
		for j in n:
			var x:=-w2+pitch*j
			_column(g,Vector3(x,0.,depth),h,.97)
			if open:
				if j%2==0 and j!=2 and k%2==0:_lamp(g,Vector3(x+pitch*.5,h-.16,depth+.65))
			else:
				g.box("wood_dark",Vector3(pitch-.22,h*.7,.19),Vector3(x+.5*pitch,h*.55,depth-.12))
				g.box(RED,Vector3(pitch,.72,.27),Vector3(x+.5*pitch,.42,depth))
				for c in 9:
					g.box(RED,Vector3(.052,h-.91,.115),Vector3(x+pitch*(.1+c*.1),(h+.68)*.5,depth+.029))
				for z in 5:
					g.box(RED,Vector3(pitch-.16,.053,.144),Vector3(x+pitch*.5,.92+z*(h-1.36)*.214,depth+.035))
				g.box(RED,Vector3(pitch-.06,.14,.24),Vector3(x+pitch*.5,.923,depth+.037))
			var mid:=x+pitch*.5
			g.box(GREEN,Vector3(pitch,.34,.43),Vector3(mid,h-.054,depth))
			g.box(BLUE,Vector3(pitch-.31,.224,.464),Vector3(mid,h-.065,depth))
			g.box("gold_soft",Vector3(pitch-.71,.036,.48),Vector3(mid,h-.064,depth))
			g.box(RED,Vector3(pitch,.095,.4),Vector3(mid,h-.269,depth))
			g.box(GREEN,Vector3(pitch,.12,.65),Vector3(mid,h+.147,depth))
			for t:float in [.25,.5,.75]:
				g.box(BLUE,Vector3(.16,.21,1.07),Vector3(x+t*pitch,h+.26,depth+.18))
			g.box("gold_soft",Vector3(.22,.19,.49),Vector3(mid,h-.051,depth))
		g.pop()

func _plaque(g:Geo,frame:Transform3D,text:String,where:Vector3,span:float,h:float,back:=false)->void:
	var angle:=PI if back else 0.
	var tf:=frame*Transform3D(Basis(UP,angle),where)
	g.push_tr(where,angle)
	g.box("wood_dark",Vector3(span,h,.19),Vector3.ZERO)
	g.box("gold_soft",Vector3(span-.085,h-.08,.205),Vector3.ZERO)
	g.box("bronze_black",Vector3(span-.19,h-.174,.22),Vector3.ZERO)
	g.pop()
	_tag(text,tf*Vector3(0,0,.127),tf.basis.get_euler().y,minf(h*.54,span/(text.length()*1.47)),GLYPH,280.)

func _pass_tower(g:Geo,frame:Transform3D,q:int)->void:
	_storey(g,8.02,3.76,3.83,5,true)
	_hip(g,9.64,5.17,4.29,2.12,.51,true,true)
	# Stacked hip roofs, the ridges of the lower eaves disappear into the walls.
	g.push_tr(UP*4.59)
	_storey(g,6.71,3.32,3.53,5,false)
	_hip(g,8.61,4.62,3.98,1.96,.51,true,true)
	g.pop()
	g.push_tr(UP*8.94)
	_storey(g,5.64,2.54,3.06,5,false)
	_hip(g,7.63,4.14,3.51,3.2,.48,true,true)
	g.pop()
	_plaque(g,frame,"天下第一雄关" if q==6007 else "居庸关",Vector3(0.,3.47,4.36),6.09,1.29)
	_plaque(g,frame,"居庸关" if q==6007 else "天下第一雄关",Vector3(0.,3.47,-4.36),6.09,1.29,true)
	for z:float in [-3.76,3.76]:
		for i in 6:
			w._add_cyl_collider(frame*Vector3(-8.02+16.04*i/5.,1.87,z),.24,3.74)

func _mapped_rail(g:Geo,frame:Transform3D,from_x:float,to_x:float,z:float)->void:
	var dist:=to_x-from_x
	g.box(BRICK,Vector3(dist,.79,.46),Vector3((from_x+to_x)*.5,.394,z))
	g.box(BAND,Vector3(dist+.046,.075,.53),Vector3((from_x+to_x)*.5,.829,z))
	var n:=maxi(1,roundi(dist/1.84))
	for i in n:
		var x:=lerpf(from_x,to_x,(float(i)+.5)/n)
		var span:=dist/n*.615
		g.box(BRICK,Vector3(span,.72,.46),Vector3(x,1.21,z))
		g.box(BAND,Vector3(span+.061,.078,.53),Vector3(x,1.598,z))
	_hit(frame*Vector3(from_x,0.,z),frame*Vector3(to_x,0.,z),frame*Vector3(to_x,1.26,z),frame*Vector3(from_x,1.26,z))

func _gateway(q:int)->void:
	var base:=_gate_frame(q)
	var g:=Geo.new(paints)
	var h:=16.08 if q==6126 else 11.72
	var depth:=6.28
	var arch:=10.08
	var deck:=base.translated(UP*h)
	var mid:=h*.34
	var crest:=h-2.48
	g.push(base)
	_vault(g,STONE,BAND,arch,mid,crest-mid,h,2.*depth,.67,33,-3.)
	for side:float in [-1.,1.]:
		var pier:=Vector3(side*(16.+arch)*.5,h*.5-2.,0.)
		g.box(STONE,Vector3(16.-arch,h+4.,2.*depth),pier)
		w._add_box_collider(base*pier,Vector3(16.-arch,h+2.8,2.*depth-.55),base.basis.get_euler().y)
		# Stone corner quoins and the portal framing.
		for j in 8:
			var wall_y:=(float(j)+.5)*h/8.
			var size:=(.9 if j%2==0 else 1.4)
			g.box(BAND,Vector3(size,h/8.-.025,2.*depth+.135),Vector3(side*(16.-.5*size),wall_y,0))
		var face:=Vector3(0,h-1.33,side*(depth+.111))
		var text:="居庸关"
		if q==8230:text="居庸外镇" if side>0 else "北门锁钥"
		g.box(BAND,Vector3(5.82,1.35,.22),face)
		g.box(PALE,Vector3(5.52,1.16,.252),face)
		_tag(text,base*(face+Vector3.BACK*.146*side),base.basis.get_euler().y+(PI if side<0 else 0.),.758,Color(.15,.122,.086),230.)
	# Thin perimeter of dressed stone with a slate top surface.
	g.box(BAND,Vector3(32.28,.285,depth*2.+.29),UP*(h-.36))
	g.box(DECK,Vector3(32.,.174,depth*2.),UP*(h-.08))
	g.pop()
	g.push(deck)
	_hit(deck*Vector3(-16.,0,-depth),deck*Vector3(16.,0,-depth),deck*Vector3(16.,0,depth),deck*Vector3(-16.,0,depth))
	if q!=8230:_pass_tower(g,deck,q)
	for s:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			var a:=deck*Vector3(15.78*s,0,side*(HALF-.39))
			var b:=deck*Vector3(15.78*s,0,side*(depth-.21))
			g.box(BRICK,Vector3(.44,.91,(b-a).length()),Vector3(15.78*s,.455,side*(depth+HALF-.6)*.5))
			_hit(a,b,b+UP*1.33,a+UP*1.33)
	var opening:=1 if q==6126 else -1
	_mapped_rail(g,deck,-15.99 if opening>0 else -11.12,15.99 if opening<0 else 11.12,depth-.21)
	_mapped_rail(g,deck,-16.,11.12 if q!=6126 else 16.,-depth+.21)
	g.pop()
	_stair(g,base,h,float(opening),1.,38.8 if q==6126 else 29.)
	if q!=6126:_stair(g,base,h,1.,-1.,29.)
	_mesh(g,"Gate"+str(q),1660.)
	var a:=base*Vector3(-16,0,0)
	var b:=base*Vector3(16,0,0)
	w.map_data.walls.append(PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z)]))

func _stair(g:Geo,frame:Transform3D,h:float,side:float,sign:float,path_len:float)->void:
	var p:=frame*Vector3(side*13.26,0.,sign*path_len)
	p.y=terrain.height(p.x,p.z)-.095
	var q:=frame*Vector3(side*13.26,h,sign*6.64)
	var r:=frame.basis.x*1.99
	var n:=roundi(p.distance_to(q)/1.84)
	var axis:=frame.basis.z*sign
	w.map_data.walls.append(PackedVector2Array([Vector2(p.x,p.z),Vector2(q.x,q.z)]))
	_flight(g,p,q,r,r)
	_flight(g,q,q-axis*.36,r,r)
	g.quad(BAND,q-r,q+r,q+r-UP*.37,q-r-UP*.37)
	for s:float in [-1.,1.]:
		var u:=p+r*s
		var v:=q+r*s
		var outer:=r*s*.172
		var bottom:=p.y-3.6
		var low0:=Vector3(u.x,bottom,u.z)
		var low1:=Vector3(v.x,bottom,v.z)
		var a:=u+UP*.49
		var b:=v+UP*.49
		g.quad(BRICK,low0+outer,low1+outer,b+outer,a+outer)
		g.quad(BRICK,u-UP*.23,v-UP*.23,b,a)
		g.quad(BAND,a,b,b+outer,a+outer)
		g.quad(STONE,a,a+outer,low0+outer,low0)
		_hit(low0+outer,low1+outer,b+outer,a+outer)
		_hit(u-UP*.12,v-UP*.12,v+UP*1.25,u+UP*1.25)
		g.cyl_between("steel_gray",a+UP*.5+outer*.5,b+UP*.5+outer*.5,.052,9)
		for i in n+1:
			var pos:=a.lerp(b,float(i)/n)+outer*.5
			g.cyl("steel_gray",.041,.041,.5,pos,7)
			g.cyl(BAND,.09,.124,.095,pos,8)
	for s:float in [-1.,1.]:
		var post:=p+r*s+r*s*.07
		g.cyl(STONE,.233,.258,1.4,post-UP*.19,8)
		g.cyl(BAND,.296,.249,.12,post+UP*1.19,8)
		g.blob(PALE,post+UP*1.458,Vector3(.181,.229,.181),10,7)
	# Inscription under a timber lintel clearly visible from the road.
	var rotation:=frame.basis.get_euler().y+(.0 if sign>0 else PI)
	g.push_tr(p,rotation)
	for x:float in [-2.129,2.129]:
		g.cyl("wood_mid",.115,.132,2.07,Vector3(x,1.24,0.),10)
	g.box("wood_dark",Vector3(5.13,.166,.235),Vector3(0,3.33,0))
	g.box("wood_mid",Vector3(4.77,.077,.244),Vector3(0,3.451,0))
	g.pop()
	g.push_tr(p)
	_plaque_world(g,p,rotation)
	g.pop()

func _plaque_world(g:Geo,p:Vector3,yaw:float)->void:
	var frame:=Transform3D(Basis(UP,yaw),p)
	g.push_tr(Vector3.ZERO,yaw)
	_plaque(g,frame,"登 城 口",Vector3(0.,2.997,.032),2.73,.72)
	g.pop()



# Historic settlements in the valley.  X and Z are surveyed street positions,
# with a few courtyards shifted sideways to retain the road clearance.
var rng:=RandomNumberGenerator.new()
var keep_clear:Array=[]
var roadside:Dictionary={}

func _path(g:Geo,points:PackedVector2Array,width:float,material:String=DECK)->void:
	for k in points.size()-1:
		var a:=points[k]
		var b:=points[k+1]
		var side:=(b-a).normalized().orthogonal()
		var length:=a.distance_to(b)
		var n:=maxi(1,ceili(length/1.1))
		var prev:=PackedVector3Array()
		var n_across:=maxi(2,ceili(width))
		for j in n+1:
			var row:=PackedVector3Array()
			var c:=a.lerp(b,float(j)/n)
			for u in n_across+1:
				var p:=_at(c+side*width*(float(u)/n_across-.5))+UP*.081
				if j>0 and u>0:g.quad(material,prev[u-1],prev[u],p,row[u-1])
				row.append(p)
			if j>0:
				for end in [0,n_across]:
					var d:=prev[end]
					var e:=row[end]
					g.cyl_between(BAND,d-UP*.012,e-UP*.012,.102,5)
			prev=row

func _frame(x:float,z:float,yaw:float,dy:float=0.)->Transform3D:
	return Transform3D(Basis(UP,yaw),_at(Vector2(x,z))+UP*dy)

func _reserve(at:Vector3,radius:float)->void:
	keep_clear.append([Vector2(at.x,at.z),radius])

func _point(p:Vector3)->Vector2:
	return Vector2(p.x,p.z)

func _near(p:Vector2,radius:float=1.)->bool:
	for area:Array in keep_clear:
		if p.distance_squared_to(area[0])<pow(radius+float(area[1]),2.):return true
	return false

func _staircase(g:Geo,tf:Transform3D,z:float,span:float,ext:float)->void:
	# Local foundation and stone stoop with grade taken at the toe.
	var top:=tf*Vector3(0.,0.,z)
	var foot:=tf*Vector3(0.,0.,z+ext)
	foot.y=terrain.height(foot.x,foot.z)-.05
	if foot.y>=top.y:return
	var r:=tf.basis.x*span*.5
	_flight(g,foot,top,r,r)
	for j:float in [-1.,1.]:
		var a:=top+r*j
		var b:=foot+r*j
		g.quad(BRICK,a,b,b-UP*2.1,a-UP*(top.y-foot.y+2.1))
		g.cyl_between(STONE,a,b,.1,6)

func _rosette(g:Geo,p:Vector3,radius:float)->void:
	# Eight petalled stone rounds, alternately raised and inset.
	g.cyl_between(PALE,p,p+Vector3.BACK*.065,radius,18)
	for j in 8:
		var a:=TAU*j/8.
		g.push_tr(p+Vector3.BACK*.066,0.,0.,a)
		g.blob(STONE,Vector3(0.,radius*.55,0.),Vector3(radius*.148,radius*.345,radius*.089),7,4)
		g.pop()
	g.cyl_between(PALE,p+Vector3.BACK*.06,p+Vector3.BACK*.117,radius*.26,10)

func _cloud_terrace(g:Geo)->void:
	# Yuan marble platform: the portal is a half-octagon, not a round arch.
	var tf:=_frame(-4428.3,-6113.7,.377)
	var w2:=8.28
	var z:=4.84
	var t:=6.93
	_reserve(tf.origin,10.6)
	g.push(tf)
	for s:float in [-1.,1.]:
		g.box(PALE,Vector3(w2-2.54,t+3.8,2.*z),Vector3(s*(w2+2.54)*.5,(t-3.8)*.5,0.))
		w._add_box_collider(tf*Vector3(s*(w2+2.54)*.5,2.55,0.),Vector3(w2-2.54,8.22,2.*z),.377)
		for front:float in [-1.,1.]:
			for k in 4:
				g.box(PALE,Vector3(w2-2.54-.11*k,1.24,z*.025*(4-k)),Vector3(s*(w2+2.54-.11*k)*.5,1.24*k+.61,front*z))
			g.box(STONE,Vector3(.275,5.35,.172),Vector3(2.91*s,2.12,z*front))
			g.box(PALE,Vector3(.17,5.35,.192),Vector3(2.93*s,2.12,z*front))
			g.box(PALE,Vector3(.28,6.03,.254),Vector3((w2-.19)*s,2.87,z*front))
		# Recessed inner walls and ornamental reliefs along the vault.
		g.push_tr(Vector3(2.54*s,0.,0.),-s*PI*.5)
		for offset:float in [-3.31,3.31]:
			g.box(STONE,Vector3(2.35,3.02,.098),Vector3(offset,1.79,0))
			g.box(PALE,Vector3(2.173,2.876,.124),Vector3(offset,1.79,0))
			_rosette(g,Vector3(offset,2.14,.071),.81)
			for i in 5:_rosette(g,Vector3(offset-.79+i*.391,.713,.079),.15)
		for i in 3:
			g.box(STONE,Vector3(1.14,2.65,.09),Vector3((i-1)*1.21,1.78,0))
			g.box(PALE,Vector3(1.045,2.48,.106),Vector3((i-1)*1.21,1.78,0))
			for j in 8:
				g.box(STONE,Vector3(.012,2.32,.11),Vector3((i-1)*1.21-.415+j*.118,1.78,0.))
		g.pop()
	var oct:=[Vector3(-2.54,3.41,0.),Vector3(-1.09,5.16,0.),Vector3(1.09,5.16,0.),Vector3(2.54,3.41,0.)]
	for i in 3:
		var p:Vector3=oct[i]
		var q:Vector3=oct[i+1]
		g.quad(PALE,p-Vector3.BACK*z,p+Vector3.BACK*z,q+Vector3.BACK*z,q-Vector3.BACK*z)
		for j:float in [-1.,1.]:
			var a:=p+Vector3.BACK*z*j
			var b:=q+Vector3.BACK*z*j
			g.quad(PALE,a,b,Vector3(b.x,t,b.z),Vector3(a.x,t,a.z))
			g.cyl_between(STONE,a+UP*.095,b+UP*.095,.187,9)
			g.cyl_between(PALE,a+UP*.135+Vector3.BACK*.108*j,b+UP*.135+Vector3.BACK*.108*j,.143,8)
	g.box(PALE,Vector3(5.08,1.76,2.*z),UP*(t-.88))
	for s:float in [-1.,1.]:
		g.push_tr(Vector3.BACK*s*z,0. if s>0 else PI)
		for i in range(-6,7):
			_rosette(g,Vector3(i*1.126,5.78,.093),.48 if i==0 else .327)
		for j:float in [-1.,1.]:
			for u in 5:_rosette(g,Vector3(j*(1.4+.28*u),5.43-u*.321,.13),.18)
		g.pop()
	g.box(PALE,Vector3(17.01,.29,10.026),UP*(t-.83))
	g.box(PALE,Vector3(17.24,.116,10.106),UP*(t-.594))
	g.box(STONE,Vector3(17.12,.224,10.066),UP*(t-.424))
	g.box(PALE,Vector3(17.49,.316,10.446),UP*(t-.155))
	for i in 4:
		g.push_tr(UP*t,PI*i*.5)
		var span:=8.35 if i%2==0 else 4.92
		var deep:=4.92 if i%2==0 else 8.35
		var n:=10 if i%2==0 else 6
		var width:=span*2./n
		for k in n:
			var x:=-span+width*k
			g.box(PALE,Vector3(.236,1.063,.236),Vector3(x,.531,deep))
			g.blob(PALE,Vector3(x,1.149,deep),Vector3(.128,.19,.128),8,5)
			g.box(PALE,Vector3(width,.53,.159),Vector3(x+.5*width,.356,deep))
			g.box(PALE,Vector3(width,.134,.21),Vector3(x+.5*width,.833,deep))
			g.box(PALE,Vector3(.313,.198,.753),Vector3(x,-.624,deep+.302))
			g.blob(PALE,Vector3(x,-.599,deep+.69),Vector3(.18,.168,.232),7,5)
			_rosette(g,Vector3(x+.5*width,.348,deep+.079),.189)
		g.pop()
	g.pop()
	_path(g,PackedVector2Array([Vector2(-4436.,-6095.5),_point(tf*Vector3(0,0,8.)),_point(tf*Vector3(0,0,-8.)),Vector2(-4449.,-6126.7)]),3.75,STONE)
	_marker(g,tf*Vector3(3.93,0,7.2),.377,"居庸关云台","元 至正五年")

func _marker(g:Geo,at:Vector3,yaw:float,title:String,sub:String)->void:
	var p:=_at(_point(at))
	var tf:=Transform3D(Basis(UP,yaw),p)
	g.push(tf)
	g.box(BAND,Vector3(3.07,.684,.851),UP*.07)
	g.box(PALE,Vector3(2.87,.126,.741),UP*.437)
	g.box(STONE,Vector3(2.61,1.53,.458),UP*1.264)
	g.box(PALE,Vector3(2.438,1.335,.477),UP*1.264)
	g.box(BAND,Vector3(2.87,.119,.593),UP*2.057)
	g.box(PALE,Vector3(2.752,.087,.56),UP*2.157)
	g.pop()
	_tag(title,tf*Vector3(0,1.448,.251),yaw,minf(.364,1.79/title.length()),Color(.46,.101,.061),96.)
	_tag(sub,tf*Vector3(0,.931,.251),yaw,.114,Color(.163,.117,.078),57.)
	w._add_box_collider(p+UP,Vector3(2.74,2.1,.61),yaw)
	_reserve(p,1.82)

func _temple(g:Geo,x:float,z:float,yaw:float,name:String,dy:=1.37)->void:
	var frame:=_frame(x,z,yaw,dy)
	_reserve(frame.origin,9.)
	g.push(frame)
	g.box(STONE,Vector3(14.38,6.47,10.61),UP*(-3.344))
	g.box(BAND,Vector3(14.66,.225,10.89),UP*(-.114))
	g.box(RED,Vector3(10.94,3.66,5.99),UP*1.83)
	_storey(g,5.5,3.02,3.58,5,false)
	_hip(g,7.28,4.75,4.01,2.66,.455,true,true)
	for i in 6:
		_column(g,Vector3((i-2.5)*2.33,0.,4.01),3.64,.826)
	g.box(GREEN,Vector3(12.55,.247,.413),Vector3(0.,3.62,4.014))
	for s:float in [-1.,1.]:
		_lamp(g,Vector3(s*2.28,3.51,4.54))
		g.box("cinnabar_dark",Vector3(.834,2.695,.35),Vector3(s*.417,1.346,3.235))
		g.box("wood_dark",Vector3(.139,2.85,.47),Vector3(s*.935,1.433,3.248))
		for i in 3:
			for j in 5:
				g.sphere("bronze_gold",.043,Vector3(s*(.141+i*.273),.52+j*.435,3.412),1.,7,4)
		g.torus("bronze",.079,.021,Vector3(s*.158,1.313,3.49),Basis(Vector3.RIGHT,PI*.5),10,5)
		# Stone parapets along the raised terrace.
		g.box(PALE,Vector3(4.72,.235,.317),Vector3(s*4.73,.207,5.12))
		g.box(PALE,Vector3(4.72,.118,.146),Vector3(s*4.73,.796,5.12))
		for i in 4:
			g.cyl(PALE,.097,.125,.92,Vector3(s*(2.44+i*1.492),0,5.12),8)
			g.blob(PALE,Vector3(s*(2.44+i*1.492),.948,5.12),Vector3(.113,.137,.113),7,4)
		if w.planting:w.planting.pot((frame*Vector3(3.56*s,0,4.51)).x,(frame*Vector3(3.56*s,0,4.51)).z,frame.origin.y,.92)
	_plaque(g,frame,name,Vector3(0,3.318,4.326),3.308,.82)
	g.pop()
	w._add_box_collider(frame.origin-UP*3.19,Vector3(14.35,6.36,10.44),yaw)
	w._add_box_collider(frame.origin+UP*1.91,Vector3(11.,3.82,6.15),yaw)
	_staircase(g,frame,5.451,4.42,6.41)
	for s:float in [-1.,1.]:_tree(_point(frame*Vector3(s*8.64,0.,4.33)),"juniper",1.12)

func _pavilion(g:Geo,x:float,z:float,yaw:float,title:String,dy:=.61)->void:
	var frame:=_frame(x,z,yaw,dy)
	_reserve(frame.origin,4.15)
	g.push(frame)
	g.box(BRICK,Vector3(6.54,4.2,6.42),UP*(-2.22))
	g.box(STONE,Vector3(6.82,.23,6.73),UP*(-.112))
	for i in 4:
		g.push_tr(Vector3.ZERO,i*PI*.5)
		_column(g,Vector3(2.43,0.,2.43),3.32,.83)
		g.box(GREEN,Vector3(5.17,.24,.29),Vector3(0.,3.24,2.43))
		g.box(BLUE,Vector3(4.28,.122,.35),Vector3(0.,3.255,2.43))
		g.box("gold_soft",Vector3(3.964,.023,.37),Vector3(0.,3.24,2.43))
		if i!=0:
			for n in 8:g.box(RED,Vector3(.079,.693,.087),Vector3((n-3.5)*.594,.802,2.427))
			g.box("wood_mid",Vector3(4.71,.162,.572),Vector3(0.,.398,2.25))
			g.box(RED,Vector3(4.71,.128,.164),Vector3(0.,1.151,2.427))
		g.pop()
	if title:_plaque(g,frame,title,Vector3(0.,3.13,2.71),2.438,.63)
	Arch.chinese_roof(g,2.43,3.55,2.64,"roof_tile_dark",GREEN,1.037,.79,true)
	g.pop()
	w._add_box_collider(frame.origin-UP*2.11,Vector3(6.58,4.2,6.54),yaw)
	for a:float in [-1.,1.]:
		for b:float in [-1.,1.]:w._add_cyl_collider(frame*Vector3(2.43*a,1.68,2.43*b),.218,3.36)
	_staircase(g,frame,3.41,3.48,3.6)

func _house(g:Geo,x:float,z:float,yaw:float,width:float,title:String,dy:=.48)->void:
	var tf:=_frame(x,z,yaw,dy)
	var w2:=width*.5
	var shop:=not title.is_empty()
	var height:=3.13 if shop else 2.84
	var depth:=5.82
	var front:=depth*.5
	var pitch:=1.64
	_reserve(tf.origin,w2+1.59)
	g.push(tf)
	g.box(BRICK,Vector3(width,5.+height,depth),UP*((height-5.)*.5))
	g.box(BAND,Vector3(width+.262,.319,depth+.237),UP*.167)
	g.box(STONE,Vector3(width+.265,.15,depth+1.31),Vector3(0.,.068,.525))
	g.box("wood_dark",Vector3(width+.113,.153,depth+.27),UP*(height-.089))
	Arch.roof(g,width,depth,height,height+pitch,"roof_tile_gray",BRICK,.472,.162)
	for s:float in [-1.,1.]:
		g.box("wood_dark",Vector3(width+.48,.113,.203),Vector3(0.,height-.27,s*(front+.404)))
		g.box(BAND,Vector3(.221,.23,3.935),Vector3(s*(w2+.323),height+pitch*.472,1.584),0.,.514)
		g.box(BAND,Vector3(.221,.23,3.935),Vector3(s*(w2+.323),height+pitch*.472,-1.584),0.,-.514)
		g.cyl(BAND,.113,.178,.426,Vector3(s*(w2+.39),height+pitch+.183,0.),8)
		g.box("wood_dark",Vector3(.88,2.19,.153),Vector3(.443*s,1.26,front+.053))
		for j in 4:
			g.box("wood_mid",Vector3(.18,2.018,.091),Vector3((.141+j*.202)*s,1.23,front+.142))
		g.blob("gold_soft",Vector3(.202*s,1.22,front+.218),Vector3(.06,.097,.031),8,5)
		g.torus("bronze_gold",.077,.017,Vector3(.202*s,1.165,front+.258),Basis(Vector3.RIGHT,PI*.5),10,5)
		var n:=maxi(1,roundi((w2-1.2)/2.58))
		var slot:=(w2-1.36)/n
		for j in n:
			var center:=s*(1.06+slot*(j+.5))
			var pane:=slot*.76
			g.box("wood_dark",Vector3(pane+.173,1.56,.136),Vector3(center,1.72,front+.055))
			g.box("glass_warm",Vector3(pane,1.393,.15),Vector3(center,1.72,front+.06))
			for u in 7:
				g.box("wood_mid",Vector3(.044,1.41,.049),Vector3(center+pane*(u-3.)/7.,1.72,front+.144))
			for v in 5:
				g.box("wood_mid",Vector3(pane+.02,.044,.078),Vector3(center,1.72+(v-2)*.266,front+.137))
			g.box(STONE,Vector3(pane+.319,.108,.312),Vector3(center,.917,front+.082))
			g.box("wood_dark",Vector3(pane+.177,1.42,.082),Vector3(center,1.765,-front))
			g.box("bronze_black",Vector3(pane*.94,1.33,.101),Vector3(center,1.765,-front))
		if shop:
			g.cyl("wood_mid",.084,.097,2.9,Vector3(s*(w2-.288),0.,front+.635),8)
			_lamp(g,Vector3(s*minf(w2-.656,2.16),2.75,front+.772))
		else:
			g.box(RED,Vector3(.116,2.09,.1),Vector3(s*.974,1.27,front+.158))
	if shop:
		g.box("wood_mid",Vector3(width+.14,.222,.207),Vector3(0.,2.736,front+.677))
		_plaque(g,tf,title,Vector3(0.,2.741,front+.801),maxf(2.72,title.length()*.51),.754)
	g.pop()
	w._add_box_collider(tf.origin-UP*.325,Vector3(width,height+.75,depth+.21),yaw)
	if shop:
		_staircase(g,tf.translated(UP*.141),front+1.183,3.52,2.86)
		if w.planting:
			for s:float in [-1.,1.]:
				var point:=tf*Vector3(s*(w2-.982),.149,front+.794)
				w.planting.pot(point.x,point.z,point.y,.638)

func _street_house(g:Geo,i:int,side:float,gap:float,width:float,title:String,dy:=.57)->void:
	var at:Vector3=terrain.location(i,-gap*side)
	var frame:=_gate_frame(i)
	var yaw:=frame.basis.get_euler().y-side*PI*.5
	_house(g,at.x,at.z,yaw,width,title,dy)
	var p:=_point(at-frame.basis.x*side*5.76)
	var q:Vector3=terrain.location(i,-6.44*side)
	_path(g,PackedVector2Array([_point(q),p]),3.38)

func _fort_gate(g:Geo,a:Vector2,b:Vector2,title:String)->void:
	var p:=_at((a+b)*.5)
	var x:=(b-a).normalized()
	var yaw:=atan2(-x.y,x.x)
	var tf:=Transform3D(Basis(UP,yaw),p)
	var w2:=a.distance_to(b)*.5+.4
	g.push(tf)
	_vault(g,BRICK,STONE,2.09,2.41,1.88,5.79,5.07,.29,15,-1.)
	for s:float in [-1.,1.]:
		var pier:=Vector3(s*(2.09+w2)*.5,1.91,0.)
		g.box(BRICK,Vector3(w2-2.09,7.765,5.07),pier)
		g.box(STONE,Vector3(w2-2.09,.254,5.22),Vector3(pier.x,.25,0.))
		w._add_box_collider(tf*pier,Vector3(w2-2.09,7.73,5.07),yaw)
		g.box(BRICK,Vector3(w2*2.,.65,.429),Vector3(0.,6.27,2.236*s))
		for i in 7:g.box(BRICK,Vector3(.829,.65,.429),Vector3(w2*(i-3.)/3.37,6.91,2.236*s))
	g.box(BAND,Vector3(w2*2.+.14,.25,5.31),UP*5.85)
	g.box(PALE,Vector3(2.851,.763,.166),Vector3(0.,5.082,2.561))
	_tag(title,tf*Vector3(0.,5.082,2.662),yaw,.474,Color(.16,.13,.11),133.)
	g.pop()
	_reserve(p,w2)

func _chadao(points:Array)->void:
	var g:=Geo.new(paints)
	var path:=PackedVector2Array()
	for p:Array in points:path.append(Vector2(p[0],p[1]))
	w.map_data.walls.append(path)
	_fort_gate(g,path[32],path[38],"岔东雄关")
	_fort_gate(g,path[1],path[2],"岔道城")
	for j in path.size()-1:
		if j==1 or (j>=32 and j<38):continue
		var a:=_at(path[j])
		var b:=_at(path[j+1])
		var d:=b-a
		d.y=0.
		var length:=d.length()
		if length<.15:continue
		var yaw:=_bearing(d)
		var m:=(a+b)*.5
		var top:=4.23
		var extra:=.23 if length>.83 else .125
		g.push_tr(m,yaw)
		g.box(BRICK,Vector3(length+extra,top+2.,2.588),UP*(top*.5-1.))
		g.box(STONE,Vector3(length+extra,1.778,2.711),UP*(-.178))
		g.box(BAND,Vector3(length+.057,.166,2.739),UP*top)
		for s:float in [-1.,1.]:
			g.box(BRICK,Vector3(length+extra,.55,.343),Vector3(0.,top+.337,s*1.118))
		if length>.65:
			var n:=ceili(length/2.07)
			for k in n:
				g.box(BRICK,Vector3(length/n*.59,.573,.343),Vector3(length*((k+.5)/n-.5),top+.892,1.118))
		g.pop()
		w._add_box_collider(m+UP*1.679,Vector3(length+.34,6.44,2.61),yaw)
	var points2:=PackedVector2Array([Vector2(-5837.,-7897.),Vector2(-5847.8,-7912.73),Vector2(-5858.,-7927.7),Vector2(-5878.,-7940.65),Vector2(-5906.,-7944.),Vector2(-5940.,-7945.),Vector2(-5953.,-7946.),Vector2(-5964.,-7930.),Vector2(-5957.,-7904.)])
	_path(g,points2,4.38,STONE)
	_house(g,-5850.,-7928.5,.994+PI,9.47,"驿 茶")
	_house(g,-5860.4,-7938.6,.94,9.164,"")
	_house(g,-5872.,-7947.9,.476,10.96,"岔道客栈",.79)
	_house(g,-5885.9,-7951.1,.13,12.1,"")
	_house(g,-5889.5,-7935.73,PI+.03,9.6,"边城小院")
	_house(g,-5901.7,-7935.51,PI+.12,10.2,"")
	_house(g,-5915.48,-7936.54,PI+.04,11.25,"")
	_house(g,-5930.35,-7938.2,PI+.197,9.91,"")
	_house(g,-5928.56,-7953.94,.058,11.59,"")
	_temple(g,-5910.,-7954.,.054,"关帝庙",.74)
	_pavilion(g,-5898.43,-7955.948,-.18,"")
	_marker(g,_at(Vector2(-5853.25,-7905.97)),.58,"岔道古城","明  隆庆五年")
	_mesh(g,"Chadao",660.)

func _guide(g:Geo,i:int,side:float,title:String,subtitle:String,turn:float)->void:
	var f:=_gate_frame(i)
	var p:Vector3=terrain.location(i,-side*10.85)
	var yaw:=f.basis.get_euler().y+(PI if side<0. else 0.)
	var tf:=Transform3D(Basis(UP,yaw),p)
	_reserve(p,2.15)
	g.push(tf)
	for x:float in [-1.304,1.304]:
		g.cyl("steel_gray",.051,.077,3.59,Vector3(x,-.67,0.),9)
		g.cyl(BAND,.143,.197,.61,Vector3(x,-.47,0.),8)
	g.box("white_stone",Vector3(3.825,1.6,.116),Vector3(0.,2.22,.101))
	g.box("wood_dark",Vector3(3.748,1.52,.126),Vector3(0.,2.22,.11))
	g.box("white_stone",Vector3(3.662,1.469,.131),Vector3(0.,2.22,.115))
	g.box("wood_mid",Vector3(3.602,1.406,.143),Vector3(0.,2.22,.118))
	var arrow:=Vector3(1.267,2.226,.194)
	g.push_tr(arrow,0.,0.,-turn*PI*.5)
	g.box("white_stone",Vector3(.083,.675,.016),Vector3.ZERO)
	for s:float in [-1.,1.]:
		g.box("white_stone",Vector3(.086,.404,.016),Vector3(.128*s,.188,0.),0.,0.,s*.79)
	g.pop()
	g.pop()
	_tag(title,tf*Vector3(-.42,2.449,.206),yaw,minf(.318,2./title.length()),CHALK,152.)
	_tag(subtitle,tf*Vector3(-.42,1.921,.206),yaw,.134,CHALK,84.)

func _lantern_post(g:Geo,p:Vector3,toward:Vector3)->void:
	var yaw:=_bearing(toward)
	g.push_tr(p,yaw)
	g.cyl(BAND,.211,.316,.893,Vector3(0.,-.483,0.),8)
	g.cyl("bronze_black",.07,.115,3.47,UP*.407,9)
	g.cyl("bronze_gold",.091,.105,.092,UP*3.822,9)
	g.cyl("bronze_black",.024,.117,.263,UP*3.913,8)
	g.box("wood_dark",Vector3(1.527,.092,.116),Vector3(.445,3.698,0.))
	g.box("gold_soft",Vector3(1.314,.018,.127),Vector3(.456,3.702,0.))
	g.cyl_between("bronze_black",Vector3(0.,3.016,0.),Vector3(.713,3.676,0.),.051,7)
	_lamp(g,Vector3(.928,3.653,0.))
	g.pop()
	w._add_cyl_collider(p+UP*1.774,.112,3.55)
	_reserve(p,1.1)

func _tree(p:Vector2,kind:String,size:float)->void:
	var key:=Vector3i(["pine","juniper","ginkgo","maple","shrub"].find(kind),floori(p.x/136.),floori(p.y/136.))
	if not roadside.has(key):roadside[key]=[]
	var scale:=Vector3(size,size*rng.randf_range(.87,1.17),size)
	var transform:=Transform3D(Basis(UP,rng.randf_range(-PI,PI)).scaled(scale),_at(p)-UP*(.092 if kind=="shrub" else .36))
	roadside[key].append(transform)

func _trees_finish()->void:
	var models:={}
	for key:Vector3i in roadside:
		if not models.has(key.x):
			var species:String=["pine","juniper","ginkgo","maple","shrub"][key.x]
			models[key.x]=[Arch.tree_mesh(w.mats,species,false),Arch.tree_mesh(w.mats,species,true)]
		var trees:Array=roadside[key]
		for lod in 2:
			if key.x==4 and lod==1:continue
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=models[key.x][lod]
			mm.instance_count=trees.size()
			for i in trees.size():mm.set_instance_transform(i,trees[i])
			var group:=MultiMeshInstance3D.new()
			group.multimesh=mm
			group.visibility_range_begin=0. if lod==0 else 143.
			group.visibility_range_end=143. if lod==0 else 604.
			if lod==1:group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(group)

func _station(g:Geo,p:Vector3,angle:float,caption:String)->void:
	g.push_tr(p,angle)
	g.box(BRICK,Vector3(10.84,5.63,8.79),UP*(-1.587))
	g.box(STONE,Vector3(11.1,.25,9.06),UP*1.374)
	for i in 5:
		var x:=(i-2.)*2.54
		for j:float in [-1.,1.]:
			g.box("steel_gray",Vector3(.224,4.173,.294),Vector3(x,3.534,j*4.13))
			if i<4:g.box("car_glass",Vector3(2.531,3.55,.098),Vector3(x+1.271,3.49,j*4.123))
	g.box("wood_dark",Vector3(11.33,.741,9.07),UP*5.66)
	_hip(g,6.214,4.985,6.11,1.553,.476,false)
	_tag(caption,p+Basis(UP,angle)*Vector3(0.,5.631,4.552),angle,.438,CHALK,163.)
	g.pop()
	w._add_box_collider(p+UP*1.024,Vector3(10.84,9.47,8.79),angle)
	_reserve(p,7.65)

func _gondola(g:Geo,p:Vector3,ang:float)->void:
	g.push_tr(p,ang)
	g.box("bronze_black",Vector3(.484,.172,.135),Vector3.ZERO)
	g.cyl_between("steel_gray",Vector3(0.,-.038,0.),Vector3(.078,-.396,-.353),.061,8)
	g.cyl_between("steel_gray",Vector3(.078,-.396,-.353),Vector3(.161,-1.103,-.232),.061,8)
	g.box("steel_gray",Vector3(1.758,.106,1.761),UP*(-1.146))
	g.box("black_iron",Vector3(1.714,.13,1.717),UP*(-1.231))
	g.box("steel_gray",Vector3(1.756,.394,1.76),UP*(-2.81))
	g.box("black_iron",Vector3(1.656,.097,1.658),UP*(-3.057))
	for side:float in [-1.,1.]:
		g.box("car_glass",Vector3(1.724,1.32,.078),Vector3(0.,-1.953,side*.869))
		g.box("car_glass",Vector3(.078,1.32,1.724),Vector3(side*.869,-1.953,0.))
		g.box("black_iron",Vector3(1.817,.077,.063),Vector3(0.,-2.525,side*.898))
		g.box("black_iron",Vector3(.063,.077,1.817),Vector3(side*.898,-2.525,0.))
		g.box("black_iron",Vector3(.051,1.73,.077),Vector3(0.,-2.082,side*.896))
		for s:float in [-1.,1.]:
			g.cyl("black_iron",.096,.096,1.863,Vector3(side*.853,-3.012,s*.85),8)
	g.pop()

func _cableway()->void:
	# OSM 89369813. Double suspended haul rope above the north spur.
	var g:=Geo.new(paints)
	var points:=PackedVector3Array()
	for row in [[-5566.9,-7854.89,4.44],[-5541.81,-7857.87,9.41],[-5513.32,-7861.24,12.67],[-5468.8,-7864.82,10.63],[-5449.63,-7866.60,10.08],[-5424.05,-7869.52,7.37],[-5415.15,-7870.54,4.57]]:
		var ground:=_at(Vector2(row[0],row[1]))
		var at:=ground+UP*float(row[2])
		points.append(at)
		if points.size() in [1,7]:
			_station(g,ground,.112,"八达岭索道下站" if points.size()==1 else "八达岭索道上站")
		else:
			g.cyl(BAND,.66,.871,1.117,ground-UP*.44,12)
			g.cyl("steel_gray",.234,.467,float(row[2])-.517,ground+UP*.52,10)
			g.box("steel_gray",Vector3(.474,.276,4.899),at-UP*.252,.112)
			g.cyl_between("steel_gray",at-UP*2.035,at+Vector3(.169,-.282,1.463),.094,7)
			g.cyl_between("steel_gray",at-UP*2.035,at+Vector3(-.169,-.282,-1.463),.094,7)
			for s:float in [-1.,1.]:
				for dx:float in [-.31,0.,.31]:
					g.cyl_between("black_iron",at+Vector3(dx+s*.181,-.091,s*1.533),at+Vector3(dx+s*.181,-.091,s*1.783),.123,8)
	for i in points.size()-1:
		var d:=points[i+1]-points[i]
		var dir:=Vector3(-d.z,0,d.x).normalized()
		var sag:=minf(d.length()*.032,1.25)
		for s:float in [-1.,1.]:
			var prev:=points[i]+dir*1.66*s
			for j in range(1,11):
				var t:=j*.1
				var p:=points[i].lerp(points[i+1],t)+dir*1.66*s-UP*(sag*4.*t*(1.-t))
				g.cyl_between("black_iron",prev,p,.031,5)
				if j==(4 if i%2==0 else 6) and i in [0,1,2,3,4]:
					_gondola(g,p,_bearing(d))
				prev=p
	_mesh(g,"BadalingRopeway",649.)

func _retaining(g:Geo,start:int,end:int,side:float,rock:bool)->void:
	for i in range(start,end,3):
		var a:Vector3=terrain.location(i,-side*9.35)
		var b:Vector3=terrain.location(i+3,-side*9.35)
		if _near(_point(a),1.):continue
		var d:=b-a
		var yaw:=_bearing(d)
		var l:=Vector2(d.x,d.z).length()
		var p:=(a+b)*.5
		if rock:
			var top:=clampf(terrain.location(i,-side*14.).y-p.y-.41,.41,2.47)
			g.box(STONE,Vector3(l+.14,top+1.547,.551),p+UP*(top*.5-.771),yaw)
			g.box(BAND,Vector3(l+.1,.099,.661),p+UP*(top-.031),yaw)
			w._add_box_collider(p+UP*(top*.5-.771),Vector3(l+.14,top+1.54,.55),yaw)
		else:
			g.cyl("steel_gray",.083,.089,.973,a-UP*.172,7)
			g.cyl_between("steel_gray",a+UP*.612,b+UP*.612,.093,7)
			g.cyl_between("steel_gray",a+UP*.792,b+UP*.792,.076,7)
			g.box("lamp_glass",Vector3(.12,.119,.124),a+UP*.891,yaw)
			w._add_box_collider(p+UP*.394,Vector3(l+.092,.769,.16),yaw)

func _verge(a:int,b:int)->void:
	var g:=Geo.new(paints)
	for side:float in [-1.,1.]:
		for i in range(a,b,2):
			if (i in range(5970,6046)) or (i in range(6081,6140)) or (i in range(8190,8269)):continue
			var tree:Vector3=terrain.location(i,-side*rng.randf_range(12.5,27.5))
			if _near(_point(tree),1.93):continue
			if i%8==0:
				var kind:String=["pine","pine","pine","maple","juniper","ginkgo"][rng.randi_range(0,5)]
				_tree(_point(tree),kind,rng.randf_range(.67,1.14))
			var brush:Vector3=terrain.location(i,-side*rng.randf_range(9.4,13.9))
			if _near(_point(brush),.73):continue
			if rng.randf()<.62:_tree(_point(brush),"shrub",rng.randf_range(.63,1.32))
			if w.planting:
				if rng.randf()<.28:w.planting.place(6,brush-UP*.14,rng.randf_range(.58,2.64),-90.,.62)
				for k in 3:
					var grass:Vector3=terrain.location(i+k,-side*rng.randf_range(7.43,10.17))
					w.planting.place(3 if k==0 else rng.randi_range(0,2),grass,rng.randf_range(.32,.83))
	for i in range(a+4,b,21):
		if i in range(5980,6034) or i in range(6092,6141) or i in range(8206,8262):continue
		var side:=1. if i%2==0 else -1.
		var p:Vector3=terrain.location(i,-side*9.3)
		if _near(_point(p),1.07):continue
		_lantern_post(g,p,terrain.location(i)-p)
	_mesh(g,"Verge",233.)

func _villages(chadao:Array)->void:
	rng.seed=1909
	for i in [6007,6126,8230]:
		var xf:=_gate_frame(i)
		_reserve(xf.origin,18.)
		for s:float in [-1.,1.]:
			for j in [13.,21.,29.,37.]:
				if (i==6126 and s<0.) or (i!=6126 and j>29.):continue
				var dx:=13.26 if (i==6126 or s<0.) else -13.26
				_reserve(xf*Vector3(dx,0.,j*s),4.64)
				var a:=_point(xf*Vector3(dx,0.,j*s))
				if j==(37. if i==6126 else 29.):
					var approach:=Geo.new(paints)
					var end:=_point(xf*Vector3(dx,0.,(j+4.)*s))
					var roadpt:=_point(terrain.location(terrain.nearest_index(end),6.41 if dx<0. else -6.41))
					_path(approach,PackedVector2Array([roadpt,end,a]),3.93)
					_mesh(approach,"StairAccess",260.,false)
	var juyong:=Geo.new(paints)
	_cloud_terrace(juyong)
	_temple(juyong,-4474.,-6100.,1.218,"城隍庙",1.51)
	_temple(juyong,-4495.,-6139.,.739,"关帝庙",1.08)
	_temple(juyong,-4394.,-6121.,-1.06,"吕祖庙",.964)
	_temple(juyong,-4439.,-6134.,-1.18,"叠翠宫",2.14)
	_pavilion(juyong,-4489.9,-6104.6,1.1,"半山亭",1.04)
	_pavilion(juyong,-4394.2,-6103.3,-1.15,"长短亭",.94)
	_pavilion(juyong,-4415.41,-6070.49,-.71,"旌善亭",1.31)
	_pavilion(juyong,-4520.5,-6137.33,.712,"静对亭",1.354)
	_pavilion(juyong,-4535.54,-6092.87,.4,"憩便亭",1.27)
	_house(juyong,-4482.,-6085.,1.119,10.4,"叠翠书院",1.2)
	_house(juyong,-4403.7,-6064.,-.91,9.16,"关城茶舍",.86)
	_street_house(juyong,5952,1.,18.2,11.4,"售票处",.81)
	_street_house(juyong,6056,1.,37.3,11.21,"聚翠园",.9)
	_street_house(juyong,6070,1.,33.8,10.5,"古客栈",.8)
	_street_house(juyong,6079,-1.,36.62,10.04,"",.99)
	_street_house(juyong,5867,1.,22.,12.83,"",.67)
	_street_house(juyong,5702,-1.,21.28,13.96,"",.58)
	_street_house(juyong,5684,-1.,19.46,11.78,"",.71)
	_street_house(juyong,5731,1.,23.48,13.1,"",.65)
	_pavilion(juyong,-4319.6,-5946.4,-.89,"",.74)
	_path(juyong,PackedVector2Array([Vector2(-4454.,-6097.),Vector2(-4462.,-6095.),Vector2(-4467.,-6081.),Vector2(-4483.,-6080.),Vector2(-4491.,-6090.),Vector2(-4506.,-6107.),Vector2(-4515.,-6132.),Vector2(-4491.,-6129.),Vector2(-4470.,-6122.)]),2.43)
	_path(juyong,PackedVector2Array([Vector2(-4432.,-6104.),Vector2(-4420.,-6104.),Vector2(-4403.,-6103.),Vector2(-4403.,-6115.),Vector2(-4411.,-6126.),Vector2(-4427.,-6124.)]),2.52)
	_guide(juyong,5685,1.,"居庸关长城","Juyongguan Great Wall",0.)
	_guide(juyong,5942,1.,"南关登城口","South Gate",-1.)
	_guide(juyong,6051,-1.,"南关城楼","South Gate",1.)
	_guide(juyong,6075,1.,"北关登城口","North Gate",1.)
	_guide(juyong,6215,-1.,"居庸关长城","Juyongguan Great Wall",0.)
	_marker(juyong,terrain.location(5921,-13.9),.42,"居庸叠翠","燕 京 八 景")
	_retaining(juyong,5753,5904,-1.,true)
	_retaining(juyong,6158,6230,1.,false)
	_mesh(juyong,"JuyongguanVillage",675.)
	_chadao(chadao)
	_cableway()
	var pass_g:=Geo.new(paints)
	_pavilion(pass_g,-5564.,-7691.,-.697+PI,"",.57)
	_pavilion(pass_g,-5534.,-7691.,PI,"望京亭",.696)
	_pavilion(pass_g,-5717.,-7749.,PI-.31,"",.58)
	_marker(pass_g,terrain.location(8172,14.5),.848,"八达岭长城","世界文化遗产")
	_marker(pass_g,terrain.location(8341,-11.8),2.14,"八达岭","万 里 长 城")
	_street_house(pass_g,8084,-1.,22.4,10.99,"好汉证书",1.2)
	_street_house(pass_g,8145,-1.,23.,11.35,"长城礼物",.726)
	_street_house(pass_g,8280,-1.,21.52,12.74,"长城好物",1.44)
	_street_house(pass_g,8316,-1.,19.61,11.13,"",.82)
	_street_house(pass_g,8336,-1.,18.04,12.18,"八达岭迎宾饭馆",1.12)
	_street_house(pass_g,8355,-1.,19.82,11.83,"售票处",.84)
	_street_house(pass_g,8390,-1.,18.86,10.64,"山麓茶铺",.78)
	_street_house(pass_g,8425,1.,22.12,12.3,"",.812)
	_street_house(pass_g,8487,-1.,25.,12.3,"",.73)
	_street_house(pass_g,8504,-1.,21.4,11.8,"",.58)
	_house(pass_g,-5621.,-7751.,-.913,11.07,"游客服务中心",1.06)
	_house(pass_g,-5625.,-7771.,-.903,16.92,"中国长城博物馆",.85)
	_house(pass_g,-5616.,-7759.2,-.914,8.28,"",1.1)
	_house(pass_g,-5684.,-7796.,-.357,16.39,"詹天佑纪念馆",1.12)
	_path(pass_g,PackedVector2Array([Vector2(-5604.,-7728.),Vector2(-5614.,-7740.),Vector2(-5628.,-7747.),Vector2(-5633.,-7763.),Vector2(-5659.,-7778.),Vector2(-5686.,-7787.)]),3.67)
	_path(pass_g,PackedVector2Array([Vector2(-5613.,-7743.),Vector2(-5603.,-7751.),Vector2(-5598.,-7777.),Vector2(-5589.,-7802.),Vector2(-5577.,-7822.),Vector2(-5568.,-7847.)]),3.87)
	_guide(pass_g,8073,1.,"八达岭长城","Badaling Great Wall",0.)
	_guide(pass_g,8178,1.,"东侧登城口","Great Wall Entrance",-1.)
	_guide(pass_g,8314,-1.,"西侧登城口","Great Wall Entrance",-1.)
	_guide(pass_g,8507,1.,"岔道古城","Chadao Ancient Town",1.)
	_guide(pass_g,8681,-1.,"八达岭长城","Badaling Great Wall",0.)
	_retaining(pass_g,8113,8169,1.,true)
	_retaining(pass_g,8416,8547,-1.,false)
	_mesh(pass_g,"BadalingVillage",662.)
	_verge(5600,6230)
	_verge(8060,8720)
	_gate_gardens()
	_trees_finish()

func _stone_fence(g:Geo,road_start:int,road_end:int,side:float)->void:
	for i in range(road_start,road_end+1,2):
		var p:Vector3=terrain.location(i,-8.82*side)
		var frame:=_gate_frame(i)
		g.cyl(STONE,.128,.143,1.038,p-UP*.203,8)
		g.cyl(PALE,.16,.138,.114,p+UP*.791,8)
		g.blob(PALE,p+UP*.949,Vector3(.092,.145,.092),8,4)
		w._add_cyl_collider(p+UP*.38,.138,.96)
		if i+2<=road_end:
			var q:Vector3=terrain.location(i+2,-8.82*side)
			var yaw:=_bearing(q-p)
			var len:=p.distance_to(q)
			var pitch:=atan2(q.y-p.y,Vector2(q.x-p.x,q.z-p.z).length())
			g.box(STONE,Vector3(len,.16,.244),(p+q)*.5+UP*.128,yaw,0.,pitch)
			g.box(PALE,Vector3(len,.099,.112),(p+q)*.5+UP*.719,yaw,0.,pitch)
			g.box(PALE,Vector3(len-.228,.319,.107),(p+q)*.5+UP*.376,yaw,0.,pitch)
			g.box(STONE,Vector3(len-.383,.201,.114),(p+q)*.5+UP*.378,yaw,0.,pitch)
			w._add_box_collider((p+q)*.5+UP*.36,Vector3(len,.72,.183),yaw)
			if w.planting:
				for j in 4:
					var f:=float(j)*.22+rng.randf_range(0.,.13)
					var flower:=_point(p.lerp(q,f)+frame.basis.x*rng.randf_range(.31,.83)*side)
					w.planting.place(j%3,_at(flower),rng.randf_range(.464,.736))
		if i%6==0:_tree(_point(terrain.location(i,-10.18*side)),"shrub",.798)

func _gate_gardens()->void:
	for q in [6007,6126,8230]:
		var g:=Geo.new(paints)
		var frame:=_gate_frame(q)
		for s:float in [-1.,1.]:
			_stone_fence(g,q-22,q-8,s)
			_stone_fence(g,q+8,q+20,s)
			for j:float in [-1.,1.]:
				# Lamps at the entrance to the vault and at the base of each stair.
				var post:Vector3=terrain.location(q+int(j*10.),-9.74*s)
				_lantern_post(g,post,-frame.basis.x*s)
				var outside:bool=(j<0. and s==(1. if q==6126 else -1.)) or (j>0. and s==1. and q!=6126)
				if outside:
					var pos:=frame*Vector3(s*17.91,0.,-j*16.47)
					if terrain.road_distance(pos.x,pos.z)>11.5:
						_tree(_point(pos),"pine",1.08)
					for v in 6:
						var bush:=frame*Vector3(s*rng.randf_range(16.71,17.95),0.,-j*(10.+v*2.35))
						_tree(_point(bush),"shrub",rng.randf_range(.69,.953))
				else:
					var distance:=14.67
					if q==6007 and s>0. and j<0.:distance=12.33
					for k in 3:
						var at:Vector3=terrain.location(q+roundi(j*(distance+k*6.8)),-s*rng.randf_range(12.68,15.21))
						if (q==6007 and s>0. and j<0. and k>0) or (q==6126 and s<0. and j>0. and k>0):continue
						_tree(_point(at),"juniper" if k==0 else ("pine" if k==1 else "maple"),.872+k*.092)
						if w.planting:
							for m in 3:
								var rock:=_point(at+Vector3(rng.randf_range(-1.32,1.32),0.,rng.randf_range(-1.21,1.21)))
								w.planting.place(6,_at(rock)-UP*.092,rng.randf_range(.72,2.138),-90.,.615)
		_mesh(g,"GateGardens",255.)

func _rail_vault()->void:
	var g:=Geo.new(paints)
	var yaw:=-.728
	var tf:=Transform3D(Basis(UP,yaw),Vector3(-5338.35,121.14,-7608.986))
	g.push(tf)
	_vault(g,STONE,BAND,2.76,3.23,2.35,6.26,6.06,.393,17,-3.82)
	for s:float in [-1.,1.]:
		var mid:=Vector3(4.406*s,1.219,0)
		g.box(STONE,Vector3(3.292,10.08,6.06),mid)
		w._add_box_collider(tf*mid,Vector3(3.292,10.08,6.06),yaw)
	g.pop()
	_mesh(g,"QinglongRidge",514.)
