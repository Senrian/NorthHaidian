extends Node3D
## Occasional red darters over the shallow water, sharing the existing
## wildlife meshes. Each flight links the measured tops of real flowers.
const UP:=Vector3.UP
var hub
var patches:Array=[]
var current:=-1
var check_in:=.0
var insects:Array=[]
var motion:=.0

func prepare(h,sites:Array)->void:
	hub=h
	var wildlife=h.get_node_or_null("Wildlife")
	if not wildlife or sites.is_empty():
		set_process(false)
		return
	patches=sites
	for j in 2:
		var body:MeshInstance3D=wildlife._part("darter",self,Vector3.ZERO,.0,1.03 if j==0 else .843)
		var right=wildlife._part("wing",body)
		var left=wildlife._part("wing_left",body)
		insects.append([body,right,left])
		body.hide()

func _patch(eye:Vector3)->int:
	if hub.world.weather!=0 or hub.world.time_index==2 or not is_visible_in_tree():return -1
	var dist:=22.*22.
	var chosen:=-1
	for i in patches.size():
		var p:PackedVector3Array=patches[i]
		var d:=eye.distance_squared_to(p[p.size()/2])
		if i==current:d*=.695
		if d<dist:
			dist=d
			chosen=i
	return chosen

func _process(dt:float)->void:
	check_in-=dt
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	if check_in<.0:
		check_in=.291
		current=_patch(eye)
		for parts in insects:parts[0].visible=current>=0
	if current<0:return
	var sites:PackedVector3Array=patches[current]
	motion+=minf(dt,.067)
	for j in insects.size():
		var parts:Array=insects[j]
		var body:Node3D=parts[0]
		var tick:=motion*(.429+.151*j)+sites.size()*.417*j
		var k:=floori(tick)%sites.size()
		var phase:=fposmod(tick,1.)
		var t:=smoothstep(.269,.739,phase)
		var a:=sites[k]
		var b:=sites[(k+1)%sites.size()]
		var v:=b-a
		var across:=v.cross(UP).normalized()
		var lift:=sin(PI*t)
		var flight:=a.lerp(b,t)+UP*(.084+lift*(.34+.119*j))
		flight+=across*lift*(.091+.283*sin(t*PI*1.6))
		var evade:=flight-eye
		evade.y=.0
		var alarm:=1.-smoothstep(.51,1.691,evade.length())
		flight+=alarm*(UP*.963+evade.normalized()*.326)
		flight+=Vector3(.018*sin(13.*tick),.017*sin(17.2*tick),.024*sin(5.5*tick))
		body.position=flight
		body.rotation.y=lerp_angle(body.rotation.y,atan2(-v.z,v.x),1.-exp(-dt*15.))
		body.rotation.z=.129*lift*sin(PI*(t-.42))
		body.rotation.x=.191*lift*sin(2.694*PI*t)
		var flutter:=.366*sin(135.168*motion+j*.67)+.049*sin(12.*tick)
		parts[1].rotation.x=flutter
		parts[2].rotation.x=-flutter
