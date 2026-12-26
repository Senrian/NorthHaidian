extends RefCounted
const VIEWS:=[
["outside",Vector3(-1546.8,111.815,-94.633),Vector3(-1548.8,111.973,-84.5),62.],
["loft",Vector3(-1549.02,111.777,-86.42),Vector3(-1548.13,111.426,-83.11),77.],
["studio",Vector3(-1551.402,111.702,-85.679),Vector3(-1546.3,111.401,-84.),75.],
["tape",Vector3(-1548.56,111.562,-83.25),Vector3(-1548.953,111.132,-82.42),60.],
["photo",Vector3(-1547.021,111.632,-84.423),Vector3(-1551.89,111.676,-84.336),73.],
["work",Vector3(-1548.534,111.82,-85.393),Vector3(-1546.137,111.35,-85.029),62.],
["reels",Vector3(-1547.284,111.671,-85.649),Vector3(-1546.9,111.193,-86.514),66.],
["shelf",Vector3(-1550.763,111.74,-84.561),Vector3(-1551.48,111.377,-86.666),62.],
["slides",Vector3(-1546.33,111.566,-84.826),Vector3(-1552.23,111.773,-84.244),58.],
["stamp",Vector3(58.03,2.37,-28.71),Vector3(59.28,1.974,-28.73),59.],
["ducks",Vector3(-75.42,.816,-112.04),Vector3(-77.63,.275,-111.91),54.],
["egret",Vector3(211.53,1.657,-2072.84),Vector3(210.90,.49,-2075.78),55.],
["inlet",Vector3(-903.79,1.38,-2027.),Vector3(-906.91,.31,-2027.),55.],
["island",Vector3(-6088.,94.92,-10180.94),Vector3(-6088.,93.1,-10185.),56.],
["tea_out",Vector3(-1010.63,2.04,-1827.45),Vector3(-1013.12,2.79,-1837.76),55.],
["tea_in",Vector3(-1012.75,2.11,-1836.01),Vector3(-1013.15,1.91,-1839.51),76.],
["cup",Vector3(-1012.83,1.97,-1838.31),Vector3(-1013.18,1.49,-1839.37),50.],
["lakeside",Vector3(-1014.022,1.771,-1838.453),Vector3(-1012.986,1.55,-1840.582),67.],
["reader",Vector3(55.05,2.28,-33.29),Vector3(55.88,1.777,-34.46),65.],
["piano",Vector3(0,2.94,-27.55),Vector3(0,4.41,-39.61),65.],
["study",Vector3(32.95,2.52,45.41),Vector3(31.88,2.14,43.28),62.],
]
static func run(m)->void:
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	var h=m.life
	m.player.frozen=true
	m.hud.set_clean_mode(true)
	await m._wait_physics(5)
	print("[Visit] ",h.stops.keys()," ",h.actions.keys())
	for time in m._shot_times:
		m.daylight.go_preset(time)
		for v in VIEWS:
			if not m._shot_only.is_empty() and not v[0] in m._shot_only:continue
			m.player.place_free(v[1],v[2],v[3])
			if v[0]=="cup":
				h.actions.lake_tea.use.call()
				await m.get_tree().create_timer(1.04).timeout
			if v[0]=="slides":
				h.actions.hut_show.use.call()
				await m.get_tree().create_timer(.53).timeout
			if v[0]=="stamp":
				h.actions.campus_stamp.use.call()
				await m.get_tree().create_timer(.57).timeout
			if v[0]=="piano":
				h.actions.campus_light.use.call()
				await m.get_tree().create_timer(.71).timeout
			await m._capture(v[0]+"_"+str(time))
			if v[0]=="slides":h.hand._end_show()
			if v[0]=="cup":
				await m.get_tree().create_timer(1.81).timeout
				h.actions.lake_tea.use.call()
				await m.get_tree().create_timer(.69).timeout
				await m._capture("drink_"+str(time))
				await m.get_tree().create_timer(1.77).timeout
	m.hud.set_clean_mode(false)
	h.guide(1)
	await m._capture("guide")
	var buttons:Array=h.itinerary.entries
	for i in [2,5,7]:
		buttons[i].mouse_entered.emit()
		await m._capture("guide"+str(i))
	h.close()

