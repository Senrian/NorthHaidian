extends Node
## A cropped second view tracks the reflection plane of the nearest lake.
## The mask includes the actual 3D shoreline, trees, bridges, skiff and houses.
## No ground, underwater walls, UI or water surfaces enter this pass.
const REFLECT:=1<<18
const S=preload("res://scripts/lake_sites.gd")
var tarn:ShaderMaterial
var haituo:ShaderMaterial
var h
var mirror:SubViewport
var eye:Camera3D
var mat:ShaderMaterial
var environment:Environment
var previous:=Transform3D()
var epoch:=0.
var check:=.0
var sheet:=-100.
var previous_sheet:=-100.
var current:=false
var off:=false
var ready_frame:=false
var mix:=0.
var place:=Vector3.INF
var last_fov:=-1.
var count:=0
var samples:=0

static func install(hub):
	if DisplayServer.get_name()=="headless" or "--no-mirror" in OS.get_cmdline_user_args():return
	var n:=new()
	n.name="LookingGlass"
	n.h=hub
	n.process_priority=84
	hub.add_child(n)
	n._initialize()

func _include(n:Node,landmarks_only:=false)->void:
	if not n:return
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		# Reflect major architecture. Small carvings and lattices are already
		# sub-pixel in the half-resolution, rippled view.
		if landmarks_only and n.visibility_range_end<142.:return
		var shape:Mesh=n.mesh if n is MeshInstance3D else n.multimesh.mesh
		if not shape or n.material_override==mat:return
		for i in shape.get_surface_count():
			if shape.surface_get_material(i)==mat:return
		n.layers|=REFLECT
		count+=1
	else:
		for child in n.get_children():_include(child,landmarks_only)

func _initialize()->void:
	var w=h.world
	mat=w.mats.water_material
	tarn=w.west.get_node("LuxueTan").water
	var resort=h.highlands.resort
	if resort:
		haituo=resort.water
		_include(resort.get_node("Shore"))
	_include(h.lake.structures)
	var palace=h.get_node_or_null("Heritage")
	if palace:
		for item in palace.get_children():
			if item.name in ["SummerPalaceAxis","EasternCourts","SeventeenArches","SeaOfWisdom","LakePavilions","PalaceCruises"]:
				_include(item,true)
	_include(h.lake.skiff.skiff)
	_include(h.lake.buoy)
	_include(w.west.get_node("LuxueTan/PineBoardwalk"))
	# Lives in the parent's 3D world, with independent postprocessing.
	mirror=SubViewport.new()
	mirror.name="WaterMirror"
	mirror.size=Vector2i(592,333)
	mirror.transparent_bg=true
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.positional_shadow_atlas_size=0
	mirror.msaa_3d=Viewport.MSAA_DISABLED
	mirror.mesh_lod_threshold=4.25
	mirror.use_taa=false
	mirror.audio_listener_enable_3d=false
	add_child(mirror)
	eye=Camera3D.new()
	eye.name="WaterCamera"
	eye.cull_mask=REFLECT
	eye.near=.145
	eye.far=419.
	environment=w.env.duplicate()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color(0.,0.,0.,0.)
	environment.volumetric_fog_enabled=false
	environment.ssr_enabled=false
	environment.ssao_enabled=false
	environment.ssil_enabled=false
	environment.glow_enabled=false
	environment.adjustment_enabled=false
	eye.environment=environment
	mirror.add_child(eye)
	eye.make_current()
	for group:String in ["Props/YuhuCauseways","Props/DaoxiangBoardwalk","Water/NanshaBanks","Props/GuiRiverGreenways","Props/XiaduPark","Buildings/GuichuanPagoda","Buildings/YongningPavilion","Buildings/PalaceNorthWaterCourt","Buildings/WesternVillage","Buildings/BaishaCourtyards","Life/LakeHouse","Life/LakeOrchard","Life/LakeCrossing","Life/Wildlife","Life/Islets"]:
		_include(w.get_node_or_null(group))
	for n in w.trees_root.get_children():
		if n is MultiMeshInstance3D and n.visibility_range_end in [133.,900.]:
			n.layers|=REFLECT
			count+=1
	for n in w.props_root.get_children():
		if n is MultiMeshInstance3D and n.visibility_range_end==141.:
			n.layers|=REFLECT
	_apply_surface(false)
	print("[Mirror] ",count," shoreline batches")

func _apply_surface(enable:bool)->void:
	if enable==current:return
	current=enable
	if not enable:
		mat.set_shader_parameter("mirror_gain",0.)
		mix=.0
		samples=0
		mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	else:
		mat.set_shader_parameter("mirror_map",mirror.get_texture())
		previous=Transform3D()
		epoch=.0

func _height(p:Vector3)->float:
	if haituo and absf(p.y-114.64)<24. and absf(p.x+3992.)<108. and absf(p.z+9896.)<75.:return 114.64
	var lake_pos:=p-S.ORIGIN
	if absf(lake_pos.y)<24. and absf(lake_pos.x)<178. and absf(lake_pos.z)<105.:return S.ORIGIN.y
	if p.y<.179:return -100.
	if absf(p.y-94.)<13. and absf(p.x+6088.)<592. and absf(p.z+10180.7)<135.:return 93.103
	if p.y>17.4:return -100.
	if p.x> -1840. and p.x<541. and absf(p.z+2170.)<310.:
		var shore:=preload("res://scripts/yuhe_shahe.gd")._river_at(p.x)
		if p.z>=shore.x-41. and p.z<=shore.y+41.:return .099
	var q:=Vector2(p.x,p.z)
	for item in h.world.map_data.waters:
		if ((q-item.c)/(item.r+Vector2(39.,39.))).length_squared()<=1.:return .102
	return -100.

func _process(dt:float)->void:
	var camera:Camera3D=h.player.camera
	if not camera.current or h.main.atlas_open or h.main.window_guard.compact or h.main.window_guard.active or h.hud.bigmap_visible:
		_apply_surface(false)
		return
	var f:Transform3D=camera.global_transform
	check-=dt
	if check<=0. or place.distance_squared_to(f.origin)>2.25:
		check=.15
		place=f.origin
		sheet=_height(f.origin)
	var active:ShaderMaterial=tarn if is_equal_approx(sheet,S.ORIGIN.y) else h.world.mats.water_material
	if haituo and is_equal_approx(sheet,114.64):active=haituo
	if mat!=active:
		_apply_surface(false)
		mat.set_shader_parameter("mirror_map",null)
		mat=active
	_apply_surface(sheet>-.1 and f.basis.z.y>-.685)
	if not current:return
	epoch-=dt
	if samples>0:
		mix=move_toward(mix,1.,dt*9.)
		mat.set_shader_parameter("mirror_gain",mix)
	var turn:=f.basis.z.distance_squared_to(previous.basis.z)
	var jump:=f.origin.distance_squared_to(previous.origin)
	if (jump>16. or turn>.48 or absf(previous_sheet-sheet)>.2) and samples:
		mix=.0
		mat.set_shader_parameter("mirror_gain",0.)
	previous_sheet=sheet
	if epoch>0. and jump<.083 and turn<.000021 and is_equal_approx(last_fov,camera.fov):return
	var rules:Dictionary=h.lake.rules
	epoch=(rules.balancedMirrorIntervalMs if h.main.window_guard.balanced else rules.mirrorIntervalMs)*.001
	var dir:=-f.basis.z
	var up:=f.basis.y
	dir.y=-dir.y
	up.y=-up.y
	var source:=Vector3(f.origin.x,2.*sheet-f.origin.y,f.origin.z)
	eye.global_position=source
	eye.look_at(source+dir,-up)
	eye.fov=rad_to_deg(2.*atan(tan(deg_to_rad(camera.fov)*.5)*1.18))
	last_fov=camera.fov
	# The sampler is projected in world space using the last rendered view.
	var plane:=eye.get_camera_projection()*Projection(eye.global_transform.affine_inverse())
	mat.set_shader_parameter("mirror_plane",sheet)
	mat.set_shader_parameter("mirror_matrix",plane)
	var env:Environment=h.world.env
	environment.fog_light_color=env.fog_light_color
	environment.fog_density=env.fog_density*1.25
	environment.tonemap_exposure=env.tonemap_exposure
	environment.ambient_light_energy=env.ambient_light_energy
	environment.ambient_light_color=env.ambient_light_color
	environment.ambient_light_sky_contribution=env.ambient_light_sky_contribution
	previous=f
	mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	samples+=1

func _exit_tree()->void:
	if mat:
		mat.set_shader_parameter("mirror_map",null)
		mat.set_shader_parameter("mirror_gain",.0)
