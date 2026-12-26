extends RefCounted
const O:=Vector3(-935.,0.,-2148.)
const E:=Vector3(12.6,0.,.5)
const V:=[
 ["creekA",Vector3(-1536.5,88.77,22.82)-O,Vector3(-1542.18,88.60,19.54)-O,59.],
 ["creekB",Vector3(-1541.29,89.02,21.29)-O,Vector3(-1544.92,89.22,16.86)-O,54.],
 ["creekD",Vector3(-1545.46,89.8,19.07)-O,Vector3(-1546.07,89.21,15.56)-O,58.],
 ["creekC",Vector3(-1541.24,89.93,22.047)-O,Vector3(-1544.53,89.20,17.37)-O,58.],
 ["darkpool",Vector3(-934.1782,1.62,-2116.003)-O,Vector3(-938.3,.77,-2112.12)-O,50.],
 ["poolside",Vector3(-934.27,.78,-2114.441)-O,Vector3(-937.7,.61,-2117.)-O,50.],
 ["doe",Vector3(-5088.246,103.30,-6943.523)-O,Vector3(-5091.52,102.08,-6947.09)-O,24.],
 ["fawn",Vector3(-5501.807,134.13,-7562.179)-O,Vector3(-5506.92,133.12,-7565.72)-O,19.],
 ["buck",Vector3(-1590.18,106.67,-86.672)-O,Vector3(-1592.47,105.95,-92.45)-O,20.],
 ["pinebend2",Vector3(-1449.3,50.35,97.82)-O,Vector3(-1446.56,51.63,86.17)-O,61.],
 ["afterrain",Vector3(-662.,1.621,-2160.)-O,Vector3(-690.,1.221,-2169.25)-O,61.],
 ["pass",Vector3(-5059.15,95.89,-6964.53)-O,Vector3(-5060.11,96.17,-6987.07)-O,61.],
 ["geese",Vector3(212,1.862,-2072.68)-O,Vector3(208,1.26,-2085.8)-O,42.],
 ["mirror",Vector3(-6088,94.86,-10180.)-O,Vector3(-6092,94.53,-10194.)-O,43.],
 ["flight",Vector3(-1013.,1.71,-1841.)-O,Vector3(-1014.,5.43,-1861.3)-O,44.],
 ["bark",Vector3(-1248.03,11.05974,85.03008)-O,Vector3(-1255.432,11.72883,85.55779)-O,60.],
 ["fungi",Vector3(-1253.463,11.14185,83.80163)-O,Vector3(-1253.654,10.834,82.5057)-O,46.],
 ["wild",Vector3(-1254.70,23.78,-27.32)-O,Vector3(-1256.26,22.95,-21.52)-O,54.],
 ["petals",Vector3(-1266.78,15.23,92.19)-O,Vector3(-1268.33,14.58,86.39)-O,55.],
 ["highgrass",Vector3(-1586.26,105.53,-45.12)-O,Vector3(-1592.06,104.68,-46.67)-O,55.],
 ["trail",Vector3(-1250.275,10.85145,84.47235)-O,Vector3(-1252.749,10.66817,82.5099)-O,58.],
 ["north",Vector3(-1235.724,18.24404,-6.582704)-O,Vector3(-1238.82,17.99836,-7.103223)-O,59.],
 ["lily",Vector3(-934.27,.774,-2114.441)-O,Vector3(-934.718,.185,-2112.905)-O,38.],
 ["lotus",Vector3(-1012.637,.822,-1844.456)-O,Vector3(-1013.045,.219,-1846.316)-O,42.],
 ["still",Vector3(-3.45,1.63,12.26),Vector3(-7.28,1.061,8.795),63.],
 ["clothes",Vector3(-11.365,1.747,7.21),Vector3(-15.624,1.295,6.046),61.],
 ["radish",Vector3(-10.913,1.346,11.163),Vector3(-13.035,.40,10.77),59.],
 ["table",Vector3(3.24,1.72,12.102),Vector3(10.01,1.416,7.288),64.],
 ["bench",Vector3(-7.432,1.82,5.875),Vector3(-8.536,1.336,4.24),63.],
 ["slope",Vector3(-1449.3,50.35,97.82)-O,Vector3(-1446.56,51.63,86.17)-O,61.],
 ["farm_hall",Vector3(.12,1.98,1.791),Vector3(0,1.88,-2.75),72.],
 ["farm_west",Vector3(-2.958,1.967,.889),Vector3(-4.714,1.704,-1.831),77.],
 ["farm_east",Vector3(3.196,1.966,1.241),Vector3(4.878,1.683,-1.552),74.],
 ["farm_desk",Vector3(-4.482,1.868,-1.45),Vector3(-4.44,1.219,-2.374),56.],
 ["farm_stove",Vector3(-.627,1.83,.009),Vector3(-1.68,1.01,1.39),56.],
 ["garden",Vector3(-1.42,1.76,7.43),Vector3(-11.7,1.47,3.42),63.],
 ["pergola",Vector3(-11.3,1.76,4.51),Vector3(-12.71,1.365,.42),69.],
 ["wok_out",E+Vector3(2.61,1.91,10.34),E+Vector3(0,2.05,1.05),55.],
 ["wok_room",E+Vector3(-.674,1.836,1.758),E+Vector3(.15,1.399,-1.82),74.],
 ["wok_pan",E+Vector3(.018,1.659,-1.103),E+Vector3(0,1.033,-1.915),59.],
 ["wok_serve",E+Vector3(.773,1.643,-1.261),E+Vector3(.471,1.014,-1.902),52.],
 ["farm_out",Vector3(1.86,2.31,13.06),Vector3(0,2.51,.3),56.],
 ["farm_porch",Vector3(4.898,1.79,7.7),Vector3(-.41,2.141,2.774),64.],
 ["wharf",Vector3(-1102,1.48,-1859)-O,Vector3(-1092,.68,-1871)-O,61.],
 ["bank",Vector3(-662,1.31,-2160)-O,Vector3(-660,.48,-2170)-O,61.],
 ["woods",Vector3(-1422,1.28,-901)-O,Vector3(-1431,.45,-915)-O,61.],
 ["air",Vector3(-5.,43.,17.),Vector3(0.,0.,7.),62.],
 ["lake",Vector3(1.52,1.651,5.06),Vector3(3.,1.252,29.2),70.],
 ["roof",Vector3(-13.27,9.32,22.71),Vector3(.467,1.94,5.3),61.],
 ["home",Vector3(3.134,1.72,12.09),Vector3(.95,2.186,2.1),64.],
 ["meals",Vector3(5.6,1.72,10.2),E+Vector3(-.44,1.92,1.76),63.],
 ["view",Vector3(-10.5,1.61,4.96),Vector3(6.,1.73,4.2),62.],
 ["road",Vector3(-5.5,1.8,21.2),Vector3(0.,2.02,3.2),57.],
 ["dock",Vector3(2.21,1.67,29.4),Vector3(0.,1.045,42.6),53.],
 ["wok",E+Vector3(0.,1.85,1.88),E+Vector3(-.3,1.381,-1.79),72.],
 ["hall",Vector3(0.,1.888,1.88),Vector3(-.11,1.477,-2.96),72.],
 ["east",Vector3(1.42,1.88,.1),Vector3(5.45,1.415,-.39),72.],
 ["west",Vector3(-1.42,1.88,.1),Vector3(-5.45,1.415,-.39),72.],
]
static func run(m)->void:
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	m.player.frozen=true
	m.hud.set_clean_mode(true)
	await m._wait_physics(8)
	var list=V.duplicate()
	if "--lit" in OS.get_cmdline_user_args():
		for j in m.life.yard.editor.records.size():
			var r=m.life.yard.editor.records[j]
			if r[0]==0:m.life.yard.editor._use(j)
	for t in m._shot_times:
		if t<4:m.daylight.go_preset(t)
		else:m.daylight.render_hour(t/60.)
		for v in list:
			if m._shot_only.size() and v[0] not in m._shot_only:continue
			m.player.place_free(O+v[1],O+v[2],v[3])
			if v[0] in ["geese","mirror","flight"] and m.world.weather<2:
				var sky=m.world.get_node("Migrants")
				var site:int={"geese":1,"mirror":2,"flight":0}[v[0]]
				var eye:Vector3=O+v[1]
				var look:Vector3=O+v[2]+(Vector3.RIGHT*8. if m.daylight.hour>12. else Vector3.ZERO)
				m.player.place_free(eye,look,v[3])
				sky.cooldown.fill(.0)
				sky.encounters.fill(0)
				sky._scan(eye)
				for j in 184:
					if sky.prepared and sky.active==site:break
					await m.get_tree().process_frame
				if sky.prepared and sky.active==site:
					sky.set_process(false)
					sky.elapsed=5.7
					sky.distance=sky.initial+sky.direction*sky.elapsed*sky.speed
					sky._animate(eye)
					await m._capture(v[0]+"_"+str(t))
					sky._end()
					sky.set_process(true)
					continue
			if v[0] in ["bark","fungi","trail","north","wild","highgrass","doe","fawn","buck","creekA","creekB","creekC","creekD","pinebend2","pass","afterrain"]:await m.get_tree().create_timer(1.45).timeout
			if v[0].begins_with("wok_") and m.life.yard.kitchen:
				for i in 280:
					if m.life.yard.kitchen._all_ready:break
					await m.get_tree().process_frame
			if v[0]=="farm_desk" and "--ink" in OS.get_cmdline_user_args():
				m.life.actions.farm_brush.use.call()
				await m.get_tree().create_timer(1.58).timeout
				await m._capture("brush_"+str(t))
				await m.get_tree().create_timer(2.96).timeout
				await m._capture("ink_"+str(t))
				m.life.stand()
				m.life.actions.farm_brush.use.call()
			if v[0]=="farm_stove":
				m.life.actions.farm_heat.use.call()
				await m.get_tree().create_timer(1.).timeout
			if v[0]=="wok_pan" and m.life.yard.kitchen:
				for i in 5:
					if i==4:m.player.place_free(O+E+Vector3(.773,1.643,-1.261),O+E+Vector3(.471,1.014,-1.902),52.)
					m.life.yard.kitchen._cook()
					var delay:float=[1.16,3.13,3.25,3.15,2.4][i]
					if i in [1,3]:
						await m.get_tree().create_timer(1.03).timeout
						await m._capture("grip%d_%d"%[i,t])
						delay-=1.03
					await m.get_tree().create_timer(delay).timeout
					await m._capture("meal%d_%d"%[i,t])
				m.life.yard.kitchen._cook()
				await m.get_tree().create_timer(2.8).timeout
			else:await m._capture(v[0]+"_"+str(t))

	if "--ui-field" in OS.get_cmdline_user_args():
		m.hud.set_clean_mode(false)
		m.life.guide(0)
		await m._capture("guide")
		m.life.guide(1)
		await m._capture("indoors")
		m.life.guide(2)
		await m._capture("levels")
		m.life.close()
