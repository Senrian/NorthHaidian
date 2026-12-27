extends Control
var f
var title:Font
var regular:Font
var box:=StyleBoxFlat.new()
const INK:=Color("f5e9cb")
const GOLD:=Color("ffca71")
const LEAF:=Color("9be1c5")
const DIM:=Color("bdccc4")
const RED:=Color("ffa284")

func install(fisher)->void:
	f=fisher
	name="FishingJournal"
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	title=preload("res://scripts/craft.gd").font("serif")
	regular=preload("res://scripts/craft.gd").font("sans")
	box.bg_color=Color("0e211ef0")
	box.border_color=Color("e3c99482")
	box.set_border_width_all(1)
	box.set_corner_radius_all(9)
	box.shadow_size=8
	box.shadow_color=Color("06171245")
	hide()

func _text(t:String,y:float,sz:int,ink:=INK,strong:=false)->void:
	draw_string(title if strong else regular,Vector2(0,y),t,HORIZONTAL_ALIGNMENT_CENTER,536.,sz,ink)

func _draw()->void:
	if not f or not f.active:return
	var k:=clampf(minf(size.x/1080.,size.y/718.),.7,1.78)
	var cx:=size.x*.5
	var s:int=f.state
	var y:=size.y-154.*k
	var t:float=f.timer
	var line:=""
	var hint:=""
	var tone:=INK
	match s:
		0:
			line="空格  /  左键    抛竿"
			hint="等漂尖沉入水中，再按一次提竿"
		1:
			line="抛竿入水"
			hint="松开按键，留意浮漂"
		2:
			line="静候咬口"
			hint="漂尖沉下再提竿     ·     线长 %.1f 米"%f.distance_left
		3:
			line="沉漂了！   空格  /  左键  提竿"
			hint="提竿后按住收线，张力高时松开"
			tone=GOLD
		4:
			if f.tension>.715:
				line="松开卸力"
				tone=RED
			elif f.tension<.268:
				line="线松了，按住收线"
				tone=GOLD
			else:
				line="按住收线   ·   松开卸力"
				tone=LEAF
			hint="张力 %d%%    ·    保持在青色区    ·    余线 %.1f 米"%[roundi(f.tension*100.),f.distance_left]
		5:
			line="%s      %.1f 厘米"%[f.fish[0],f.length_cm]
			tone=GOLD
			hint=f.observation+"    ·    空格  /  左键    放回水中"
		6:
			line=f.reason
			tone=RED
			hint="空格  /  左键    重新抛竿"
		7:
			line="游回水里了"
			hint="本次最长  %.1f 厘米    ·    离座后按 I 查看鱼谱"%f.best
			tone=LEAF
	if s in [2,3,4]:
		var point:Vector3=f.rig.to_global(f.rig.float_pos)
		var cam:Camera3D=f.h.cam
		if not cam.is_position_behind(point):
			var p:=cam.unproject_position(point)+Vector2.UP*13.*k
			var radius:=k*(28.+(6.5*sin(9.*t) if s==3 else 0.))
			for j in 4:
				draw_arc(p,radius,PI*.5*j+.41,PI*.5*j+1.16,20,Color(tone,.97 if s==3 else .56),2.*k,true)
	draw_set_transform(Vector2(cx-268.*k,y),0.,Vector2.ONE*k)
	draw_style_box(box,Rect2(0.,0.,536.,131.))
	_text("%s      ·      本次 %d 尾      ·      E 离开"%[f.NAMES[f.site],f.tally],28.,17,DIM)
	_text(line,64.,25,tone,true)
	if s==4:
		var off:=56.
		for b in [[.0,.18,"ba764f"],[.18,.72,"5eae96"],[.72,.86,"cd9b54"],[.86,1.,"c55e45"]]:
			draw_rect(Rect2(off+424.*b[0],80.,424.*(b[1]-b[0])-1.,7.),Color(b[2]))
		draw_rect(Rect2(off+424.*f.tension-2.,75.,4.,17.),Color.WHITE)
	elif s==3:
		draw_rect(Rect2(56.,81.,424.,4.),Color(GOLD,.24))
		draw_rect(Rect2(56.,81.,424.*clampf(1.-t/f.window,0.,1.),4.),GOLD)
	else:
		draw_line(Vector2(164,83),Vector2(372,83),Color(GOLD,.39))
	_text(hint,113.,18,INK)
