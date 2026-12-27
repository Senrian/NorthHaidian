extends RefCounted
## Shared joinery for the Qing palace group. Heights and lengths are metres.
## Most details use +Z as the outward wall normal. Positions are relative to
## the current begin()/end() frame. Submit geometry with batch() periodically.
## Use finish() when done to publish reusable detail meshes and their transforms.
const Paint=preload("res://scripts/summer_eaves_paint.gd")
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const OCT:=.4142135623730951
const PAINTINGS:="res://field/summer_scenes.bin"

var parent:Node3D
var host
var g:Geo
var d:Geo
var f:Geo
var m:Dictionary={}
var parts:Dictionary={}
var carved_posts:Dictionary={}
var body:=StaticBody3D.new()
static var shared:Dictionary={}
static var meshes:Dictionary={}

func install(root:Node3D,h)->void:
	parent=root
	host=h
	parent.add_child(body)
	body.name="PalaceFloors"
	if shared.is_empty():
		_palette()
		shared=m
	else:m=shared
	g=Geo.new(m)
	d=Geo.new(m)
	f=Geo.new(m)

func begin(pos:Vector3,yaw:=.0)->void:
	for part:Geo in [g,d,f]:part.push_tr(pos,yaw)

func end()->void:
	for part:Geo in [g,d,f]:part.pop()

func _submit(part:Geo,title:String,far:float,shadows:bool)->void:
	var mi:=part.commit(parent,title,shadows)
	if not mi:return
	mi.visibility_range_end=far
	mi.visibility_range_end_margin=minf(far*.083,20.)

func batch(tag:String,far:=923.,mid:=264.,near:=83.)->void:
	_submit(g,tag,far,true)
	_submit(d,tag+"Trim",mid,true)
	_submit(f,tag+"Carving",near,false)

func repeat(key:String,local:Transform3D,build:Callable,far:=117.)->void:
	# Only allocate one copy of each tiled drip end, bracket, rail post etc.
	if not meshes.has(key):meshes[key]=build.call()
	var pose:=g._cur()*local
	var label:=key
	if key in ["Dripgrey","HangingFret","PiercedSparrowBrace","RidgeBeastgrey"]:
		label+=str(floori((pose.origin.x+20.)/40.))
		far=minf(far,68. if key!="HangingFret" else 48.)
	if not parts.has(label):parts[label]=[far,[],key]
	parts[label][1].append(pose)

func finish()->void:
	for key:String in parts:
		var poses:Array=parts[key][1]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[parts[key][2]]
		mm.instance_count=poses.size()
		for i in poses.size():mm.set_instance_transform(i,poses[i])
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.name=key
		mi.visibility_range_end=parts[key][0]
		mi.visibility_range_end_margin=minf(17.,mi.visibility_range_end*.108)
		if mi.visibility_range_end<143.:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	parts.clear()
	carved_posts.clear()
	for group:Geo in [g,d,f]:group.cache.clear()

func _surface(key:String,source:String,scale:Vector3,tint:String,rough:float,normal:float,metal:=.0,glow:=.0)->void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.roughness=rough
	mat.metallic=metal
	if glow>0.:
		mat.emission_enabled=true
		mat.emission=Color(tint)
		mat.emission_energy_multiplier=glow
	if source!="":
		mat.albedo_texture=load("res://assets/"+source+"_Diffuse.jpg")
		mat.normal_enabled=true
		mat.normal_texture=load("res://assets/"+source+"_nor_gl.jpg")
		mat.normal_scale=normal
		mat.uv1_scale=scale
		mat.uv1_triplanar=true
		mat.uv1_triplanar_sharpness=4.
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	m[key]=mat

func _palette()->void:
	# Muted marble, worn sandstone, buff foundation courses, soot on brick.
	_surface("marble","surface/white_plaster_02",Vector3.ONE*.81,"ded7c0",.714,.369)
	_surface("stone","surface/concrete_wall_004",Vector3.ONE*.358,"dfdbce",.812,.621)
	var masonry:=ShaderMaterial.new()
	masonry.shader=preload("res://scripts/summer_eaves_stone.gdshader")
	masonry.set_shader_parameter("sandstone",preload("res://assets/surface/concrete_wall_004_Diffuse.jpg"))
	masonry.set_shader_parameter("flecks",preload("res://assets/yard/grey_stone_path_Diffuse.jpg"))
	masonry.set_shader_parameter("relief",preload("res://assets/surface/concrete_wall_004_nor_gl.jpg"))
	m["blocks"]=masonry
	for row in [["pillar","b13c27"],["malachite","235c4b"],["bench","a73929"]]:
		var lacquer:=ShaderMaterial.new()
		lacquer.shader=preload("res://scripts/summer_eaves_lacquer.gdshader")
		lacquer.set_shader_parameter("cedar",preload("res://assets/surface/life_japanese_cedar_planks_Diffuse.jpg"))
		lacquer.set_shader_parameter("patina",preload("res://assets/surface/concrete_wall_004_Diffuse.jpg"))
		lacquer.set_shader_parameter("fibres",preload("res://assets/surface/life_japanese_cedar_planks_nor_gl.jpg"))
		lacquer.set_shader_parameter("seat",row[0]=="bench")
		lacquer.set_shader_parameter("pigment",Color(row[1]))
		m[row[0]]=lacquer
	_surface("flag","surface/pavement_04",Vector3.ONE*.229,"aea79c",.723,.576)
	_surface("slate","farm_slate_floor_03",Vector3.ONE*.274,"e0cab4",.586,.514)
	_surface("moss","yard/grey_stone_path",Vector3(.274,.448,.274),"b5a787",.87,.783)
	_surface("wall","surface/white_plaster_02",Vector3.ONE*.236,"9b3b2c",.83,.476)
	_surface("oak","surface/life_old_wooden_floor_02",Vector3(.214,.245,.316),"a97850",.66,.568)
	_surface("bronze","surface/concrete_wall_004",Vector3.ONE*.832,"75806b",.542,.61,.485)
	_surface("patina","surface/concrete_wall_004",Vector3.ONE*1.141,"608578",.693,.49,.358)
	_surface("gold","surface/white_plaster_02",Vector3.ONE*1.987,"f8c169",.376,.281,.529,.037)
	_surface("inlay","",Vector3.ONE,"d5aa67",.589,.0,.119,.029)
	_surface("paper","",Vector3.ONE,"dfbb84",.581,.0,.0,.181)
	_surface("window","",Vector3.ONE,"352222",.34,.0,.038)
	_surface("soot","",Vector3.ONE,"221f22",.876,.0)
	for item in [["red","bc3a24"],["rouge","a62b1f"],["oxblood","74261f"],["cerulean","29496a"],["indigo","192f46"],["jade","216355"],["peacock","347868"],["pine","163e36"],["nut","553326"]]:
		_surface(item[0],"surface/white_plaster_02",Vector3(.672,.256,.612),item[1],.577,.14,.039,.027)
		m[item[0]].normal_texture=preload("res://assets/surface/life_japanese_cedar_planks_nor_gl.jpg")
		m[item[0]].clearcoat_enabled=true
		m[item[0]].clearcoat=.164
		m[item[0]].clearcoat_roughness=.439
	for key in ["red","rouge","jade","peacock"]:
		m[key].uv1_scale=Vector3(.916,.137,.946)
	for row in [["yellow","e29932",.612],["green","277257",.601],["grey","4a5252",.153],["dark","274d44",.539]]:
		_surface(row[0],"surface/white_plaster_02",Vector3.ONE*1.221,row[1],.928-row[2],.112)
		var clay:=ShaderMaterial.new()
		clay.shader=preload("res://scripts/summer_eaves_tiles.gdshader")
		clay.set_shader_parameter("clay",Color(row[1]))
		clay.set_shader_parameter("patina",preload("res://assets/surface/concrete_wall_004_Diffuse.jpg"))
		clay.set_shader_parameter("smoothness",row[2])
		m["roof_"+row[0]]=clay
	var book:=ShaderMaterial.new()
	book.shader=preload("res://scripts/summer_eaves_paint.gdshader")
	book.set_shader_parameter("panels",Paint.new().atlas())
	book.set_shader_parameter("cedar",preload("res://assets/surface/life_japanese_cedar_planks_Diffuse.jpg"))
	if FileAccess.file_exists(PAINTINGS):
		var page:=Image.new()
		if page.load_png_from_buffer(FileAccess.get_file_as_bytes(PAINTINGS))==OK:
			page.generate_mipmaps()
			book.set_shader_parameter("scenes",ImageTexture.create_from_image(page))
			book.set_shader_parameter("has_paintings",true)
	m["paint"]=book
	var shadow:=ShaderMaterial.new()
	shadow.shader=preload("res://shaders/lake_shadow.gdshader")
	shadow.set_shader_parameter("density",.678)
	m["ao"]=shadow

func _solid(shape:Shape3D,pt:Vector3,basis:Basis)->void:
	var node:=CollisionShape3D.new()
	node.shape=shape
	node.transform=g._cur()*Transform3D(basis,pt)
	body.add_child(node)

func box(pt:Vector3,size:Vector3,yaw:=.0,tilt:=.0)->void:
	var sh:=BoxShape3D.new()
	sh.size=size
	_solid(sh,pt,Basis(UP,yaw)*Basis(X,tilt))

func cylinder(pt:Vector3,r:float,h:float)->void:
	var shape:=CylinderShape3D.new()
	shape.radius=r
	shape.height=h
	_solid(shape,pt+UP*h*.5,Basis.IDENTITY)

func shade(pt:Vector3,w:float,depth:float)->void:
	f.card("ao",pt+UP*.008,X,-Z,w,depth)

func _span(part:Geo,key:String,a:Vector3,b:Vector3,w:float,depth:float)->void:
	var delta:=b-a
	part.box_m(key,Vector3(w,delta.length(),depth),(a+b)*.5,Basis(Quaternion(UP,delta.normalized())))

func text(p:Vector3,line:String,size:float,colour:="ffdc91",yaw:=.0)->Label3D:
	var label:=Label3D.new()
	label.font=host.mats.get_font("serif_bold")
	label.font_size=148
	label.text=line
	label.modulate=Color(colour)
	label.pixel_size=size/148.
	label.outline_modulate=Color("281a13")
	label.outline_size=3
	label.line_spacing=-26
	label.double_sided=false
	label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end=clampf(size*391.,81.,506.)
	label.visibility_range_end_margin=8.
	label.transform=g._cur()*Transform3D(Basis(UP,yaw),p)
	parent.add_child(label)
	return label

func plaque(p:Vector3,title:String,w:float,h:float,vertical:=false)->void:
	begin(p)
	var r:=clampf(minf(h,w)*.071,.054,.155)
	g.box("nut",Vector3(w+r,h+r,.171),Vector3.ZERO)
	g.box("indigo",Vector3(w,h,.102),Z*.099)
	for s:float in BOTH:
		g.box("gold",Vector3(w+r,r,.126),Vector3(0,s*h*.5,.118))
		g.box("gold",Vector3(r,h+r,.126),Vector3(s*w*.5,0,.118))
		d.box("inlay",Vector3(w-2.2*r,.214*r,.066),Vector3(0,s*(h*.5-r*1.27),.143))
		d.box("inlay",Vector3(.214*r,h-2.2*r,.066),Vector3(s*(w*.5-r*1.27),0,.143))
		for t:float in BOTH:
			d.card("paint",Vector3(s*(w*.5-r),t*(h*.5-r),.183),X,UP,r*1.14,r*1.14,Paint.region(14,0))
	var lines:=""
	for i in title.length():
		if i>0 and vertical:lines+="\n"
		lines+=title[i] if vertical else title[title.length()-1-i]
	var size:=minf(w*.688,h/(title.length()*1.197)) if vertical else minf(w*.893/title.length(),h*.721)
	text(Z*.201,lines,size)
	end()

func _base()->Mesh:
	var b:=Geo.new(m)
	var contour:=[[1.52,.0],[1.438,.26],[1.41,.29],[1.297,.438],[1.344,.499],[1.284,.611],[1.11,.774],[1.241,.903],[1.041,.921],[1.047,1.04],[1.045,1.088]]
	for j in 12:
		var r:=(X*sin(j*TAU/12.)+Z*cos(j*TAU/12.))
		var q:=(X*sin((j+1)*TAU/12.)+Z*cos((j+1)*TAU/12.))
		for i in contour.size()-1:
			var a:Array=contour[i]
			var c:Array=contour[i+1]
			var key:="gold" if i==9 else ("oxblood" if i==8 else ("marble" if i%2 else "stone"))
			b.quad(key,r*a[0]+UP*a[1],r*c[0]+UP*c[1],q*c[0]+UP*c[1],q*a[0]+UP*a[1])
	return b.to_mesh()

func post(p:Vector3,h:float,r:float,key:="red",collision:=true)->void:
	var coat:="pillar" if key in ["red","rouge"] else ("malachite" if key=="jade" else key)
	g.cyl(coat,r*.882,r,h-r*.801,p+UP*r*.801,26 if r>.201 else 18)
	g.cyl("stone",r*1.152,r*1.43,r*.813,p,12)
	repeat("DrumBase",Transform3D(Basis.from_scale(Vector3.ONE*r),p),_base,163.)
	d.cyl("gold",r*.935,r*.941,r*.13,p+UP*(h-r*1.036),14)
	d.cyl("jade",r*.974,r*.943,r*.718,p+UP*(h-r*.924),14)
	if collision:cylinder(p,r*1.093,h)
	shade(p,r*3.,r*3.)

func beam(p:Vector3,w:float,h:float,index:int,depth:=.232)->void:
	g.box("peacock" if index%2 else "cerulean",Vector3(w,h,depth),p)
	for s:float in BOTH:
		d.card("paint",p+Z*s*(depth*.5+.011),X*s,UP,w*.499,h*.471,Paint.region(index))
		d.box("inlay",Vector3(w,h*.059,depth+.03),p+UP*h*.499*s)
	g.box("oxblood",Vector3(w,h*.119,depth+.045),p-UP*h*.597)
	d.box("jade",Vector3(w,h*.14,depth+.058),p+UP*h*.606)

# A bracket set consists of a bearing block, alternating transverse arms,
# bracket blocks, a cantilever and the supporting member at the rafter foot.
func _brackets()->Mesh:
	var b:=Geo.new(m)
	b.box("indigo",Vector3(.364,.113,.37),UP*.053)
	b.box("jade",Vector3(.442,.161,.433),UP*.167)
	b.box("inlay",Vector3(.45,.025,.438),UP*.103)
	for level in 3:
		var y:=.268+level*.212
		var z:=.139+level*.233
		var w:=.276+.132*level
		var skin:="peacock" if level%2 else "cerulean"
		b.box(skin,Vector3(w*2.,.137,.208),Vector3(0,y,z))
		b.box("inlay",Vector3(w*2.,.025,.223),Vector3(0,y-.035,z))
		for s:float in BOTH:
			b.box(skin,Vector3(.205,.117,.209),Vector3((w+.048)*s,y+.051,z),0.,0.,.469*s)
			b.box("red",Vector3(.175,.086,.192),Vector3(w*s,y+.133,z))
			b.box("jade",Vector3(.222,.071,.228),Vector3(w*s,y+.191,z))
			b.card("paint",Vector3(w*s,y+.137,z+.122),X,UP,.077,.059,Paint.region(14,level))
		b.box("peacock",Vector3(.169,.13,z+.528),Vector3(0,y+.081,z*.5+.076))
		b.box("indigo",Vector3(.101,.031,z+.561),Vector3(0,y+.093,z*.5+.076))
		b.box("red",Vector3(.183,.143,.07),Vector3(0,y+.074,z+.342))
		b.card("paint",Vector3(0,y+.074,z+.384),X,UP,.074,.062,Paint.region(14,level))
	b.box("cerulean",Vector3(.864,.155,.183),Vector3(0,.973,.789))
	b.box("inlay",Vector3(.861,.026,.198),Vector3(0,.929,.789))
	b.box("jade",Vector3(.316,.124,.42),Vector3(0,.964,.681))
	# Descending lever. A reversed bevel beneath the projecting tip catches light.
	b.box("rouge",Vector3(.169,.126,1.314),Vector3(0,.674,.455),.0,.396)
	b.box("gold",Vector3(.139,.032,.219),Vector3(0,.455,1.031),.0,.396)
	b.box("indigo",Vector3(.193,.128,.162),Vector3(0,.413,1.065),.0,.396)
	return b.to_mesh()

func dougong(p:Vector3,k:=1.)->void:
	repeat("PaintedDougong",Transform3D(Basis.from_scale(Vector3.ONE*k),p),_brackets,238.)

func _wing()->Mesh:
	var b:=Geo.new(m)
	# A long ogee with a smaller returning cusp at the end. The paint is
	# clipped by the carved outline instead of hanging beyond it.
	var profile:=[Vector2(.023,-.599),Vector2(.138,-.562),Vector2(.218,-.484),Vector2(.246,-.385),Vector2(.329,-.333),Vector2(.46,-.312),Vector2(.584,-.266),Vector2(.662,-.211),Vector2(.746,-.148),Vector2(.876,-.141),Vector2(.957,-.177),Vector2(1.036,-.109),Vector2(1.064,-.019)]
	for j in profile.size()-1:
		var u:Vector2=profile[j]
		var v:Vector2=profile[j+1]
		var from:=Vector3(u.x,u.y,0.)
		var to:=Vector3(v.x,v.y,0.)
		for s:float in BOTH:
			var a:=Z*s*.067
			b.quad("jade",from+a,to+a,X*to.x+a,X*from.x+a)
			b.quad("inlay",from+a*1.024,to+a*1.024,to+a*1.024+UP*.021,from+a*1.024+UP*.021)
		b.quad("pine",from-Z*.067,from+Z*.067,to+Z*.067,to-Z*.067)
	for s:float in BOTH:
		b.card("paint",Vector3(.304,-.151,s*.069),X*s,UP,.153,.118,Paint.region(14,1))
		b.card("paint",Vector3(.57,-.112,s*.069),X*s,UP,.104,.094,Paint.region(14,0))
		b.card("paint",Vector3(.811,-.064,s*.069),X*s,UP,.138,.054,Paint.region(13))
	b.box("peacock",Vector3(.128,.608,.197),Vector3(.066,-.303,.0))
	b.box("inlay",Vector3(.158,.038,.219),Vector3(.066,-.537,.0))
	b.box("oxblood",Vector3(.183,.067,.237),Vector3(.066,-.611,.0))
	return b.to_mesh()

func queti(p:Vector3,side:float,k:=1.)->void:
	var basis:=Basis(UP,PI if side<0. else .0)*Basis.from_scale(Vector3.ONE*k)
	repeat("PiercedSparrowBrace",Transform3D(basis,p),_wing,121.)

func _rail_post()->Mesh:
	var b:=Geo.new(m)
	b.box("stone",Vector3(.286,.151,.286),UP*.075)
	b.box("marble",Vector3(.209,.923,.209),UP*.601)
	b.box("stone",Vector3(.238,.088,.238),UP*.938)
	b.cyl("marble",.162,.119,.104,UP*1.009,8)
	b.cyl("stone",.12,.17,.116,UP*1.104,8)
	for j in 6:
		var a:=j*TAU/6.
		var v:=X*sin(a)+Z*cos(a)
		b.cyl_between("marble",UP*1.12+v*.138,UP*1.214+v*.081,.033,5)
	b.blob("marble",UP*1.239,Vector3(.103,.134,.103),7,3)
	return b.to_mesh()

func _carved_post()->Mesh:
	# Eight folded petals rise from a neck into the lotus bud. The depth
	# changes between meridians so the flutes catch light in silhouette.
	var b:=Geo.new(m)
	b.box("stone",Vector3(.286,.151,.286),UP*.075)
	b.box("marble",Vector3(.241,.056,.241),UP*.164)
	b.box("stone",Vector3(.238,.088,.238),UP*.938)
	b.box("marble",Vector3(.279,.046,.279),UP*.997)
	for j in 4:
		var a:=j*PI*.5
		b.card("stone_art",Z.rotated(UP,a)*.106+UP*.536,UP,X.rotated(UP,-PI+a),.327,.084,Paint.region(12))
	var rings:=[[1.017,.147,.006],[1.048,.123,.007],[1.078,.095,.009],[1.111,.129,.018],
		[1.149,.154,.026],[1.202,.15,.022],[1.25,.131,.017],[1.305,.083,.012],[1.344,.036,.004]]
	var prev:=PackedVector3Array()
	for ring in rings:
		var row:=PackedVector3Array()
		for i in 16:
			var radius:float=ring[1]-(ring[2] if i%2 else .0)
			row.append(Z.rotated(UP,i*TAU/16.)*radius+UP*ring[0])
		if not prev.is_empty():
			for i in 16:
				var k:=(i+1)%16
				b.quad("lotus",prev[i],row[i],row[k],prev[k])
		prev=row
	for i in 16:
		b.tri("lotus",prev[i],UP*1.368,prev[(i+1)%16])
	var bloom:SurfaceTool=b._tool("lotus|raw")
	bloom.generate_normals()
	bloom.index()
	return b.to_mesh()

func rail(a:Vector3,b:Vector3,stride:=1.791,scale:=1.,collision:=true)->void:
	var ornate:=m.has("stone_art")
	var v:=b-a
	var run:=Vector2(v.x,v.z).length()
	var axis:=Vector3(v.x,0,v.z)/run
	var yaw:=atan2(-axis.z,axis.x)
	var count:=maxi(1,roundi(run/stride))
	var t:=v/float(count)
	var length:=t.length()
	var basis:=Basis(UP,yaw)*Basis(Z,atan2(v.y,run))
	var rise:=UP*scale
	g.box_m("marble",Vector3(v.length(),.126*scale,.219*scale),(a+b)*.5+rise*.909,basis)
	g.box_m("stone",Vector3(v.length(),.169*scale,.241*scale),(a+b)*.5+rise*.093,basis)
	d.box_m("stone",Vector3(v.length(),.067*scale,.172*scale),(a+b)*.5+rise*.682,basis)
	if collision:
		var sh:=BoxShape3D.new()
		sh.size=Vector3(v.length()+.111,1.05*scale,.188*scale)
		_solid(sh,(a+b)*.5+rise*.539,basis)
	for i in count+1:
		var start:=a+t*i
		# Adjacent runs terminate on one post. Duplicating it leaves two sets
		# of coplanar reliefs, especially noticeable along the octagon.
		var point:=(g._cur()*start).snapped(Vector3.ONE*.001)
		if not ornate or not carved_posts.has(point):
			var post:=Transform3D(Basis(UP,yaw)*Basis.from_scale(Vector3.ONE*scale),start)
			if ornate:
				carved_posts[point]=true
				repeat("CliffStoneLotuses",post,_carved_post,187.)
			else:repeat("LotusPosts",post,_rail_post,187.)
			g.box("marble",Vector3(.208,1.066,.208)*scale,start+rise*.533,yaw)
		if i==count:continue
		var p:=start+t*.5
		g.box_m("stone",Vector3(length,.492*scale,.122*scale),p+rise*.409,basis)
		for s:float in BOTH:
			if ornate:
				var motif:=12 if v.y!=.0 or i%3 else 10
				d.card("stone_art",p+rise*.407+basis.z*s*.066*scale,basis.x*s,basis.y,length*.425,.192*scale,Paint.region(motif))
				d.box_m("marble",Vector3(length-.121*scale,.041*scale,.147*scale),p+rise*.407+basis.y*s*.206*scale,basis)
			else:d.card("paint",p+rise*.416+basis.z*s*.079*scale,basis.x*s,basis.y,length*.425,.202*scale,Paint.region(12))
		for n:float in [-.286,.286]:
			d.box("marble",Vector3(.093,.228,.124)*scale,p+rise*.784+t*n,yaw)

func stairs(a:Vector3,b:Vector3,width:float,count:int,guard:=true,base:=.0,open_string:=false)->void:
	# Entry and exit are *top* surfaces. The physics ramp follows the centres
	# of nosings, with overlapping lips at both ends for a moving capsule.
	var v:=b-a
	var flat:=Vector2(v.x,v.z).length()
	var yaw:=atan2(v.x,v.z)
	var pitch:=-atan2(v.y,flat)
	var up:=Basis(UP,yaw)*Basis(X,pitch)*UP
	box((a+b)*.5-up*.101,Vector3(width,.202,v.length()+.111),yaw,pitch)
	var right:=(Basis(UP,yaw)*X)*width*.5
	var h:=v.y/count
	var run:=flat/count
	var rise:=absf(h)
	for i in count:
		var p:=a+v*((i+.5)/count)+UP*(rise*.5)
		var tall:float=maxf(.138,minf(p.y-base,rise+.316) if open_string else p.y-base)
		g.box("stone",Vector3(width,tall,run+.017),p-UP*tall*.5,yaw)
		d.box("marble",Vector3(width+.013,.081,run+.036),p-UP*.037,yaw)
		if i%5==0:
			for j in 3:
				var point:=p+right*((j-1.)*.567)
				f.box("stone",Vector3(.013,.009,run+.029),point+UP*.006,yaw)
	for s:float in BOTH:
		var start:=a+right*s
		var stop:=b+right*s
		g.box("marble",Vector3(.329,.213,v.length()+.1),(start+stop)*.5+UP*.041,yaw,pitch)
		if guard:rail(start+UP*.129,stop+UP*.129,1.943,.894)

# U follows the fascia; V climbs from the eave towards the ridge. A tile
# row stays on its vertical axis instead of fanning out from the crown.
func _eave_point(hw:float,tip:float,depth:float,run:float,h:float,rise:float,lift:float,u:float,v:float)->Vector3:
	var wing:=lift*pow(absf(u),4.379)*pow(1.-v,2.569)
	return Vector3(u*lerpf(hw,tip,v),h+rise*v*(.319+.681*v)+wing,depth-v*run)

func _barrel(tile:String)->Mesh:
	# One exposed half barrel and its decorated end; omit all the unseen
	# interior caps. The shader carries the same rib on up to the ridge.
	var b:=Geo.new(m)
	var dark:="dark" if tile=="green" else "nut"
	for i in 10:
		var a:=i*TAU/10.
		var t:=(i+1)*TAU/10.
		var r:=X*cos(a)+UP*sin(a)
		var s:=X*cos(t)+UP*sin(t)
		var left:=r*.079
		var right:=s*.079
		if i<5:b.quad(tile,left-Z*.536,left+Z*.112,right+Z*.112,right-Z*.536)
		b.quad(tile,left+Z*.111,r*.066+Z*.143,s*.066+Z*.143,right+Z*.111)
		b.tri(dark,Z*.142,r*.066+Z*.142,s*.066+Z*.142)
	b.card("paint",Z*.147,X,UP,.045,.045,Paint.region(14,1))
	b.tri(tile,Vector3(.024,-.022,.076),Vector3(.193,-.022,.076),Vector3(.109,-.136,.098))
	b.tri(dark,Vector3(.055,-.041,.085),Vector3(.163,-.041,.085),Vector3(.109,-.108,.103))
	b.box("jade" if tile=="grey" else "red",Vector3(.084,.088,.516),Vector3(0,-.208,-.238))
	b.card("paint",Vector3(0,-.206,.025),X,UP,.038,.038,Paint.region(14,2))
	return b.to_mesh()

func _beast(tile:String)->Mesh:
	# Concave belly, tucked legs, open beak and curling tail; attached to
	# the ridge by the small saddle, not floating on the roof tiles.
	var b:=Geo.new(m)
	b.box(tile,Vector3(.143,.117,.321),UP*.049)
	b.blob(tile,Vector3(0,.143,-.043),Vector3(.097,.099,.161),8,5)
	b.cyl_between(tile,Vector3(0,.117,.054),Vector3(0,.271,.122),.071,8)
	b.blob(tile,Vector3(0,.268,.159),Vector3(.079,.087,.097),8,4)
	b.cyl_between(tile,Vector3(0,.257,.194),Vector3(0,.239,.311),.043,6)
	b.cyl_between(tile,Vector3(0,.132,-.152),Vector3(0,.278,-.249),.035,6)
	b.cyl_between(tile,Vector3(0,.278,-.249),Vector3(0,.308,-.197),.027,6)
	for s:float in BOTH:
		b.cyl_between(tile,Vector3(.055*s,.306,.149),Vector3(.073*s,.377,.083),.028,5)
		b.sphere("inlay",.016,Vector3(.074*s,.293,.181),1.,6,3)
		b.cyl_between(tile,Vector3(.063*s,.124,-.088),Vector3(.066*s,.067,.022),.049,6)
	return b.to_mesh()

func _bell()->Mesh:
	var b:=Geo.new(m)
	b.cyl("nut",.014,.014,.353,-UP*.353,6)
	b.cyl("bronze",.072,.119,.216,-UP*.536,12)
	b.cyl("patina",.129,.154,.063,-UP*.592,12)
	b.torus("gold",.132,.017,-UP*.556,Basis.IDENTITY,12,5)
	b.cyl("nut",.011,.009,.181,-UP*.724,6)
	b.blob("patina",-UP*.776,Vector3(.081,.143,.026),8,5)
	b.cyl("bronze",.023,.007,.122,-UP*.994,6)
	return b.to_mesh()

func _crest_side(hw:float,tip:float,depth:float,run:float,h:float,rise:float,lift:float,edge:String,k:float)->void:
	var tip_pos:=_eave_point(hw,tip,depth,run,h,rise,lift,1.,0.)
	var direction:=Vector3(hw-tip,0,run).normalized()
	var rot:=Basis(UP,atan2(direction.x,direction.z))
	var prev:=tip_pos
	for j in 10:
		var v:=(j+1.)*.1
		var p:=_eave_point(hw,tip,depth,run,h,rise,lift,1.,v)
		g.cyl_between(edge,prev+UP*.061*k,p+UP*.061*k,.142*k,8)
		g.cyl_between("oxblood",prev-UP*.217*k,p-UP*.217*k,.132*k,8)
		d.cyl_between(edge,prev+UP*.198*k,p+UP*.198*k,.071*k,8)
		prev=p
	var fin:=tip_pos+direction*.197*k+UP*.182*k
	g.cyl_between(edge,tip_pos,fin,.129*k,8)
	g.cyl_between(edge,fin,fin+UP*.199*k,.064*k,7)
	repeat("CornerBell",Transform3D(rot*Basis.from_scale(Vector3.ONE*.827*k),tip_pos-UP*.265*k),_bell,112.)
	var count:=clampi(int(Vector2(hw-tip,run).length()/(.521*k)),1,3 if k<.81 else 5)
	for j in count:
		var p:=_eave_point(hw,tip,depth,run,h,rise,lift,1.,(.361+j*.477)*k/Vector2(hw-tip,run).length())
		var size:=k*(1.271 if j==0 else .773)
		repeat("RidgeBeast"+edge,Transform3D(rot*Basis.from_scale(Vector3.ONE*size),p+UP*.237*k),_beast.bind(edge),193.)

func _roof_tri(st:SurfaceTool,xf:Transform3D,a:Vector3,b:Vector3,c:Vector3,hw:float,z:float,pitch:float)->void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<.00000001:return
	st.set_normal(xf.basis*normal.normalized())
	for p:Vector3 in [a,b,c]:
		st.set_uv(Vector2((p.x+hw)/pitch-.5,(z-p.z)/.336))
		st.add_vertex(xf*p)

func roof_face(hw:float,tip:float,depth:float,run:float,h:float,rise:float,lift:float,tile:String,edge:String,hip_corner:=true,k:=1.)->void:
	var rows:=maxi(1,roundi(hw*2./(.224*k)))
	var pitch:=2.*hw/rows
	var strips:=clampi(ceili(hw*1.624),4,36) if lift>.01 else 1
	var segments:=clampi(ceili(run*1.448),4,12)
	var xf:=g._cur()
	for i in strips:
		var u:=2.*i/strips-1.
		var v:=2.*(i+1)/strips-1.
		var a:=_eave_point(hw,tip,depth,run,h,rise,lift,u,.0)
		var e:=_eave_point(hw,tip,depth,run,h,rise,lift,v,.0)
		var off:=UP*.176*k
		g.quad("rouge",a,e,e-off,a-off)
		g.cyl_between(edge,a,e,.057*k,8)
		d.cyl_between("jade",a-off,e-off,.035*k,7)
		d.cyl_between("inlay",a-off*.77,e-off*.77,.018*k,6)
		for j in segments:
			var t:=(j+1.)/segments
			var b:=_eave_point(hw,tip,depth,run,h,rise,lift,u,t)
			var c:=_eave_point(hw,tip,depth,run,h,rise,lift,v,t)
			var surface:=edge if j==0 and edge!=tile else tile
			var st:=g._tool("roof_"+surface+"|raw")
			_roof_tri(st,xf,a,b,c,hw,depth,pitch)
			_roof_tri(st,xf,a,c,e,hw,depth,pitch)
			g.tri("rouge",a-off,e-off,c-off)
			if c.distance_squared_to(b)>.00001:g.tri("rouge",a-off,c-off,b-off)
			a=b
			e=c
	for j in rows:
		var u:=2.*(j+.5)/rows-1.
		var a:=_eave_point(hw,tip,depth,run,h,rise,lift,u,.0)
		var stop:=minf(1.,(hw-absf(a.x))/maxf(.0001,hw-tip))
		var t:=minf(stop,.264*k/run)
		var b:=_eave_point(hw,tip,depth,run,h,rise,lift,a.x/maxf(.001,lerpf(hw,tip,t)),t)
		var delta:=a-b
		var rot:=Basis(X,-atan2(delta.y,delta.z))
		var scale:=Vector3(pitch/.221,k,minf(k,delta.length()/.259))
		repeat("Drip"+edge,Transform3D(rot*Basis.from_scale(scale),a),_barrel.bind(edge),106.)
		# Raised glazed rolls have a real silhouette even from across the
		# lake. The two flanks are clipped to their hip, with the transverse
		# lap marks and fine curvature carried by the surface shader.
		if tile=="yellow" and stop>.061:
			var prior:=a
			var bands:=maxi(1,ceili(stop*run*.925))
			var lift_vec:=UP*.075*k
			var side:=X*pitch*.273
			for row in bands:
				var v:=stop*(row+1.)/bands
				var current:=_eave_point(hw,tip,depth,run,h,rise,lift,a.x/maxf(.001,lerpf(hw,tip,v)),v)
				var coat:=edge if row==0 and edge!=tile else tile
				d.quad(coat,prior-side,current-side,current+lift_vec,prior+lift_vec)
				d.quad(coat,prior+lift_vec,current+lift_vec,current+side,prior+side)
				prior=current
		if j%2==0:
			var len:=minf(stop,1.981*k/run)
			var r:=_eave_point(hw,tip,depth,run,h,rise,lift,a.x/maxf(.001,lerpf(hw,tip,len)),len)
			d.cyl_between("rouge",a-UP*.247*k-Z*.137*k,r-UP*.244*k,.069*k,7)
	if hip_corner:_crest_side(hw,tip,depth,run,h,rise,lift,edge,k)

func _chiwen(p:Vector3,side:float,k:float,key:String)->void:
	begin(p,PI*.5*side)
	var back:=UP*.234*k
	var previous:=back
	var radius:=.457*k
	for i in 12:
		var a:=i*.209-.751
		var next:=previous+Vector3(.0,.161*cos(a),-.132*sin(a))*k
		var r:=radius*.874
		var last:=(previous+next)*.5
		g.blob(key,last,Vector3(r*.732,r,r*1.243),10,6)
		var unit:=Vector3(0,sin(a),cos(a))
		d.cyl_between(key,last+unit*r*.789,last+unit*r*1.622+UP*k*.091,.043*k,7)
		for s:float in BOTH:d.cyl_between("inlay",previous+s*X*r*.726,next+s*X*r*.726,.022*k,6)
		previous=next
		radius=r
	g.blob(key,Vector3(0,.351,-.289)*k,Vector3(.374,.356,.571)*k,12,6)
	g.blob(key,Vector3(0,.126,-.513)*k,Vector3(.339,.144,.511)*k,10,5)
	for s:float in BOTH:
		d.blob("dark",Vector3(.329*s,.473,-.412)*k,Vector3(.061,.128,.137)*k)
		d.blob("gold",Vector3(.378*s,.479,-.431)*k,Vector3(.024,.058,.059)*k)
		d.cyl_between(key,Vector3(.141*s,.539,-.119)*k,Vector3(.195*s,.971,-.383)*k,.058*k,7)
	end()

func hip(center:Vector3,w:float,depth:float,rise:float,glaze:="yellow",cut:=.0)->void:
	# Lower skirts run to the room wall. On the top roof, the quarter hips
	# finish below a gable, leaving a painted triangular bargeboard.
	var run:=minf(cut,minf(w,depth)-.036) if cut>0. else minf(w,depth)*.431
	var lower:=rise if cut>0. else rise*.267
	var k:=clampf(minf(w,depth)*.246,.656,1.175)
	var lift:=minf(run*.216,1.01*k)
	for side in 4:
		begin(center,side*PI*.5)
		var width:=w if side%2==0 else depth
		var reach:=depth if side%2==0 else w
		roof_face(width,width-run,reach,run,.0,lower,lift,glaze,glaze,true,k)
		end()
	if cut>0.:return
	var eave:=depth-run
	var half:=w-run+.352*k
	var high:=rise-lower
	for s:float in BOTH:
		begin(center+UP*lower,.0 if s>0. else PI)
		roof_face(half,half,eave,eave,.0,high,0.,glaze,glaze,false,k)
		end()
		begin(center+X*s*(half-.165*k)+UP*lower,s*PI*.5)
		for i in 14:
			var a:=(i-7.)/7.
			var c:=(i-6.)/7.
			var u:=1.-absf(a)
			var v:=1.-absf(c)
			var p:=X*(a*eave)
			var q:=X*(c*eave)
			g.quad("nut",p-UP*.211,p+UP*high*u*(.319+.681*u),q+UP*high*v*(.319+.681*v),q-UP*.211)
		for j in 9:
			var x:=(j-4.)*.207*eave
			var t:=1.-absf(x/eave)
			var y:=high*t*(.319+.681*t)
			d.box("rouge",Vector3(.144*k,y,.117*k),Vector3(x,y*.5-.19,.095*k))
		beam(Vector3(0,.097*k,.136*k),eave*1.831,.322*k,10,.116*k)
		for t:float in BOTH:
			var prev:=Vector3(eave*t,.0,.185*k)
			for i in 7:
				var q:=(i+1.)/7.
				var p:=Vector3(eave*t*(1.-q),high*q*(.319+.681*q),.185*k)
				g.cyl_between(glaze,prev,p,.126*k,8)
				d.cyl_between("inlay",prev-UP*.134*k,p-UP*.134*k,.037*k,7)
				prev=p
		end()
	var top:=center+UP*rise
	g.box(glaze,Vector3(half*2.+.135*k,.476*k,.421*k),top+UP*.121*k)
	g.cyl_between(glaze,top-X*half+UP*.39*k,top+X*half+UP*.39*k,.163*k,11)
	for s:float in BOTH:
		d.cyl_between("inlay",top-X*half+UP*.22*k+Z*s*.221*k,top+X*half+UP*.22*k+Z*s*.221*k,.032*k,6)
		_chiwen(top+X*s*(half-.084*k),s,k,glaze)

func octagon(center:Vector3,r:float,inner:float,rise:float,glaze:="yellow",edge:="green",k:=1.)->void:
	for i in 8:
		begin(center,i*PI*.25)
		roof_face(r*OCT,inner*OCT,r,r-inner,.0,rise,minf((r-inner)*.298,.887*k),glaze,edge,true,k)
		if inner>.01:g.box("dark",Vector3(2.*OCT*inner+.08,.137*k,.256*k),Vector3(0,rise,inner))
		end()

func finial(base:Vector3,k:=1.,metal:="gold")->void:
	var profile:=[[.0,.58],[.121,.689],[.297,.624],[.403,.489],[.62,.732],[.799,.72],[1.143,.464],[1.276,.368],[1.333,.636],[1.499,.612],[1.595,.437],[1.788,.326],[2.009,.218],[2.162,.264],[2.281,.188],[2.459,.067],[2.648,.018]]
	for j in profile.size()-1:
		var a:Array=profile[j]
		var b:Array=profile[j+1]
		g.cyl(metal,b[1]*k,a[1]*k,(b[0]-a[0])*k,base+UP*a[0]*k,22)
	for i in 14:
		var v:=(X*sin(i*TAU/14.)+Z*cos(i*TAU/14.))*k
		d.cyl_between(metal,base+v*.683+UP*.642*k,base+v*.491+UP*1.143*k,.064*k,6)
	d.torus(metal,.716*k,.049*k,base+UP*.79*k,Basis.IDENTITY,24,6)
	g.blob(metal,base+UP*2.511*k,Vector3(.149,.169,.149)*k)
