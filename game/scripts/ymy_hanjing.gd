extends Node3D
## Hanjingtang, an abbreviated three-axis plan in the existing Long Spring
## Garden. The transparency is a perspective construction of the seven bays
## on this very site. It can be read while walking or from the aligned seat.
const Masonry=preload("res://scripts/yuanming_ruins.gd")
const Border=preload("res://scripts/ymy_gallery.gd")
const Court=preload("res://scripts/ymy_hanjing.gdshader")
const Glass=preload("res://scripts/ymy_hanjing_glass.gdshader")
const ORIGIN:=Vector3(-462.,0.,-142.)
const EYE:=Vector3(1.66235138,1.728,20.09499069)
const SCREEN:=Vector3(1.573,1.856,18.77)
const YAW:=.067333536
const ROOF:="res://scripts/ymy_hanjing_view.bin"
const SCROLL:=Vector3(-3.427,.874,-.464)
const INK:=Color("33251c")
var hub
var layer:=Masonry.new()
var garden=preload("res://scripts/ymy_hanjing_peony.gd").new()
var season:=-1
var elapsed:=.0

func install(h)->void:
	var now:=Time.get_ticks_msec()
	hub=h
	name="HanjingTangGarden"
	position=ORIGIN
	add_child(layer)
	layer.hub=h
	layer.name="BrickTerraces"
	layer.rng.seed=174712
	layer._surface()
	var stone:=ShaderMaterial.new()
	stone.shader=Court
	for key in ["grain","grain_n","grit","grit_n","loam"]:
		stone.set_shader_parameter(key,layer.stone.get_shader_parameter(key))
	layer.stone=stone
	if not layer._load_stones("res://scripts/ymy_hanjing.bin"):
		set_process(false)
		return
	for piece in layer.get_children():
		if piece is MeshInstance3D and String(piece.name).ends_with("Far"):
			piece.visibility_range_end=197. if piece.name==&"FeltCourtsFar" else 151.
	_inscriptions()
	_viewer()
	garden.install(layer)
	_edges()
	layer._process(.0)
	_process(.0)
	print("[Hanjing] Hall and peonies ",Time.get_ticks_msec()-now," ms")

func _process(dt:float)->void:
	elapsed-=dt
	if elapsed>.0:return
	elapsed=.573
	var weather:int=hub.world.weather
	if season==weather:return
	season=weather
	garden.season(season==1,season>=2)

func _focus(from:Vector3,look:Vector3,fov:float)->String:
	hub.sit(ORIGIN+from,ORIGIN+look)
	hub.player.camera.fov=fov
	return ""

func _inscriptions()->void:
	var stela:Label3D=hub.world._label(layer,"含\n经\n堂\n遗\n址",Vector3(-8.5,1.431,22.981),.119,Color("711e17"),"serif_bold")
	stela.visibility_range_end=31.
	var board:=Node3D.new()
	layer.add_child(board)
	board.position=SCROLL
	board.rotation.x=-.767
	var title:Label3D=hub.world._label(board,"含 经 堂",Vector3(0.,.237,.058),.104,INK,"serif_bold")
	var text:Label3D=hub.world._label(board,
		"含经堂在长春园中轴线上，正殿面阔七间。\n沿石阶登上台基，可辨认旧日的柱网。\n堂后原有淳化轩，东西两侧设有配殿。",
		Vector3(.0,-.095,.059),.049,INK,"sans_medium")
	title.visibility_range_end=24.
	text.visibility_range_end=15.
	hub.action("hanjing_scroll",ORIGIN+SCROLL,2.623,"细看含经堂书卷牌",
		_focus.bind(Vector3(-3.427,1.962,.694),SCROLL,33.4))

func _viewer()->void:
	var file:=FileAccess.open(ROOF,FileAccess.READ)
	if not file:
		push_error("Missing Hanjingtang viewer")
		return
	var w:=file.get_32()
	var h:=file.get_32()
	var raw:=file.get_buffer(file.get_length()-8).decompress(w*h,FileAccess.COMPRESSION_DEFLATE)
	file.close()
	if raw.size()!=w*h:return
	var im:=Image.create_from_data(w,h,false,Image.FORMAT_R8,raw)
	im.generate_mipmaps()
	var ink:=ShaderMaterial.new()
	ink.shader=Glass
	ink.render_priority=3
	ink.set_shader_parameter("drawing",ImageTexture.create_from_image(im))
	var pane:=MeshInstance3D.new()
	pane.name="PerspectivePlate"
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(1.934,1.411)
	sheet.material=ink
	pane.mesh=sheet
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.visibility_range_end=41.
	pane.transform=Transform3D(Basis(Vector3.UP,YAW),SCREEN)
	layer.add_child(pane)
	var caption:Label3D=hub.world._label(pane,"含 经 堂 模 拟 展 示 图",Vector3(-.622,.546,.011),.041,Color("192a27"),"serif_bold")
	caption.visibility_range_end=14.
	caption.render_priority=6
	hub.action("hanjing_view",ORIGIN+SCREEN,3.316,"透过玻璃对照含经堂旧貌",
		_focus.bind(EYE,SCREEN,59.3))

func _edges()->void:
	# Keep the centre sightline, both stairs and both outer walkways open.
	var green:=Border.new()
	green.rng.seed=174720
	green.crowns=hub.world.west.library if hub.world.west else load("res://assets/crown/boughs.res")
	for s:float in [-1.,1.]:
		for j in 8:
			var spot:=Vector3(s*(30.15+.631*cos(j*3.2)),.116,17.741-4.715*j)
			if j in [0,2,5,7]:
				green._tree("round",spot,green.rng.randf_range(7.321,11.659),.973,j*2.481)
				green._trunk(layer,spot)
			green._seed(layer,spot,127,1.753,2.017,.822)
		for j in 4:
			var spot:=Vector3(s*(5.964+j*6.208),.083,-21.04+.269*sin(j*1.44))
			green._tree("round",spot,green.rng.randf_range(8.13,13.93),.899,1.45*j)
			green._trunk(layer,spot)
		for j in 12:
			var p:=Vector3(s*(4.49+j*1.978),.093,-20.334)
			green._tree("shrub",p+Vector3.FORWARD*.648,1.367,.966,j*2.172)
			green._seed(layer,p,69,1.2,1.084,.833)
		for j in 13:
			var p:=Vector3(s*(14.632+j*.91),.094,18.211)
			green._tree("shrub",p,.596,.971,j*1.223)
		for bed in garden.BEDS:
			var p:=Vector3(s*(bed[0]+bed[1])*.5,.131,(bed[2]+bed[3])*.5)
			green._seed(layer,p,157,(bed[1]-bed[0])*.5,(bed[3]-bed[2])*.5,.673)
	green._finish(layer)
	green.free()
