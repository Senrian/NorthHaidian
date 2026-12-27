extends Node3D
## 都市漫记 · 北京海淀
## 负责：搭建场景与材质、生成玩家与界面、处理全局按键、以及命令行截图巡览模式。

const START_INDEX := 0

# 额外的巡览机位（非地标视角）：id / 相机位置 / 观察目标 / 垂直视场角
const EXTRA_SHOTS := [
	{"id":"oldcity_traffic","eye":Vector3(-3501.542,22.569,-5165.956),"look":Vector3(-3505.462,22.155,-5177.61),"fov":48.,"sim":4860},
	{"id":"curve_traffic","eye":Vector3(-5450.064,121.118,-7573.952),"look":Vector3(-5458.983,121.418,-7581.715),"fov":48.,"sim":1280},
	{"id":"guishui","eye":Vector3(-6082,94.91,-10178),"look":Vector3(-5998,111,-10081),"fov":59.},
	{"id":"fountain","eye":Vector3(-6253,94.72,-10131),"look":Vector3(-6251,97,-10194),"fov":53.},
	{"id":"trellis","eye":Vector3(-6470,94.72,-9958),"look":Vector3(-6502,95.02,-9958),"fov":55.},
	{"id":"paddler","eye":Vector3(-6062.18,94.243,-10181.7),"look":Vector3(-6057.84,93.67,-10181.75),"fov":58.},
	{"id":"traffic_nankou","eye":Vector3(-3582.697,26.596,-5337.216),"look":Vector3(-3573.533,25.523,-5328.914),"fov":50.,"sim":735},
	{"id":"traffic_xiguan","eye":Vector3(-1790.086,8.505,-4408.679),"look":Vector3(-1801.127,8.020,-4413.640),"fov":51.,"sim":2100},
	{"id":"stationview","eye":Vector3(-5315.67,127.72,-7620.38),"look":Vector3(-5318.55,126.27,-7640.80),"fov":49.},
	{"id":"highpass","eye":Vector3(-5390, 214, -7895),"look":Vector3(-5400, 150, -7791),"fov":49.},
	{"id":"rampart","eye":Vector3(-5413, 198, -7854),"look":Vector3(-5430, 173, -7863),"fov":48.},
	{"id":"northridge","eye":Vector3(-5372, 203, -7802),"look":Vector3(-5409, 176, -7857),"fov":46.},
	{"id":"southridge","eye":Vector3(-5630, 203, -7497),"look":Vector3(-5714, 163, -7423),"fov":47.},
	{"id":"couloir","eye":Vector3(-4502, 137, -5967),"look":Vector3(-4459, 66, -6123),"fov":49.},
	{"id":"firstpass","eye":Vector3(-4590, 146, -6078),"look":Vector3(-4471, 72, -6102),"fov":46.},
	{"id":"eastwall","eye":Vector3(-4392, 104, -6227),"look":Vector3(-4456, 70, -6171),"fov":44.},
	{"id":"midwall","eye":Vector3(-5426.67, 179.38, -7861.25),"look":Vector3(-5402, 186.6, -7866.4),"fov":52.},
	{"id":"pinebend","eye":Vector3(-5395.58, 185.1, -7853.64),"look":Vector3(-5393.45, 174.5, -7820),"fov":48.},
	{"id":"guichuan_air","eye":Vector3(-6237, 152, -10181),"look":Vector3(-6259, 96, -10313),"fov":43.},
	{"id":"botanical_air","eye":Vector3(-6705, 108, -9634),"look":Vector3(-6721, 111.6, -9625),"fov":55.},
	{"id":"yqgardens","eye":Vector3(-6520, 174, -9493),"look":Vector3(-6640, 97, -9587),"fov":53.},
	{"id":"balcony","eye":Vector3(-1551.99,120.665,-102.74),"look":Vector3(-720.,12.,-145.),"fov":42.},
	{"id":"towerair","eye":Vector3(-1568.,125.,-81.),"look":Vector3(-1552.,117.,-99.),"fov":51.},
	{"id":"ridge","eye":Vector3(-1570.,128.,-83.),"look":Vector3(-1520.,113.,-109.),"fov":51.},
	{"id":"lookout","eye":Vector3(-1534.25,111.78,-94.),"look":Vector3(-723.,53.,-205.),"fov":43.},
	{"id":"skytrail","eye":Vector3(-1396.,259.,230.),"look":Vector3(-1458.,50.,-44.),"fov":56.},
	{"id":"friendship","eye":Vector3(-1329.,34.72,134.),"look":Vector3(-1335.,35.75,128.),"fov":62.},
	{"id":"willows","eye":Vector3(-1233.,1.79,-1387.),"look":Vector3(-1550.,12.,-1485.),"fov":52.},
	{"id":"station_platform","eye":Vector3(-355.,2.4,-917.),"look":Vector3(-386.,7.5,-943.),"fov":54.},
	{"id":"avenue","eye":Vector3(-423.,1.69,-440.),"look":Vector3(-399.,6.,-490.),"fov":54.},
	{"id":"north","eye":Vector3(-260,144,-601),"look":Vector3(-634,14,-1020),"fov":56.},
	{"id":"lake_air","eye":Vector3(-1248,85,-1260),"look":Vector3(-1491,4,-1440),"fov":56.},
	{"id": "aerial_south", "eye": Vector3(20.0, 92.0, 248.0), "look": Vector3(28.0, 0.0, -22.0), "fov": 58.0},
	{"id": "aerial_axis", "eye": Vector3(0.0, 26.0, 76.0), "look": Vector3(0.0, 5.0, -34.0), "fov": 62.0},
	{"id": "aerial_zijing", "eye": Vector3(112.0, 58.0, -40.0), "look": Vector3(172.0, 0.0, -112.0), "fov": 55.0},
	{"id": "aerial_west", "eye": Vector3(-74.0, 46.0, 118.0), "look": Vector3(-122.0, 0.0, 58.0), "fov": 56.0},
	{"id": "aerial_east", "eye": Vector3(105.0, 56.0, 122.0), "look": Vector3(160.0, 10.0, 8.0), "fov": 58.0},
	{"id": "shuimu_close", "eye": Vector3(-39.5, 1.7, -3.5), "look": Vector3(-46.0, 3.0, -28.0), "fov": 70.0},
	{"id": "lotus_bridge", "eye": Vector3(-120.0, 2.72, -88.5), "look": Vector3(-120.0, 4.4, -112.0), "fov": 70.0},
	# —— 校外延伸区：街道、清华西门、圆明园 ——
	{"id": "aerial_street", "eye": Vector3(-132.0, 64.0, 96.0), "look": Vector3(-214.0, 0.0, -24.0), "fov": 58.0},
	{"id": "street_level", "eye": Vector3(-180.9, 1.65, 84.0), "look": Vector3(-199.0, 3.0, 24.0), "fov": 68.0},
	{"id": "west_gate_from_road", "eye": Vector3(-186.5, 1.65, 12.5), "look": Vector3(-176.0, 4.4, 12.0), "fov": 74.0},
	{"id": "aerial_ymy_east", "eye": Vector3(-120.0, 96.0, 112.0), "look": Vector3(-372.0, 0.0, -34.0), "fov": 60.0},
	{"id": "aerial_haiyantang", "eye": Vector3(-338.0, 30.0, 8.0), "look": Vector3(-338.0, 4.0, -72.0), "fov": 60.0},
	{"id": "aerial_huanghuazhen", "eye": Vector3(-426.0, 58.0, 4.0), "look": Vector3(-426.0, 0.0, -63.0), "fov": 58.0},
	{"id": "aerial_fuhai", "eye": Vector3(-360.0, 52.0, 188.0), "look": Vector3(-468.0, 0.0, 92.0), "fov": 60.0},
	{"id": "aerial_ymy_pano", "eye": Vector3(-232.0, 150.0, 200.0), "look": Vector3(-420.0, 0.0, -40.0), "fov": 62.0},
	# —— 海淀全区：五道口 / 中关村 / 北大 / 颐和园 / 上地 ——
	{"id": "aerial_wudaokou", "eye": Vector3(348.0, 96.0, 16.0), "look": Vector3(348.0, 5.0, 150.0), "fov": 62.0},
	{"id": "aerial_techpark", "eye": Vector3(284.0, 82.0, 196.0), "look": Vector3(284.0, 0.0, 28.0), "fov": 60.0},
	{"id": "street_wudaokou", "eye": Vector3(346.5, 1.65, 58.0), "look": Vector3(348.0, 10.5, 140.0), "fov": 68.0},
	{"id": "aerial_zgc", "eye": Vector3(142.0, 132.0, 232.0), "look": Vector3(305.0, 0.0, 232.0), "fov": 58.0},
	{"id": "aerial_pku", "eye": Vector3(-186.0, 96.0, 348.0), "look": Vector3(-72.0, 0.0, 248.0), "fov": 60.0},
	{"id": "aerial_weiminghu", "eye": Vector3(-128.0, 34.0, 302.0), "look": Vector3(-38.0, 10.0, 246.0), "fov": 62.0},
	{"id": "aerial_summer_palace", "eye": Vector3(-566.0, 150.0, 232.0), "look": Vector3(-800.0, 0.0, 72.0), "fov": 62.0},
	{"id": "aerial_kunming", "eye": Vector3(-656.0, 96.0, 238.0), "look": Vector3(-790.0, 4.0, 120.0), "fov": 62.0},
	{"id": "street_pku_gate", "eye": Vector3(-188.0, 1.65, 228.0), "look": Vector3(-164.0, 5.2, 230.0), "fov": 70.0},
	{"id": "street_summer_gate", "eye": Vector3(-572.0, 1.65, 40.0), "look": Vector3(-604.0, 6.5, 40.0), "fov": 70.0},
	{"id": "aerial_shangdi", "eye": Vector3(-292.0, 142.0, -346.0), "look": Vector3(-418.0, 0.0, -468.0), "fov": 62.0},
	{"id": "street_shangdi", "eye": Vector3(-430.6, 1.65, -318.0), "look": Vector3(-410.0, 15.0, -470.0), "fov": 68.0},
	{"id": "aerial_software_park", "eye": Vector3(-410.0, 96.0, -420.0), "look": Vector3(-490.0, 0.0, -558.0), "fov": 60.0},
	{"id": "aerial_shangdi_park", "eye": Vector3(-324.0, 56.0, -546.0), "look": Vector3(-324.0, 0.0, -566.0), "fov": 70.0},
]

# 室内机位：用于验证所有建筑都可进入（id / 相机位置 / 观察目标 / 视场角）
const INDOOR_SHOTS := [
	{"id": "in_xuetang_door", "eye": Vector3(36.0, 1.62, 58.5), "look": Vector3(36.0, 2.6, 50.0), "fov": 70.0},
	{"id": "in_xuetang", "eye": Vector3(36.0, 2.62, 49.6), "look": Vector3(36.0, 3.2, 38.0), "fov": 74.0},
	{"id": "in_auditorium_door", "eye": Vector3(0.0, 1.62, -16.5), "look": Vector3(0.0, 3.4, -22.0), "fov": 70.0},
	{"id": "in_auditorium", "eye": Vector3(0.0, 3.38, -24.5), "look": Vector3(0.0, 3.6, -40.0), "fov": 76.0},
	{"id": "in_auditorium_rear", "eye": Vector3(0.0, 2.95, -21.4), "look": Vector3(0.0, 4.4, -38.0), "fov": 76.0},
	{"id": "in_library_door", "eye": Vector3(54.0, 1.62, -22.4), "look": Vector3(54.0, 2.8, -30.0), "fov": 70.0},
	{"id": "in_library", "eye": Vector3(54.0, 2.47, -32.0), "look": Vector3(62.0, 2.5, -40.0), "fov": 74.0},
	{"id": "in_main_door", "eye": Vector3(160.0, 3.12, 29.6), "look": Vector3(160.0, 3.8, 22.0), "fov": 70.0},
	{"id": "in_main", "eye": Vector3(160.0, 3.12, 19.0), "look": Vector3(160.0, 3.6, 1.0), "fov": 76.0},
	{"id": "in_gongzi_door", "eye": Vector3(-90.0, 1.62, -12.2), "look": Vector3(-90.0, 2.5, -17.0), "fov": 70.0},
	{"id": "in_gongzi", "eye": Vector3(-90.0, 2.09, -19.6), "look": Vector3(-90.0, 2.3, -31.0), "fov": 74.0},
	{"id": "in_gongzi_back", "eye": Vector3(-87.5, 2.09, -31.9), "look": Vector3(-90.0, 2.2, -34.6), "fov": 74.0},
	{"id": "in_dorm_door", "eye": Vector3(146.0, 1.62, -86.4), "look": Vector3(146.0, 2.5, -90.0), "fov": 70.0},
	{"id": "in_dorm", "eye": Vector3(148.4, 2.12, -93.0), "look": Vector3(144.6, 1.7, -101.6), "fov": 76.0},
	{"id": "in_dining_door", "eye": Vector3(146.0, 1.62, -131.4), "look": Vector3(146.0, 2.8, -135.4), "fov": 72.0},
	{"id": "in_dining", "eye": Vector3(146.0, 2.12, -135.8), "look": Vector3(146.0, 1.8, -148.6), "fov": 78.0},
	{"id": "in_newxuetang_door", "eye": Vector3(84.0, 1.62, 58.6), "look": Vector3(84.0, 4.4, 52.0), "fov": 70.0},
	{"id": "in_newxuetang", "eye": Vector3(84.0, 2.54, 50.51), "look": Vector3(88.6, 3.0, 36.0), "fov": 74.0},
	{"id": "in_shuimu", "eye": Vector3(-46.0, 2.17, -31.9), "look": Vector3(-46.0, 2.3, -25.0), "fov": 78.0},
	{"id": "in_lotus", "eye": Vector3(-120.0, 2.17, -116.0), "look": Vector3(-120.0, 2.6, -108.0), "fov": 76.0},
]

var mats: Mats
var world: CampusWorld
var gates
var player: PlayerController
var hud: CampusHud
var boot_layer: CanvasLayer
var progress:ProgressBar

var _shot_mode := false
var _selftest := false
var _shot_ui := ""
var _shot_dir := "user://shots"
var _shot_times: Array = [0]
var _shot_only: Array = []
var _shot_hud := false
var _shot_extras := false
var _shot_indoors := false
var _shot_frames := 24
var _shot_size := Vector2i.ZERO
var _mouse_free := false
var _boot_status:Label
var _boot_stamp:Label
var _input_ready := false
var window_guard:=preload("res://scripts/window_guard.gd").new()
var atlas
var atlas_open:=false
var _frozen_before_atlas:=false
var _atlas_start:=false
var _atlas_shots:=false
var _atlas_mouse:=false
const Bookmark=preload("res://scripts/bookmark.gd")
var life=preload("res://scripts/life.gd").new()
var daylight:=preload("res://scripts/daylight.gd").new()
var ambience:=preload("res://scripts/ambience.gd").new()


func _ready() -> void:
	_parse_args()
	get_window().title="都市漫记 · 北京海淀    /    "+str(ProjectSettings.get_setting("application/config/version",""))
	add_child(window_guard)
	window_guard.install(self)
	if _shot_mode and _shot_size != Vector2i.ZERO:
		DisplayServer.window_set_size(_shot_size)
	get_tree().paused=true
	get_viewport().disable_3d=true
	_show_boot()
	await get_tree().process_frame
	await get_tree().process_frame

	var t0 := Time.get_ticks_msec()
	var cached:="res://assets/streets.scn"
	var fast:=ResourceLoader.exists(cached) and not OS.get_cmdline_user_args().has("--rebuild")
	mats=Mats.new(fast)
	preload("res://scripts/scene_lettering.gd").install(self)
	var t1:=Time.get_ticks_msec()
	if fast:
		ResourceLoader.load_threaded_request(cached,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)
		var pct:=[]
		while ResourceLoader.load_threaded_get_status(cached,pct)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			progress.value=maxf(progress.value,4.+float(pct[0])*24.)
			await get_tree().process_frame
		var scene:PackedScene=ResourceLoader.load_threaded_get(cached)
		if scene:
			await load_stage(30,"沿途建筑与街道")
			world=scene.instantiate()
			world.restore(mats)
			add_child(world)
			print("[Bake] ready · vehicles ",world.vehicles.size()," / walkers ",world.walkers.size())
		else:
			mats=Mats.new()
	if not world:
		world=CampusWorld.new()
		world.name="Campus"
		add_child(world)
		world.build(mats)
	if "--old-parks" not in OS.get_cmdline_user_args():
		preload("res://scripts/garden_restore.gd").clear(world)
	if world.has_node("DistantMountains"):world.get_node("DistantMountains").visible=false
	await load_stage(37,"北部山脊与公路")
	world.add_relief()
	world.north=preload("res://scripts/north_ground.gd").new()
	world.north.build(world)
	preload("res://scripts/verge.gd").install(world)
	preload("res://scripts/jingzhang.gd").install(world,world.north)
	if OS.get_cmdline_user_args().has("--autumn"):world.weather=1
	if OS.get_cmdline_user_args().has("--rain"):world.weather=2
	if OS.get_cmdline_user_args().has("--shower"):world.weather=3
	world.apply_time(world.time_index)
	var overview:=PackedVector2Array()
	for j in range(0,world.north.road.size(),6):overview.append(world.north.road[j])
	world.map_data.north_route=overview
	await load_stage(44,"草地、车流和自动门")
	var t2 := Time.get_ticks_msec()
	print("[Campus] materials %d ms · world %d ms · total %d ms" % [t1 - t0, t2 - t1, t2 - t0])

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.north=world.north
	player.setup_bike(mats)
	preload("res://scripts/southern_grass.gd").install(world,player)
	preload("res://scripts/scrub.gd").install(world,player)
	preload("res://scripts/autumn.gd").install(world,player)
	preload("res://scripts/north_traffic.gd").install(world,player,world.north)
	gates=preload("res://scripts/auto_gates.gd").install(world,player)

	hud = CampusHud.new()
	hud.name = "Hud"
	add_child(hud)
	hud.setup(mats, world, player)
	player.wall_guide.notice.connect(func(msg:String):hud.show_toast(msg,3.))
	add_child(daylight)
	daylight.setup(world,player,hud)
	window_guard.build_menu()
	await load_stage(49,"湖畔风声与环境音")
	add_child(ambience)
	var sound_test:=_shot_mode and OS.get_cmdline_user_args().has("--recovery-test") and OS.get_cmdline_user_args().has("--window-test")
	var mute_test:=(_shot_mode and not sound_test) or _selftest
	ambience.setup(world,player,mute_test)
	preload("res://scripts/showers.gd").install(world,player,ambience)
	await load_stage(55,"院落和校园")
	await life.install(self)
	hud.book.bind(self)
	var foley:=preload("res://scripts/local_sound.gd").new()
	add_child(foley)
	foley.install(world,player,ambience,mute_test)
	hud.landmark_selected.connect(_on_landmark_selected)
	hud.time_requested.connect(_on_time_requested)

	# Don't compile and draw the campus first when the trip starts on the lake.
	var entry_flags:=Array(OS.get_cmdline_user_args()).filter(func(arg:String):return arg not in ["--safe","--high","--balanced","--rain","--autumn","--shower"])
	var valley_id:=7 if "--taiwoo" in entry_flags else (11 if "--haituo" in entry_flags else (15 if "--fish" in entry_flags else 2))
	var valley_start:=valley_id!=2 or entry_flags.is_empty() or entry_flags.has("--valley")
	var lake_start:=entry_flags.has("--lake")
	var park_id:=15 if "--ruins" in entry_flags else (142 if "--summer" in entry_flags else -1)
	if valley_start:
		var valley_entry:=preload("res://scripts/ne_sites.gd").landing(valley_id)
		player.set_view(valley_entry,valley_entry+Vector3.FORWARD)
	elif park_id>=0:
		if park_id==15:player.set_view(Landmarks.LIST[15].view,Landmarks.LIST[15].look)
		else:player.set_view(preload("res://scripts/palace_sites.gd").landing(0),preload("res://scripts/palace_sites.gd").STOPS[0][3])
	elif lake_start:
		var berth:=preload("res://scripts/lake_sites.gd").landing(0)
		player.set_view(berth,berth+Vector3.FORWARD)
	await load_stage(100,"地图与行记已就绪")
	get_viewport().disable_3d=false
	await get_tree().process_frame
	get_tree().paused=false
	if boot_layer != null:
		boot_layer.queue_free()
		boot_layer = null
	await get_tree().process_frame

	player.arrived.connect(func():hud.show_toast("已到海坨山草甸" if player.branch==8 else "已回到海坨山谷" if player.branch==9 else "已到云岫台" if player.branch==6 else "已回到南坡梯田" if player.branch==7 else "已到瞭望台木梯下" if player.branch==4 else "已回到北岭登山口" if player.branch==5 else "已走完西山道" if player.branch>=2 else "已抵达望京楼    按 Enter 登楼远眺",4.))
	if _shot_mode:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--travel-soak="):
				await preload("res://scripts/travel_soak.gd").new().run(self)
				get_tree().quit(0 if failures.is_empty() else 2)
				return
	if _shot_mode and OS.get_cmdline_user_args().has("--gardens-test"):
		await preload("res://scripts/palace_check.gd").new().run(self)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--valley-test"):
		await preload("res://scripts/ne_check.gd").new().run(self)
		await life.highlands.lift.verify(self)
		print("[Highlands] failures ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--lake-test"):
		await preload("res://scripts/lake_check.gd").new().run(self)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--city-test"):
		await preload("res://scripts/city_check.gd").new().run(self)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--west-test"):
		await preload("res://scripts/west_check.gd").new().run(self)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--shop-test"):
		await preload("res://scripts/shop_check.gd").new().run(self)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--map-test"):
		await preload("res://scripts/scenery_check.gd").new().run(self)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--window-test"):
		if OS.get_cmdline_user_args().has("--recovery-test"):await preload("res://scripts/recovery_check.gd").new().run(self)
		elif OS.get_cmdline_user_args().has("--endurance"):await _endurance()
		else:await _window_test()
		return
	player.tour_ended.connect(func(complete:bool):hud.show_toast(("已骑完西山道" if player.western_tour else ("已到达沙河" if player.reverse_route else "已到达延庆")) if complete else "前方有障碍，请手动接管",4.))
	if _shot_mode and OS.get_cmdline_user_args().has("--lens-test"):
		await preload("res://scripts/lens_check.gd").new().run(self)
		print("[LensQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--lantern-test"):
		await preload("res://scripts/lantern_check.gd").new().run(self)
		print("[LanternQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--dinner-test"):
		await preload("res://scripts/dinner_check.gd").new().run(self)
		print("[DinnerQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--roam-test"):
		await preload("res://scripts/roam_check.gd").new().run(self)
		print("[RoamQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--ferry-test"):
		await preload("res://scripts/skiff_check.gd").new().run(self)
		if OS.get_cmdline_user_args().has("--ferry-scenes"):
			life.ferry.set_process(true)
			player.test_drive=Vector2.ZERO
			await preload("res://scripts/skiff_check.gd").new().photos(self)
		print("[FerryQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--ferry-scenes"):
		await preload("res://scripts/skiff_check.gd").new().photos(self)
		print("[Skiff] done")
		get_tree().quit()
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--render-budget"):
		await preload("res://scripts/render_budget.gd").new().run(self)
		get_tree().quit()
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--field-test"):
		await preload("res://scripts/field_check.gd").new().run(self)
		print("[FieldQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--field"):
		await preload("res://scripts/field_test.gd").run(self)
		print("[Field] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 3)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--visit-test"):
		await preload("res://scripts/visit_check.gd").run(self)
		print("[VisitQA] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--life"):
		await preload("res://scripts/life_test.gd").run(self)
		print("[Visit] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--journey"):
		await preload("res://scripts/journey_test.gd").run(self)
		print("[Journey] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--ride"):
		await _test_ride()
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--wall-guide"):
		await preload("res://scripts/wall_guide_test.gd").run(self)
		print("[Guided] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--walls"):
		await preload("res://scripts/wall_test.gd").run(self)
		print("[Walls] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--gates"):
		await preload("res://scripts/gate_test.gd").run(self)
		print("[Gates] done ",failures)
		get_tree().quit(0 if failures.is_empty() else 2)
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--climb"):
		await _climb()
		return
	if _shot_mode and OS.get_cmdline_user_args().has("--audit"):
		await _audit()
		return
	if _selftest:
		await _run_selftest()
		return

	if _shot_mode:
		player.frozen = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await _run_shots()
		return

	var sunset_walk:=OS.get_cmdline_user_args().has("--baiwang")
	var start_bike:=OS.get_cmdline_user_args().has("--ride-start")
	var start_yq:=OS.get_cmdline_user_args().has("--yanqing")
	var start_wall:=OS.get_cmdline_user_args().has("--greatwall")
	if not lake_start and not valley_start and park_id<0:_focus_landmark(59 if start_bike else (39 if sunset_walk else (54 if start_yq else (53 if start_wall else START_INDEX))), false, false)
	var wall_start:=OS.get_cmdline_user_args().has("--walk-wall")
	var pass_start:=OS.get_cmdline_user_args().has("--walk-pass")
	if wall_start or pass_start:_focus_landmark(50 if pass_start else 52,false,false)
	if start_bike:
		var n=world.north
		player.set_view(n.location(10,-1.93)+Vector3.UP*.1,n.location(45,-1.93)+Vector3.UP*2.7)
		player.toggle_bike()
		player.toggle_bike_camera()
		player.begin_tour()
	if sunset_walk or start_wall or wall_start:daylight.go_preset(1)
	if OS.get_cmdline_user_args().has("--night"):daylight.go_preset(2)
	if OS.get_cmdline_user_args().has("--dawn"):daylight.go_preset(3)
	if start_bike and OS.get_cmdline_user_args().has("--evening-trip"):daylight.start_journey()
	if (wall_start or pass_start) and not start_bike:
		player.wall_guide.toggle(player,false)
	_input_ready = true
	_mouse_free = false
	_update_mouse()
	if window_guard.inactive:window_guard.pause()
	if _atlas_start:_toggle_atlas()
	else:
		for flag in OS.get_cmdline_user_args():
			if flag.begins_with("--wildlife="):
				for j in life.lens.FIELD_STOPS.size():
					if life.lens.FIELD_STOPS[j][0]==flag.trim_prefix("--wildlife="):
						life.lens.frame_stop(j)
						return
			if flag.begins_with("--roam="):
				var route:=preload("res://scripts/routes.gd").index_of(flag.trim_prefix("--roam="))
				if route>=0:
					preload("res://scripts/routes.gd").arrive(life,route)
					return
			if flag=="--indoors":
				life.stop_at("farm_house")
				life.guide(1)
				return
			if flag.begins_with("--visit=") and life.stops.has(flag.trim_prefix("--visit=")):
				life.stop_at(flag.trim_prefix("--visit="))
				return
		if OS.get_cmdline_user_args().has("--city"):
			hud.skip_intro()
			preview_stop("city",0)
			hud.book.map.region_focus(113)
		elif park_id>=0:
			hud.skip_intro()
			if park_id==15:_focus_landmark(15,true,true)
			else:preload("res://scripts/palace_sites.gd").arrive(life,0)
		elif valley_start:
			hud.skip_intro()
			preview_stop("valley",valley_id)
			if valley_id==2:hud.book.map.region_focus(124)
		elif lake_start:
			hud.skip_intro()
			preview_stop("lake",0)
		elif OS.get_cmdline_user_args().has("--west"):
			hud.skip_intro()
			preview_stop("west",0)
			hud.book._region(101)
		elif OS.get_cmdline_user_args().has("--places"):
			preload("res://scripts/routes.gd").arrive(life,0)
			life.guide(0)
		else:hud.play_intro()


# ============================================================ boot overlay

func load_stage(percent:int,stage:String)->void:
	if boot_layer==null:return
	progress.value=percent
	_boot_status.text=stage
	_boot_stamp.text="%d  %%"%percent
	await get_tree().process_frame
	if percent==68 and _shot_mode and OS.get_cmdline_user_args().has("--cover"):
		DirAccess.make_dir_recursive_absolute(_shot_dir)
		await _capture("opening")

func _show_boot() -> void:
	boot_layer = CanvasLayer.new()
	boot_layer.layer = 50
	add_child(boot_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.047, 0.068, 1.0)
	boot_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var image:=Image.new()
	var flags:=OS.get_cmdline_user_args()
	var frame:="westland"
	var title:="昆明湖 · 万寿山"
	for view in [["--valley","126","槐溪村"],["--taiwoo","132","太舞小镇"],["--haituo","138","海坨草甸"],["--ruins","149","圆明园 · 大水法"],["--lake","116","芦雪潭"],["--fish","139","芦雪潭 · 南埠"]]:
		if view[0] in flags:
			frame=view[1]
			title=view[2]
			break
	var cover:="res://field/"+frame+".bin"
	if not FileAccess.file_exists(cover):
		cover="res://field/126.bin"
		title="槐溪村 · 栗香小院"
	if FileAccess.file_exists(cover) and image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(cover))==OK:
		var photo:=TextureRect.new()
		photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.texture=ImageTexture.create_from_image(image)
		bg.add_child(photo)
		photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var veil:=TextureRect.new()
		var grad:=GradientTexture2D.new()
		grad.gradient=Gradient.new()
		grad.gradient.offsets=PackedFloat32Array([.0,.22,.53,.88,1.])
		grad.gradient.colors=PackedColorArray([Color("071c1df4"),Color("092024d6"),Color("101b2248"),Color("122a3212"),Color("07161935")])
		grad.width=768
		grad.fill_from=Vector2(.0,1.)
		grad.fill_to=Vector2(.865,.061)
		veil.texture=grad
		veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		bg.add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v:=VBoxContainer.new()
	bg.add_child(v)
	v.anchor_left=.078
	v.anchor_right=.432
	v.anchor_top=.17
	v.anchor_bottom=.87
	v.alignment=BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation",10)
	var serif:Font=load("res://assets/fonts/NotoSerifSC-VF.ttf")
	var sans:Font=load("res://assets/fonts/NotoSansSC-VF.ttf")
	var book:=Mats.text_face(serif,680)
	var type:=Mats.text_face(sans,520)
	var signature:=HBoxContainer.new()
	signature.add_theme_constant_override("separation",17)
	v.add_child(signature)
	var badge:=TextureRect.new()
	badge.texture=load("res://field/emblem.png")
	badge.custom_minimum_size=Vector2(94,94)
	badge.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	signature.add_child(badge)
	var typeblock:=VBoxContainer.new()
	typeblock.alignment=BoxContainer.ALIGNMENT_CENTER
	typeblock.add_theme_constant_override("separation",0)
	signature.add_child(typeblock)
	_boot_line(typeblock,"都  市  漫  记",book,31,Color("ffdf9f"))
	_boot_line(typeblock,"第 一 卷   /   园 林 与 山 谷   /   "+str(ProjectSettings.get_setting("application/config/version","")),type,16,Color("cedecc"))
	_boot_line(v,"北京海淀",book,79,Color("fffcf1"))
	_boot_line(v,"沿长廊赏画，去湖边等一尾鱼。",type,25,Color("f5f0e2"))
	var space:=Control.new()
	space.custom_minimum_size=Vector2(.0,52.)
	v.add_child(space)
	var row:=HBoxContainer.new()
	v.add_child(row)
	_boot_status=_boot_line(row,"载入街区和山林",type,19,Color("e4e9dd"))
	_boot_status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_boot_stamp=_boot_line(row,"",type,18,Color("efcc91"))
	progress=ProgressBar.new()
	progress.custom_minimum_size=Vector2(450,5)
	progress.show_percentage=false
	var fill:=StyleBoxFlat.new()
	fill.bg_color=Color("eac790")
	var bg_style:=StyleBoxFlat.new()
	bg_style.bg_color=Color("24333d")
	progress.add_theme_stylebox_override("fill",fill)
	progress.add_theme_stylebox_override("background",bg_style)
	v.add_child(progress)
	progress.value_changed.connect(func(amount:float):_boot_stamp.text="%d  %%"%int(amount))
	var note:=_boot_line(bg,title+"     /     实机取景",type,18,Color("fcf6e1"))
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	note.position-=Vector2(73.,48.)

func _boot_line(owner_node:Control,content:String,face:Font,pt:int,ink:Color)->Label:
	var line:=Label.new()
	line.text=content
	line.add_theme_font_override("font",face)
	line.add_theme_font_size_override("font_size",pt)
	line.add_theme_color_override("font_color",ink)
	line.add_theme_color_override("font_shadow_color",Color(0.,.025,.034,.5))
	line.add_theme_constant_override("shadow_offset_y",2)
	line.add_theme_constant_override("shadow_outline_size",4)
	owner_node.add_child(line)
	return line


# ============================================================ input

func _toggle_atlas()->void:
	atlas_open=not atlas_open
	ambience.aerial=atlas_open
	if atlas_open:
		life.reset()
		for b in life.acoustics.NAMES:
			AudioServer.set_bus_mute(AudioServer.get_bus_index(b),true)
		_atlas_mouse=_mouse_free
		if hud.guide_visible:_set_guide(false)
		if hud.bigmap_visible:_set_bigmap(false)
		hud.skip_intro()
		_frozen_before_atlas=player.frozen
		player.frozen=true
		world.visible=false
		world.process_mode=Node.PROCESS_MODE_DISABLED
		hud.visible=false
		if not atlas:
			atlas=preload("res://scripts/atlas.gd").new()
			add_child(atlas)
			atlas.setup(mats.get_font("sans_bold"),mats.get_font("title"),world.get_node("WesternHills").material_override)
		var near_id:=hud.near_index if hud.near_index>=0 else hud.active_index
		if near_id>=0:
			if near_id<=13:atlas.go(0)
			elif near_id<=22:atlas.go(1)
			elif near_id in [26,27]:atlas.go(3)
			elif near_id in [28,29,30]:atlas.go(2)
			elif near_id in [31,32]:atlas.go(4)
			elif near_id in [33,34,35]:atlas.go(5)
			elif near_id==36:atlas.go(6)
			elif near_id>=62:atlas.go([20,23,23,22,20,19,19,20][mini(near_id-62,7)])
			elif near_id==61:atlas.go(15)
			elif near_id>=42:atlas.go([12,13,14,15,16,17,18,18,19,19,20,20,21,22,22,23,23,15,20][mini(near_id-42,18)])
			elif near_id>=39:atlas.go(11)
			elif near_id>=37:atlas.go(7)
		atlas.visible=true
		atlas.aerial.visible=true
		atlas.cam.make_current()
		if not _shot_mode: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	else:
		atlas.visible=false
		atlas.aerial.visible=false
		world.visible=true
		world.process_mode=Node.PROCESS_MODE_INHERIT
		hud.visible=true
		player.frozen=_frozen_before_atlas
		player.camera.make_current()
		_mouse_free=_atlas_mouse
		_update_mouse()

func _input(event:InputEvent)->void:
	if _input_ready and not atlas_open and not window_guard.active and not _shot_mode:
		if hud.bigmap_visible:
			# Let the search field own text input, including Chinese IME.
			# No gameplay action or previous hotkey should run behind this panel.
			if event is InputEventKey and event.pressed and not event.echo:
				if event.keycode==KEY_ESCAPE or (event.keycode==KEY_M and not hud.book.findbox.has_focus()):
					_set_bigmap(false)
					get_viewport().set_input_as_handled()
				elif not event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed and hud.book.select_key(event.keycode):
					get_viewport().set_input_as_handled()
				elif event.keycode==KEY_F12:
					_save_screenshot()
					get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_M and not event.ctrl_pressed and not event.alt_pressed:
			if life.fishing:life.fishing.cancel()
			if life.lake.skiff.passage:life.lake.skiff.read_key(event)
			else:preview_stop("nearest",-1)
			get_viewport().set_input_as_handled()
			return
		if life.consume(event):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey:
		if event.alt_pressed or (event.ctrl_pressed and event.keycode in [KEY_Q,KEY_BACKSPACE]) or event.keycode==KEY_F11:return
		if event.keycode==KEY_ESCAPE and (atlas_open or not (hud and (hud.guide_visible or hud.bigmap_visible))):return
	if _input_ready and atlas_open:
		if event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_F10:_toggle_atlas()
				KEY_ENTER,KEY_KP_ENTER:
					if atlas.selected<atlas.STREET_IDS.size() and atlas.STREET_IDS[atlas.selected]>=0:
						var destination:int=atlas.STREET_IDS[atlas.selected]
						_toggle_atlas()
						preview_stop("landmark",destination)
				KEY_F11:_toggle_fullscreen()
				KEY_F12:_save_screenshot()
		if atlas_open:atlas.control(event)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not _input_ready or _shot_mode:
		return
	if event is InputEventKey:
		var k: InputEventKey = event
		if not k.pressed or k.echo:
			return
		hud.skip_intro()
		_handle_key(k.keycode,k.ctrl_pressed,k.shift_pressed)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not hud.guide_visible and not hud.bigmap_visible:
				hud.skip_intro()
				_mouse_free = false
				_update_mouse()


func _handle_key(keycode: int,ctrl:=false,shift:=false) -> void:
	if hud.bigmap_visible and keycode not in [KEY_M,KEY_ESCAPE,KEY_F12]:return
	if ctrl and keycode==KEY_F9:
		Bookmark.store(self)
		return
	if ctrl and keycode==KEY_F10:return
	if keycode==KEY_T and shift and not ctrl:
		daylight.toggle()
		return
	if ctrl and keycode==KEY_T:
		daylight.set_weather((world.weather+1)%4)
		hud.show_toast(["晴日    树影与蓝天","深秋    红叶与金色山谷","雨后    湿路与远雾","山雨    雨声与水纹"][world.weather])
		return
	if keycode==KEY_INSERT or keycode==KEY_QUOTELEFT or (ctrl and keycode==KEY_E):
		if hud.guide_visible or hud.bigmap_visible:return
		player.toggle_bike()
		hud.show_toast("电动车    W 加速  ·  A/D 转向  ·  空格刹车  ·  C 切视角" if player.riding else "已下车    按 Ctrl + E 再次骑行",3.)
		return
	if keycode==KEY_C and player.riding:
		player.toggle_bike_camera()
		return
	match keycode:
		KEY_ESCAPE:
			if hud.guide_visible:
				_set_guide(false)
			elif hud.bigmap_visible:
				_set_bigmap(false)
			else:
				_mouse_free = not _mouse_free
				_update_mouse()
		KEY_SLASH:
			hud.toggle_controls()
		KEY_G:
			_set_guide(not hud.guide_visible)
		KEY_M:
			_set_bigmap(not hud.bigmap_visible)
		KEY_T:
			_on_time_requested((daylight.preset+1)%4)
		KEY_TAB:
			if not hud.guide_visible and not hud.bigmap_visible: hud.toggle_hidden()
		KEY_ENTER,KEY_KP_ENTER:
			if hud.bigmap_visible or hud.guide_visible:return
			if player.riding:
				if player.touring:
					player.touring=false
					player.bike_speed=0.
					hud.show_toast("已停车    Enter 继续")
				elif player.begin_tour(Input.is_key_pressed(KEY_SHIFT)):
					hud.show_toast((("西山道 · 返程" if player.reverse_route else "西山道 · 进山") if player.western_tour else ("正在骑往沙河" if player.reverse_route else "正在骑往延庆"))+"    Shift 加速    Enter 停车    WASD 接管",3.)
				else:hud.show_toast("请回到西山道或沙河至延庆的公路    M 打开地图")
			elif player.balcony or player.on_summit():
				player.toggle_balcony()
				hud.show_toast("楼上观景    鼠标转向    滚轮变焦    Enter 下楼" if player.balcony else "已回到楼下")
			elif player.guided:
				player.guided=false
				hud.show_toast("已暂停登山")
			elif not player.flying and player.wall_guide.toggle(player,Input.is_key_pressed(KEY_SHIFT)):
				_mouse_free=false
				_update_mouse()
			elif player.west_hike(Input.is_key_pressed(KEY_SHIFT)) or player.begin_hike(world.map_data.get("trails",[]),int(Input.is_key_pressed(KEY_SHIFT))):
				_mouse_free=false
				_update_mouse()
				hud.show_toast(("海坨山道" if player.branch>=8 else "槐溪山道" if player.branch>=6 else "北岭步道" if player.branch>=4 else "西山道" if player.branch>=2 else ("北脊支路" if player.branch else "东门主路"))+"    Shift 加速    Enter 暂停    WASD 接管",3.)
			else:
				hud.show_toast("请回到山路上，或按 M 选择西山、百望山和长城步道")
		KEY_END:
			ambience.muted=not ambience.muted
			player.bike.muted=ambience.muted
			hud.show_toast("已关闭环境声" if ambience.muted else "已开启环境声")
		KEY_F9:
			player.toggle_flight()
			hud.show_toast("自由飞行    空格上升    Ctrl 下降    Shift 加速    F9 返回起点" if player.flying else "已回到起飞位置")
		KEY_F10:
			_toggle_atlas()
		KEY_F11:
			_toggle_fullscreen()
		KEY_F12:
			if hud.guide_visible or hud.bigmap_visible:_save_screenshot()
			else:life.shoot(not life.photograph)
		_:
			pass


func _update_mouse() -> void:
	var capture:bool = life.modal=="" and not window_guard.inactive and not window_guard.active and (not _shot_mode) and (not _mouse_free) and (not hud.guide_visible) and (not hud.bigmap_visible)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	hud.set_mouse_captured(capture)


func _set_guide(open: bool) -> void:
	if open and hud.bigmap_visible:
		hud.set_bigmap_visible(false)
	hud.set_guide_visible(open)
	if open:
		_mouse_free = false
	_update_mouse()


func _set_bigmap(open: bool) -> void:
	if open and hud.guide_visible:
		hud.set_guide_visible(false)
	hud.set_bigmap_visible(open)
	_update_mouse()


func _on_landmark_selected(index:int)->void:
	preview_stop("landmark",index)

func preview_stop(kind:String,id:int)->void:
	if atlas_open:_toggle_atlas()
	if hud.guide_visible:hud.set_guide_visible(false)
	if life.modal!="":life.close()
	if life.decorating():life.yard.editor.stop()
	var slot:int=-1
	match kind:
		"landmark":slot=id
		"roam":slot=70+id
		"visit":slot=80+id
		"wildlife":slot=90+id
		"shop":slot=98+id
		"west":slot=101+id
		"city":slot=113+id
		"garden":slot=preload("res://scripts/palace_sites.gd").FIRST+id
		"valley":slot=preload("res://scripts/ne_sites.gd").FIRST+id
		"lake":slot=preload("res://scripts/lake_sites.gd").FIRST+id
		"bookmark":slot=preload("res://scripts/scenery_index.gd").COUNT
	hud.set_bigmap_visible(true,slot)
	_update_mouse()

func travel_from_map(slot:int)->void:
	if not hud.bigmap_visible or not hud.book.visible or slot!=hud.book.selected:return
	if slot<0 or slot>=hud.book.rows.size():return
	if slot==preload("res://scripts/scenery_index.gd").COUNT:
		# Returning needs a fresh physics query. Do not close a failed return silently.
		if not Bookmark.recall(self):hud.book.tips.text="此处暂时无法落脚。请换一个地点。"
		return
	_set_bigmap(false)
	if slot<70:_focus_landmark(slot,true,true)
	elif slot<80:preload("res://scripts/routes.gd").arrive(life,slot-70)
	elif slot<90:life.stop_at(life.guide_ids[slot-80])
	elif slot<98:life.lens.frame_stop(slot-90)
	elif slot<101:life.market.arrive(slot-98)
	elif slot<113:world.west.arrive(slot-101)
	elif slot<preload("res://scripts/lake_sites.gd").FIRST:preload("res://scripts/city_district.gd").arrive(life,slot-113)
	elif slot<preload("res://scripts/ne_sites.gd").FIRST:life.lake.arrive(slot-preload("res://scripts/lake_sites.gd").FIRST)
	elif slot<preload("res://scripts/palace_sites.gd").FIRST:preload("res://scripts/ne_sites.gd").arrive(life,slot-preload("res://scripts/ne_sites.gd").FIRST)
	else:preload("res://scripts/palace_sites.gd").arrive(life,slot-preload("res://scripts/palace_sites.gd").FIRST)
	hud.book.entered(slot)


func _focus_landmark(index: int, feedback: bool, close_guide: bool) -> void:
	if index < 0 or index >= Landmarks.count():
		return
	if hud.bigmap_visible:hud.set_bigmap_visible(false)
	if life.is_inside_tree():life.reset()
	daylight.detach_route()
	var lm: Dictionary = Landmarks.LIST[index]
	player.set_view(lm["view"], lm["look"])
	hud.set_active(index)
	if close_guide and hud.guide_visible:
		hud.set_guide_visible(false)
	if feedback:
		hud.show_toast("已到达 · %s" % lm["name"])
	_mouse_free = false
	_update_mouse()


func _on_time_requested(index: int) -> void:
	_apply_time(index)


func _apply_time(index: int) -> void:
	var i := clampi(index, 0, 3)
	daylight.go_preset(i)
	hud.show_toast("时段 · %s  %s" % [CampusHud.TIME_NAMES[i], CampusHud.TIME_CLOCKS[i]])


func _toggle_fullscreen() -> void:
	window_guard.toggle()


func _save_screenshot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var dir := OS.get_user_data_dir().path_join("screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("T", "_")
	var path := dir.path_join("haidian_%s_%03d.png" % [stamp,Time.get_ticks_msec()%1000])
	if img.save_png(path) == OK:
		hud.show_toast("截图已保存 · " + path, 4.0)


# ============================================================ shot / tour mode

func _parse_args() -> void:
	for raw in OS.get_cmdline_user_args():
		var a: String = raw
		if a.begins_with("--shots="):
			_shot_mode = true
			_shot_dir = a.trim_prefix("--shots=")
		elif a=="--satellite":_atlas_start=true
		elif a=="--atlas-shots":_atlas_shots=true
		elif a == "--selftest":
			_selftest = true
		elif a.begins_with("--ui="):
			_shot_ui = a.trim_prefix("--ui=")
		elif a.begins_with("--times="):
			_shot_times = []
			for part in a.trim_prefix("--times=").split(",", false):
				_shot_times.append(int(part))
		elif a.begins_with("--only="):
			for part in a.trim_prefix("--only=").split(",", false):
				_shot_only.append(part.strip_edges())
		elif a == "--hud":
			_shot_hud = true
		elif a == "--extras":
			_shot_extras = true
		elif a == "--indoors":
			_shot_indoors = true
		elif a.begins_with("--frames="):
			_shot_frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--size="):
			var sp := a.trim_prefix("--size=").split("x")
			if sp.size() == 2:
				_shot_size = Vector2i(int(sp[0]), int(sp[1]))
	if _shot_mode or _selftest:
		_shot_dir = _shot_dir.strip_edges()
		if _shot_dir.begins_with("res://") or _shot_dir.begins_with("user://"):
			_shot_dir = ProjectSettings.globalize_path(_shot_dir)
		if _shot_dir == "":
			_shot_dir = ProjectSettings.globalize_path("user://shots")
		if _shot_times.is_empty():
			_shot_times = [0]


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	if _shot_hud:
		hud.set_hud_visible(true)
		hud.set_clean_mode(false)
	else:
		hud.set_clean_mode(true)
	hud.set_time(0)
	if _shot_ui=="overview":
		hud.set_bigmap_visible(true)
		hud.bigmap_view.region_focus(-1)
	elif _shot_ui == "guide":
		hud.set_guide_visible(true)
	elif _shot_ui == "bigmap":
		hud.set_bigmap_visible(true)
	await get_tree().process_frame
	print("[shot] output: ", _shot_dir)
	for t in _shot_times:
		if t>=100:
			daylight.render_hour(float(t)/60.)
		else:
			daylight.go_preset(t)
		var items: Array = []
		for lm in Landmarks.LIST:
			var v: Vector3 = lm["view"]
			items.append({"id": lm["id"], "eye": v + Vector3(0.0, PlayerController.EYE_HEIGHT, 0.0), "look": lm["look"], "fov": PlayerController.BASE_FOV})
		if _shot_extras:
			items.append_array(EXTRA_SHOTS)
			for metre:int in [237,1118,3313,5097,7071,7385,7934,8987,10198,10700]:
				var eye:Vector3=world.north.location(metre,7.3)+Vector3.UP*1.53
				var look:Vector3=world.north.location(metre+9,14.7)+Vector3.UP*.55
				items.append({"id":"grass%d"%metre,"eye":eye,"look":look,"fov":59.})
		if _shot_indoors:
			items = []
			items.append_array(INDOOR_SHOTS)
		for it in items:
			var id: String = it["id"]
			if _shot_only.size() > 0 and not _shot_only.has(id):
				continue
			player.place_free(it["eye"], it["look"], float(it["fov"]))
			if id=="paddler":
				var boat:=world.props_root.get_node_or_null("GuiPaddler/Model") as Node3D
				if boat:
					player.place_free(boat.global_transform*Vector3(3.8,1.14,2.1),boat.global_position+Vector3.UP*.568,it.fov)
			if it.has("sim"):
				var traffic=world.get_node("NorthernRoadTraffic")
				traffic._prepare()
				var fleet_before=[]
				for vehicle in traffic.fleet:fleet_before.append([vehicle.m,vehicle.v,vehicle.lane,vehicle.direction])
				traffic.visible=true
				for tick in int(it.sim):traffic._tick(1./60.)
				for k in traffic.fleet.size():
					var car=traffic.fleet[k]
					car.m=fleet_before[k][0]
					car.v=fleet_before[k][1]
					car.lane=fleet_before[k][2]
					car.direction=fleet_before[k][3]
					car.unseen=true
			if not Landmarks.get_by_id(id).is_empty():
				for li in range(Landmarks.count()):
					if Landmarks.LIST[li]["id"] == id:
						hud.set_active(li)
						break
			var tag := "%s_t%d" % [id, t]
			if _shot_hud:
				tag += "_hud"
			await _capture(tag)
	if _atlas_shots:
		_toggle_atlas()
		for i in atlas.PLACES.size():
			atlas.go(i)
			await _capture("atlas_%02d"%i)
		_toggle_atlas()
		await _capture("back")
	print("[shot] done")
	get_tree().quit()


func _capture(shot_name: String) -> void:
	if DisplayServer.get_name()=="headless":return
	for i in range(_shot_frames):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("[shot] FAILED ", shot_name)
		return
	var path := _shot_dir.path_join(shot_name + ".png")
	var err := img.save_png(path)
	if "--stats" in OS.get_cmdline_user_args():
		print("[Perf] ",shot_name," ",Engine.get_frames_per_second()," fps ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000,"k tris ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576," MiB buffers ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)/1048576," MiB textures ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576," MiB")
	print("[shot] %s  %dx%d  err=%d" % [shot_name, img.get_width(), img.get_height(), err])


# ============================================================ automated self-test

func _wait_frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _wait_physics(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _run_selftest() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.set_clean_mode(true)
	player.frozen = false
	player.use_test_drive = true
	player.test_drive = Vector2.ZERO

	# 1. gravity & landing on the ground plane
	player.set_view(Vector3(0.0, 3.5, 100.0), Vector3(0.0, 1.6, 80.0))
	await _wait_physics(60)
	print("[selftest] landing      pos=%s on_floor=%s" % [str(player.global_position), str(player.is_on_floor())])
	_expect(player.is_on_floor(),"landing")

	# 2. walking north into the gate pier at x = -3.5 should be blocked
	player.set_view(Vector3(-3.5, 0.0, 102.0), Vector3(-3.5, 1.6, 80.0))
	player.test_drive = Vector2(0.0, 1.0)
	await _wait_physics(270)
	print("[selftest] gate pier    pos=%s  (expect z ~ 83.8, blocked)" % str(player.global_position))
	_expect(absf(player.position.z-83.8)<1.,"gate pier")

	# 3. walking north through the central arch at x = 0 should pass the gate
	player.set_view(Vector3(0.0, 0.0, 102.0), Vector3(0.0, 1.6, 80.0))
	player.test_drive = Vector2(0.0, 1.0)
	await _wait_physics(300)
	print("[selftest] central arch pos=%s  (expect z < 80, passed)" % str(player.global_position))
	_expect(player.position.z<80.,"central arch pos=%s")

	# 4. pond bank should stop the player before the water
	player.set_view(Vector3(-46.0, 0.0, -1.0), Vector3(-46.0, 1.6, -20.0))
	player.test_drive = Vector2(0.0, 1.0)
	await _wait_physics(220)
	print("[selftest] pond bank    pos=%s  (expect z > -8.6, blocked before water)" % str(player.global_position))
	_expect(player.position.z> -8.6,"pond bank")

	# 5. jump arc
	player.test_drive = Vector2.ZERO
	player.set_view(Vector3(0.0, 0.0, 100.0), Vector3(0.0, 1.6, 80.0))
	await _wait_physics(12)
	player.velocity.y = PlayerController.JUMP_SPEED
	var apex := 0.0
	for i in range(80):
		await get_tree().physics_frame
		apex = maxf(apex, player.global_position.y)
	print("[selftest] jump         apex_y=%.2f rest_y=%.2f" % [apex, player.global_position.y])
	_expect(apex>.7 and absf(player.position.y)<.1,"jump")

	# 5b. walking west through 清华西门 opening should leave the campus onto 中关村北大街
	player.test_drive = Vector2.ZERO
	player.set_view(Vector3(-148.0, 0.0, 12.0), Vector3(-176.0, 1.6, 12.0))
	await _wait_physics(8)
	player.test_drive = Vector2(0.0, 1.0)
	await _wait_physics(420)
	print("[selftest] west gate    pos=%s  (expect x < -176, exited campus)" % str(player.global_position))
	_expect(player.position.x< -176.,"west gate")

	# 5c. crossing the street and entering 圆明园东门 should be possible
	player.set_view(Vector3(-200.0, 0.0, -30.0), Vector3(-224.0, 1.6, -30.0))
	await _wait_physics(8)
	player.test_drive = Vector2(0.0, 1.0)
	await _wait_physics(420)
	print("[selftest] ymy east gate pos=%s  (expect x < -224, entered park)" % str(player.global_position))
	_expect(player.position.x< -224.,"ymy east gate pos=%s")

	# 6. UI snapshots: gameplay HUD, big map, guide, dusk, night
	player.test_drive = Vector2.ZERO
	player.set_view(Landmarks.LIST[0]["view"], Landmarks.LIST[0]["look"])
	hud.set_active(0)
	hud.set_hud_visible(true)
	hud.set_clean_mode(false)
	hud.set_mouse_captured(true)
	await _wait_frames(40)
	await _capture("ui_gameplay_t0")
	hud.set_bigmap_visible(true)
	await _wait_frames(8)
	await _capture("ui_bigmap_t0")
	hud.set_bigmap_visible(false)
	hud.set_guide_visible(true)
	await _wait_frames(8)
	await _capture("ui_guide_t0")
	hud.set_guide_visible(false)
	world.apply_time(1)
	hud.set_time(1)
	await _wait_frames(28)
	await _capture("ui_gameplay_t1")
	hud.set_hud_visible(false)
	world.apply_time(2)
	await _wait_frames(28)
	await _capture("ui_night_gate_t2")
	print("[selftest] done · failures ",failures.size())
	get_tree().quit(0 if failures.is_empty() else 2)

var failures:Array[String]=[]

func _expect(condition:bool,desc:String)->void:
	if not condition:
		print("[FAIL] ",desc)
		failures.append(desc)

func _audit()->void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	player.use_test_drive=true
	_expect(hud.book.rows.size()==preload("res://scripts/scenery_index.gd").COUNT,"scenic entries")
	for i in Landmarks.count():
		var lm:Dictionary=Landmarks.LIST[i]
		_focus_landmark(i,false,false)
		await _wait_physics(13)
		var drift:Vector3=player.position-lm.view
		_expect(Vector2(drift.x,drift.z).length()<.45 and absf(drift.y)<.65 and player.is_on_floor(),"arrival "+lm.id+" "+str(drift)+" on floor "+str(player.is_on_floor()))
	print("[Audit] ",Landmarks.count() ," landings")
	_focus_landmark(41,false,true)
	await _wait_physics(15)
	var ground:=player.position
	_handle_key(KEY_ENTER)
	await _wait_physics(4)
	_expect(player.balcony and player.position.y>118.,"tower view")
	_handle_key(KEY_ENTER)
	_expect(not player.balcony and player.position.is_equal_approx(ground),"return to hill")
	_focus_landmark(40,false,true)
	await _wait_physics(10)
	_handle_key(KEY_ENTER)
	_expect(player.guided and player.leg>100 and player.branch==0,"resume trail")
	_handle_key(KEY_ENTER)
	_expect(not player.guided,"pause")
	_focus_landmark(39,false,true)
	await _wait_physics(12)
	_handle_key(KEY_ENTER)
	_expect(player.guided,"start hiking")
	player.test_drive=Vector2(1.,0.)
	await _wait_physics(3)
	player.test_drive=Vector2.ZERO
	_expect(not player.guided,"manual")
	_focus_landmark(41,false,true)
	await _wait_physics(10)
	_handle_key(KEY_TAB)
	_expect(hud.hud_hidden,"hide")
	_handle_key(KEY_G)
	_expect(hud.guide_visible and hud.hud_root.visible,"guide")
	_handle_key(KEY_M)
	await _wait_frames(4)
	_expect(not hud.guide_visible and hud.bigmap_visible,"map")
	var map:=hud.bigmap_view
	_expect(map.zoom>1.,"local map")
	map.region_focus(-1)
	await _wait_frames(3)
	_expect(not map.hits.is_empty(),"map dots")
	var mouse:=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_WHEEL_UP
	mouse.position=map.size*.5
	mouse.pressed=true
	map._gui_input(mouse)
	await _wait_frames(2)
	_expect(map.zoom>1.,"zoom")
	var prev:=map.center
	mouse.button_index=MOUSE_BUTTON_LEFT
	map._gui_input(mouse)
	var drag:=InputEventMouseMotion.new()
	drag.relative=Vector2(39.,11.)
	map._gui_input(drag)
	mouse.pressed=false
	mouse.position+=drag.relative
	map._gui_input(mouse)
	_expect(map.center!=prev and hud.bigmap_visible,"pan")
	map.focus_site(37)
	map.queue_redraw()
	await _wait_frames(3)
	mouse.position=map._m(Landmarks.LIST[37].pos)
	mouse.pressed=true
	map._gui_input(mouse)
	mouse.pressed=false
	map._gui_input(mouse)
	_expect(hud.book.selected==37 and hud.bigmap_visible,"preview only")
	hud.book.confirm()
	_expect(hud.active_index==37 and not hud.bigmap_visible,"confirmed map jump")
	await _wait_physics(12)
	var home:=player.position
	_handle_key(KEY_F9)
	_expect(player.flying and player.position.y>home.y+2.,"takeoff")
	player.test_drive=Vector2(0,1)
	await _wait_physics(20)
	_expect(home.distance_to(player.position)>5.,"fly")
	player.test_drive=Vector2.ZERO
	_handle_key(KEY_F9)
	_expect(not player.flying and player.position.is_equal_approx(home),"return")
	_expect(ambience.tracks.size()==3 and ambience.target(home).z>.4,"lakeshore ambience "+str(ambience.target(home)))
	_expect(ambience.target(Vector3(-412,0,-820)).y>.5,"traffic sound")
	_handle_key(KEY_END)
	_expect(ambience.muted,"mute")
	_handle_key(KEY_F10)
	await _wait_frames(3)
	_expect(atlas_open and not world.visible and atlas.cam.current and atlas.city.mesh!=null,"atlas")
	for i in atlas.PLACES.size():
		atlas.go(i)
		_expect(atlas.selected==i and atlas.cam.position.is_finite(),"atlas "+str(i))
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=KEY_B
	atlas.control(event)
	_expect(not atlas.city.visible,"toggle buildings")
	_toggle_atlas()
	_expect(not atlas_open and world.visible and player.camera.current and player.position.is_equal_approx(home),"restore world")
	_focus_landmark(41,false,true)
	await _wait_frames(3)
	_toggle_atlas()
	_expect(atlas.selected==11,"atlas summit")
	_input_ready=true
	event.keycode=KEY_ENTER
	_input(event)
	_input_ready=false
	_expect(not atlas_open and hud.bigmap_visible and hud.book.selected==39,"east gate map preview")
	hud.book.confirm()
	_expect(hud.active_index==39,"east gate transfer")
	print("[Audit] done, failures ",failures.size()," · ",failures)
	get_tree().quit(0 if failures.is_empty() else 2)

func _climb()->void:
	var trails:Array=world.map_data.get("trails",[])
	player.use_test_drive=true
	player.set_physics_process(false)
	hud.set_clean_mode(true)
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	await _wait_physics(5)
	for b in 2:
		var start:Dictionary=Landmarks.LIST[39]
		player.set_view(start.view,start.look)
		for i in 30:player._physics_process(1./60.)
		_expect(player.begin_hike(trails,b) and player.branch==b,"start "+str(b))
		var n:=0
		var mid:=false
		var off:=0.
		while player.guided and n<15500:
			gates.advance(1./60.)
			player._physics_process(1./60.)
			n+=1
			var p:=player.position
			if p.x< -1170.:off=maxf(off,absf(p.y-player.Hill.height(p.x,p.z)))
			if not mid and p.y>42.:
				mid=true
				player.reset_physics_interpolation()
				await _wait_frames(9)
				await _capture("trail"+str(b))
				await get_tree().physics_frame
		print("[Climb] ",b," · physics frames ",n," / ",player.leg," · ",player.position," · max error ",off)
		_expect(not player.guided and player.position.distance_to(Vector3(-1550,110,-95))<1.6 and off<.48,"climb "+str(b))
	print("[Climb] done · failures ",failures)
	get_tree().quit(0 if failures.is_empty() else 2)

func _window_test()->void:
	# Keep the test window on the requested off-screen monitor and never grab input.
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	_focus_landmark(0,false,false)
	_input_ready=true
	player.use_test_drive=true
	get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	get_window().content_scale_size=Vector2i(1600,900)
	var last_size:=get_window().size
	var cases:=[0,33,39,45,53,55]
	await _wait_frames(18)
	for i in 18:
		if window_guard.active:
			window_guard.regained()
			window_guard.resume()
		if i%3==0:_focus_landmark(cases[i/3],false,false)
		if i in [1,7,14]:
			daylight.set_weather(3 if i==7 else 1)
			daylight.render_hour([16.,18.,19.5][[1,7,14].find(i)])
		if i in [4,12]:
			_toggle_atlas()
			await _wait_frames(3)
		if i in [5,13]:_toggle_atlas()
		if i in [3,9,15]:
			var w:=get_window()
			w.mode=Window.MODE_MINIMIZED
			await get_tree().create_timer(.45,true).timeout
			print("[WindowTest] minimized ",w.mode==Window.MODE_MINIMIZED)
			w.mode=Window.MODE_WINDOWED
			w.position=Vector2i(-6000,-4000)
			await _wait_frames(6)
			window_guard.regained()
			window_guard.resume()
		if i%2==0:
			window_guard.lost()
			_expect(get_tree().paused and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"release input")
			await _wait_frames(2)
			_expect(Engine.max_fps<=6,"reduced background rendering")
			window_guard.regained()
			window_guard.resume()
		_toggle_fullscreen()
		await _wait_frames(4)
		if window_guard.active:
			window_guard.regained()
			window_guard.resume()
		var cam:Camera3D=atlas.cam if atlas_open else player.camera
		_expect(cam.current and cam.global_transform.is_finite(),"current camera")
		_expect(Engine.max_fps==int(window_guard.rules.maxFps),"restored foreground rendering")
		player.test_drive=Vector2(.2,.6)
		await _wait_frames(9)
		player.test_drive=Vector2.ZERO
		await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		if img==null or img.is_empty():
			_expect(false,"empty render")
			continue
		if i in [0,4,6,10,12,16]:img.save_png(_shot_dir.path_join("window%d.png"%i))
		img.resize(28,16,Image.INTERPOLATE_BILINEAR)
		var lo:=2.
		var hi:=0.
		for x in 28:
			for y in 16:
				var v:=img.get_pixel(x,y).get_luminance()
				lo=minf(lo,v)
				hi=maxf(hi,v)
		_expect(hi-lo>.13 and lo<.86,"blank frame "+str(i))
		print("[WindowTest] ",i," light ",snappedf(lo,.001),"..",snappedf(hi,.001)," · memory ",OS.get_static_memory_usage()/1048576)
	var held_position:=player.position
	window_guard.recover()
	_expect(held_position.distance_to(player.position)<.001,"recover in place")
	_expect(not window_guard.desktop and not window_guard.active and window_guard.compact,"restore")
	if not failures.is_empty():
		get_tree().quit(2)
		return
	print("[WindowTest] passes ",window_guard.switches," restores ",window_guard.restores)
	var esc:=InputEventKey.new()
	esc.pressed=true
	esc.keycode=KEY_ESCAPE
	get_viewport().push_input(esc)
	await _wait_frames(2)
	_expect(window_guard.active,"Esc menu")
	await _capture("pause_menu")
	var q:=InputEventKey.new()
	q.ctrl_pressed=true
	q.keycode=KEY_Q
	q.pressed=true
	get_viewport().push_input(q)
	if not window_guard.closing:
		_expect(false,"Ctrl Q")
		get_tree().quit(2)

func _test_ride()->void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	player.frozen=false
	player.use_test_drive=true
	player.set_physics_process(false)
	gates.set_physics_process(false)
	hud.set_clean_mode(true)
	var track=world.north
	var dir:=OS.get_cmdline_user_args().has("--reverse")
	var start:int=track.road.size()-16 if dir else 11
	var sign_:=-1 if dir else 1
	player.set_view(track.location(start,-1.93*sign_)+Vector3.UP*.095,track.location(start+24*sign_,-1.93*sign_)+Vector3.UP*2.7)
	const DT:=1./60.
	await _wait_physics(4)
	for j in 30:player._physics_process(DT)
	_handle_key(KEY_INSERT)
	_expect(player.riding,"mount")
	_expect(player.begin_tour(dir),"begin tour")
	player.test_boost=true
	var count:=0
	var next_photo:=0
	var shots:=[70,1340,2580,4075,4488,5750,6030,7182,8090,8372,9370,10850,11524]
	var max_err:=0.
	var vmax:=0.
	var airborne:=0
	var capture:=not OS.get_cmdline_user_args().has("--quick")
	while player.touring and count<99000:
		player._physics_process(DT)
		count+=1
		if not player.is_on_floor():airborne+=1
		vmax=maxf(vmax,player.bike_speed)
		if count%24==0:
			var error:=Vector2(player.position.x,player.position.z).distance_to(track.road[player.route_index])
			max_err=maxf(error,max_err)
		if count%900==0:await get_tree().physics_frame
		if count%9000==0:print("[Ride] ",player.route_index," m, speed ",player.bike_speed)
		if not dir and capture and next_photo<shots.size() and player.route_index>=shots[next_photo]:
			player.reset_physics_interpolation()
			if OS.get_cmdline_user_args().has("--evening-trip"):daylight.render_hour(daylight.route_hour(float(player.route_index)/float(track.road.size()-5)))
			await _capture("ride%d"%shots[next_photo])
			await get_tree().physics_frame
			next_photo+=1
			_handle_key(KEY_C)
	var finish:bool=player.route_index<=6 if dir else player.route_index>=track.road.size()-8
	print("[Ride] complete=",finish," idx=",player.route_index," pos=",player.position," lateral=",max_err," vmax=",vmax," time=",count/60.," offground=",airborne)
	_expect(finish and vmax>16. and max_err<5.3,"ride full length")
	_handle_key(KEY_E,true)
	_expect(not player.riding,"dismount")
	if capture:
		player.yaw-=PI*.41
		player.pitch=-.39
		player._apply_look()
		player.reset_physics_interpolation()
		await _capture("parked")
		await get_tree().physics_frame
	_handle_key(KEY_INSERT)
	player.test_drive=Vector2(.46,1)
	var yaw:=player.yaw
	for j in 120:player._physics_process(DT)
	_expect(absf(angle_difference(yaw,player.yaw))>.17,"manual")
	_handle_key(KEY_F9)
	_expect(not player.riding and player.flying,"fly")
	_handle_key(KEY_F9)
	player.test_drive=Vector2.ZERO
	player.set_view(Vector3(-1154,.09,90),Vector3(-1185,3.2,90))
	_handle_key(KEY_INSERT)
	player.test_drive=Vector2(0,1)
	for j in 208:
		gates.advance(DT)
		player._physics_process(DT)
	print("[Ride] gate ",player.position)
	_expect(player.position.x< -1169.5,"gate riding")
	print("[Ride] done ",failures)
	get_tree().quit(0 if failures.is_empty() else 2)

func _endurance()->void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	_focus_landmark(59,false,false)
	_input_ready=true
	player.use_test_drive=true
	player.test_boost=true
	_handle_key(KEY_INSERT)
	_handle_key(KEY_C)
	hud.set_clean_mode(true)
	var window:=get_window()
	window.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size=Vector2i(1280,720)
	await _wait_physics(3)
	_expect(player.begin_tour(),"endurance trip start")
	var started:=Time.get_ticks_msec()
	var next:=started+5000
	var count:=0
	var min_light:=1.
	var max_light:=0.
	var start_memory:=0
	Engine.max_fps=27
	while count<31:
		if Time.get_ticks_msec()<next:
			await get_tree().process_frame
			continue
		next+=20000
		if window_guard.active:
			window_guard.regained()
			window_guard.resume()
		if count%5==2:
			window_guard.lost()
			window.mode=Window.MODE_MINIMIZED
			await get_tree().create_timer(.58,true).timeout
			window.mode=Window.MODE_WINDOWED
			window.position=Vector2i(-6030,-3700)
			window_guard.regained()
			window_guard.resume()
		if count%5==1:
			_toggle_atlas()
			atlas.go(count%24)
			await _wait_frames(14)
			_toggle_atlas()
		if count%5==3:
			hud.set_bigmap_visible(true)
			hud.bigmap_view.region_focus(-1)
			await _wait_frames(8)
			hud.set_bigmap_visible(false)
		if count%6==1:
			world.weather=(world.weather+1)%4
			world.apply_time((world.time_index+1)%3)
		if count%2==0:player.toggle_bike_camera()
		_toggle_fullscreen()
		await _wait_frames(9)
		if window_guard.active:
			window_guard.regained()
			window_guard.resume()
		Engine.max_fps=27
		await _wait_frames(6)
		await RenderingServer.frame_post_draw
		var im:=get_viewport().get_texture().get_image()
		_expect(player.camera.current and player.touring,"camera lost or stopped "+str(count))
		if im and not im.is_empty():
			if count%5==0:im.save_png(_shot_dir.path_join("run%d.png"%count))
			im.resize(48,27,Image.INTERPOLATE_BILINEAR)
			min_light=1.
			max_light=0.
			for y in 27:
				for x in 48:
					var v:=im.get_pixel(x,y).get_luminance()
					min_light=minf(v,min_light)
					max_light=maxf(v,max_light)
			_expect(min_light<.85 and max_light-min_light>.048,"flat frame "+str(count))
		else:_expect(false,"missing frame")
		var mb:=OS.get_static_memory_usage()/1048576
		if count==2:start_memory=mb
		print("[Run] ",count," sec ",(Time.get_ticks_msec()-started)/1000.," m ",player.route_index," fps ",int(Engine.get_frames_per_second())," memory ",mb," MiB, VRAM ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576," lights ",snappedf(min_light,.01),"..",snappedf(max_light,.01))
		count+=1
	_expect(player.route_index>4550 and OS.get_static_memory_usage()/1048576<start_memory+320,"travel/memory")
	print("[Run] completed ",window_guard.switches," switches, failures=",failures)
	if failures.is_empty():window_guard.quit_game()
	else:get_tree().quit(2)
