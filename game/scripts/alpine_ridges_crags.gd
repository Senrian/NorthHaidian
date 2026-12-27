extends RefCounted
## Geographically placed scree ribs. Each bench falls away from a warped
## break line and rejoins the existing physical ground on all four edges.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
const RIBS:=[
	[[-11.,-20.,.36,8.4,2.94,1.31],[-31.,-.6,.39,11.7,3.83,1.62],
	 [-39.,-4.,.31,6.28,3.56,1.96],[-62.,3.4,-.84,17.2,6.61,3.23],
	 [-54.,18.3,-.71,13.9,5.48,2.9],[31.,10.,.85,9.6,3.4,1.41],
	 [53.,33.,.673,22.3,8.31,4.36],[16.,-52.,-.364,16.5,6.14,2.31]],
	[[-21.,-.2,-.48,7.23,3.12,1.36],[-27.,9.7,.75,11.2,4.31,2.74],
	 [-38.4,18.1,.39,13.9,4.25,3.92],[5.91,-11.7,.861,7.3,2.33,1.04],
	 [16.,6.,-.93,9.4,4.21,2.81],[24.,19.,-.83,13.33,4.7,3.63]],
	[[-10.3,-4.3,1.246,11.,3.8,3.39],[-8.3,6.23,1.74,7.66,3.12,2.19],
	 [-14.5,6.92,1.467,9.6,4.71,3.89],[-22.9,-10.1,1.32,13.73,5.84,4.02],
	 [-8.9,-13.6,.972,9.69,2.94,2.52],[-2.9,11.13,1.772,6.54,2.82,1.96]],
	[[15.8,14.7,-.192,10.47,3.14,1.67],
	 [29.2,-21.8,-.56,12.8,4.52,3.35],[-18.,22.,1.302,12.,5.3,2.52]]]
var count:=0
var noise:=FastNoiseLite.new()

func build(root,zone:int)->void:
	noise.frequency=.532
	noise.fractal_octaves=3
	noise.seed=7281
	var s:=Surface.new()
	for item in RIBS[zone]:
		var center:Vector2=root.ZONES[zone]+Vector2(item[0],item[1])
		var tangent:=Vector2.from_angle(item[2])
		var width:float=item[3]
		var depth:float=item[4]
		var side:=tangent.orthogonal()
		var to_visitor:Vector2=root.ZONES[zone]-center
		if side.dot(to_visitor)>0.:side=-side
		var clear:=true
		for j in 7:
			var q:=center+tangent*width*(j/6.-.5)
			if root._lane(q,2.73+depth*.51):
				clear=false
				break
			for r:Rect2 in root.STEPS:
				if r.grow(depth*.56).has_point(q):clear=false
		if clear:
			_shelf(root,s,center,tangent,side,width,depth,item[5])
			for k in 9:
				var foot:Vector2=center+tangent*width*root.rf(-.517,.517)-side*(depth*.578+root.rf(.251,1.25))
				root.scree(foot,root.rf(.32,1.29))
	if s.positions.is_empty():return
	var mi:=MeshInstance3D.new()
	mi.name="Spurs"+str(zone)
	mi.mesh=s.finish(root.rock)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mi.visibility_range_end=345.
	mi.visibility_range_end_margin=17.
	mi.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	root.add_child(mi)
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var stone:=mi.mesh.create_trimesh_shape() as ConcavePolygonShape3D
	stone.backface_collision=true
	shape.shape=stone
	body.add_child(shape)
	mi.add_child(body)

func _shelf(root,s:Surface,p:Vector2,t:Vector2,side:Vector2,width:float,depth:float,rise:float)->void:
	var first:=s.positions.size()
	var rows:=ceili(width/.25)+1
	var cols:=18
	var pale:float=root.rf(.183,.754)
	var section:=[Vector2(.0,-.17),Vector2(.082,.094),Vector2(.123,.271),Vector2(.207,.335),
		Vector2(.224,.37),Vector2(.219,.518),Vector2(.294,.561),Vector2(.346,.576),
		Vector2(.352,.74),Vector2(.425,.806),Vector2(.434,.86),Vector2(.492,.896),
		Vector2(.532,.988),Vector2(.614,.97),Vector2(.747,.866),Vector2(.834,.535),
		Vector2(.939,.231),Vector2(1.,-.167)]
	var flip:=signf(t.orthogonal().dot(side))
	for i in rows:
		var u:=i/float(rows-1)
		var length:=width*(u-.5)
		var q:=p+t*length
		var f:=noise.get_noise_2dv(q*.572)
		var cap:=pow(maxf(.0,sin(u*PI)),.461)
		for j in cols:
			var pair:Vector2=section[j]
			var offset:=(pair.x-.5)*depth
			var pt:=q+side*offset
			var flute:=noise.get_noise_2dv(pt*1.427)
			var grain:=noise.get_noise_2dv(pt*5.39+Vector2(float(j)*.283,.413))
			var sample_at:=pt+side*(.28*f+.228*flute+.138*grain)+t*.113*grain
			var level:=cap*rise*(pair.y*(.947+.251*f)+.148*flute+.058*grain)-.141-.273*(1.-cap)
			var v:Vector3=root.land(sample_at)+U*level
			var occlusion:=.57 if j in [4,7,11] else (.538 if level<.25 else .974)
			s.vertex(v,U,Vector2(length,offset),Color(pale,occlusion,.467+.388*grain+.204*flute,.0))
			if j in [7,12,14] and level>.069 and root.rng.randf()<.17:
				var tuft:float=root.rf(.25,.77)
				root.layers.place("tussock",v-U*.049,tuft,.85,root.rng.randf()*TAU,Color(.884,.64,.581))
		root.reserve(q,depth*.394)
	for i in rows:
		for j in cols:
			var k:=first+i*cols+j
			var a:=s.positions[k+(cols if i<rows-1 else 0)]-s.positions[k-(cols if i>0 else 0)]
			var b:=s.positions[k+(1 if j<cols-1 else 0)]-s.positions[k-(1 if j>0 else 0)]
			var n:=a.cross(b).normalized()*flip
			s.normals[k]=n if n.length_squared()>.5 else U
	s.stitch(first,rows,cols)
	count+=1
