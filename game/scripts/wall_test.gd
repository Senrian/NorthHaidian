extends RefCounted
## Continuous walks from the five entrances to named summits. Each route uses
## the same grounded movement, collisions and slopes as normal play.
const DT:=1./60.

static func _walk(main,label:String,path:PackedVector3Array)->void:
	var p:PlayerController=main.player
	p.set_view(path[0]+Vector3.UP*.12,path[1])
	p.test_drive=Vector2.ZERO
	for j in 22:p._physics_process(DT)
	await main._wait_physics(1)
	var meters:=0.
	p.test_drive=Vector2(0.,1.)
	for i in range(1,path.size()):
		var d:=path[i]-p.position
		var ticks:=0
		meters+=path[i].distance_to(path[i-1])
		while Vector2(d.x,d.z).length()>.42 and ticks<150:
			p.yaw=atan2(-d.x,-d.z)
			p.rotation.y=p.yaw
			p._physics_process(DT)
			d=path[i]-p.position
			ticks+=1
		if absf(d.y)>1.42 or ticks>=150:
			main._expect(false,label+" could not reach "+str(i)+" "+str(path[i])+" from "+str(p.position))
			return
	print("[Wall] ",label," climbed ",roundi(meters)," m, reached ",p.position)

static func run(main)->void:
	var p:PlayerController=main.player
	var north:=preload("res://scripts/north_ground.gd").new()
	var was_enabled:=p.is_physics_processing()
	p.set_physics_process(false)
	p.use_test_drive=true
	p.frozen=false
	await main._wait_physics(3)
	var data:Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/great_wall.bin"))
	var routes:=[
		[6007,-1.,1.,0,true,102,"Juyong south to west peak"],
		[6007,1.,-1.,1,false,112,"Juyong south to east peak"],
		[6126,1.,1.,1,true,113,"Juyong north to upper watchtower"],
		[8230,-1.,1.,3,false,-7,"Badaling east to South Seven"],
		[8230,1.,-1.,2,false,8,"Badaling west to North Eight"]
	]
	for r:Array in routes:
		var q:=int(r[0])
		var origin:Vector3=north.location(q)
		var dir:Vector2=(north.road[q-5]-north.road[q+5]).normalized()
		var xf:=Transform3D(Basis(Vector3.UP,atan2(dir.x,dir.y)),origin)
		var top:=16.08 if q==6126 else 11.72
		var length:=38.8 if q==6126 else 29.
		var x:=float(r[1])*13.26
		var z:=float(r[2])
		var path:=PackedVector3Array()
		var a:=xf*Vector3(x,0.,z*length)
		a.y=north.height(a.x,a.z)
		var b:=xf*Vector3(x,top,z*6.64)
		for k in range(-4,33):
			var pt:=a.lerp(b,float(k)/32.)
			if k<0:pt.y=north.height(pt.x,pt.z)
			path.append(pt)
		for k in range(1,6):
			path.append(b.lerp(xf*Vector3(x,top,0.),float(k)/5.))
		var rows:Array=data[0][int(r[3])][2].duplicate()
		if r[4]:rows.reverse()
		var found:=false
		for row:Array in rows:
			path.append(Vector3(row[0],row[2],row[1]))
			if int(row[5])==int(r[5]):
				found=true
				break
		main._expect(found,"missing destination "+str(r[5]))
		await _walk(main,r[6],path)
	p.test_drive=Vector2.ZERO
	p.use_test_drive=false
	p.set_physics_process(was_enabled)

