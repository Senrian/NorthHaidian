extends RefCounted
var m
var shots:=true
var delay:=12
func run(host):
	m=host
	var args=host.args
	shots=DisplayServer.get_name()!="headless"
	delay=clampi(int(m.opt("frames","12")),4,220)
	if m.hud:m.hud.clean=not "--hud" in args
	if "--catalog" in args:
		var places:=[]
		for j in m.sites.size():
			var slot:Dictionary=m.sites[j]
			var image_path:=preload("res://scripts/postcards.gd").address(m.sites,j)
			places.append({"number":j+1,"title":slot.name,"detail":slot.desc,"photo":image_path.get_file(),"category":m.hud.ALL[m.hud.tags[j]]})
		var file:=FileAccess.open(m.output.path_join("places.json"),FileAccess.WRITE)
		file.store_string(JSON.stringify(places,"\t")+"\n")
		file.close()
	if "--cycle" in args:
		for id in 6:
			m.tone=id
			m.illum()
			await snap("clock"+str(id))
	if "--sites" in args or "--checks" in args:
		for i in m.sites.size():
			var t=m.sites[i]
			if m.opt("only")!="" and t.area not in m.opt("only").split(","):continue
			if m.opt("ids")!="" and str(i) not in m.opt("ids").split(","):continue
			m.visit(i,false)
			await m.physics(31)
			var d:float=m.player.position.distance_to(t.pos)
			var facing=m.ask()
			var hint:String=facing.hint(m.player.position) if facing else ""
			print("[Location] ",i," ",t.name," ",t.area," ",m.player.position.snapped(Vector3.ONE*.01)," floor=",m.player.is_on_floor()," drift=",snappedf(d,.01)," ",hint)
			m.check(m.player.is_on_floor() and d<.55,"location "+str(i)+" "+t.name+" "+str(d))
			if shots:
				await snap("site_%02d"%i)
				if "--bake" in args:await preload("res://scripts/postcards.gd").print_view(m,i)
	if "--views" in args:
		for key in VIEWS:
			if m.opt("views-list")!="" and key not in m.opt("views-list").split(","):continue
			var info:Array=VIEWS[key]
			await view(key,info[0],info[1],info[2])
	if "--checks" in args or "--walk-test" in args:await summit()
	if "--extra" in args and ResourceLoader.exists("res://scripts/extra_checks.gd"):await load("res://scripts/extra_checks.gd").new().run(m)
func snap(key):
	if not shots:return
	await m.frames(delay)
	await m.photo(key)
func view(key:String,p:Vector3,t:Vector3,angle:float):
	m.probe="freeze"
	m.fov=angle
	m.move_to(p-Vector3.UP*1.61,t)
	m.cam.fov=angle
	await snap(key)
	m.probe=""
func summit():
	m.visit(m.find_stop("黄葛古道"),false)
	await m.physics(33)
	for back in [false,true]:
		m.auto_path(back)
		m.check(m.guide,"start path")
		var pass_count:=0
		var prev:=-1
		while m.guide and pass_count<200:
			await m.physics(135)
			pass_count+=1
			if prev==m.path_index:
				m.check(false,"stuck at "+str(m.player.position)+" leg "+str(prev))
				break
			prev=m.path_index
		print("[Climb] ",back," ",m.player.position," ",pass_count," runs")
		m.check(not m.guide,"complete route")
		m.guide=false
		if not back:
			m.move_to(m.hill.points[-1]+Vector3.UP*.25)
			await m.physics(33)
const VIEWS={
	"dockFacade":[Vector3(450,15,1034),Vector3(458,18,1092),60.],
	"dockGarden":[Vector3(456,16.93,1090.6),Vector3(427,20,1092),54.],
	"dockArch":[Vector3(442.8,8.7,1070),Vector3(449,11,1084),56.],
	"dockGreen":[Vector3(-260,9.3,1044),Vector3(-283,20,1099),53.],
	"steelwest":[Vector3(-1280.,8.61,-33.),Vector3(-1769.,26.,-190.),49.],
	"slabwest":[Vector3(-1250.,8.61,572.),Vector3(-1620.,22.,825.),49.],
	"wharf":[Vector3(-1363.,29.,743.),Vector3(-1347.,12.,977.),43.],
	"steelmooring":[Vector3(-1360.,9.,-35.),Vector3(-1494.,10.,-338.),44.],
	"highstall":[Vector3(-210,38.01,44.71),Vector3(-204.6,37.92,44.65),60.],
	"lowstall":[Vector3(-210,21.41,22.82),Vector3(-215.2,21.23,22.67),60.],
	"stairsdown":[Vector3(-210,38.01,44.56),Vector3(-209,22,19),56.],
	"stairsup":[Vector3(-210,8.61,-3),Vector3(-210,21,27),63.],
	"delta":[Vector3(1563,59.75,280.),Vector3(1893.,27.,249.),60.],
	"westward":[Vector3(-783.,26.,-172.),Vector3(-1839.,19.,-164.),51.],
	"upstream":[Vector3(-382.,34.,798.),Vector3(-2111.,54.,745.),51.],
	"south":[Vector3(458.,27.,779.),Vector3(621.,23.,1088.),53.],
	"flow":[Vector3(964.,204.,189.),Vector3(1284.,-18.,219.),61.],
	"merge":[Vector3(1731.,163.,113.),Vector3(876.,62.,216.),60.],
	"garden":[Vector3(319.,149.,-775.),Vector3(252.,56.,122.),50.],
	"east":[Vector3(442.,85.,723.),Vector3(379.,76.,1114.),53.],
	"westPier":[Vector3(-147.,5.5,-88.),Vector3(0.,32.,16.),49.],
	"qiang":[Vector3(283.,31.,-237.),Vector3(-44.,52.,103.),35.],
	"quay":[Vector3(1078.,12.,250.),Vector3(1595.,98.,200.),45.],
	"lantern":[Vector3(-117.,9.8,-32.),Vector3(-16.,32.,21.),49.],
	"riverNight":[Vector3(58.,15.,-286.),Vector3(64.,52.,-7.),42.],
	"teaHill":[Vector3(460.6,43.76,1171.18),Vector3(455.76,43.75,1175.56),61.],
	"towerHill":[Vector3(280.,266.95,1652.),Vector3(294.,274.,1671.),61.],
	"stairlook":[Vector3(-734,54.65,469.05),Vector3(-734,50.66,476.3),60.],
	"bend":[Vector3(-733.5,52.42,476.65),Vector3(-712,44.54,477.1),60.],
	"end":[Vector3(-685.67,8.68,537.7),Vector3(-685.67,11.55,532),58.],
	"wide":[Vector3(-654,64,615),Vector3(-680,31,496),58.],
	"theatre":[Vector3(477,8.61,521),Vector3(477,13,495),54.],
	"paper":[Vector3(434.539,12.529,488.389),Vector3(434.5,13.396,482.8),66.],
	"courtyard":[Vector3(407.5,13.01,500),Vector3(408,16,484),60.],
	"read":[Vector3(22.68,54.61,339.4),Vector3(24.46,54.32,339.15),48.],
	"coffee":[Vector3(25.99,59.77,337.8),Vector3(30.5,59.71,337.6),54.],
	"liner":[Vector3(-157.,6.,-121.),Vector3(-210.,6.,-74.),29.],
	"taxi":[Vector3(-96.,8.6,-25.),Vector3(-43.,8.,-10.),41.],
	"gate":[Vector3(93.,9.21,1019.),Vector3(119.,22.,1084.),44.],
	"jfb":[Vector3(4.,54.61,246.),Vector3(0.,65.,285.),53.],
	"opera":[Vector3(315.,24.61,-493.),Vector3(314.,47.,-580.),58.],
	"anchor":[Vector3(-62.,6.,-272.),Vector3(68.,43.,4.),46.],
	"tip":[Vector3(1318.,73.,136.),Vector3(394.,80.,169.),53.],
	"cable":[Vector3(247.,56.,918.),Vector3(426.,67.,615.),42.],
	"steps":[Vector3(465.,44.,1158.),Vector3(462.,49.,1190.),54.],
	"trees":[Vector3(308.,271.,1644.),Vector3(285.,268.,1665.),56.],
	"pylon":[Vector3(-45.,11.,-331.),Vector3(183.,68.,-249.),51.],
	"tower":[Vector3(201.9,31.6,-376.),Vector3(184.,78.,-305.),67.],
	"across":[Vector3(43.,11.,-352.),Vector3(14.,29.,14.),28.],
	"two":[Vector3(-90.,89.,-498.),Vector3(167.,41.,-60.),56.],
	"west":[Vector3(-1291.,31.,-148.),Vector3(-1265.,35.,9.),52.],
	"city":[Vector3(-547.,198.,-333.),Vector3(173.,48.,59.),60.],
	"confluence":[Vector3(1290.,430.,-313.),Vector3(149.,32.,173.),54.]
}
