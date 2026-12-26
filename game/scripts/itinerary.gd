extends RefCounted
## The two lists share the same preview. Keeping the preview texture alive
## only while the page is open avoids pinning a second set of world assets.
const Routes=preload("res://scripts/routes.gd")
const FOCUS:=Color("ffdb98")
const IVORY:=Color("f9f4e8")
const MOSS:=Color("d5e2d9")
const DEEP:=Color("132420")
const HOVER:=Color("314c42")
const CLEAR:=Color(0,0,0,0)
const NAMES:=["山水漫游","小院与室内","声音","摄影手记"]

## Each entry has a place to look, a second activity, controls, and the next
## journal entry. Reading ahead never changes the player's location or time.
const NOTES:={
	"canopy":[
		"从东门沿石子路上山。夕阳照到右手边的倒木，树皮下藏着几簇小蘑菇。",
		"到半山先别急着赶路，站在树下听一会儿，找找树桩上的松鼠。",
		"回车 自动登山    Shift + 回车 走北脊","forest"],
	"forest":[
		"在半山的老树旁停住。松鼠从树干跳上矮桩时，蹲下来跟它打个照面。",
		"想把这段山色留下来？沿步道往上走，望京楼南边有张木工台。",
		"E 蹲下观察    滚轮 拉近","hut_studio"],
	"hut_studio":[
		"从铺地台到装格窗，在木工台前分四步盖好照相馆，再推门进去。",
		"用东窗前的相机拍张照片，转身看西墙。关上灯，还能放映风景照。",
		"E 动工    C 换机位    左键 拍照","canopy"],
	"north_pier":[
		"从小院门前的北渡口登船。穿过湖心岛时停停桨，看看船边散开的水纹。",
		"木舟会顺着水道划到南岸。下船后往左前方走，绕到茶舍正门。",
		"E 登船或快划    空格 停船或续行","lake_house"],
	"lake_house":[
		"推开木格门，轻拨铜壶架。等茶汤落稳，再端起这盏茉莉花茶。",
		"坐到窗边，把天气调到山雨。隔着一层竹帘，听雨点打在瓦上。",
		"E 斟茶、品茶    Ctrl + T 换天气","waterlily"],
	"waterlily":[
		"沿玉湖北岸走到浅湾。低头看浮叶，蹲下后把视线停在花苞上方。",
		"等蜻蜓落近水面，看看它点出的圆圈。回身往北走，院门就在岸边。",
		"E 蹲下或起身    滚轮 拉近","farm_house"],
	"farm_house":[
		"推开北屋中间的门。堂屋有盘围棋残局，执黑再落三子，收掉两颗白棋。",
		"往西到书案前画一卷西山。困了就去东屋放下竹帘，在炕上睡到天亮。",
		"看向棋盘、画案或炕面    E 互动","yard_build"],
	"yard_build":[
		"在西院给菜圃播种、浇水。等菜牌写上「可采收」，摘一篮送去东灶房。",
		"天冷时给院子添座火塘，再摆两张木凳。退出布置，走近火塘生火。",
		"B 布置庭院    E 种菜、采收或生火","wok_house"],
	"wok_house":[
		"进门直走，低头看铁铛。生火、擀面，等饼边鼓起再翻面，盛到青花盘里。",
		"带了西院的小白菜？用右边的汤锅焯熟，淋上蒜汁，端到窗边开饭。",
		"E 按提示做饭    门廊可借风灯","north_pier"],
	"paddy":[
		"沿田埂往林带走，听风掠过稻穗。站到树影里，回头看夕阳下的稻田。",
		"想走得远些就骑上电动车，往北清路方向去，向西还能到稻香湖。",
		"Ctrl + E 上下车    C 换骑行视角","afterrain"],
	"afterrain":[
		"雨刚停，沿南沙河的滨水绿道骑一段。放慢车速，听轮胎碾过湿路的声音。",
		"切到山雨，在河边看水面。下次赶个早，去沙河水库等雁群。",
		"Ctrl + E 骑车    Ctrl + T 换天气","migrants"],
	"migrants":[
		"清晨的雁群贴着沙河水库飞过。先望向远岸，等它们飞到栏杆上方。",
		"拍完雁阵，往脚下的浅滩看。白鹭收起长颈时，很快就会低头捕鱼。",
		"右键 取景    滚轮 变焦    左键 拍照","wild_shahe"],
	"wild_shahe":[
		"走到观鸟台前端，倚着栏杆朝浅滩看。白鹭站得很静，绿头鸭却一直在游。",
		"把镜头稍稍拉近，等白鹭探头。留意水面上跟着鸭子移动的细纹。",
		"E 倚栏或离开    滚轮 拉近","paddy"],
	"pass":[
		"在关沟的山路骑上电动车，沿盘山公路向北。弯道多，慢一点能看清山色。",
		"开始自动骑行后，按 C 换到跟车视角。沿途经过长城，再往北就是延庆。",
		"Ctrl + E 上车    回车 自动骑行","rampart"],
	"rampart":[
		"沿八达岭南线的垛口慢慢走，先望向下一座敌楼，再回头看山脊上的城墙。",
		"让时间继续向前，等日头落下去。光线正好时，再按一次定格。",
		"回车 沿城墙走    Shift + T 时间流动","guishui"],
	"guishui":[
		"走到亲水平台的尽头，把远岸留在画面上方，等雁群穿过晨雾。",
		"等鸟飞近再按下快门，给它们前方留一点水面。照片会收进摄影手记。",
		"右键 取景    左键 拍照    右键 收起","pass"],
	"campus_library":[
		"长桌上的绿灯有条拉链。翻开灯下的《清华园写生簿》，一页一页往后读。",
		"在阅览卡上盖枚章。还想找书，可以到馆内的目录柜前查一查。",
		"E 翻页、盖章或入座","campus_xuetang"],
	"campus_xuetang":[
		"在制图桌前转动大礼堂模型，从正面看看圆顶和柱廊，再翻开制图笔记。",
		"走到黑板前标出柱心轴线。记住柱子之间的距离，去大礼堂看一看。",
		"E 转动模型、看笔记或标线","campus_auditorium"],
	"campus_auditorium":[
		"从中央过道往前看，调光台在右手边。点亮舞台，钢琴曲《暮色》就响了。",
		"在七排一座坐下听一段，再换到十二排，看看舞台在视野里有多大。",
		"E 开灯演奏    靠近座椅按 E 落座","wild_lotus"],
	"wild_lotus":[
		"沿近春园东岸走到荷叶旁。蹲下看绿头鸭觅食，远一点的石头上站着白鹭。",
		"想给水鸟拍张照，先站起来，再举起相机。把几片荷叶留在画面前边。",
		"E 蹲下或起身    右键 取景","campus_library"],
}
const FIELD_NOTES:=[
	"先把母鹿放在画面一侧，给从它身后探出头的幼鹿留点位置。",
	"沿松林放慢脚步，等鹿从树影里走进一小片晨光。",
	"留意山脊林缘晃动的草尖，等幼鹿抬头，拍下背上的斑点。",
	"先对准树桩，等松鼠落下来。焦点跟上后，再把镜头拉近。",
	"先用广角找雁阵。等它们飞近，顺着飞行方向慢慢转动镜头。",
	"把荷叶放在近处，远处留给白鹭。等绿头鸭游过来再拍。",
	"贴着岸看水流。试着让一块卵石占住画角，拍出石缝里的水光。",
	"精细画质下看向芦苇，等萤火亮起。把相机放低，带上一点倒影。",
]
var h
var ui
var picture:TextureRect
var title:Label
var meta:Label
var caption:Label
var tags:Label
var entries:Array[Button]=[]
var center:Button
var next_note:Button
var next_id:=""
var page:=0
var chosen:=0
var active:=false
var protect_entry:=false

func _style(bg:Color,pad:=14.,vertical:=8.)->StyleBoxFlat:
	var s:StyleBoxFlat=ui._sb(bg,4,CLEAR,0,pad,vertical)
	s.shadow_size=0
	return s

func _label(parent:Control,txt:String,key:String,sz:int,color:Color)->Label:
	var l:Label=ui._lbl(txt,key,sz,color)
	parent.add_child(l)
	return l

func _row(parent:Control,sp:=12)->HBoxContainer:
	var box:=HBoxContainer.new()
	parent.add_child(box)
	box.add_theme_constant_override("separation",sp)
	return box

func _col(parent:Control,sp:=8)->VBoxContainer:
	var box:=VBoxContainer.new()
	parent.add_child(box)
	box.add_theme_constant_override("separation",sp)
	return box

func _button(parent:Control,txt:String,fn:Callable,hilite:=false)->Button:
	var b:=Button.new()
	b.text=txt
	b.add_theme_font_override("font",h.mats.get_font("sans_medium"))
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_color_override("font_color",DEEP if hilite else IVORY)
	b.add_theme_color_override("font_hover_color",DEEP if hilite else IVORY)
	b.add_theme_color_override("font_pressed_color",DEEP if hilite else IVORY)
	b.add_theme_stylebox_override("normal",_style(FOCUS if hilite else Color("223932")))
	b.add_theme_stylebox_override("hover",_style(Color("fce1ab") if hilite else HOVER))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed",_style(Color("dfb977") if hilite else Color("4a5c4c")))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(fn)
	b.focus_mode=Control.FOCUS_NONE
	parent.add_child(b)
	return b

func _stamp(button:Button,id:int)->void:
	if not ui.book or not ui.book.visited(id):return
	var ink:=_label(button,"已访","sans_medium",17,Color("beebcd"))
	ink.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	ink.offset_left=-58.
	ink.offset_right=-14.
	ink.offset_top=0.
	ink.offset_bottom=0.
	ink.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ink.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

func show(owner,which:int,initial:=0)->void:
	h=owner
	ui=h.hud
	page=which
	if page<2:h.travel_page=page
	h._open("guide")
	active=true
	protect_entry=true
	if not owner.get_tree().process_frame.is_connected(_arm):owner.get_tree().process_frame.connect(_arm,CONNECT_ONE_SHOT)
	var root:VBoxContainer=h.paper
	root.custom_minimum_size.x=1104.
	var strip:=_row(root,14)
	_label(strip,"京 北 行 记","serif_bold",30,IVORY)
	if ui.book:
		var count:=0
		for id in range(70,98):
			if ui.book.visited(id):count+=1
		_label(strip,"已到访  %d / 28"%count,"sans_medium",18,MOSS)
	strip.add_child(ui._spacer())
	for j in NAMES.size():
		_button(strip,NAMES[j],show.bind(h,j),j==page)
	strip.add_child(ui._spacer())
	_button(strip,"西山道",_map.bind("west",0))
	_button(strip,"逛街",_map.bind("city",0))
	_button(strip,"行囊   I",h.market.menu.bag)
	_button(strip,"返回    Esc",h.close)
	root.add_child(HSeparator.new())
	if page==2:
		_audio(root)
	elif page==3:
		_album(root)
	else:
		_entries(root)
		_preview(clampi(initial,0,9))
	root.add_child(HSeparator.new())
	var foot:=_row(root)
	var keys:="上下键选景     回车看地图，再点「前往这里」"
	if page==2:keys="End 静音或恢复"
	elif page==3:keys="左右键翻照片     点击观察点看地图，再点「前往这里」"
	_label(foot,"逗号键开关行记     Tab 切页     "+keys,"sans_medium",18,MOSS)
	foot.add_child(ui._spacer())
	if page==0:
		_label(foot,"野外观察","sans_medium",18,FOCUS)
		for entry in [["林间双鹿",0],["石隙山泉",6],["玉湖萤火",7]]:
			var trail:=_button(foot,entry[0],_map.bind("wildlife",entry[1]))
			trail.name="Observe"+str(entry[1])
			trail.add_theme_font_size_override("font_size",18)
			for state in ["normal","hover","pressed"]:
				var inset:StyleBox=trail.get_theme_stylebox(state)
				inset.content_margin_top=6.
				inset.content_margin_bottom=6.
	else:
		_label(foot,"海 淀 北 部    /    京 北 行 记","sans_medium",17,FOCUS)

func _entries(root:Control)->void:
	var row:=_row(root,32)
	var column:=_col(row,3)
	column.custom_minimum_size.x=328.
	var side:=_col(row,7)
	side.custom_minimum_size.x=744.
	picture=TextureRect.new()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size=Vector2(744,339)
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	side.add_child(picture)
	var head:=_row(side)
	title=_label(head,"","serif_bold",28,IVORY)
	head.add_child(ui._spacer())
	meta=_label(head,"","sans_medium",18,FOCUS)
	caption=_label(side,"","sans_medium",20,MOSS)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.custom_minimum_size=Vector2(736.,68.)
	caption.add_theme_constant_override("line_spacing",5)
	var bottom:=_row(side)
	tags=_label(bottom,"","sans_medium",18,MOSS)
	bottom.add_child(ui._spacer())
	next_note=_button(bottom,"接着读",_read_next)
	next_note.add_theme_font_size_override("font_size",18)
	center=_button(bottom,"  地图查看    Enter  ",go,true)
	entries=[]
	for i in 10:
		var label:String=Routes.SCENES[i][1]+" · "+Routes.SCENES[i][2] if page==0 else h.stops[h.guide_ids[i]].name
		var b:=_button(column,label,select.bind(i))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y=48.
		b.mouse_entered.connect(_hover.bind(i))
		_stamp(b,(70 if page==0 else 80)+i)
		entries.append(b)

func _read_next()->void:
	if not active or page>=2:return
	var index:=Routes.index_of(next_id)
	var target_page:=0
	if index<0:
		target_page=1
		index=h.guide_ids.find(next_id)
	if index<0:return
	if page==target_page:_preview(index)
	else:show(h,target_page,index)

func _story(key:String)->void:
	var note:Array=NOTES[key]
	caption.text=note[0]+"\n"+note[1]
	tags.text=note[2]
	next_id=note[3]
	var i:=Routes.index_of(next_id)
	var heading:String=Routes.SCENES[i][2] if i>=0 else String(h.stops[next_id].name).get_slice(" · ",1)
	next_note.text="接着读  ·  "+heading

func _arm()->void:protect_entry=false

func _hover(i:int)->void:
	if not protect_entry:_preview(i)
func _preview(i:int)->void:
	if not active or page>=2 or i<0 or i>=entries.size():return
	chosen=i
	for j in entries.size():
		var item:=entries[j]
		var style:=_style(Color("324a3e") if j==i else Color("1a3029"))
		style.border_width_left=3
		style.border_color=FOCUS if j==i else CLEAR
		item.add_theme_stylebox_override("normal",style)
		item.add_theme_color_override("font_color",FOCUS if j==i else IVORY)
		item.add_theme_color_override("font_hover_color",FOCUS if j==i else IVORY)
	var texture_id:=i+10
	if page==0:
		var s:Array=Routes.SCENES[i]
		title.text=s[2]
		meta.text="%s    /    %02d:%02d    %s"%[s[1],int(s[5])/60,int(s[5])%60,Routes.CONDITIONS[s[6]]]
		_story(s[0])
	else:
		var key:String=h.guide_ids[i]
		var room:Dictionary=h.stops[key]
		title.text=room.name
		meta.text=Routes.ROOM_NOTE[i]
		_story(key)
		texture_id=h.stops.keys().find(key)
	var path:="res://assets/trips/%d.png"%texture_id
	picture.texture=load(path) if ResourceLoader.exists(path) else load("res://assets/trips/0.png")

func _audio(parent:Control)->void:
	var body:=_col(parent,18)
	body.custom_minimum_size.y=507.
	_label(body,"环境与声音","serif_bold",26,IVORY)
	_label(body,"拖动滑块即可试听，音量会自动保存。坐进茶舍听雨时，可以把室外环境声稍稍调低。","sans_medium",19,MOSS)
	for i in 4:
		var bar:=_row(body,30)
		bar.custom_minimum_size.y=63.
		var name_tag:=_label(bar,["室外环境","室内与音乐","互动与脚步","骑行与风声"][i],"sans_medium",20,IVORY)
		name_tag.custom_minimum_size.x=132.
		var slider:=HSlider.new()
		slider.max_value=100.
		slider.value=h.acoustics.levels[i]*100.
		slider.custom_minimum_size=Vector2(536.,32.)
		slider.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		bar.add_child(slider)
		var amount:=_label(bar,"%d%%"%roundi(slider.value),"sans_medium",19,FOCUS)
		amount.custom_minimum_size.x=66.
		_label(bar,["林间风声、山泉与鸟鸣","屋檐落雨、钢琴与磁带","脚步、落子与斟茶声","电动车声与迎面风声"][i],"sans_medium",18,MOSS)
		slider.value_changed.connect(func(v:float):amount.text="%d%%"%roundi(v);h.acoustics.level(i,v*.01))
	var tail:=_row(body)
	_button(tail,"回到行记",show.bind(h,h.travel_page))
	_button(tail,"静音或恢复    End",h.main._handle_key.bind(KEY_END))

var album_index:=0
var previous:Button
var following:Button
var lens_note:Label
const CAMERA_HELP:="右键取景，滚轮变焦，左键拍照。\nR 调景深，C 切构图线，F12 留影。\n行记收录最近 120 张，原图存本机。"
func _album(root:Control)->void:
	var row:=_row(root,30)
	row.custom_minimum_size.y=507.
	var left:=_col(row,4)
	left.custom_minimum_size.x=320.
	_label(left,"野外观察点  ·  地图查看","serif_bold",24,FOCUS)
	for j in h.lens.FIELD_STOPS.size():
		var site:Array=h.lens.FIELD_STOPS[j]
		var b:=_button(left,site[1],_map.bind("wildlife",j))
		for style:String in ["normal","hover","pressed"]:
			var box:StyleBox=b.get_theme_stylebox(style)
			box.content_margin_top=4.
			box.content_margin_bottom=4.
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_entered.connect(_field_note.bind(j))
		b.mouse_exited.connect(_leave_site)
		_stamp(b,90+j)
	lens_note=_label(left,CAMERA_HELP,"sans_medium",18,MOSS)
	lens_note.custom_minimum_size=Vector2(305.,90.)
	lens_note.add_theme_constant_override("line_spacing",4)
	lens_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	left.add_child(ui._spacer(false))
	_button(left,"查看原图文件夹",_originals)
	var view:=_col(row,9)
	view.custom_minimum_size.x=754.
	picture=TextureRect.new()
	view.add_child(picture)
	picture.custom_minimum_size=Vector2(754.,424.)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var line:=_row(view)
	title=_label(line,"","serif_bold",24,IVORY)
	line.add_child(ui._spacer())
	previous=_button(line,"上一张",_flip.bind(-1))
	following=_button(line,"下一张",_flip.bind(1))
	meta=_label(view,"","sans_medium",18,MOSS)
	album_index=0
	_flip(0)

func _leave_site()->void:
	if active and page==3 and is_instance_valid(lens_note):lens_note.text=CAMERA_HELP

func _field_note(i:int)->void:
	if not active or page!=3:return
	var site:Array=h.lens.FIELD_STOPS[i]
	var hour:="%02d:%02d"%[int(site[5])/60,int(site[5])%60]
	# Never cover an actual photograph when the pointer passes over a site.
	if not h.lens.history.is_empty():
		lens_note.text=hour+"    取景建议\n"+FIELD_NOTES[i]
		return
	var path:="res://assets/scenery/%02d.bin"%(90+i)
	var image:=Image.new()
	if FileAccess.file_exists(path) and image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
		image.generate_mipmaps()
		picture.texture=ImageTexture.create_from_image(image)
		title.text="取景示例    /    "+site[1]+"    "+hour
		meta.text=FIELD_NOTES[i]
	else:
		picture.texture=load("res://assets/trips/15.png")
		title.text="选一处林地或水岸，拍下第一张照片"
		meta.text="点击左边的观察点，在地图查看取景位置。"

func _flip(direction:int)->void:
	var shots:Array=h.lens.history
	following.visible=shots.size()>1
	previous.visible=shots.size()>1
	if shots.is_empty():
		_field_note(0)
		return
	album_index=posmod(album_index+direction,shots.size())
	var card:Dictionary=shots[album_index]
	var path:String=h.lens.folder.path_join(card.file)
	picture.texture=null
	if FileAccess.file_exists(path):
		var im:=Image.load_from_file(path)
		if im and not im.is_empty():picture.texture=ImageTexture.create_from_image(im)
	title.text=card.where if picture.texture else "原图已被移走"
	var wildlife:String="    "+str(card.subject) if card.subject!="" else ""
	meta.text="%d / %d     %s    %s    %s mm%s"%[album_index+1,shots.size(),card.when,card.weather,card.lens,wildlife]

func _originals()->void:
	if h.lens.testing:return
	DirAccess.make_dir_recursive_absolute(h.lens.folder)
	OS.shell_open(ProjectSettings.globalize_path(h.lens.folder))

func go()->void:select(chosen)

func select(i:int)->void:
	if page==0:_map("roam",i)
	elif page==1:_map("visit",i)

func _map(kind:String,id:int)->void:
	h.close()
	h.main.preview_stop(kind,id)

func key(k:int,shift:=false)->void:
	if k==KEY_END:h.main._handle_key(k)
	elif k==KEY_TAB:show(h,posmod(page+(-1 if shift else 1),NAMES.size()))
	elif page==3 and k in [KEY_LEFT,KEY_RIGHT]:_flip(-1 if k==KEY_LEFT else 1)
	elif k in [KEY_LEFT,KEY_RIGHT] and page<2:show(h,1-page)
	elif k in [KEY_COMMA,KEY_E]:h.close()
	elif page==3:
		if k in [KEY_ENTER,KEY_KP_ENTER] and h.lens.history.size()>0:_flip(1)
	elif page==2:
		if k in [KEY_ENTER,KEY_KP_ENTER]:show(h,h.travel_page)
	elif k in [KEY_ENTER,KEY_KP_ENTER]:go()
	elif k==KEY_UP:_preview(posmod(chosen-1,10))
	elif k==KEY_DOWN:_preview(posmod(chosen+1,10))

func hide()->void:
	active=false
	if is_instance_valid(picture):picture.texture=null
	entries=[]
