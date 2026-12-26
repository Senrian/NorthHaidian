extends RefCounted
## Sections are measured from the wooden seat. The jacket, knees and
## boots are visible when looking down or turning over a shoulder.
const TAX:=40
const NORMAL=preload("res://assets/farm_quatrefoil_jacquard_fabric_nor_gl.jpg")
const ROUGH=preload("res://assets/farm_fabric_pattern_07_Rough.jpg")
var coat:=Node3D.new()
var lap:=Node3D.new()
var sew:SurfaceTool
var idx:=0

func _start()->void:
	sew=SurfaceTool.new()
	sew.begin(Mesh.PRIMITIVE_TRIANGLES)
	idx=0

func _end(parent:Node3D,title:String)->void:
	sew.generate_normals()
	sew.generate_tangents()
	var cloth:=StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=false
	cloth.roughness=.891
	cloth.metallic_specular=.205
	cloth.normal_enabled=true
	cloth.normal_texture=NORMAL
	cloth.normal_scale=.637
	cloth.roughness_texture=ROUGH
	cloth.uv1_scale=Vector3(2.6,2.2,1.)
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	sew.set_material(cloth)
	var node:=MeshInstance3D.new()
	node.name=title
	node.mesh=sew.commit()
	parent.add_child(node)

func _panel(rows:Array,color:Color,seed:float,pleats:float,hem:int,side:float)->void:
	var path:=.0
	var prev:=Vector3.ZERO
	for j in rows.size():
		var row:Array=rows[j]
		var origin:=Vector3(row[0]*side,row[1],row[2])
		if j>0:path+=prev.distance_to(origin)
		prev=origin
		for k in TAX+1:
			var a:=TAU*k/float(TAX)
			var v:=sin(5.*a+seed+j*.431)+.72*cos(3.*a+j*1.191)+.48*cos(8.*a+j*.194+seed)
			var r:=(v+1.04*sin(j*1.66+sin(a)*.971))*pleats
			var stitch:=k==TAX or k==0 or k==TAX/2
			if stitch:r+=pleats*.416
			var size:=Vector2(maxf(row[3]+r,.002),maxf(row[4]+r*.81,.002))
			var delta:=Vector3(size.x*cos(a),pleats*.87*sin(3.*a+seed+.86*j),size.y*sin(a))
			var pt:=origin+delta
			if hem==1 and j<4 or hem==2 and j>=rows.size()-2:pt.y=origin.y
			var c:=color
			if hem==1 and j<4:c=Color("191c1b").srgb_to_linear()
			if hem==2 and j!=0 and (j<3 or j>rows.size()-5):c=c.darkened(.25)
			if stitch:c=c.darkened(.11)
			c=c*(clampf(1.+r*10.,.82,1.19))
			sew.set_uv(Vector2(k/float(TAX),path*1.49))
			sew.set_color(Color(c.r,c.g,c.b,1.))
			sew.add_vertex(pt)
			if j and k:
				var q:=idx-TAX-1
				sew.add_index(q-1)
				sew.add_index(q)
				sew.add_index(idx)
				sew.add_index(q-1)
				sew.add_index(idx)
				sew.add_index(idx-1)
			idx+=1

func build(parent:Node3D,board)->void:
	parent.add_child(lap)
	parent.add_child(coat)
	lap.name="DeckShoes"
	coat.name="BoatCoat"
	var geo:=Geo.new(board.c)
	_start()
	for side in [-1.,1.]:
		_panel([[.192,.067,-.104,.011,.011],[.192,.068,-.104,.064,.143],[.192,.081,-.104,.07,.149],[.192,.092,-.104,.067,.146],[.192,.1,-.104,.068,.146],[.192,.124,-.104,.066,.136],[.187,.142,-.08,.063,.105],[.18,.159,-.053,.057,.082],[.18,.185,-.03,.058,.068],[.18,.226,-.028,.054,.06],[.18,.24,-.028,.002,.002]],Color("53392a").srgb_to_linear(),side,.000919,1,side)
		for i in 4:
			var q:=Vector3(.182*side,.131+.0082*i,-.165+.02*i)
			geo.cyl_between("hemp",q+Vector3(-.027,.0,-.002),q+Vector3(.027,.006,.009),.00246,6)
			geo.cyl_between("hemp",q+Vector3(.027,.0,-.002),q+Vector3(-.027,.006,.009),.00246,6)
		_panel([[.181,.164,-.03,.02,.021],[.181,.166,-.034,.067,.073],[.18,.181,-.035,.072,.079],[.18,.213,-.029,.068,.073],[.177,.232,-.024,.064,.072],[.172,.256,-.018,.077,.077],[.168,.297,.004,.068,.082],[.166,.337,.034,.078,.091],[.161,.389,.075,.078,.107],[.16,.428,.074,.082,.093],[.16,.456,.069,.077,.093],[.16,.488,.069,.072,.084],[.16,.523,.08,.068,.073],[.157,.545,.083,.051,.052],[.157,.553,.083,.012,.012]],Color("353938").srgb_to_linear(),side,.0034,0,side)
		# Along the thigh the cross section is in XY.
		var offset:=idx
		var tint:=Color("383c3c").srgb_to_linear()
		for j in 30:
			var t:=j/29.
			var size:=lerpf(.085,.101,t)*smoothstep(-.01,.076,t)
			var stretch:=Vector3((.163-.067*t)*side,.482-.098*t+.017*sin(PI*t),.01+.61*t)
			for i in TAX+1:
				var a:=TAU*i/float(TAX)
				var wrinkle:=.0032*sin(a*6.+t*6.+side)+.0058*cos(t*46.+1.57*sin(a*2.))*smoothstep(.58,.96,1.-t)
				var pt:=Vector3(cos(a),sin(a),.0)*(size+wrinkle)
				sew.set_uv(Vector2(i/float(TAX),t))
				sew.set_color(tint if i not in [0,1,TAX] else tint.darkened(.12))
				sew.add_vertex(pt+stretch)
				if j and i and idx>offset:
					var q:=idx-TAX-1
					sew.add_index(q-1)
					sew.add_index(idx)
					sew.add_index(q)
					sew.add_index(q-1)
					sew.add_index(idx-1)
					sew.add_index(idx)
				idx+=1
	_end(lap,"Twill")
	geo.commit(lap,"Laces")
	_start()
	var jacket:=Color("314958").srgb_to_linear()
	_panel([[0.,.334,.557,.11,.089],[0.,.353,.557,.18,.122],[0.,.387,.568,.182,.123],[0.,.413,.567,.196,.134],[0.,.452,.576,.187,.132],[0.,.496,.59,.181,.138],[0.,.543,.595,.192,.143],[0.,.578,.61,.181,.132],[0.,.61,.613,.192,.142],[0.,.655,.628,.183,.131],[0.,.736,.639,.194,.134],[0.,.797,.651,.209,.147],[0.,.863,.667,.213,.143],[0.,.892,.669,.231,.149],[0.,.946,.684,.211,.131],[0.,.977,.695,.16,.117],[0.,.996,.71,.132,.112],[0.,1.035,.723,.115,.106],[0.,1.046,.73,.089,.08],[0.,1.036,.739,.001,.001]],jacket,.3,.005,2,1.)
	_end(coat,"Coat")
	var fasten:=Geo.new(board.c)
	var last:=Vector3(.009,.411,.426)
	for j in 11:
		var q:=Vector3(.008,.46+j*.045,.442+.011*j+.01*sin(1.637*j))
		fasten.cyl_between("pitch",last,q,.006,7)
		if j%2==0:fasten.sphere("eyelet",.0082,q,.83,9,4)
		last=q
	fasten.commit(coat,"Snaps")

func bend(amount:float)->void:
	coat.rotation.x=amount*.052
	coat.position=Vector3(0.,.579*coat.rotation.x,-.424*coat.rotation.x)
