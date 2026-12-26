extends RefCounted
## The hand is a continuous closed surface shaped around a 36 mm grip.
## The two sleeve segments meet at an elbow constrained in shoulder space.
const PAIR:Resource=preload("res://assets/sculler.res")
const CLOTH_N=preload("res://assets/farm_quatrefoil_jacquard_fabric_nor_gl.jpg")
const CLOTH_R=preload("res://assets/farm_fabric_pattern_07_Rough.jpg")
const AROUND:=44
const ROWS:=64
var h:MeshInstance3D
var lower:MeshInstance3D
var upper:MeshInstance3D
var side:=1.

func init(root:Node3D,j:int)->void:
	side=1. if j==0 else -1.
	h=_part(root,PAIR.get_meta("right" if j==0 else "left"),"ScullerGrip"+str(j))
	lower=_part(root,_sew(true),"Cuff"+str(j))
	upper=_part(root,_sew(false),"Shoulder"+str(j))

func _part(root:Node3D,mesh:Mesh,title:String)->MeshInstance3D:
	var p:=MeshInstance3D.new()
	p.name=title
	p.mesh=mesh
	p.visible=false
	root.add_child(p)
	return p

func hide()->void:
	h.visible=false
	lower.visible=false
	upper.visible=false

func _fit(part:MeshInstance3D,start:Vector3,end:Vector3,right:Vector3)->void:
	var axis:=end-start
	var y:=axis.normalized()
	var z:=right.cross(y).normalized()
	var x:=y.cross(z)
	part.transform=Transform3D(Basis(x,axis,z),start)

func pose(b:Basis,grip:Vector3,stroke:float,lean:float)->void:
	if not h.visible:
		h.visible=true
		lower.visible=true
		upper.visible=true
	h.transform=Transform3D(b*Basis(Vector3.RIGHT,-.045-.091*sin(stroke)),grip)
	var start:=h.transform*Vector3(.0024*side,.018,.077)
	var shoulder:=Vector3(side*.185,.889+.016*lean*sin(stroke),.639+.028*cos(stroke)*lean)
	var reach:=shoulder-start
	var length:=reach.length()
	var x:=reach/length
	# A little external rotation keeps the elbow lateral at the catch.
	var out:=Vector3(.68*side,-.93,.258).slide(x).normalized()
	var fore:=maxf(.296,length*.476)
	var arm:=maxf(.343,length*.53)
	var t:=clampf((length*length+fore*fore-arm*arm)*.5/length,.025,fore)
	var elbow:=start+t*x+sqrt(maxf(.0,fore*fore-t*t))*out
	_fit(lower,start,elbow,h.basis.x)
	_fit(upper,elbow,shoulder,Vector3.RIGHT)

func _width(t:float,w:float,fore:bool)->float:
	var seed:=.33*side
	var edge:=sin(3.*w+t*5.+seed)*.0032+cos(2.*w+seed)*.00223
	if not fore:
		var apron:=smoothstep(-.17,.068,t)
		var q:=sin(w*7.+t*3.)*.0028+sin(w*3.+t*19.)*.0037
		return (lerpf(.009,.083,apron)+edge+q+smoothstep(.35,1.,t)*.011)*(1.-.99*smoothstep(.883,1.217,t))
	if t<0.:return lerpf(.021,.046,smoothstep(-.024,.0,t))
	var cuff:=.045+.0043*t+.00064*cos(w*23.+t*5.)
	var free:=.0609+.015*t+.0034*sin(4.*w+t*4.)+.0045*sin(8.*w+t*2.-seed)
	var ridges:=.0
	for fold in 5:
		var line:=.183+.129*fold+.076*sin(w+1.7*fold+seed)+.071*cos(fold*1.28+seed)+.024*cos(3.*w-seed+fold*1.92)
		var u:=(t-line)*24.
		ridges+=.76*(exp(-u*u)-.7*exp(-pow(absf(u-1.),2.)))*(.0066+.0059*sin(w+fold*4.))
	var width:=lerpf(cuff,free+edge+ridges,smoothstep(.12,.198,t))
	return width*(1.-.93*smoothstep(1.,1.184,t))

func _sew(fore:bool)->ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dye:=Color("2d3d48").srgb_to_linear()
	var cuff:=Color("253945").srgb_to_linear()
	var welt:=Color("a59571").srgb_to_linear()
	for j in ROWS+1:
		var t:=lerpf(-.024 if fore else -.17,1.184 if fore else 1.218,j/float(ROWS))
		for i in AROUND+1:
			var w:=TAU*i/float(AROUND)
			var r:=_width(t,w,fore)
			var seam:=i==0 or i==AROUND
			if seam:r+=.0015
			var c:=dye
			if fore and t<.12:c=cuff
			if fore and j in [3,4,7]:c=welt if j==4 else dye
			if seam:c=c.darkened(.10)
			var fibres:=sin(13.*w+51.*t)*sin(45.*w-11.*t)
			var weave:=sin(2.*w+27.*t+.31*side)
			c=c.darkened(.045+.038*fibres-.037*weave)
			c=c.lightened(.0021*(.5+.5*cos(2.*w+27.*t)))
			var wrinkle:=.0084*sin(2.*w+t*24.)+.007*sin(w+t*7.)
			s.set_uv(Vector2(1.21*i/float(AROUND),t*1.216))
			s.set_color(c)
			s.add_vertex(Vector3(cos(w)*r,t+wrinkle,sin(w)*r))
			if j and i:
				var q:=j*(AROUND+1)+i
				var prev:=q-AROUND-1
				s.add_index(prev-1)
				s.add_index(prev)
				s.add_index(q)
				s.add_index(prev-1)
				s.add_index(q)
				s.add_index(q-1)
	s.generate_normals()
	s.generate_tangents()
	var cloth:=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=false
	cloth.roughness=.934
	cloth.metallic_specular=.263
	cloth.normal_enabled=true
	cloth.normal_texture=CLOTH_N
	cloth.normal_scale=.68
	cloth.roughness_texture=CLOTH_R
	cloth.uv1_scale=Vector3(1.41,1.62,1.)
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	s.set_material(cloth)
	return s.commit()
