extends RefCounted
## Walking-grade collisions use the original 479 guide points. The paving
## follows smoothed cross-sections at the same points, so the joints at the
## bends stay aligned. Divided into short batches for distance culling.

const Craft=preload("res://scripts/craft.gd")
const U:=Vector3.UP
const TIMBER:=Color("b89471")
const DARK:=Color("775d43")
const BRONZE:=Color("af864f")
const GOLD:=Color("ffcd78")
const RAIL:=Color("70523a")
const SLAB:=Color("878481")
var rock:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var q:Craft
var points:PackedVector3Array
var v:=PackedVector3Array()
var n:=PackedVector3Array()
var uv:=PackedVector2Array()
var idx:=PackedInt32Array()
var moss:=PackedVector2Array()
var tint:=PackedColorArray()
var cut:=0

func build(host:Node3D)->ShaderMaterial:
	rng.seed=83842
	points=host.points
	q=host.q
	rock.shader=preload("res://shaders/hill_stone.gdshader")
	rock.set_shader_parameter("stone",q.mat("rock").albedo_texture)
	rock.set_shader_parameter("stain",q.mat("slate").albedo_texture)
	rock.set_shader_parameter("green",q.mat("leaf").albedo_texture)
	q.meshes["rockcut"]=_boulder()
	q.meshes["fern"]=_fern()
	q.mat("wild").cull_mode=BaseMaterial3D.CULL_DISABLED
	for j in range(1,points.size()):
		var a:=points[j-1]
		var b:=points[j]
		var delta:=b-a
		var sa:=_side(j-1)
		var sb:=_side(j)
		var w:=3.57+sin(j*.041)*.33
		var k:=maxi(ceili(delta.y/.165),ceili(delta.length()/.82))
		# Original inclined solid. The visible split stones sit 3–6 cm
		# above it, well within the tolerance for the player's capsule.
		q.collider((a+b)*.5-U*.27,Vector3(w,.71,delta.length()),Basis.looking_at(delta,U))
		q.beam(a-U*.726,b-U*.726,w+.042,1.369,Color("8c8569"),"rock",false,146.)
		for i in k:
			var t:=float(i)/k
			var end:=float(i+1)/k
			var start:=a.lerp(b,t)
			var finish:=a.lerp(b,end)
			var width1:=(1.814+sin((j-1+t)*.041)*.159)
			var width2:=(1.814+sin((j-1+end)*.041)*.159)
			var f0:=sa.lerp(sb,t).normalized()*width1
			var f1:=sa.lerp(sb,end).normalized()*width2
			_step(start,finish,f0,f1,j)
			host.rng.randf()
		for side:float in [-1.,1.]:
			var x:=sa*side
			var y:=sb*side
			var edge0:=x*(w*.5-.041)
			var edge1:=y*(w*.5-.041)
			var turnout:bool=(side<0. and j<4) or (side>0. and (j<=8 or absi(j-151)<=3 or absi(j-310)<=3 or absi(j-437)<=2))
			if not turnout:
				var low:bool=y.z<-.11
				var visible:bool=low or absf(y.z)<.19 or (j%99)<27
				if j>=470:visible=false
				if visible:
					_guard(a+edge0,b+edge1,j,y)
				else:
					_wall(a+x*(w*.5+.158),b+y*(w*.5+.158),y,j)
				_verge(host,b,y,w,j)
			if side>0. and j%28==8 and absi(j-310)>12 and absi(j-151)>9 and j<462 and j>9:
				_lamp(b+y*(w*.5+.254),-y)
		if j%63==0 or j==points.size()-1:_finish(host)
	return rock

func _side(i:int)->Vector3:
	return (points[mini(points.size()-1,i+1)]-points[maxi(0,i-1)]).cross(U).normalized()

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,edge:float,shade:float)->void:
	var count:=v.size()
	v.append_array(PackedVector3Array([a,b,c,d]))
	var normal:=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.1:normal=U
	var color:=col.srgb_to_linear()
	for j in 4:
		n.append(normal)
		tint.append(color)
		moss.append(Vector2(absf(edge if j<2 else shade),.0))
	uv.append_array(PackedVector2Array([Vector2.ZERO,Vector2(0,1),Vector2.ONE,Vector2(1,0)]))
	idx.append_array(PackedInt32Array([count,count+1,count+2,count,count+2,count+3]))

func _finish(host:Node3D)->void:
	if v.is_empty():return
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_NORMAL]=n
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=moss
	data[Mesh.ARRAY_COLOR]=tint
	data[Mesh.ARRAY_INDEX]=idx
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var surface:=MeshInstance3D.new()
	surface.mesh=m
	surface.name="黄葛石阶"+str(cut)
	surface.material_override=rock
	surface.visibility_range_end=227.
	surface.visibility_range_end_margin=17.
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(surface)
	v.clear()
	n.clear()
	uv.clear()
	moss.clear()
	tint.clear()
	idx.clear()
	cut+=1

func _step(a:Vector3,b:Vector3,x0:Vector3,x1:Vector3,j:int)->void:
	var center_y:=(a.y+b.y)*.5+.134
	var start:=a
	var end:=b
	start.y=center_y
	end.y=center_y
	var blocks:=2 if rng.randf()>.35 else 3
	var left:=-1.-rng.randf_range(.0,.034)
	for i in blocks:
		var right:=1.+rng.randf_range(.0,.042) if i==blocks-1 else -1.+2.*(i+1)/blocks+rng.randf_range(-.155,.155)
		var raised:=U*rng.randf_range(-.012,.014)
		var shade:=SLAB.lerp(Color("a79370"),rng.randf_range(.0,.58)).lightened(rng.randf_range(-.106,.133))
		var pt0:=start+x0*left+raised
		var pt1:=end+x1*left+raised
		var pt2:=end+x1*right+raised
		var pt3:=start+x0*right+raised
		var down:=U*.289
		_quad(pt0,pt1,pt2,pt3,shade,left,right)
		_quad(pt0-down,pt0,pt3,pt3-down,shade.darkened(.14),left,right)
		if i==0:_quad(pt0,pt0-U*1.106,pt1-U*1.106,pt1,shade.darkened(.24),.96,.94)
		if i==blocks-1:_quad(pt2,pt2-U*1.106,pt3-U*1.106,pt3,shade.darkened(.19),.94,.98)
		left=right
		if j%8==0 or rng.randf()<.15:
			var side:=1. if i>0 else -1.
			var x:=start.lerp(end,rng.randf_range(.25,.76))+x0*side*rng.randf_range(.58,.923)+U*.032
			var leaf:=Color("b67b36") if rng.randf()<.51 else Color("8d9943")
			var basis:=Basis(U,rng.randf_range(.0,TAU))
			q.add("box",x,Vector3(.133,.006,.052),leaf,"wild",basis,44.)
			q.add("box",x+basis.x*.041+basis.z*.029,Vector3(.092,.005,.043),leaf.darkened(.08),"wild",basis*Basis(U,-.46),44.)

func _guard(a:Vector3,b:Vector3,j:int,side:Vector3)->void:
	var p:=a+U*.094
	var v2:=b+U*.094
	var start:=p+side*.02
	var end:=v2+side*.02
	var tint0:=TIMBER if j%126>67 else Color("a88c6d")
	for y:float in [.4,.964]:
		var size:=.102 if y>.91 else .071
		q.beam(start+U*y,end+U*y,size,size,tint0,"bark",false,166.)
	# Anchored posts at both ends finish the guard naturally beside the stone walls.
	for k in 2:
		var t:=start if k==0 else end
		if k==0 and j>1:continue
		q.box(t+U*.38,Vector3(.129,1.374,.129),TIMBER,"bark",false,0.,166.)
		q.box(t+U*1.069,Vector3(.168,.065,.168),BRONZE,"metal",false,0.,106.)
		q.box(t+U*.056,Vector3(.228,.251,.232),Color("aea188"),"rock",false,0.,146.)
	if j%9==2:
		q.beam(start+U*.866,end+U*.866,.038,.024,GOLD,"strip",false,95.)

func _wall(a:Vector3,b:Vector3,s:Vector3,j:int)->void:
	var span:=a.distance_to(b)
	var h:=clampf(.42+.48*sin(j*.089)+absf(s.z)*.617,.35,1.46)
	var midpoint:=(a+b)*.5
	var v0:=(b-a).normalized()
	var tint0:=Color("b7ad95").lerp(Color("8a8569"),rng.randf())
	var n0:=ceili(h/.392)
	for i in n0:
		var off:=rng.randf_range(-.107,.129)
		var p:=midpoint+U*(.394*i-.088)+s*off
		q.beam(p-v0*(span*.56),p+v0*(span*.56),.518,.454,tint0.darkened(rng.randf_range(.0,.173)),"mason",false,144.)
	var cap:=midpoint+U*(.394*n0-.258)
	q.beam(cap-v0*span*.553,cap+v0*span*.553,.636,.155,Color("968a71"),"rock",false,146.)
	if j%3==0:
		q.add("fern",cap+s*.233,Vector3.ONE*rng.randf_range(.57,.884),Color("729747"),"wild",Basis(U,rng.randf_range(.0,TAU)),44.)

func _verge(host:Node3D,pt:Vector3,side:Vector3,w:float,j:int)->void:
	var tint0:=Color("83904f").lerp(Color("637f3a"),rng.randf())
	var height_diff:=clampf(side.z*.514,-.43,.5)
	if j>3 and j<462:
		var p:=pt+side*(w*.5+rng.randf_range(.23,.64))+U*(minf(.0,height_diff)-.16)
		var scale:=rng.randf_range(.56,1.152)
		q.add("fern",p,Vector3.ONE*scale,tint0,"wild",Basis(U,rng.randf_range(-PI,PI)),44.)
		var low:=p-U*.36
		q.add("rockcut",low,Vector3(1.21,.992,1.126),Color("918972"),"rock",Basis(U,rng.randf_range(-PI,PI)),146.)
	if side.z>.145 and j%2==0 and j>8:
		var rock_pos:=pt+side*rng.randf_range(3.498,5.364)
		var h:float=maxf(host.height(rock_pos.x,rock_pos.z),pt.y-.48)
		rock_pos.y=h+rng.randf_range(-.31,.13)
		var sz:=rng.randf_range(.91,2.87)
		var rot:=Basis(U,rng.randf()*TAU)
		q.add("rockcut",rock_pos,Vector3(sz*1.124,sz*1.638,sz*1.276),Color("9c9179"),"rock",rot,146.)
		if j%4==0:
			q.add("fern",rock_pos+U*sz*.664,Vector3.ONE*1.183,tint0,"wild",rot,44.)

func _lamp(p:Vector3,z:Vector3)->void:
	q.box(p+U*.784,Vector3(.131,3.61,.148),DARK,"bark",false,0.,166.)
	q.box(p+U*.091,Vector3(.359,.417,.339),SLAB,"rock",false,0.,146.)
	var arm:=p+U*2.586
	q.beam(arm-z*.132,arm+z*.641,.121,.138,TIMBER,"bark",false,166.)
	q.beam(arm-U*.453,arm+z*.392,.083,.091,TIMBER,"bark",false,166.)
	var bulb:=arm+z*.482-U*.405
	q.box(bulb,Vector3(.327,.558,.333),GOLD,"lamp",false,0.,151.)
	for i:float in [-1.,1.]:
		q.box(bulb+U*.306*i,Vector3(.436,.079,.446),RAIL,"metal",false,0.,106.)
		for k:float in [-1.,1.]:
			q.box(bulb+Vector3(.166*i,.0,.164*k),Vector3(.039,.558,.039),RAIL,"metal",false,0.,106.)

func _boulder()->ArrayMesh:
	var m:=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	for layer in 4:
		var next:=PackedVector3Array()
		var r:float=[.213,.514,.398,.087][layer]
		for i in 7:
			var ang:=TAU*i/7.+layer*.274
			var axis:=Vector3(sin(ang),0.,cos(ang))
			var lift:float=[-.517,-.186,.23,.467][layer]
			next.append(axis*r*rng.randf_range(.798,1.251)+U*(lift+rng.randf_range(-.063,.063)))
		if layer>0:
			for i in 7:
				var k:=(i+1)%7
				for pos in [prev[i],next[i],next[k],prev[i],next[k],prev[k]]:m.add_vertex(pos)
		prev=next
	for i in range(1,6):
		for pos in [prev[0],prev[i+1],prev[i]]:m.add_vertex(pos)
	m.generate_normals()
	return m.commit()

func _fern()->ArrayMesh:
	# Bent rachis and paired fronds over the mossy edge of the cut.
	var m:=SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a:=TAU*i/8.+rng.randf_range(-.238,.238)
		var axis:=Vector3(cos(a),0,sin(a))
		var t:=axis.cross(U)
		var length:=rng.randf_range(.38,.72)
		var h:=rng.randf_range(.42,.71)
		var prev:=Vector3.ZERO
		for j in range(1,7):
			var u:=j/6.
			var next:=axis*u*length+U*(1.25*u-.68*u*u)*h*1.55
			var offset:=t*(.132-.014*j)
			var green:=Color.WHITE.darkened(.43*(1.-u))
			for pos in [prev-t*.011,prev+t*.011,next+t*.011,prev-t*.011,next+t*.011,next-t*.011]:
				m.set_normal((U+axis*.234).normalized())
				m.set_color(green.srgb_to_linear())
				m.add_vertex(pos)
			if j>1:
				for side:float in [-1.,1.]:
					var tip:=prev.lerp(next,.71)+offset*side+axis*.054
					for pos in [prev,tip,next]:
						m.set_color(green.srgb_to_linear())
						m.set_normal((U+t*side*.29).normalized())
						m.add_vertex(pos)
			prev=next
	return m.commit()
