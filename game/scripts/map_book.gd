extends Control
## A click only opens a field card. The one travel button owns confirmation.
const Index=preload("res://scripts/scenery_index.gd")
const PAPER:=Color("f3eee2")
const GOLD:=Color("f1cb8e")
const MUTED:=Color("bad1c5")
const LINE:=Color("42564f")
const DARK:=Color("12221f")
const BASE:=Color("1b302b")
const HOVER:=Color("38574a")
const CATEGORIES:=["全部","山水","室内","摄影","地标","生活","西山","商场","山湖","东北","山镇","钓鱼","园林","足迹"]
var hud
var m
var map
var frame:Control
var picture:TextureRect
var meta:Label
var heading:Label
var story:Label
var tips:Label
var dist:Label
var caption:Label
var findbox:LineEdit
var go:Button
var scroll:ScrollContainer
var list:VBoxContainer
var rows:Array=[]
# Buttons retain their list position. Rebinding their IDs avoids deleting and
# rebuilding the entire district list on each keystroke or click.
var _pool:Array[Button]=[]
const RECENT_VIEWS:=5
var _views:Dictionary={}
var _view_order:Array[String]=[]
var buttons:Array[Button]=[]
var filters:Array[Button]=[]
var regions:Array[Button]=[]
var filtered:Array=[]
var selected:=-1
var group:=""
var origin:=Vector2.ZERO
var _was_frozen:=false
var _is_open:=false
var _was_hidden:=false
var _ui_visible:=true
var _ferry_pause:=false
var _moving:=false
var _is_search:=false
var race_links:Array[Button]=[]
var map_help:Label
var counter:Label
var stamps:Dictionary={}
var _logfile:=""
var _sample:=.0
var _visited_points:Array[Vector3]=[]
var _candidate:=-1
var _stayed:=0.
var _entrance:=-1
var _entered:=0.


func _place(parent:Node,node:Control,x:float,y:float,width:float,height:float)->void:
 parent.add_child(node)
 node.position=Vector2(x,y)
 node.size=Vector2(width,height)

func _block(parent:Node,x:float,y:float,width:float,height:float,tint:Color)->ColorRect:
 var r:=ColorRect.new()
 r.color=tint
 r.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _place(parent,r,x,y,width,height)
 return r

func _label(txt:String,x:float,y:float,width:float,height:float,sz:int,tint:Color,face:="sans_medium")->Label:
 var l:Label=hud._lbl(txt,face,sz,tint)
 l.clip_text=true
 l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 _place(frame,l,x,y,width,height)
 return l

func _style(tint:Color,edge:=false,pad:=5.)->StyleBoxFlat:
 var st:=StyleBoxFlat.new()
 st.bg_color=tint
 st.set_corner_radius_all(4)
 st.border_color=LINE
 if edge:st.set_border_width_all(1)
 st.content_margin_left=pad
 st.content_margin_right=pad
 st.content_margin_top=0.
 st.content_margin_bottom=0.
 return st

func _button(txt:String,fn:Callable,sz:=17)->Button:
 var b:=Button.new()
 b.text=txt
 b.focus_mode=Control.FOCUS_NONE
 b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 b.add_theme_font_override("font",hud.mats.get_font("sans_medium"))
 b.add_theme_font_size_override("font_size",sz)
 b.add_theme_stylebox_override("hover",_style(HOVER))
 b.add_theme_stylebox_override("pressed",_style(Color("536657")))
 b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
 for k in ["font_hover_color","font_pressed_color"]:b.add_theme_color_override(k,PAPER)
 _highlight(b,false)
 b.pressed.connect(fn)
 return b

func _highlight(b:Button,on:bool)->void:
 if b.get_meta("selected",-1)==int(on):return
 b.set_meta("selected",int(on))
 b.add_theme_color_override("font_color",DARK if on else PAPER)
 b.add_theme_stylebox_override("normal",_style(GOLD if on else BASE))

func _action(txt:String,x:float,y:float,w:float,h:float,fn:Callable,sz:=17)->Button:
 var b:=_button(txt,fn,sz)
 _place(frame,b,x,y,w,h)
 return b

func setup(parent_hud)->void:
 hud=parent_hud
 name="SceneryMap"
 hide()
 mouse_filter=Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var dim:=ColorRect.new()
 dim.color=Color("081310e6")
 dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(dim)
 dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 frame=Control.new()
 frame.name="Frame"
 add_child(frame)
 frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 frame.position=Vector2(24,23)
 frame.size=Vector2(1552,854)
 frame.set_anchors_preset(Control.PRESET_CENTER,true)
 frame.offset_left=-776
 frame.offset_top=-427
 frame.offset_right=776
 frame.offset_bottom=427
 _block(frame,0,0,1552,854,DARK)
 _block(frame,0,0,1552,2,GOLD)
 _block(frame,0,75,1552,1,LINE)
 _label("京 北 舆 图",26,9,208,60,31,PAPER,"serif_bold")
 _label("海淀  /  昌平  /  延庆",217,21,179,40,16,MUTED)
 for i in CATEGORIES.size():
  filters.append(_action(CATEGORIES[i],378+49*i,18,47,40,_filter.bind(i),18))
 counter=_label("",1071,18,151,40,17,GOLD)
 _action("背包",1223,18,77,40,_inventory)
 _action("旅行手记",1310,18,100,40,_journal)
 _action("关闭   Esc",1422,18,107,40,_close)
 var points:=[["全图",-1],["我的位置",-2],["清华园",0],["百望山",39],["西山",101],["北岭",110],["玉河",42],["沙河",45],["南口",48],["居庸关",50],["八达岭",52],["延庆",54],["槐溪谷",124]]
 var x:=24
 for pair in points:
  var width:=23+18*str(pair[0]).length()
  var b:=_action(pair[0],x,93,width,38,_region.bind(pair[1]))
  regions.append(b)
  x+=width+7
 map=CampusMapView.new()
 map.name="BigMapView"
 map.setup(hud.world,hud.player,hud.mats,true)
 hud.bigmap_view=map
 _place(frame,map,24,147,990,624)
 map.picked.connect(_picked)
 map_help=_label("拖动平移    /    滚轮缩放    /    右键全图    /    ↑ ↓ 选地点    /    回车前往",26,785,810,54,17,MUTED)
 for i in 4:
  var dest:int=Index.Lake.FIRST+(0 if i==0 else i+4)
  var text:String=["巡湖  ·  南埠船行","短坡  ·  0.84 公里","越岭  ·  2.02 公里","长程  ·  8.59 公里"][i]
  race_links.append(_action(text,24+216*i,791,203,42,_list_pick.bind(dest),17))
 _action("－",909,790,48,42,_zoom.bind(.74),23)
 _action("＋",966,790,48,42,_zoom.bind(1.35),23)
 _block(frame,1037,76,1,755,LINE)
 findbox=LineEdit.new()
 findbox.name="FindSite"
 findbox.placeholder_text="搜索地点或玩法，如「看鹿」「划船」"
 findbox.clear_button_enabled=true
 findbox.add_theme_font_override("font",hud.mats.get_font("sans_medium"))
 findbox.add_theme_font_size_override("font_size",18)
 findbox.add_theme_color_override("font_color",PAPER)
 findbox.add_theme_color_override("font_placeholder_color",MUTED)
 findbox.add_theme_color_override("caret_color",GOLD)
 findbox.add_theme_stylebox_override("normal",_style(Color("091b17"),true,14.))
 findbox.add_theme_stylebox_override("focus",_style(Color("29453b"),true,14.))
 _place(frame,findbox,1061,90,467,44)
 findbox.text_changed.connect(_query)
 findbox.text_submitted.connect(func(_t):findbox.release_focus())
 picture=TextureRect.new()
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 picture.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
 _place(frame,picture,1061,147,467,205)
 meta=_label("",1061,362,310,32,17,GOLD)
 dist=_label("",1367,362,161,32,16,MUTED)
 dist.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 heading=_label("",1060,395,470,45,27,PAPER,"serif_bold")
 story=_label("",1061,451,467,115,18,PAPER)
 story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 story.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 story.add_theme_constant_override("line_spacing",2)
 tips=_label("",1061,561,467,38,16,MUTED)
 go=_action("前往这里",1061,605,467,49,confirm,20)
 go.name="Travel"
 _highlight(go,true)
 go.add_theme_stylebox_override("hover",_style(Color("ffe0a5")))
 go.add_theme_color_override("font_hover_color",DARK)
 caption=_label("",1061,666,467,32,16,GOLD)
 scroll=ScrollContainer.new()
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 _place(frame,scroll,1061,704,467,128)
 list=VBoxContainer.new()
 list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 list.add_theme_constant_override("separation",4)
 scroll.add_child(list)
func bind(owner_node)->void:
 m=owner_node
 rows=Index.build(m.life)
 map.sites=rows
 # Each stamp belongs to its scene, including distinct stops sharing one pier.
 for i in rows.size():
  if i<70:_visited_points.append(Landmarks.LIST[i].view)
  elif i<80:_visited_points.append(Index.Routes.SCENES[i-70][3])
  elif i<90:_visited_points.append(m.life.stops[m.life.guide_ids[i-80]].pos)
  elif i<98:_visited_points.append(m.life.lens.FIELD_STOPS[i-90][2])
  elif i<101:_visited_points.append(Index.Market.landing(i-98))
  elif i<Index.City.FIRST:_visited_points.append(Index.West.landing(i-101))
  elif i<Index.Lake.FIRST:_visited_points.append(Index.City.STARTS[i-Index.City.FIRST])
  elif i<Index.Valley.FIRST:_visited_points.append(Index.Lake.landing(i-Index.Lake.FIRST))
  elif i<Index.Palace.FIRST:_visited_points.append(Index.Valley.landing(i-Index.Valley.FIRST))
  else:_visited_points.append(Index.Palace.landing(i-Index.Palace.FIRST))
 if not m._shot_mode and not m._selftest:_logfile="user://journey_stamps.json"
 _load_stamps()

func _load_stamps()->void:
 stamps.clear()
 if not _logfile.is_empty() and FileAccess.file_exists(_logfile):
  var data=JSON.parse_string(FileAccess.get_file_as_string(_logfile))
  if data is Dictionary and data.get("version")==1 and data.get("entries") is Dictionary:
   for i in Index.COUNT:
    var t=data.entries.get(str(i))
    if t is String and t.length()==5 and t[2]==":":stamps[str(i)]=t
 _count_stamps()

func _count_stamps()->void:
 counter.text="已到访   %d / %d"%[stamps.size(),Index.COUNT]

func visited(id:int)->bool:
 return stamps.has(str(id))

func _mark(id:int)->void:
 if id<0 or id>=Index.COUNT or visited(id):return
 var time:=posmod(int(m.daylight.hour*60.),1440)
 stamps[str(id)]=Index.minute(time)
 _count_stamps()
 if _logfile.is_empty():return
 var tmp:=_logfile+".tmp"
 var buffer:=JSON.stringify({"version":1,"entries":stamps})
 var file:=FileAccess.open(tmp,FileAccess.WRITE)
 if file:
  file.store_string(buffer)
  file.close()
  if FileAccess.get_file_as_string(tmp)==buffer and DirAccess.rename_absolute(tmp,_logfile)==OK:return
 hud.show_toast("足迹已记在本次旅途中，暂时无法写入磁盘")

func entered(id:int)->void:
 _candidate=-1
 _entrance=id
 _entered=1.6
 if id>=0 and id<Index.COUNT and hud.player.position.distance_squared_to(_visited_points[id])<9.:_mark(id)

func _process(dt:float)->void:
 if not m or _is_open or not m._input_ready or m._shot_mode or m._selftest or m.atlas_open:return
 if m.life.modal!="" or hud.guide_visible or m.window_guard.active or m.window_guard.inactive:return
 var p:PlayerController=hud.player
 if p.flying or p.frozen or p.balcony:return
 _sample+=minf(.2,dt)
 if _sample<.25:return
 var step:=_sample
 _sample=.0
 if not p.is_on_floor():return
 var here:Vector3=p.position
 if _entrance>=0 and _entrance<Index.COUNT:
  _entered-=step
  if _entered>0. and here.distance_squared_to(_visited_points[_entrance])<25.:
   _mark(_entrance)
   return
  _entrance=-1
 var best:=INF
 var nearest:=-1
 for i in _visited_points.size():
  var r:=7.0 if i<70 else (2.2 if i>=80 and i<90 else 3.5)
  var delta:=here-_visited_points[i]
  if absf(delta.y)>2.6:continue
  var d:=delta.length_squared()
  if d<r*r and d<best:
   nearest=i
   best=d
 # A casual walk can discover a stop. A single frame crossing it cannot.
 if nearest!=_candidate:
  _candidate=nearest
  _stayed=.0
 if nearest>=0 and not visited(nearest):
  _stayed+=step
  if _stayed>=1.0:_mark(nearest)


func _close()->void:
 m._set_bigmap(false)

func _inventory()->void:
 _close()
 m.life.market.menu.bag()

func _journal()->void:
 _close()
 m.life.guide()

func _set_text_empty()->void:
 findbox.release_focus()
 findbox.text=""
 _is_search=false

func _region(i:int)->void:
 _set_text_empty()
 group="东北" if i==Index.Valley.FIRST else ("西山" if i in [101,110] else "")
 map.region_focus(i)
 var j:=-2
 for k in regions.size():
  j=[-1,-2,0,39,101,110,42,45,48,50,52,54,124][k]
  _highlight(regions[k],j==i)
 _refresh(i if i>=0 else -1,false)

func _filter(i:int)->void:
 _set_text_empty()
 group="" if i==0 else CATEGORIES[i]
 _refresh(Index.Lake.FIRST if group=="山湖" else -1,true)
 if group=="西山":map.region_focus(101)
 if group=="商场":map.region_focus(Index.City.FIRST)
 if group=="东北":map.region_focus(Index.Valley.FIRST)
 if group=="园林":map.region_focus(Index.Palace.FIRST)
 if group in ["山镇","钓鱼"]:map.focus_site(selected)

func _query(text:String)->void:
 if text!=findbox.text:findbox.text=text
 _is_search=not text.strip_edges().is_empty()
 group=""
 _refresh(-1,_is_search)

func _zoom(scale:float)->void:
 map.zoom_step(scale)

func _picked(i:int)->void:
 if not visible or not i in filtered:return
 findbox.release_focus()
 _choose(i,false)
 _order(i)

func _list_pick(i:int)->void:
 findbox.release_focus()
 _choose(i,true)

func select_key(k:int)->bool:
 if not _is_open or not visible or findbox.has_focus() or _moving:return false
 if k==KEY_ENTER or k==KEY_KP_ENTER:
  if not go.disabled:confirm()
  return true
 if k not in [KEY_UP,KEY_DOWN] or buttons.is_empty():return false
 var pos:=0
 for j in buttons.size():
  if buttons[j].get_meta("slot")==selected:
   pos=j
   break
 pos=posmod(pos+(1 if k==KEY_DOWN else -1),buttons.size())
 _press_row(pos)
 scroll.ensure_control_visible(buttons[pos])
 return true

func _press_row(pos:int)->void:
 if pos>=0 and pos<buttons.size():_list_pick(buttons[pos].get_meta("slot"))

func open_at(i:=-1)->void:
 if not m:return
 if not _is_open:
  _was_frozen=hud.player.frozen
  _was_hidden=hud.hud_hidden
  _ui_visible=m.life.ui.visible
  m.life.ui.hide()
  _ferry_pause=m.life.ferry.at_anchor
  if m.life.ferry.passage:m.life.ferry.at_anchor=true
  hud.player.frozen=true
  _is_open=true
 show()
 _set_text_empty()
 Index.refresh_stop(rows,m)
 var eye:Vector3=hud.player.camera.global_position if m.life.lake.skiff.passage else hud.player.position
 origin=Vector2(eye.x,eye.z)
 _moving=false
 map.dragging=false
 var recovery:=i==Index.COUNT
 group="足迹" if recovery else (rows[i].group if i>=101 and i<Index.COUNT else "")
 map.region_focus(-2)
 for j in regions.size():_highlight(regions[j],i==-1 and j==1)
 _refresh(i,i>=0)

func dismiss()->void:
 if _is_open:
  if is_instance_valid(m.life.ui):m.life.ui.visible=_ui_visible
  if m.life.ferry.passage:m.life.ferry.at_anchor=_ferry_pause
  hud.player.frozen=_was_frozen
  hud.set_hud_visible(not _was_hidden)
 _is_open=false
 findbox.release_focus()
 picture.texture=null
 hide()

func _refresh(wanted:int,move:bool)->void:
 var query:=findbox.text.strip_edges().to_lower().replace("愈合公园","玉河").replace("看鹿","鹿").replace("愈合","玉河").replace("玉河公园","玉河")
 filtered=[]
 for i in rows.size():
  var item:Dictionary=rows[i]
  if group=="足迹":
   if i!=Index.COUNT and not visited(i):continue
  elif group!="" and item.group!=group:continue
  if query!="" and query not in (str(item.match)+" "+str(item.when)).to_lower():continue
  filtered.append(i)
 map_help.visible=group!="山湖"
 for chip in race_links:chip.visible=group=="山湖"
 map.filter_group="" if group=="足迹" else group
 map.screen_ids=filtered.duplicate() if filtered else [-1]
 for j in filters.size():_highlight(filters[j],not _is_search and (group==CATEGORIES[j] or (group=="" and j==0)))
 if move:
  for b in regions:_highlight(b,false)
 if filtered.is_empty():
  selected=-1
  map.selected_site=-1
  map.queue_redraw()
  go.disabled=true
  go.text="请选择地点"
  picture.texture=null
  heading.text="还没有记录点" if group=="足迹" else "没有找到这个地点"
  story.text="到访后会自动留下足迹。步行时按 Ctrl + F9 还可以记录一个自选位置。" if group=="足迹" else "试试更短的词，例如「山」「船」「鹿」，或者点上方分类浏览。"
  meta.text=""
  dist.text=""
  tips.text=""
  _order(-1)
  return
 var focus:Vector2=map.center
 var id:int=-1
 var best:=INF
 for idx in filtered:
  var d:=focus.distance_squared_to(rows[idx].pos)
  if d<best:
   best=d
   id=idx
 if group=="足迹" and Index.COUNT in filtered:id=Index.COUNT
 if wanted in filtered:id=wanted
 _choose(id,move)
 _order(id)

func _order(anchor:int)->void:
 var ids:=filtered.duplicate()
 if anchor>=0:
  var here:Vector2=rows[anchor].pos
  ids.sort_custom(func(a,b):return here.distance_squared_to(rows[a].pos)<here.distance_squared_to(rows[b].pos))
  ids.erase(anchor)
  ids.push_front(anchor)
 caption.text=("搜索结果" if _is_search else "附近与更多地点")+"　 /　"+str(ids.size())+" 处"
 for pos in range(ids.size(),buttons.size()):buttons[pos].hide()
 buttons.clear()
 for pos in ids.size():
  var j:int=ids[pos]
  var item:Dictionary=rows[j]
  var detail:=("已访" if visited(j) else str(item.group))+"　　"+str(item.name)
  if pos==_pool.size():
   var fresh:=_button("",_press_row.bind(pos))
   fresh.custom_minimum_size.y=39.
   fresh.alignment=HORIZONTAL_ALIGNMENT_LEFT
   fresh.clip_text=true
   list.add_child(fresh)
   _pool.append(fresh)
  var b:=_pool[pos]
  b.text="  "+detail
  b.add_theme_font_size_override("font_size",16 if detail.length()>23 else 17)
  b.set_meta("slot",j)
  b.show()
  _highlight(b,selected==j)
  buttons.append(b)
 scroll.scroll_vertical=0

func _choose(i:int,move:bool)->void:
 if i<0 or i>=rows.size():return
 selected=i
 for j in race_links.size():
  var station:=i-Index.Lake.FIRST
  _highlight(race_links[j],j==(0 if station<Index.Lake.PIERS.size() else station-4))
 map.selected_site=i
 if move:map.focus_site(i)
 map.queue_redraw()
 for button in buttons:_highlight(button,button.get_meta("slot")==i)
 var row:Dictionary=rows[i]
 heading.text=row.name
 heading.add_theme_font_size_override("font_size",24 if heading.text.length()>15 else 27)
 meta.text=row.group+"    /    "+row.when
 if visited(i):
  meta.text+="    ·    初访 "+str(stamps[str(i)])
 meta.add_theme_font_size_override("font_size",15 if visited(i) else 17)
 story.text=row.desc
 story.add_theme_font_size_override("font_size",16 if story.text.length()>91 else (17 if story.text.length()>80 else 18))
 story.tooltip_text=row.desc
 tips.text=row.tips
 tips.add_theme_font_size_override("font_size",14 if tips.text.length()>30 else 16)
 var d:=origin.distance_to(row.pos)
 dist.text="就在附近" if d<5 else ("%d 米"%roundi(d) if d<1000. else "%.1f 公里"%(d*.001))
 go.text="回到记录点" if i==Index.COUNT else "前往这里"
 go.disabled=false
 if row.group=="山湖":
  var site:=i-Index.Lake.FIRST
  if site>=Index.Lake.PIERS.size():
   go.text="开始骑行挑战"
   var best:=int(m.life.market.account.data.lake_times.get(str(site-Index.Lake.PIERS.size()+2),0))
   if best:tips.text="个人最佳  "+m.life.lake.duration(best)+"    ·    R 退赛"
  elif site==0:
   story.text="船头朝着湖心。按 E 登船，W 起桨，A、D 转向，靠近灯桩按 E 上岸。也可走环湖木道，去三处岸站点灯。\n"+m.life.lake.status()
 picture.texture=null
 picture.show()
 if row.photo>=0:
  var f:="res://assets/scenery/%02d.bin"%row.photo
  var update:="res://field/%d.bin"%row.photo
  if FileAccess.file_exists(update):f=update
  if row.group=="山湖":
   f="res://field/%d.bin"%row.photo
   if not FileAccess.file_exists(f):f="res://assets/scenery/108.bin"
  if row.photo>=98 and row.photo<101 and not FileAccess.file_exists(f):f="res://assets/scenery/%02d.bin"%[82,0,45][row.photo-98]
  picture.texture=_photo(f)
 if picture.texture==null:
  picture.hide()
  if row.photo<0:meta.text="我的足迹    /    "+row.when

func _photo(path:String)->Texture2D:
 if _views.has(path):
  _view_order.erase(path)
  _view_order.append(path)
  return _views[path]
 if not FileAccess.file_exists(path):return null
 var image:=Image.new()
 if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
 image.generate_mipmaps()
 var tx:=ImageTexture.create_from_image(image)
 if image.get_width()>1280:return tx
 if _view_order.size()>=RECENT_VIEWS:_views.erase(_view_order.pop_front())
 _view_order.append(path)
 _views[path]=tx
 return tx

func confirm()->void:
 if not _is_open or not visible or _moving or selected<0 or not selected in filtered:return
 if m.window_guard.active or m.window_guard.inactive or m.window_guard.closing:return
 _moving=true
 m.travel_from_map(selected)
 _moving=false
