extends RefCounted
## A young pak choi is a rosette of folded blades with broad pale petioles.
## The garden and kitchen share the same leaf mesh and vein coordinates.
const LEAF=preload("res://shaders/wok_greens.gdshader")
const EARTH=preload("res://shaders/wok_earth.gdshader")
const UP:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const COLS:=64
const ROWS:=39
static var _forms:Dictionary={}
var _profiles:Dictionary={}
var _dirt:ShaderMaterial
var _weather:=-1

class Surface:
	var p:=PackedVector3Array()
	var n:=PackedVector3Array()
	var tint:=PackedColorArray()
	var uv:=PackedVector2Array()
	var traits:=PackedVector2Array()
	var triangles:=PackedInt32Array()
	var outer:=PackedInt32Array()
	func v(pos:Vector3,color:Color,u:Vector2,extra:=Vector2.ZERO)->void:
		p.append(pos)
		n.append(Vector3.ZERO)
		tint.append(color)
		uv.append(u)
		traits.append(extra)
	func tri(a:int,b:int,c:int)->void:
		var dir:=(p[c]-p[a]).cross(p[b]-p[a])
		n[a]+=dir
		n[b]+=dir
		n[c]+=dir
		triangles.append(a)
		triangles.append(b)
		triangles.append(c)
	func face(a:int,b:int,c:int,d:int)->void:
		tri(a,b,c)
		tri(c,d,a)
	func simple(a:int,b:int,c:int,d:int)->void:
		outer.append(a)
		outer.append(b)
		outer.append(c)
		outer.append(c)
		outer.append(d)
		outer.append(a)
	func finish()->ArrayMesh:
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		for j in n.size():
			n[j]=n[j].normalized() if n[j].length_squared()>1.e-17 else Vector3.UP
		data[Mesh.ARRAY_VERTEX]=p
		data[Mesh.ARRAY_NORMAL]=n
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_TEX_UV2]=traits
		data[Mesh.ARRAY_COLOR]=tint
		data[Mesh.ARRAY_INDEX]=triangles
		var mesh:=ArrayMesh.new()
		var lods:={}
		if not outer.is_empty():lods[.0091]=outer
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
		return mesh

static func leaves(variant:int)->ArrayMesh:
	if _forms.has(variant):return _forms[variant]
	var b:=Surface.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=172845+variant*27
	var count:=rng.randi_range(11,14) if variant<4 else 5
	for i in count:
		var outer:=1.-float(i)/(count-1)
		var angle:=i*2.39996+rng.randf_range(-.18,.173)
		var d:=Vector3(cos(angle),0.,sin(angle))
		var side:=d.cross(UP)
		var seed:=rng.randf()
		var reach:=rng.randf_range(.885,1.081)*(.021+.153*pow(outer,1.72))
		var rise:=rng.randf_range(.896,1.097)*(.165+.081*sin(outer*PI)-.026*outer)
		var breadth:=rng.randf_range(.878,1.125)*(.03+.027*outer+.011*sin(outer*PI))
		if variant>=4:
			# A trimmed stem with its young leaves still attached.
			reach*=.358
			rise*=.863
			breadth*=.721
		var base:=d*(.007+.014*outer)-UP*.011
		var seedling:=Color("a8bc55").lerp(Color("638c36"),smoothstep(.0,.612,outer))
		var green:=seedling.lerp(Color("2e5927"),clampf(outer*.514+.391*seed,0.,1.))
		var twist:=rng.randf_range(-.28,.349)
		var k:=b.p.size()
		const SEG:=16
		const W:=9
		for j in SEG+1:
			var t:=float(j)/SEG
			var u:=clampf((t-.163)/.837,0.,1.)
			var blade:=pow(maxf(.0,sin(PI*pow(u,1.32))),.579)
			var shoulder:=.973+.077*cos(14.*t+seed*TAU)
			var width:=.00086+(.011+.006*outer)*(1.-t)+breadth*blade*shoulder
			var axis:=d.rotated(UP,twist*t)
			side=axis.cross(UP)
			var curl:=outer*.465
			var horizontal:=reach*(.3*t+.7*t*t)
			var height:=rise*(t+curl*t*(1.-t))
			var center:=base+axis*horizontal+UP*height
			var tangent:=axis*reach*(.30+1.4*t)+UP*rise*(1.+curl-2.*curl*t)
			var normal:=side.cross(tangent).normalized()
			for l in W:
				var x:=(l-4)*.25
				var edge:=absf(x)
				var wrinkle:=sin(seed*23.+t*27.+x*1.31)+.42*sin(t*42.+x*5.99)
				var crimp:=sin(32.*(t-.164*edge-.071*x*x)+seed*TAU)
				var fold:=width*x*x*(.292+twist*x+.142*wrinkle)
				fold+=(.00176*crimp+.0011*sin(seed*7.+t*27.+x*5.69))*blade
				fold+=.0024*(1.-smoothstep(.0,.31,edge))
				var margin:=width*x*(1.+edge*.055*wrinkle)
				var at:=center+side*margin+normal*fold
				var color:=green.lightened(.064*edge)
				b.v(at,color,Vector2(x,t),Vector2(outer,seed))
				var v:=k+j*W+l
				if j>0 and l>0:b.face(v-W-1,v-1,v,v-W)
				if j%2==0 and l%2==0 and j>0 and l>0:b.simple(v-2*W-2,v-2,v,v-2*W)
		# Rounded underside of the fleshy white stem, tapering into the blade.
		var first:=b.p.size()
		for j in 8:
			var root:=k+j*W
			var t:=j/7.
			var mid:=b.p[root+4]
			var normal:=((b.p[root+W+4]-mid).cross(b.p[root+8]-b.p[root])).normalized()
			var stalk:=Color(.82,.871,.544,0.)
			for l in 5:
				var x:=(l-2)*.5
				var pos:=mid.lerp(b.p[root+(0 if l<2 else 8)],absf(x)*(1.-t*.85))
				pos+=normal*(1.-x*x)*(.013-.012*t)
				b.v(pos,stalk,Vector2(x,t*.44),Vector2(outer,seed))
				var v:=first+j*5+l
				if j>0 and l>0:b.face(v-6,v-5,v,v-1)
		if variant>=4:
			# Cap the cut leaf bases with pale pith.
			for l in 4:b.face(first+l,first+l+1,k+2*l+2,k+2*l)
	if variant>=4:
		var index:=b.p.size()
		var pale:=Color(.824,.88,.526,.0)
		b.v(-UP*.0117,pale,Vector2(.0,.0))
		for j in 14:
			var a:=TAU*j/14.
			b.v(Vector3(.022*cos(a),-.011,.022*sin(a)),pale,Vector2(cos(a),.01))
		for j in 14:b.tri(index,index+1+(j+1)%14,index+1+j)
	var mesh:=b.finish()
	_forms[variant]=mesh
	return mesh

static func greens(harvest:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=LEAF
	mat.set_shader_parameter("harvest",harvest)
	return mat

func _soil()->ShaderMaterial:
	if not _dirt:
		_dirt=ShaderMaterial.new()
		_dirt.shader=EARTH
		for row in [["earth","flower_scattered_dirt"],["humus","brown_mud_leaves_01"]]:
			var root:String="res://assets/yard/"+row[1]
			_dirt.set_shader_parameter(row[0],load(root+"_Diffuse.jpg"))
			_dirt.set_shader_parameter(row[0]+"_n",load(root+"_nor_gl.jpg"))
	return _dirt.duplicate() as ShaderMaterial

func _height(x:float,z:float,key:int)->float:
	var v:=z+.015*sin(x*8.23+key)+.006*cos(x*18.1+z*4.768)
	var crest:=.5-.5*cos(v*TAU/.326)
	var soil:=.165+.049*pow(crest,.603)
	soil+=.007*sin(x*17.4+z*2.34+key)+.005*cos(x*30.1-z*42.1)
	return soil+.00257*sin(x*72.41+z*63.09+key*4.67)

func _profile(key:int)->Dictionary:
	if _profiles.has(key):return _profiles[key]
	var rng:=RandomNumberGenerator.new()
	rng.seed=67534+key*93
	var beds:=[[],[],[],[]]
	var roots:=PackedVector2Array()
	for j in 4:
		for i in 6:
			var x:=(i-2.5)*.36+rng.randf_range(-.033,.032)+(.029 if j%2==0 else -.029)
			var z:=(j-1.5)*.326+rng.randf_range(-.025,.027)
			var s:=rng.randf_range(.737,1.064)
			if rng.randf()<.12:s*=.826
			var size:=Vector3(s,s*rng.randf_range(.918,1.107),s)
			var turn:=Basis(UP,rng.randf()*TAU).scaled(size)
			var p:=Vector3(x,_height(x,z,key),z)
			beds[rng.randi_range(0,3)].append(Transform3D(turn,p))
			roots.append(Vector2(x,z))
	var dirt:=Surface.new()
	for j in ROWS+1:
		var z:=lerpf(-.701,.701,float(j)/ROWS)
		for i in COLS+1:
			var x:=lerpf(-1.154,1.154,float(i)/COLS)
			var edge:=j==0 or j==ROWS or i==0 or i==COLS
			var y:=_height(x,z,key)
			if edge:y=.139
			var p:=Vector2(x,z)
			var distance:=1.
			for root in roots:distance=minf(distance,p.distance_squared_to(root))
			var v:=dirt.p.size()
			dirt.v(Vector3(x,y,z),Color.WHITE,Vector2(sqrt(distance),.0))
			if i>0 and j>0:dirt.face(v-COLS-2,v-COLS-1,v,v-1)
	for i in 152:
		var x:=rng.randf_range(-1.097,1.096)
		var z:=rng.randf_range(-.66,.66)
		var p:=Vector3(x,_height(x,z,key)-.004,z)
		var r:=rng.randf_range(.007,.028)
		var color:=Color.WHITE.darkened(rng.randf_range(.08,.79))
		var first:=dirt.p.size()
		dirt.v(p+UP*r*.728,color,Vector2(.161,.0))
		for j in 6:
			var az:=TAU*(j+rng.randf_range(-.196,.193))/6.
			var axis:=Vector3(cos(az),0.,sin(az))*r*rng.randf_range(.767,1.13)
			dirt.v(p+axis+UP*r*rng.randf_range(-.022,.368),color,Vector2(.161,.0))
			dirt.v(p+axis*.783-UP*r*.923,color,Vector2(.161,.0))
		for j in 6:
			var a:=first+1+2*j
			var b:=first+1+(j+1)%6*2
			dirt.tri(first,a,b)
			dirt.face(a,a+1,b+1,b)
	var rows:=[]
	for i in 4:
		if beds[i].is_empty():continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=leaves(i)
		mm.instance_count=beds[i].size()
		for j in beds[i].size():mm.set_instance_transform(j,beds[i][j])
		rows.append(mm)
	var profile:={"soil":dirt.finish(),"plants":rows}
	_profiles[key]=profile
	return profile


func build(editor,parent:Node3D,g:Geo,state:int,preview:bool,fx:Dictionary)->void:
	var key:=int(parent.get_meta("crop_number",0))%5
	var spec:=_profile(key)
	var dirt:=_soil()
	var green:=greens()
	var rain:=1. if editor.h.world.weather==3 else .0
	for mat:ShaderMaterial in [dirt,green]:mat.set_shader_parameter("rain",rain)
	var bed:=MeshInstance3D.new()
	bed.name="Compost"
	bed.mesh=spec.soil
	bed.material_override=dirt
	bed.visibility_range_end=38.
	parent.add_child(bed)
	if state>0:
		for mm:MultiMesh in spec.plants:
			var bunch:=MultiMeshInstance3D.new()
			bunch.name="Rosette"
			bunch.multimesh=mm
			bunch.material_override=green
			bunch.visibility_range_end=26.
			bunch.visibility_range_end_margin=2.7
			bunch.extra_cull_margin=.048
			parent.add_child(bunch)
	fx.soil=dirt
	fx.greens=green
	var mature:=1. if state==2 else (.574 if state==1 else 0.)
	_grow(fx,mature,1. if state==2 else .0)
	var rng:=RandomNumberGenerator.new()
	rng.seed=708573+key
	for s:float in [-1.,1.]:
		for j in 2:
			var at:=.054+j*.104
			g.box("worn",Vector3(2.343,.103,.041),Vector3(0.,at,.716*s),.0,.0,s*rng.randf_range(-.002,.002))
			g.box("worn",Vector3(.048,.103,1.398),Vector3(1.156*s,at,0.),.0,rng.randf_range(-.003,.003))
			for sign_x:float in [-1.,1.]:
				g.sphere("zinc",.0067,Vector3(1.148*sign_x,at,.737*s),1.,8,4)
				g.sphere("zinc",.0062,Vector3(1.181*s,at,.65*sign_x),1.,8,4)
		# Galvanized angle brackets with oxided bolts at the rough oak pegs.
		for side:float in [-1.,1.]:
			var y:=rng.randf_range(.258,.299)
			g.box("elm",Vector3(.086,y,.09),Vector3(1.11*s,y*.5,.648*side))
			g.box("oak",Vector3(.083,.009,.088),Vector3(1.11*s,y,.648*side))
			g.box("hard",Vector3(.154,.075,.01),Vector3(1.108*s,.146,.74*side))
			g.box("hard",Vector3(.01,.075,.146),Vector3(1.185*s,.146,.669*side))
			for a in range(2):
				g.sphere("zinc",.0084,Vector3((1.071+.072*a)*s,.146,.746*side),1.,8,4)
				g.sphere("zinc",.0081,Vector3(1.191*s,.146,(.623+.071*a)*side),1.,8,4)
		var y:=rng.randf_range(.238,.277)
		g.box("worn",Vector3(.083,y,.052),Vector3(.027,y*.5,.67*s))
		for j in 2:g.sphere("zinc",.0069,Vector3(.027,.054+j*.105,.739*s),1.,8,4)
	for i in 32:
		var x:=rng.randf_range(-1.071,1.063)
		var z:=rng.randf_range(-.642,.642)
		var p:=Vector3(x,_height(x,z,key)+.002,z)
		var axis:=Vector3(cos(i*2.41),0.,sin(i*2.41))
		var len:=rng.randf_range(.017,.067)
		g.cyl_between("reed" if i%3 else "oak",p-axis*len*.5,p+axis*len*.5,.0019,4)
	# Two engraved faces stay legible from the path and from the courtyard.
	var center:=Vector3(.923,.484,-.569)
	var yaw:=2.513
	g.push_tr(center,yaw)
	g.box("worn",Vector3(.039,.439,.024),Vector3(0.,-.166,.0))
	g.box("oak",Vector3(.409,.182,.033),Vector3.ZERO)
	for s:float in [-1.,1.]:
		g.box("pine",Vector3(.395,.163,.009),Vector3(.0,.0,.020*s))
		for sign_x:float in [-1.,1.]:
			g.sphere("zinc",.0059,Vector3(.174*sign_x,.029,.026*s),1.,8,4)
		if preview:continue
		var normal:=Basis(UP,yaw)
		var front:=yaw if s>0. else yaw+PI
		var label:Label3D=editor.h.world._label(parent,"小 白 菜",center+normal*Vector3(0.,.023,.0254*s),.058,Color("efd9a9"),"serif_bold",front)
		label.visibility_range_end=14.
		var note:Label3D=editor.h.world._label(parent,["待播种","幼苗","可采收"][state],center+normal*Vector3(0.,-.044,.0254*s),.031,Color("cdb582"),"serif_bold",front)
		note.visibility_range_end=8.7
		if not fx.has("markers"):fx.markers=[]
		fx.markers.append(note)
	g.pop()

func _grow(fx:Dictionary,growth:float,damp:float)->void:
	for mat:ShaderMaterial in [fx.greens,fx.soil]:
		mat.set_shader_parameter("growth",growth)
		mat.set_shader_parameter("wet",damp)

func transition(n:Node3D,fx:Dictionary,state:int)->void:
	if state==0:return
	var roots:=state==1
	for note in fx.markers:note.text="破土" if roots else "生长中"
	fx.growing=true
	var animate:=func(t:float)->void:
		if roots:_grow(fx,.072+.502*smoothstep(.0,1.,t),.0)
		else:_grow(fx,.574+.426*smoothstep(.146,.994,t),smoothstep(.012,.817,t))
	animate.call(.0)
	var tween:=n.create_tween()
	tween.tween_method(animate,.0,1.,.813 if roots else 1.68)
	tween.tween_callback(func():
		fx.growing=false
		for note in fx.markers:note.text="幼苗" if roots else "可采收"
	)

func weather(effects:Array[Dictionary],mode:int)->void:
	if mode==_weather:return
	_weather=mode
	var rain:=1. if mode==3 else .0
	for fx in effects:
		if not fx.has("soil"):continue
		fx.greens.set_shader_parameter("rain",rain)
		fx.soil.set_shader_parameter("rain",rain)


# Brief first-person harvest. The kitchen streams this scan as the player
# approaches the courtyard. Never block on its import just to play the pickup.
func collect(editor,bed:Node3D)->void:
	var room=editor.site.kitchen
	if not room or not room._loaded.has("wicker_basket_01"):return
	var camera:Camera3D=editor.h.player.camera
	var origin:=camera.global_position
	var plot:=bed.global_transform
	var field:=_profile(int(bed.get_meta("crop_number",0))%5)
	var best:=INF
	var centre:=Vector3.ZERO
	var type:=0
	for mm:MultiMesh in field.plants:
		for j in mm.instance_count:
			var root:=plot*mm.get_instance_transform(j).origin
			var aim:=camera.to_local(root)
			var score:=absf(aim.x-.124)+.722*absf(aim.y)+.157*aim.length()
			if score<best:
				best=score
				centre=root
				type=field.plants.find(mm)
	var item:=Node3D.new()
	item.name="FreshHarvest"
	bed.add_child(item)
	var basket:=Node3D.new()
	item.add_child(basket)
	var scan:Node3D=room._loaded.wicker_basket_01.instantiate()
	basket.add_child(scan)
	var material:=greens(true)
	material.set_shader_parameter("wet",.861)
	for i in 3:
		var head:=MeshInstance3D.new()
		head.mesh=leaves(i)
		head.material_override=material
		basket.add_child(head)
		head.position=Vector3(-.104+.051*i,.037,-.058+.054*i)
		head.rotation=Vector3(.347*cos(i),i*1.84,.245*i)
		head.scale=Vector3(.503,.621,.547)
	var cut:=MeshInstance3D.new()
	item.add_child(cut)
	cut.mesh=leaves(type)
	cut.material_override=material
	var wrists:=[]
	for i in 2:
		var hand:Node3D=room.hands[i].duplicate(0)
		var sleeve:Node3D=room.arms[i].duplicate(0)
		item.add_child(hand)
		item.add_child(sleeve)
		wrists.append([hand,sleeve])
	var gesture:=func(t:float)->void:
		if not item.visible:return
		var view:=camera.global_transform
		if view.origin.distance_squared_to(origin)>2.25:
			item.hide()
			return
		var reach:=smoothstep(.0,.267,t)
		var transfer:=smoothstep(.234,.682,t)
		var back:=smoothstep(.745,.986,t)
		var hold:=reach*(1.-back)
		var rot:=Basis(UP,atan2(view.basis.z.x,view.basis.z.z))
		var grip:=view*Vector3(-.166+.062*reach,-.756+.465*hold,-.475-.235*hold)
		var tilted:=rot*Basis(Z,.073*cos(t*4.8))*Basis(X,.138)
		basket.global_transform=Transform3D(tilted,grip)
		var stem:=centre.lerp(basket.global_transform*Vector3(.089,.061,.014),transfer)
		stem+=UP*(.159*sin(PI*transfer))
		var turn:=rot*Basis(Z,-.241*transfer)*Basis(UP,1.089)
		var size:=lerpf(.889,.655,transfer)
		cut.global_transform=Transform3D(turn.scaled(Vector3.ONE*size),stem)
		for side in 2:
			var sign_x:=1. if side==0 else -1.
			var target:=stem+rot*Vector3(.033,.041,.019)
			if side==1:target=basket.global_transform*Vector3(-.159,.086,.056)
			var hand:Node3D=wrists[side][0]
			var arm:Node3D=wrists[side][1]
			var home:=view*Vector3(.26*sign_x,-.417,-.082)
			var alpha:=hold if side==0 else 1.
			var pose:=home.lerp(target,alpha)+UP*.057*sin(PI*alpha)
			hand.global_transform=Transform3D(rot*Basis(UP,.414*sign_x),pose)
			var joint:=hand.global_transform*Vector3(.032*sign_x,.023,.086)
			var elbow:=view*Vector3(.274*sign_x,-.399,.094)
			var axis:=elbow-joint
			var frame:=Basis(Quaternion(UP,axis.normalized()))
			arm.global_transform=Transform3D(frame*Basis.from_scale(Vector3(1.,maxf(.013,axis.length()),1.)),joint)
			hand.visible=alpha>.015
			arm.visible=hand.visible
	gesture.call(.0)
	var tween:=item.create_tween()
	item.set_meta("pickup",tween)
	tween.tween_method(gesture,.0,1.,1.716)
	tween.tween_callback(item.queue_free)
