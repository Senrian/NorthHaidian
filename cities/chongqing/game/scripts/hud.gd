extends "res://scripts/ink.gd"
## Native-resolution atlas, pause menu, field journal and contextual prompts.
const Light=preload("res://scripts/light.gd")
const LOG:="user://travel.cfg"
const ALL:=["全城","街巷","江景","乘游","南山","垂钓"]
const PINS:=["长江索道","李子坝","两江夜航","黄葛古道","灯影戏","三枚印章"]
const SUGGEST:=["新华路或上新街乘轿厢抵达对岸","在李子坝坐一趟穿楼轻轨","坐两江游船抵达另一座码头","沿山道登顶南山一棵树","在齐安戏楼落座看一次演出","在龙门浩老街寻齐三处印章"]
const PLACES:=["长江索道 · 新华","李子坝 · 2号线","洪崖洞码头","黄葛古道","齐安戏楼","龙门浩 · 老街"]
const DAYS:=["cable","transit","cruise","summit","huiguan","seals"]
const PROFILES:=["轻量","均衡","高清"]
const PAGE:=10
var w
var clean:=false
var opened:=false
var book:=false
var position_id:=0
var index:=0
var offset:=0
var group:=0
var lineup:Array[int]=[]
var shot:Texture2D
var pins:Dictionary={}
var visits:Dictionary={}
var tags:Dictionary={}
var changed:=false
var progress_ok:=true
var refresh:=0.
var action:=""
var zone:=""
var altitude:=.0
var measuring:=0.
var menu_row:=0
var hover:=""
var areas:Dictionary={}
var markers:Dictionary={}
var pointer_at:=Vector2(-50.,-50.)
var current:=-1
var badge_time:=0.
var badge_name:=""
var was_clean:=false
func build(world):
	w=world
	_load_notes()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in w.sites.size():tags[i]=_category(w.sites[i])
func _path()->String:
	return w.output.path_join("trial-log.cfg") if w.testing else LOG
func _load_notes():
	if w.testing and w.probe!="controls":return
	if not FileAccess.file_exists(_path()):return
	var cfg:=ConfigFile.new()
	if cfg.load(_path())!=OK:
		progress_ok=false
		return
	for key:String in ["seen","moments"]:
		var field=cfg.get_value("travel",key,[])
		if not field is Array:continue
		var state:=visits if key=="seen" else pins
		for item in field:
			if item is String:state[item]=true
	for id in ["longmen","skyline"]:
		var n=w.modules.get(id)
		var value=cfg.get_value("souvenirs",id,0)
		if n and value is int:
			if id=="longmen":n.stamp_mask=value&7
			else:n.book_mask=value&15
func save_notes():
	if not changed or (w.testing and w.probe!="controls") or not progress_ok:return
	var cfg:=ConfigFile.new()
	cfg.set_value("travel","seen",visits.keys())
	cfg.set_value("travel","moments",pins.keys())
	if "skyline" in w.modules:cfg.set_value("souvenirs","skyline",int(w.modules.skyline.book_mask)&15)
	if "longmen" in w.modules:cfg.set_value("souvenirs","longmen",int(w.modules.longmen.stamp_mask)&7)
	if cfg.save(_path())==OK:changed=false
	else:progress_ok=false
func arrived(id:int):
	if not visits.has(w.sites[id].name):
		visits[w.sites[id].name]=true
		changed=true
		save_notes()
func reached(key:String):
	if pins.has(key) or not key in DAYS:return
	pins[key]=true
	changed=true
	badge_time=4.1
	badge_name=PINS[DAYS.find(key)]
	save_notes()
func interaction(n):
	if n==w.modules.get("huiguan") and n.riding:reached("huiguan")
	if n==w.modules.get("longmen") or n==w.modules.get("skyline"):
		changed=true
		if w.modules.has("longmen") and w.modules.longmen.stamp_mask==7:reached("seals")
		save_notes()
func arrival(n):
	for key in ["transit","cruise","cable"]:
		if w.modules.get(key)==n:reached(key)
func _category(s:Dictionary)->int:
	if s.area=="hill":return 4
	if s.area=="fishing":return 5
	if s.area in ["cable","transit"] or "码头" in s.name:return 3
	if s.area in ["district","arch","riverbank"] or "江北嘴" in s.name or "朝天门" in s.name or "连廊" in s.name or "剧院" in s.name:return 2
	return 1
func _closest()->int:
	var low:=INF
	var closest:=0
	for i in w.sites.size():
		var delta:float=w.player.position.distance_squared_to(w.sites[i].pos)
		if delta<low:
			low=delta
			closest=i
	return closest
func _tag():
	var p:Vector3=w.cam.global_position
	altitude=p.y-1.61
	if w.active and w.active==w.modules.get("cruise"):return "两江游船"
	if w.active and w.active==w.modules.get("transit"):return "轨道交通 2 号线"
	if w.active and w.active==w.modules.get("cable"):return "长江索道"
	current=_closest()
	var near:Dictionary=w.sites[current]
	if near.pos.distance_to(w.player.position)<36.:
		if not w.active and near.pos.distance_to(w.player.position)<4.75 and w.player.is_on_floor():arrived(current)
		return String(near.name).get_slice(" · ",0)
	if p.z>1167.:return "南山"
	if p.z>999.:return "南滨路"
	if p.z< -380.:return "江北嘴"
	if p.z< -34.:return "嘉陵江"
	if p.z>573. or p.x>1079.:return "长江"
	if p.x< -995.:return "李子坝"
	if p.x>586.:return "朝天门"
	if p.z>462.:return "长滨路"
	if p.z<55.:return "嘉滨路"
	return "渝中半岛"
func frame(dt:float):
	if opened or w.paused:return
	var hidden:bool=clean or (w.active!=null and w.active==w.modules.get("fishing"))
	if was_clean!=hidden:
		was_clean=hidden
		queue_redraw()
	if hidden:return
	badge_time=maxf(0.,badge_time-dt)
	refresh-=dt
	measuring-=dt
	if refresh<.0:
		refresh=.086
		if measuring<=0.:
			measuring=.34
			zone=_tag()
			var top:Vector3=w.hill.TOP
			if not w.riding and not w.active and absf(w.player.position.y-top.y)<3. and w.player.position.distance_to(top)<26.:reached("summit")
		var n=w.ask()
		action=n.hint(w.player.position) if n else ""
		queue_redraw()

func _entries(wanted:int):
	lineup.clear()
	for i in w.sites.size():
		if group==0 or tags[i]==group:lineup.append(i)
	if lineup.is_empty():
		group=0
		_entries(w.selected)
		return
	index=maxi(lineup.find(wanted),0)
	offset=clampi(index-4,0,maxi(0,lineup.size()-PAGE))
	_pick(index)
func _pick(id:int):
	index=posmod(id,lineup.size())
	offset=clampi(offset,maxi(0,index-PAGE+1),mini(index,maxi(0,lineup.size()-PAGE)))
	position_id=lineup[index]
	shot=Cards.fetch(Cards.address(w.sites,position_id))
	queue_redraw()
func map_show(show:bool):
	opened=show
	book=false
	hover=""
	if show:
		group=0
		var wanted:=_closest()
		_entries(wanted)
		if w.active and w.active.has_method("_loose"):w.active._loose()
		if w.paused:w.paused=false
	else:shot=null
	# The atlas and journal cover the viewport. The translucent pause menu still needs the city.
	w.get_viewport().disable_3d=show
	w.mouse()
	refresh=.0
	queue_redraw()
func book_show():
	if w.paused:w.paused=false
	if not opened:map_show(true)
	opened=true
	book=true
	hover=""
	queue_redraw()
func pause_show(show:bool):
	if show:
		menu_row=0
		hover=""
	queue_redraw()
func _buttons()->Array:
	return ["继续漫游","城市地图","旅行手记","画面    "+PROFILES[w.quality],"切换为窗口" if w.is_full else "切换为全屏","退出游戏"]
func _choice(a:String):
	if a.is_empty():return
	if a=="close":
		if w.paused:w.toggle_pause(false)
		else:map_show(false)
	elif a=="journal":book_show()
	elif a=="map":map_show(true)
	elif a=="go":
		w.visit(position_id)
	elif a=="clock" or a=="air":
		if a=="clock":w.tone=(w.tone+1)%6
		else:w.weather=(w.weather+1)%3
		w.illum()
	elif a=="next":_pick(index+1)
	elif a=="prev":_pick(index-1)
	elif a=="return":
		map_show(false)
		w.recall()
	elif a.begins_with("pause"):
		match int(a.substr(5)):
			0:w.toggle_pause(false)
			1:map_show(true)
			2:book_show()
			3:w.change_quality()
			4:w.switch_screen()
			5:w.quit_game()
	elif a.begins_with("tag"):
		group=int(a.substr(3))%ALL.size()
		_entries(position_id)
	elif a.begins_with("stop"):
		var i:=int(a.substr(4))
		if i>=0 and i<lineup.size():
			if index==i:w.visit(position_id)
			else:_pick(i)
	elif a.begins_with("via"):
		var i:int=w.find_stop(a.substr(3))
		if i>=0:
			book=false
			group=0
			_entries(i)
	elif a.begins_with("mark"):
		var i:=int(a.substr(4))
		if i>=0 and i<lineup.size():_pick(i)
	queue_redraw()
func pointer(event):
	if not opened and not w.paused:return
	pointer_at=event.position
	var id:=""
	for k in areas:
		if areas[k].has_point(pointer_at):id=k
	if id.is_empty() and not book and not w.paused:
		var dist:=245.
		var hit:Array[int]=[]
		for i in markers:
			var d:float=markers[i].distance_squared_to(pointer_at)
			if d<dist:
				if d<dist-11.:hit.clear()
				hit.append(i)
				dist=d
		if not hit.is_empty():
			var place:=hit[0]
			if index in hit:place=hit[(hit.find(index)+1)%hit.size()]
			id="mark"+str(place)
	if id!=hover:
		hover=id
		if id.begins_with("pause"):menu_row=int(id.substr(5))
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:_choice(id)
		elif event.button_index==MOUSE_BUTTON_RIGHT:_choice("close")
		elif not w.paused and not book:
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_pick(index+1)
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:_pick(index-1)
func key(e:InputEventKey):
	var k:=e.keycode
	if w.paused:
		match k:
			KEY_UP,KEY_W:menu_row=posmod(menu_row-1,6)
			KEY_DOWN,KEY_S:menu_row=posmod(menu_row+1,6)
			KEY_ENTER,KEY_KP_ENTER:_choice("pause"+str(menu_row))
			KEY_M,KEY_TAB:map_show(true)
			KEY_I:book_show()
			KEY_F2:w.change_quality()
		queue_redraw()
		return
	if k==KEY_I:
		if book:map_show(false)
		else:book_show()
		return
	if k in [KEY_M,KEY_TAB]:
		map_show(book)
		return
	if book:return
	match k:
		KEY_UP,KEY_W:_pick(index-1)
		KEY_DOWN,KEY_S:_pick(index+1)
		KEY_HOME:_pick(0)
		KEY_END:_pick(lineup.size()-1)
		KEY_PAGEUP:_pick(maxi(0,index-PAGE))
		KEY_PAGEDOWN:_pick(mini(lineup.size()-1,index+PAGE))
		KEY_LEFT,KEY_A:_choice("tag"+str(posmod(group-1,ALL.size())))
		KEY_RIGHT,KEY_D:_choice("tag"+str((group+1)%ALL.size()))
		KEY_ENTER,KEY_KP_ENTER:_choice("go")
		KEY_F9:
			if not e.ctrl_pressed:_choice("return")
		KEY_T:_choice("air" if e.ctrl_pressed else "clock")

func _draw():
	if not w:return
	areas.clear()
	markers.clear()
	if opened:
		if book:_journal()
		else:_atlas()
	elif w.paused:_pause()
	elif not clean and not (w.active and w.active==w.modules.get("fishing")):_play()

func _hit(id:String,rect:Rect2)->bool:
	areas[id]=rect
	return hover==id
func _tab(id:String,label:String,x:float,y:float,width:float,height:float,hot:=false,sz:=20):
	var hl:=_hit(id,Rect2(x,y,width,height))
	box(x,y,width,height,(SEA.lightened(.058) if hl else SEA) if hot else (Color("d4d9c9") if hl else Color("e6e4d5")),7)
	say(label,x,y+height*.5+sz*.347,sz,PAPER if hot else INK,1,width,CENTER)
func _atlas():
	var s:Dictionary=w.sites[position_id]
	box(0,0,1600,900,DEEP)
	print_fill(shot,Rect2(0,0,950,540))
	fade(0,0,950,190,Color("0a1523e1"),Color("0d192800"))
	fade(0,184,950,320,Color("05141800"),Color("071e25"))
	box(0,504,950,396,DEEP)
	wordmark(48,38)
	say("重庆   /   CHONGQING",324,84,18,PAPER,1)
	var id:="%02d"%(position_id+1)
	var local_name:String=s.name
	var details:String=s.desc
	box(53,349,91,34,Color("c34e30"),6)
	say("第 "+id+" 站",53,373,17,Color.WHITE,1,91,CENTER)
	say(ALL[tags[position_id]],162,374,20,GOLD,1)
	say(local_name,48,447,49,PAPER,2,888)
	paragraph(details,54,494,22,PALE,835,2)
	_river_map()
	_settings()
	box(950,0,650,900,PAPER)
	say("山城漫游",994,78,38,INK,2)
	_tab("journal","旅行手记    I",1302,39,142,53)
	_tab("close","返回",1458,39,96,53)
	rule(995,112,1555,112,GHOST)
	for j in ALL.size():_tab("tag"+str(j),ALL[j],996.+j*94.6,134,84,47,j==group,21)
	for j in mini(PAGE,lineup.size()-offset):
		var i:=offset+j
		var id2:=lineup[i]
		var s2:Dictionary=w.sites[id2]
		var y:=201.+j*56.8
		var over:=_hit("stop"+str(i),Rect2(988,y,554,56))
		var hot:=i==index
		if hot or over:
			box(988,y,556,56,Color("ceddce") if hot else Color("e2e6d9"),6)
			if hot:box(987,y+7,5,42,SEA,3)
		else:rule(1000,y+56,1539,y+56,GHOST)
		say("%02d"%(id2+1),1006,y+37,19,SEA if hot else DIM,1)
		if visits.has(s2.name):draw_circle(Vector2(1045,y+29),3.5,RUST,true,-1,true)
		say(s2.name,1063,y+38,23,INK,1 if hot else 0,389)
		if hot:say("出发",1462,y+36,19,SEA,1,64,CENTER)
		else:say(ALL[tags[id2]],1460,y+36,17,DIM,0,68,CENTER)
	if lineup.size()>PAGE:
		var span:=565.*PAGE/lineup.size()
		box(1554,203,6,565,Color("dfddce"),3)
		box(1554,203+(565.-span)*offset/(lineup.size()-PAGE),6,span,SEA,3)
	rule(995,785,1555,785,GHOST)
	_tab("prev","上一站",995,811,109,48)
	_tab("next","下一站",1115,811,109,48)
	say("%02d   /   %02d"%[index+1,lineup.size()],1249,843,20,SEA,1)
	say("滚轮选站   ·   回车出发",1340,843,18,DIM,0,214,RIGHT)

func _settings():
	var x:=637.
	var w1:=263.
	for j in 2:
		var y:=581.+j*56.
		var id:="clock" if j==0 else "air"
		var on:=_hit(id,Rect2(x-2,y,w1+4,52))
		box(x,y,w1,49,Color("2c5554") if on else Color("18373e"),6)
		say("T   时刻" if j==0 else "Ctrl T   天气",x+13,y+32,17,PALE,0)
		say(Light.TITLES[w.tone] if j==0 else Light.CLIMATE[w.weather],x+112,y+32,20,GOLD,1,134,RIGHT)
	say("上图为游戏内取景",x,720,17,Color("9db7b5"),0,w1,CENTER)
	var hot:=_hit("go",Rect2(x,743,w1,68))
	box(x,743,w1,68,Color("ffdfa9") if hot else GOLD,9)
	say("出发",x+29,789,30,DEEP,1)
	say("ENTER",x+145,785,17,INK,1,87,RIGHT)
	if FileAccess.file_exists(w.stop_file()):
		var col:=GOLD if _hit("return",Rect2(x,817,w1,58)) else PALE
		say("F9    回到记录位置",x,855,18,col,1,w1,CENTER)
	else:say("Esc    返回当前地点",x,855,18,PALE,0,w1,CENTER)

func _pt(x:float,z:float)->Vector2:
	return Vector2(57.+(x+1610.)*.1617,584.+(z+899.)*.098)
func _route(pts:Array,t:Color,wd:=1.):
	var seq:=PackedVector2Array()
	for p in pts:seq.append(_pt(p[0],p[1]))
	draw_polyline(seq,t,wd,true)
func _river_map():
	var land:=Color("294744")
	var over:=Color("e2ad68")
	var bank:=Color("88bdb1")
	var rd:=Color("749187")
	box(54,576,546,269,land,10)
	for j in 8:
		var pts:=PackedVector2Array()
		for a in range(58,600,5):pts.append(Vector2(a,795.+j*5.6+sin(a*.035+j*.16)*3.6+cos(a*.05-j*.19)*1.7))
		draw_polyline(pts,Color("c3dfa429"),1.,true)
	var coast:=[[-1610,-36],[620,-36],[888,71],[1060,170],[1090,264],[991,365],[625,575],[-1610,575]]
	var water:=PackedVector2Array([_pt(-1610,-380),_pt(1740,-380),_pt(1740,1000),_pt(-1610,1000)])
	for i in range(coast.size()-1,-1,-1):water.append(_pt(coast[i][0],coast[i][1]))
	draw_colored_polygon(water,Color("17515f"))
	_route(coast,bank)
	_route([[-1610,-380],[1740,-380]],bank)
	_route([[-1610,1000],[1740,1000]],bank)
	for z in [-657,-527,-428,77,248,464,1054]:
		var end:=1740. if z< -380 or z>999 else 664.
		_route([[-1610,z],[end,z]],rd,1.)
	for x in [-1260,-732,-402,-210,0,362,608]:
		_route([[x,40],[x,510]],rd,1.)
	_route([[-1292,1],[-910,45],[-593,32],[-404,0]],over,2.)
	for s in [[190,-452,77],[539,438,1115],[1545,-420,1013]]:
		_route([[s[0],s[1]],[s[0],s[2]]],over,3.)
	draw_dashed_line(_pt(360,459),_pt(360,1124),GOLD,1.9,4.,true)
	var trail:=PackedVector2Array()
	for p in w.hill.points:trail.append(_pt(p.x,p.z))
	draw_polyline(trail,Color("d8c684"),1.6,true)
	for tag in [[-1368,-521,"江 北"],[-1045,-145,"嘉 陵 江"],[-1260,317,"渝 中"],[893,837,"长 江"],[-1402,1495,"南 岸"],[755,1530,"南 山"]]:
		var pos:=_pt(tag[0],tag[1])
		say(tag[2],pos.x,pos.y,16,Color("d6e5d5"),1)
	for j in lineup.size():
		var p:Vector3=w.sites[lineup[j]].pos
		var a:=_pt(p.x,p.z)
		markers[j]=a
		draw_circle(a,4.7,INK,true,-1.,true)
		draw_circle(a,3.1,GOLD if visits.has(w.sites[lineup[j]].name) else PALE,true,-1.,true)
	var here:Vector3=w.cam.global_position
	var loc:=_pt(here.x,here.z)
	if Rect2(64,585,525,245).has_point(loc):
		draw_circle(loc,14.,Color("52d9cf"),false,2.6,true)
	var loc2:Vector2=markers[index]
	draw_circle(loc2,10.,PAPER,true,-1.,true)
	draw_circle(loc2,7.,Color("ea6537"),true,-1.,true)
	if hover.begins_with("mark"):
		var item:=int(hover.substr(4))
		if item>=0 and item<lineup.size():
			var label:String=w.sites[lineup[item]].name
			var m:Vector2=markers[item]
			var wide:=length_of(label,18,1)+32.
			var left:=clampf(m.x-wide*.5,53.,603.-wide)
			box(left,m.y-53.,wide,38.,PAPER,6)
			say(label,left,m.y-27.,18,INK,1,wide,CENTER)
	say("行程示意图      橙色为所选地点，青色为当前位置",56,874,16,Color("abc1bd"))

func _journal():
	box(0,0,1600,900,PAPER)
	box(0,0,1600,160,INK)
	wordmark(59,42)
	say("旅行手记",365,94,40,PAPER,2)
	say("重 庆   /   已到访 %d 个地点"%visits.size(),623,92,21,GOLD)
	_tab("map","城市地图    M",1192,54,168,52)
	_tab("close","返回    Esc",1379,54,154,52)
	say("山城足迹",68,236,34,INK,2)
	say("沿路完成以下旅程，点选一项可查看起点。",69,282,20,DIM)
	for j in DAYS.size():
		var top:=312.+j*78.
		var done:=pins.has(DAYS[j])
		var over:=_hit("via"+PLACES[j],Rect2(64,top,683,76))
		if over:box(64,top,683,75,Color("e2e8d9"),6)
		rule(66,top+75,749,top+75,GHOST)
		draw_circle(Vector2(99,top+38),23.,RUST if done else DIM,false,1.5,true)
		say("记" if done else "%02d"%(j+1),71,top+45,21,RUST if done else DIM,2,55,CENTER)
		say(PINS[j],142,top+46,24,INK,1)
		say(SUGGEST[j],293,top+45,20,SEA if done else DIM)
		say("查看",668,top+45,19,SEA,1)
	rule(797,208,797,796,GHOST)
	var street=w.modules.get("longmen")
	var library=w.modules.get("skyline")
	for i in 2:
		var group2:="老街印章" if i==0 else "书局藏书"
		var key:="via龙门浩 · 老街石门" if i==0 else "via半山书局"
		var off:=238.+i*129.
		say(group2,850,off,28,INK,2)
		_tab(key,"去看看",1423,off-33,103,42,false,18)
		var names:Array=street.SEALS if street and i==0 else (library.District.BOOK_TITLES if library and i==1 else [])
		var bits:int=street.stamp_mask if street and i==0 else (library.book_mask if library and i==1 else 0)
		for j in names.size():
			var lit:=bits&(1<<j)
			var c:=RUST if lit else DIM
			var len2:=675./names.size()
			box(849.+j*len2,off+27,len2-12.,47,Color("eedfcf") if lit else Color("e8e6da"),5)
			say(names[j],849.+j*len2,off+58,19,c,1,len2-12.,CENTER)
	var fish=w.modules.get("fishing")
	var rows:Dictionary=fish.journal.rows if fish else {}
	say("江畔鱼谱",849,509,28,INK,2)
	say("放流记录   "+str(rows.size())+" / 9   ·   最长体长",1100,508,18,DIM,0,419,RIGHT)
	if fish:
		for i in 9:
			var x:=849.+(i%3)*226.
			var y:=540.+(i/3)*79.
			var spot:String="via垂钓 · "+["南滨路","江北嘴","嘉陵江"][i/3]
			if i%3==0 and _hit(spot,Rect2(849,y,677,72)):box(849,y,677,72,Color("dee3d4"),5)
			say(fish.SHOALS[i/3][i%3][0],x+6,y+24,21,INK,1)
			var value:Array=rows.get(str(i),[])
			var record:="尚未遇见" if value.is_empty() else "%d 尾  ·  %.1f 厘米"%[int(value[0]),float(value[1])*.1]
			say(record,x+6,y+54,17,DIM if value.is_empty() else RUST,0)
			rule(x+6,y+68,x+209,y+68,GHOST)
	say("手记保存在本机" if progress_ok else "手记文件读写受限，本次的进度只留在游戏中",68,849,18,DIM if progress_ok else RUST)
	say("点选鱼谱中的一行，前往对应钓位",850,849,18,SEA,1)

func _pause():
	box(0,0,1600,900,Color("031820aa"))
	fade(0,0,1100,900,Color("051e26ed"),Color("051e2600"),true)
	wordmark(120,92)
	say("重庆",122,267,56,PAPER,2)
	say("窗口已切出" if w.suspended else "暂停漫游",298,259,22,GOLD)
	var actions:=_buttons()
	for j in actions.size():
		var y:=304.+j*76.
		var on:=menu_row==j
		_hit("pause"+str(j),Rect2(122,y,420,64))
		box(122,y,420,64,GOLD if on else Color("143538e6"),7)
		say(actions[j],154,y+41,24,DEEP if on else PAPER,1)
		say(["Esc","M","I","F2","F11","Ctrl Q"][j],396,y+40,18,INK if on else GOLD,1,118,RIGHT)
	box(706,162,754,584,Color("08212aea"),16)
	say("漫游指南",762,237,33,GOLD,2)
	var keys:=["W A S D    /    Shift","E    /    C","Ctrl E    /    空格","Enter    /    Shift Enter","T    /    Ctrl T","Ctrl F9    /    F9","H    /    P    /    V","滚轮    /    中键","Ctrl Backspace"]
	var labels:=["移动    /    加速","互动或离开座位    /    切视角","上下电动车    /    刹车或跳跃","沿黄葛古道上山    /    下山","时刻    /    天气","记住位置    /    回到记录地点","隐藏提示    /    拍照    /    静音","调整视野    /    恢复视野","恢复到轻量窗口"]
	for j in keys.size():
		say(keys[j],762,300+j*49.,20,PALE,1)
		say(labels[j],1023,300+j*49.,21,PAPER)
	say("都市漫记    v"+str(ProjectSettings.get_setting("application/config/version")),127,837,17,PALE)

func _play():
	var sky:String=Light.TITLES[w.tone]+"  ·  "+Light.CLIMATE[w.weather]
	var h:=74.
	var zone_len:=length_of(zone,22,1)
	var width:=maxf(220.,zone_len+116.)
	box(31,28,width,h,SOFT,9.)
	draw_texture_rect(MARK,Rect2(43,38,52,52),false)
	say(zone,109,60,22,PAPER,1)
	say(sky,109,86,16,PALE)
	box(1290,31,278,49,SOFT,8.)
	say("M  地图      I  手记      Esc  暂停",1291,63,18,PAPER,1,276,CENTER)
	if badge_time>0.:
		box(1244,96,324,52,SHADE,7)
		say("手记已更新  ·  "+badge_name,1245,130,19,GOLD,1,322,CENTER)
	var walking:String=action
	var prefix:="E"
	if walking.is_empty() and w.guide:
		walking="沿石阶下山" if w.reverse else "沿石阶上山"
		walking+="    %d%%    再按一次停步"%roundi(100.*float(w.hill.points.size()-w.path_index if w.reverse else w.path_index)/w.hill.points.size())
		prefix="Enter"
	elif walking.is_empty() and w.riding:
		prefix="Ctrl E"
		walking="%d km/h    下车     空格  刹车    C  切视角"%roundi(w.wheel*3.6)
	elif walking.is_empty() and w.player.position.distance_to(w.hill.START)<8.:
		prefix="Enter"
		walking="沿黄葛古道登山"
	elif walking.is_empty() and Time.get_ticks_msec()-w.boot<70000:
		prefix="Ctrl E"
		walking="骑电动车     Shift  加速     T  换时刻"
	if not walking.is_empty():
		var edge:=maxf(length_of(prefix,18,1)+26.,40.)
		var wd:=minf(1354.,length_of(walking,21,1)+edge+55.)
		var x:=(1600.-wd)*.5
		box(x,797,wd,61,SHADE,9)
		box(x+13,809,edge,37,GOLD,6.)
		say(prefix,x+13,834,18,INK,1,edge,CENTER)
		say(walking,x+edge+31,835,21,PAPER,1,wd-edge-40)
	if w.toast_clock>0. and not w.toast_message.is_empty():
		var msg:String=w.toast_message
		var sz:=21
		var wd:=minf(967.,length_of(msg,sz)+62.)
		var lines:=mini(5,maxi(1,ceili(length_of(msg,sz)/maxf(100.,wd-50.))))
		var height:=lines*33.+28.
		var y:=(776. if walking!="" else 840.)-height
		box((1600.-wd)*.5,y,wd,height,SHADE,9.)
		paragraph(msg,(1600.-wd)*.5+26.,y+36.,sz,PAPER,wd-48.,5)
