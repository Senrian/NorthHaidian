extends RefCounted
## The street cache predates the steps and the raised bridge. Put the same
## residents onto the paths that match the rebuilt surfaces, keeping the
## world seed and the original pedestrian count in the rest of the city.

static func _reroute(track:Dictionary,points:PackedVector3Array,lane:=.0)->void:
	var path:=preload("res://scripts/city_people.gd").Footway.new(points)
	track.dist=path.total*track.dist/track.length
	track.length=path.total
	track.a=Vector2(points[0].x,points[0].z)
	track.merge({"city_trip":path,"trip_time":.0,"offset_lane":lane,"city_space":.62,"wait_at_end":1.92,"resting":.0,"city_stop":false},true)
	path.advance(track,.0)
	track.node.position=Vector3(track.base.x,track.ground_y,track.base.y)

static func _station(track:Dictionary,point:Vector3,angle:float)->void:
	track.base=Vector2(point.x,point.z)
	track.ground_y=point.y
	track.node.position=point
	track.node.rotation.y=angle

static func install(h,actors)->void:
	var heritage=h.get_node_or_null("Heritage")
	if not heritage:return
	var bridge=heritage.get_node("SeventeenArches")
	var axis=heritage.get_node("SummerPalaceAxis")
	var span:=PackedVector3Array()
	for j in range(49):
		var u:=lerpf(.025,.976,j/48.)
		span.append(bridge.to_global(Vector3(.0,bridge.deck(u)+.046,bridge.length*u)))
	var east_count:=0
	var island_count:=0
	var wing_count:=0
	var spring_count:=0
	var maze_visitors:=0
	for t in h.world.walkers:
		if t.has("city_trip") or t.has("path") or t.get("cycling",false):continue
		var pt:Vector2=t.get("a",t.base)
		if pt.x< -921. or pt.x> -248. or pt.y>216. or pt.y< -127.:continue
		if not t.mobile:
			if Rect2(-694.,161.,11.,13.).has_point(pt):
				# The legacy approach overlooked land that is now the lake.
				var u:float=[.126,.505,.768,.901,.355][east_count%5]
				var s:=1. if east_count%2==0 else -1.
				_station(t,bridge.to_global(Vector3(1.594*s,bridge.deck(u)+.05,bridge.length*u)),bridge.rotation.y+PI*.5*s)
				east_count+=1
			elif Rect2(-311.,-89.,27.,50.).has_point(pt):
				var sites:=[Vector3(-298.52,.17,-39.47),Vector3(-303.43,.06,-42.65),Vector3(-284.38,.066,-56.1),Vector3(-305.25,.064,-42.82),Vector3(-286.18,.061,-44.79)]
				_station(t,sites[spring_count%5],3.03)
				spring_count+=1
			elif Rect2(-356.,-82.,35.,44.).has_point(pt):
				_station(t,Vector3(-343.73+.89*(spring_count-5),.06,-43.16),PI)
				spring_count+=1
			elif Rect2(-385.,-65.,19.,10.).has_point(pt):
				_station(t,Vector3(pt.x,.061,-53.77),-3.04)
			elif Rect2(-504.,-74.,23.,24.).has_point(pt):
				_station(t,Vector3(-488.,.06,-49.7),-2.79)
			elif Rect2(-434.,-58.,17.,19.).has_point(pt):
				_station(t,Vector3(-420.2+maze_visitors*.97,.055,-40.32),-2.17)
				maze_visitors+=1
			continue
		if pt.distance_to(Vector2(-688.,168.))<.1:
			_reroute(t,span,-.886)
		elif Rect2(-790.,130.,12.,8.).has_point(pt):
			var z:=134.94+1.121*island_count
			_reroute(t,PackedVector3Array([Vector3(-782.52,.463,z),Vector3(-796.,.463,z)]))
			island_count+=1
		elif pt.x> -888. and pt.x< -704. and pt.y>37. and pt.y<72. and absf(t.length-26.)<8.:
			var path:=PackedVector3Array()
			var sign_x:float=-1. if pt.x< -792. else 1.
			var stations:=[12.2,21.193,31.9,45.74,56.41,65.41,74.8,81.,85.]
			for x:float in stations:
				path.append(axis.O+axis._shore(x*sign_x)+Vector3.UP*.048)
			_reroute(t,path,(-.386 if wing_count%2==1 else .314))
			wing_count+=1
		elif pt.distance_to(Vector2(-894.,66.))<.1 or pt.distance_to(Vector2(-884.,64.))<.1:
			_reroute(t,PackedVector3Array([Vector3(-902.,.062,70.),Vector3(-901.,.062,79.),Vector3(-905.,.062,93.)]))
		elif pt.distance_to(Vector2(-628.,40.))<.1:
			_reroute(t,PackedVector3Array([Vector3(-628.,.068,40.),Vector3(-614.,.068,40.)]))
		elif pt.distance_to(Vector2(-598.,28.))<.1:
			_reroute(t,PackedVector3Array([Vector3(-594.,.059,28.),Vector3(-594.,.059,52.)]))
	actors.add_route(span,4,1.29)
	print("[PalaceWalkers] deck ",east_count," island ",island_count," corridor ",wing_count," ruins ",spring_count)
