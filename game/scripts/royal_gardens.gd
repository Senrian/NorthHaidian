extends Node3D
## Ecological additions on the original baked ground. No traversable road,
## water barrier or stairs are removed. The old FuhaiLotus batch is retired
## by the restoration coordinator; the hill keeps its exact trimesh.
##
## Field references for spacing, silhouette and species. No external imagery
## is embedded. Summer Palace conservation records and West Causeway views:
## https://gygl.beijing.gov.cn/whgy/whgy_wsgc/201912/t20191206_885323.html
## https://yllhj.beijing.gov.cn/ztxx/bjhx/hsdt/202103/t20210329_2331848.shtml
## https://peking.bjd.com.cn/content/s64e6db4ee4b00547e3ddcc67.html
## https://www.travelchinaguide.com/attraction/beijing/summer/western-bank.htm
## Fuhai summer planting and sight lines at boat level:
## https://bbs.zol.com.cn/dcbbs/d167_471225.html
const Batch=preload("res://scripts/royal_gardens_batch.gd")
const Grove=preload("res://scripts/royal_gardens_grove.gd")
const Shore=preload("res://scripts/royal_shore.gd")
var h
var layers:=Batch.new()
var counts:Dictionary={}
var update_in:=.0

func install(host)->void:
	h=host
	name="RoyalGardens"
	set_process(false)
	var start:=Time.get_ticks_msec()
	layers.prepare(h)
	layers.orchids()
	layers.canopy(h.world.west.library)
	var coast:=Shore.new()
	var forest:=Grove.new()
	forest.prepare(h,layers)
	await get_tree().process_frame
	forest.slopes()
	forest.xianfa(self)
	forest.porous_rocks()
	await get_tree().process_frame
	forest.waterside()
	forest.heritage()
	await get_tree().process_frame
	for i in 4:
		coast.build(self,layers,i)
		if i<2:await get_tree().process_frame
	preload("res://scripts/royal_shore_inlets.gd").new().build(self,forest,coast)
	layers.emit(self)
	var visitors:=preload("res://scripts/royal_gardens_darter.gd").new()
	visitors.name="Darters"
	add_child(visitors)
	visitors.prepare(h,coast.perches)
	counts={"trees":forest.tree_count,"willows":forest.willow_count,"lotus":coast.lotuses,
		"understory":forest.shrub_count,"reed_beds":coast.rushes,"rocks":coast.stones,
		"taihu":forest.karst_count,"instances":layers.count,"batches":layers.draws}
	print("[RoyalGardens] ",counts," build ",Time.get_ticks_msec()-start," ms")
	var cam:=get_viewport().get_camera_3d()
	layers.refresh(cam.global_position if cam else Vector3.ZERO,h.world.weather)
	set_process(true)

func _process(dt:float)->void:
	update_in-=dt
	if update_in>0.:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var eye:=cam.global_position
	var near:=absf(eye.x+589.)<893. and absf(eye.z-23.)<758.
	if visible!=near:visible=near
	if near:layers.refresh(eye,h.world.weather)
	update_in=.044 if near else .197
