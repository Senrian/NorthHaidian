class_name CampusHud
extends CanvasLayer
## 界面层：标题、校园地图、操作指南、地标介绍卡、地标导览、全屏地图与开场画面。

signal landmark_selected(index: int)
signal time_requested(index: int)

const GOLD := Color(0.914, 0.776, 0.518)
const GOLD_SOFT := Color(0.914, 0.776, 0.518, 0.62)
const TEXT := Color(0.965, 0.945, 0.905)
const TEXT_DIM := Color(0.965, 0.945, 0.905, 0.66)
const PANEL_BG := Color(0.050, 0.064, 0.088, 0.72)
const PANEL_BORDER := Color(1.0, 1.0, 1.0, 0.11)
const TIME_NAMES := ["午后", "黄昏", "夜晚", "晨光"]
const TIME_CLOCKS := ["14:00", "17:30", "20:30", "06:15"]
const KEY_HINTS := [
	["W A S D", "行走    Shift 加速    空格跳跃"],
	["鼠标", "转向    滚轮变焦    Esc 菜单"],
	["G  /  M", "地标导览    /    交互地图"],
	["逗号  /  E","行记与音量    /    近处互动"],
	["B  /  回车","院内木作    /    自动登山、骑行"],
	["Ctrl + E", "上下电动车    C 切视角"],
	["地图搜索", "延庆骑行起点    骑车后按回车"],
	["I  /  E", "背包与差事    /    拾取、交谈"],
	["F9", "起飞或返回    空格升    Ctrl 降"],
	["Ctrl+F9", "记录此处    到地图的足迹查看"],
	["F10", "卫星地形    40 × 80 km"],
	["T  /  Ctrl+T", "时段    /    晴日、深秋、雨后、山雨"],
	["Shift+T","时间流动    /    定格"],
	["Tab  /  End", "隐藏界面    /    声音"],
	["右键  /  左键", "取景或收起    /    按快门"],
	["F11  /  F12", "全屏    /    保存照片"],
]
var book


var mats: Mats
var world: CampusWorld
var player: PlayerController
var hud_root: Control
var splash: Control
var pause_overlay: PanelContainer
var hint_panel: PanelContainer
var _controls_hold:=0.
var _arrive_time:=0.
var _map_hold:=0.
var _riding_before:=false
var _brand:Control
var _arrival:VBoxContainer
var _place:Label
var _tip:Label
var _controls_pin:=false
var map_panel: PanelContainer
var guide_scroll:ScrollContainer
var guide_panel: PanelContainer
var bigmap_layer: Control
var map_view: CampusMapView
var bigmap_view: CampusMapView
var info_card: PanelContainer
var info_name: Label
var info_en: Label
var info_desc: Label
var toast: PanelContainer
var toast_label: Label
var time_chip: Label
var guide_rows: Array = []
var crosshair: Control

var guide_visible := false
var bigmap_visible := false
var hud_hidden := false
var active_index := -1
var near_index := -1
var _time_index := 0
var _tween_info: Tween
var _tween_toast: Tween
var _tween_splash: Tween
var _splash_tip: Label


func setup(mats_ref: Mats, world_ref: CampusWorld, player_ref: PlayerController) -> void:
	mats = mats_ref
	world = world_ref
	player = player_ref
	layer = 10
	_build()


# ============================================================ build

func _build() -> void:
	hud_root = Control.new()
	hud_root.name = "HudRoot"
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)
	_build_brand()
	_build_map_panel()
	_build_hints()
	_build_info_card()
	_build_toast()
	_build_guide()
	_build_crosshair()
	_build_bigmap()
	_build_pause_overlay()
	_build_splash()
	set_time(0)


func _sb(bg: Color, radius: int = 12, border: Color = PANEL_BORDER, border_w: int = 1, pad_h: float = 14.0, pad_v: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border_w)
	sb.border_color = border
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0.0, 4.0)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _lbl(text: String, font_key: String, font_size: int, color: Color, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", mats.get_font(font_key))
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.045, 0.55))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _spacer(horizontal: bool = true) -> Control:
	var c := Control.new()
	if horizontal:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _build_brand() -> void:
	_arrival=VBoxContainer.new()
	_arrival.add_theme_constant_override("separation",5)
	hud_root.add_child(_arrival)
	_arrival.position=Vector2(45.,34.)
	_arrival.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_arrival.hide()
	_place=_lbl("","serif_bold",31,TEXT,5)
	_tip=_lbl("","sans_medium",17,Color("f7ead1"),4)
	_arrival.add_child(_place)
	_arrival.add_child(_tip)
	var box := VBoxContainer.new()
	_brand=box
	box.hide()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(box)
	box.anchor_left = 0.0
	box.anchor_top = 0.0
	box.anchor_right = 0.0
	box.anchor_bottom = 0.0
	box.offset_left = 34.0
	box.offset_right = 34.0
	box.offset_top = 22.0
	box.offset_bottom = 22.0
	box.grow_horizontal = Control.GROW_DIRECTION_END
	box.grow_vertical = Control.GROW_DIRECTION_END
	box.add_child(_lbl("海淀北部漫游", "serif_bold", 30, TEXT, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	row.add_child(_lbl("BEIJING   /   NORTH HAIDIAN", "sans_bold", 12, GOLD, 5))
	row.add_child(_lbl("·", "sans_bold", 12, TEXT_DIM, 4))
	row.add_child(_lbl("三维漫游", "sans_medium", 15, Color(0.965, 0.945, 0.905, 0.88), 5))


var trail_status:Label

func _build_map_panel() -> void:
	map_panel = PanelContainer.new()
	map_panel.add_theme_stylebox_override("panel", _sb(PANEL_BG, 14, PANEL_BORDER, 1, 14.0, 12.0))
	map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(map_panel)
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.anchor_top = 0.0
	map_panel.anchor_bottom = 0.0
	map_panel.offset_left = -30.0
	map_panel.offset_right = -30.0
	map_panel.offset_top = 26.0
	map_panel.offset_bottom = 26.0
	map_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	map_panel.grow_vertical = Control.GROW_DIRECTION_END
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_panel.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	head.add_child(_lbl("街区漫游   /   示意地图", "sans_bold", 15, TEXT))
	head.add_child(_spacer())
	time_chip = _lbl("午后 · 14:00", "sans_medium", 13, GOLD)
	head.add_child(time_chip)
	map_view = CampusMapView.new()
	map_view.name = "MiniMap"
	map_view.custom_minimum_size = Vector2(304.0, 226.0)
	map_view.setup(world, player, mats, false)
	v.add_child(map_view)
	var foot := _lbl("Ctrl + E 骑车   ·   M 地图   ·   G 导览", "sans", 12, TEXT_DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(foot)
	trail_status=foot


func _build_hints() -> void:
	hint_panel = PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", _sb(PANEL_BG, 14, PANEL_BORDER, 1, 18.0, 12.0))
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hint_panel)
	hint_panel.anchor_left = 0.0
	hint_panel.anchor_right = 0.0
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 28.0
	hint_panel.offset_right = 28.0
	hint_panel.offset_top = -26.0
	hint_panel.offset_bottom = -26.0
	hint_panel.grow_horizontal = Control.GROW_DIRECTION_END
	hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	head.add_child(_lbl("操作指南", "sans_bold", 14, GOLD))
	head.add_child(_spacer())
	head.add_child(_lbl("按 / 收起或展开", "sans_bold", 10, Color(0.965, 0.945, 0.905, 0.4)))
	var sep := ColorRect.new()
	sep.color = Color(1.0, 1.0, 1.0, 0.10)
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sep)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 5)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(grid)
	for item in KEY_HINTS:
		var key := _lbl(item[0], "sans_bold", 15, GOLD)
		key.custom_minimum_size = Vector2(114.0, 0.0)
		grid.add_child(key)
		var desc := _lbl(item[1], "sans_medium", 15, Color(0.965, 0.945, 0.905, 0.86))
		grid.add_child(desc)


func _build_info_card() -> void:
	info_card = PanelContainer.new()
	info_card.add_theme_stylebox_override("panel", _sb(Color(0.042, 0.055, 0.076, 0.80), 14, Color(0.914, 0.776, 0.518, 0.30), 1, 22.0, 16.0))
	info_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(info_card)
	info_card.anchor_left = 0.5
	info_card.anchor_right = 0.5
	info_card.anchor_top = 1.0
	info_card.anchor_bottom = 1.0
	info_card.offset_left = -356.0
	info_card.offset_right = 356.0
	info_card.offset_top = -28.0
	info_card.offset_bottom = -28.0
	info_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	info_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_card.add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	info_name = _lbl("", "serif_bold", 30, Color(0.99, 0.965, 0.90), 4)
	top.add_child(info_name)
	top.add_child(_spacer())
	info_en = _lbl("", "sans_bold", 11, GOLD_SOFT)
	info_en.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(info_en)
	var line := ColorRect.new()
	line.color = Color(0.914, 0.776, 0.518, 0.35)
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(line)
	info_desc = _lbl("", "sans_medium", 16, Color(0.965, 0.945, 0.905, 0.93))
	info_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	info_desc.custom_minimum_size = Vector2(666.0, 0.0)
	info_desc.add_theme_constant_override("line_spacing", 6)
	v.add_child(info_desc)
	info_card.modulate.a = 0.0


func _build_toast() -> void:
	toast = PanelContainer.new()
	toast.add_theme_stylebox_override("panel", _sb(Color(0.042, 0.055, 0.076, 0.82), 24, Color(0.914, 0.776, 0.518, 0.45), 1, 28.0, 10.0))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(toast)
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.anchor_top = 0.0
	toast.anchor_bottom = 0.0
	toast.offset_left = 0.0
	toast.offset_right = 0.0
	toast.offset_top = 108.0
	toast.offset_bottom = 108.0
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.grow_vertical = Control.GROW_DIRECTION_END
	toast_label = _lbl("", "sans_medium", 16, TEXT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_child(toast_label)
	toast.modulate.a = 0.0


func _build_guide() -> void:
	guide_panel = PanelContainer.new()
	guide_panel.name = "GuidePanel"
	guide_panel.add_theme_stylebox_override("panel", _sb(Color(0.042, 0.055, 0.076, 0.86), 16, PANEL_BORDER, 1, 18.0, 16.0))
	guide_panel.visible = false
	guide_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(guide_panel)
	guide_panel.anchor_left = 0.0
	guide_panel.anchor_right = 0.0
	guide_panel.anchor_top = 0.5
	guide_panel.anchor_bottom = 0.5
	guide_panel.offset_left = 30.0
	guide_panel.offset_right = 30.0
	guide_panel.offset_top = 0.0
	guide_panel.offset_bottom = 0.0
	guide_panel.grow_horizontal = Control.GROW_DIRECTION_END
	guide_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.custom_minimum_size = Vector2(348.0, 0.0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_panel.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	head.add_child(_lbl("地标导览", "serif_bold", 24, Color(0.99, 0.965, 0.90)))
	head.add_child(_spacer())
	var close_hint := _lbl("G / Esc 关闭", "sans_medium", 15, GOLD_SOFT)
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close_hint)
	var sub := _lbl("选择地点，在地图上查看风景和前往方式。", "sans_medium", 15, TEXT_DIM)
	v.add_child(sub)
	var groups:=HBoxContainer.new()
	groups.add_theme_constant_override("separation",5)
	v.add_child(groups)
	for dest in [["校园",0],["海淀",24],["玉河",42],["长城",50],["延庆",54]]:
		var btn:=Button.new()
		btn.text=dest[0]
		btn.add_theme_font_override("font",mats.get_font("sans_bold"))
		btn.add_theme_font_size_override("font_size",14)
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.pressed.connect(_show_group.bind(int(dest[1])))
		groups.add_child(btn)
	var sep := ColorRect.new()
	sep.color = Color(0.914, 0.776, 0.518, 0.30)
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sep)
	var scroll := ScrollContainer.new()
	guide_scroll=scroll
	scroll.name = "GuideScroll"
	scroll.custom_minimum_size = Vector2(356.0, 512.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.follow_focus = false
	v.add_child(scroll)
	var rows_box := VBoxContainer.new()
	rows_box.name = "GuideRows"
	rows_box.add_theme_constant_override("separation", 4)
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(rows_box)
	for i in range(Landmarks.count()):
		rows_box.add_child(_make_guide_row(i))


func _show_group(idx:int)->void:
	guide_scroll.scroll_vertical=int(guide_rows[idx].position.y)

func _make_guide_row(index: int) -> PanelContainer:
	var lm: Dictionary = Landmarks.LIST[index]
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.custom_minimum_size = Vector2(332.0, 43.0)
	row.add_theme_stylebox_override("panel", _row_style(false, false))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var num := _lbl("%02d"%(index+1), "sans_bold", 15, GOLD)
	num.custom_minimum_size = Vector2(22.0, 0.0)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(num)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(_lbl(lm["name"], "sans_bold", 16, TEXT))
	var en := _lbl(lm["en"], "sans_medium", 10, GOLD_SOFT)
	en.clip_text = true
	v.add_child(en)
	var go := _lbl("›", "sans_bold", 20, TEXT_DIM)
	go.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(go)
	row.set_meta("index", index)
	row.set_meta("hover", false)
	row.mouse_entered.connect(_on_row_hover.bind(row, true))
	row.mouse_exited.connect(_on_row_hover.bind(row, false))
	row.gui_input.connect(_on_row_gui_input.bind(row))
	guide_rows.append(row)
	return row


func _row_style(is_active: bool, hover: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if is_active:
		sb.bg_color = Color(0.914, 0.776, 0.518, 0.20)
		sb.border_color = Color(0.914, 0.776, 0.518, 0.70)
	elif hover:
		sb.bg_color = Color(1.0, 1.0, 1.0, 0.09)
		sb.border_color = Color(1.0, 1.0, 1.0, 0.16)
	else:
		sb.bg_color = Color(1.0, 1.0, 1.0, 0.0)
		sb.border_color = Color(1.0, 1.0, 1.0, 0.0)
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	return sb


func _on_row_hover(row: PanelContainer, hover: bool) -> void:
	row.set_meta("hover", hover)
	_style_row(row)


func _on_row_gui_input(event: InputEvent, row: PanelContainer) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			landmark_selected.emit(int(row.get_meta("index")))


func _style_row(row: PanelContainer) -> void:
	var idx: int = int(row.get_meta("index"))
	var hover: bool = bool(row.get_meta("hover"))
	row.add_theme_stylebox_override("panel", _row_style(idx == active_index, hover))


func _refresh_guide_rows() -> void:
	for row in guide_rows:
		_style_row(row)


func _build_crosshair() -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.98, 0.92, 0.66)
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	sb.shadow_size = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(p)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -2.0
	p.offset_right = 2.0
	p.offset_top = -2.0
	p.offset_bottom = 2.0
	crosshair = p


func _build_bigmap() -> void:
	book=preload("res://scripts/map_book.gd").new()
	bigmap_layer=book
	add_child(book)
	book.setup(self)

func _build_pause_overlay() -> void:
	pause_overlay = PanelContainer.new()
	pause_overlay.add_theme_stylebox_override("panel", _sb(Color(0.042, 0.055, 0.076, 0.84), 24, Color(0.914, 0.776, 0.518, 0.42), 1, 26.0, 11.0))
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pause_overlay)
	pause_overlay.anchor_left = 0.5
	pause_overlay.anchor_right = 0.5
	pause_overlay.anchor_top = 1.0
	pause_overlay.anchor_bottom = 1.0
	pause_overlay.offset_left = 0.0
	pause_overlay.offset_right = 0.0
	pause_overlay.offset_top = -215.0
	pause_overlay.offset_bottom = -215.0
	pause_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_overlay.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pause_overlay.add_child(_lbl("鼠标已释放  ·  点击画面继续漫游  ·  或按 G 打开地标导览", "sans_medium", 15, TEXT))
	pause_overlay.visible = false


func _build_splash() -> void:
	splash = Control.new()
	splash.name = "Splash"
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash.visible = false
	add_child(splash)
	var bg := ColorRect.new()
	bg.color = Color(0.028, 0.040, 0.060, 0.60)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash.add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(v)
	var big := _lbl("海淀北部漫游", "title", 104, Color(0.985, 0.955, 0.885), 16)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big)
	var sub := _lbl("百望山   ·   玉河   ·   沙河   ·   居庸关   ·   八达岭   ·   延庆", "serif_bold", 26, GOLD, 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 10.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gap)
	var line := ColorRect.new()
	line.color = Color(0.914, 0.776, 0.518, 0.55)
	line.custom_minimum_size = Vector2(420.0, 1.0)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(line)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0.0, 8.0)
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(gap2)
	var tag := _lbl("逗号键 去处与声音     E 互动     G 导览     M 地图     Ctrl + E 电动车", "serif", 19, Color(0.965, 0.945, 0.905, 0.88), 6)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	_splash_tip = _lbl("按任意键进入街区   ·   鼠标转向   ·   WASD 行走", "sans_medium", 15, GOLD_SOFT, 4)
	_splash_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_splash_tip)


# ============================================================ runtime

func arrival(where:String,help:String)->void:
	_place.text=where
	_tip.text=help
	_arrive_time=6.3
	_arrival.modulate.a=.0
	_arrival.show()
	hint_panel.visible=_controls_pin
	if not _controls_pin:hint_panel.modulate.a=.0
	map_panel.visible=_controls_pin
	info_card.hide()

func _process(_delta: float) -> void:
	if world == null or player == null:
		return
	if not guide_visible and not bigmap_visible and hud_root.visible:
		_controls_hold=maxf(0.,_controls_hold-_delta)
		_arrive_time=maxf(0.,_arrive_time-_delta)
		_map_hold=maxf(0.,_map_hold-_delta)
		_arrival.visible=_arrive_time>0. and not _controls_pin
		_arrival.modulate.a=clampf(minf((6.3-_arrive_time)*4.,_arrive_time*1.9),.0,1.)
		var driving:=player.riding or player.guided or player.wall_guide.active or player.flying
		if driving!=_riding_before:
			_riding_before=driving
			_map_hold=6.2 if driving else 0.
		map_panel.visible=_controls_pin or _map_hold>.0
		map_panel.modulate.a=1. if _controls_pin else clampf(_map_hold*2.,.0,1.)
		_brand.visible=_controls_pin
		info_card.visible=_controls_pin or (_arrive_time<=0. and not player.frozen and _map_hold<=0.)
		if _arrive_time>0. and not _controls_pin:info_card.modulate.a=.0
		if crosshair:crosshair.modulate.a=.82 if _controls_pin else .0
		hint_panel.modulate.a=move_toward(hint_panel.modulate.a,1. if _controls_pin or _controls_hold>0. else 0.,_delta*2.)
		hint_panel.visible=hint_panel.modulate.a>.001
	var pos := Vector2(player.global_position.x, player.global_position.z)
	if player.wall_guide.active:
		var trail=player.wall_guide
		trail_status.text="%s  ·  余 %d m  ·  Enter %s"%[trail.destination,ceili(trail.meters_left),"继续" if trail.paused else "暂停"]
	elif player.guided:
		trail_status.text="%s    高度 %d m    还剩约 %d m    Enter 暂停"%[["主路","北脊","西山道","西山道返程","北岭步道","北岭下山","槐溪山道","槐溪下山","海坨山道","海坨下山"][player.branch],roundi(player.position.y),roundi(player.remaining[player.leg]+pos.distance_to(player.hike[player.leg]))]
	elif player.touring:
		var metres:int=player.route_index if player.reverse_route else (player.west.road.size() if player.western_tour else player.north.road.size())-player.route_index
		trail_status.text="%02d km/h   ·   距%s %.1f km   ·   Enter 停车"%[roundi(absf(player.bike_speed)*3.6),(("东口" if player.reverse_route else "北口") if player.western_tour else ("沙河" if player.reverse_route else "延庆")),metres*.001]
	elif world.north and world.north.valley_distance(pos)<4. and not player.flying and (pos.x< -2000. or absf(pos.y+9680.)>5. or absf(pos.x+1024.)<4.):
		trail_status.text=("海坨山道" if pos.x< -2000. else "槐溪山道")+("    Enter 上山   ·   Shift + Enter 下山" if not player.riding else "    Ctrl + E 下车步行")
	elif world.north and world.north.ridge_distance(pos)<4. and not player.flying:
		trail_status.text="北岭步道    Enter 上山   ·   Shift + Enter 下山" if not player.riding else "北岭步道    Ctrl + E 下车步行"
	elif world.west and world.west.AREA.has_point(pos) and not player.flying:
		var title:String=world.west.Sites.STOPS[world.west.Sites.closest(pos)][0]
		var mode:="骑行" if player.riding else "步行"
		trail_status.text="西山 · %s    %d m    Enter 沿路%s    Shift + Enter 反向"%[title,roundi(player.position.y),mode] if world.west.trail(pos)<5. else "西山 · %s    %d m    M 看山路    Ctrl + E 上下车"%[title,roundi(player.position.y)]
	elif player.riding:trail_status.text="%02d km/h   ·   空格刹车   C 视角   Ctrl + E 下车"%roundi(absf(player.bike_speed)*3.6)
	elif near_index in [50,52] and not player.flying:trail_status.text="Enter 登城    ·    Shift+Enter 另一侧"
	elif player.balcony:trail_status.text="望京楼    滚轮变焦    Enter 下楼"
	elif player.on_summit():trail_status.text="百望山    登顶    Enter 登楼远眺"
	elif not player.flying and pos.x< -1145 and pos.y> -382. and pos.y<430.:
		trail_status.text="百望山    相对高度 %d m    Enter 沿步道登山"%roundi(player.position.y)
	else:trail_status.text="逗号键 去处与声音   ·   E 互动   ·   G 导览"
	var best_zone := -1
	var best_zone_score := 1e9
	var best_view := -1
	var best_view_d := 11.0
	for i in range(Landmarks.count()):
		var lm: Dictionary = Landmarks.LIST[i]
		var p: Vector2 = lm["pos"]
		var zr: float = lm["zone_r"]
		var d := pos.distance_to(p)
		if d < zr:
			var score := d / zr
			if score < best_zone_score:
				best_zone_score = score
				best_zone = i
		var vp: Vector3 = lm["view"]
		var dv := pos.distance_to(Vector2(vp.x, vp.z))
		if dv < best_view_d:
			best_view_d = dv
			best_view = i
	var found := best_zone if best_zone >= 0 else best_view
	if found != near_index:
		near_index = found
		_update_info_card()


func toggle_controls()->void:
	_controls_pin=not (_controls_pin or _controls_hold>0.)
	_controls_hold=0.
	if _controls_pin:_update_info_card()
	else:
		_arrive_time=.0
		info_card.modulate.a=.0

func _update_info_card() -> void:
	if _tween_info != null and _tween_info.is_valid():
		_tween_info.kill()
	_tween_info = create_tween()
	if near_index >= 0 and (_arrive_time<=.0 or _controls_pin):
		var lm: Dictionary = Landmarks.LIST[near_index]
		info_name.text = lm["name"]
		info_en.text = lm["en"]
		info_desc.text = lm["desc"]
		_tween_info.tween_property(info_card, "modulate:a", 1.0, 0.30)
		_tween_info.tween_interval(2.31 if player.riding else 4.08)
		_tween_info.tween_property(info_card,"modulate:a",0.,.85)
	else:
		_tween_info.tween_property(info_card, "modulate:a", 0.0, 0.25)


func play_intro() -> void:
	if splash == null:
		return
	splash.visible = true
	splash.modulate.a = 1.0
	if _tween_splash != null and _tween_splash.is_valid():
		_tween_splash.kill()
	_tween_splash = create_tween()
	_tween_splash.tween_interval(2.4)
	_tween_splash.tween_property(splash, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_splash.tween_callback(_hide_splash)


func skip_intro() -> void:
	if splash == null or not splash.visible:
		return
	if _tween_splash != null and _tween_splash.is_valid():
		_tween_splash.kill()
	_tween_splash = create_tween()
	_tween_splash.tween_property(splash, "modulate:a", 0.0, 0.28)
	_tween_splash.tween_callback(_hide_splash)


func _hide_splash() -> void:
	if splash != null:
		splash.visible = false


func show_toast(text: String, hold: float = 2.3) -> void:
	if toast == null:
		return
	if _tween_toast != null and _tween_toast.is_valid():
		_tween_toast.kill()
	toast_label.text = text
	toast.modulate.a = 0.0
	_tween_toast = create_tween()
	_tween_toast.tween_property(toast, "modulate:a", 1.0, 0.20)
	_tween_toast.tween_interval(hold)
	_tween_toast.tween_property(toast, "modulate:a", 0.0, 0.55)


func set_time(index: int) -> void:
	_time_index = clampi(index, 0, 3)
	if time_chip != null:
		time_chip.text = "%s · %s" % [TIME_NAMES[_time_index], TIME_CLOCKS[_time_index]]


func set_active(index: int) -> void:
	active_index = index
	if map_view != null:
		map_view.active_index = index
	if bigmap_view != null:
		bigmap_view.active_index = index
	_refresh_guide_rows()


func set_guide_visible(open: bool) -> void:
	if open: set_hud_visible(true)
	guide_visible = open
	guide_panel.visible = open
	if hint_panel != null:
		hint_panel.visible = not open
	if open:
		_refresh_guide_rows()


func set_bigmap_visible(open:bool, slot:=-1)->void:
	bigmap_visible=open
	if open:
		skip_intro()
		bigmap_view.active_index=active_index
		book.open_at(slot)
	else:
		book.dismiss()

func toggle_hidden() -> void:
	hud_hidden = not hud_hidden
	hud_root.visible = not hud_hidden


func set_hud_visible(v: bool) -> void:
	hud_hidden = not v
	hud_root.visible = v


func set_mouse_captured(captured: bool) -> void:
	if pause_overlay != null:
		pause_overlay.visible = (not captured) and (not guide_visible) and (not bigmap_visible) and (not hud_hidden) and hud_root.visible
	if crosshair != null:
		crosshair.visible = captured


## 截图模式：彻底隐藏所有界面元素。
func set_clean_mode(clean: bool) -> void:
	if clean:
		hud_root.visible = false
		if splash != null:
			splash.visible = false
		if pause_overlay != null:
			pause_overlay.visible = false
		if bigmap_layer != null:
			bigmap_layer.visible = false
	else:
		hud_root.visible = not hud_hidden
