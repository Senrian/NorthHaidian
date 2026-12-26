extends RefCounted
var m
var h
var p
var b
const O:=Vector3(-935.,0.,-2148.)
const E:=O+Vector3(12.6,0.,.5)
func run(app)->void:
	m=app
	h=m.life
	h.travel_page=1
	p=m.player
	b=h.yard.main_room
	p.use_test_drive=true
	m._input_ready=true
	DirAccess.make_dir_recursive_absolute(m._shot_dir)
	await _garden()
	await _farm()
	await _cook()
	m._input_ready=false

func _farm()->void:
	h.stop_at("farm_house")
	await step(23)
	print("[Farm] ",p.position-O," ready ",p.is_on_floor()," meshes ",b.find_children("*","MeshInstance3D",true,false).size()," hinges ",b.cabinet_doors.size())
	m._expect(b.cabinet_doors.size()==2,"door hinges")
	await move(103)
	print("[Farm] closed ",p.position-O," ",h.choose())
	m._expect(p.is_on_floor() and p.position.z-O.z<3.016 and p.position.z-O.z>2.766,"closed blocks")
	await use("door",54)
	m._expect(b.open and b.catch.collision_layer==0,"door open")
	await move(32)
	print("[Farm] hall ",p.position-O," ",h.choose())
	m._expect(h.zone_at(p.camera.global_position)=="farm_room" and p.position.z-O.z<.39,"hall")
	for x in [-1,1]:
		p.set_view(O+Vector3(0,.345,.018),O+Vector3(5*x,1.394,.018))
		await step(6)
		await move(42)
		print("[Farm] side ",p.position-O," ",h.choose())
		m._expect(x*(p.position.x-O.x)>3.1 and p.is_on_floor(),"door to room "+str(x))
		await move(41,-1.)
		m._expect(absf(p.position.x-O.x)<.21,"back hall")
	for row in [["board",-.135,.233],["heat",-.773,.373],["lights",1.561,.539],["bell",1.403,-.641],["brush",-4.249,-1.374],["scroll",-3.723,-.644],["seat",-3.354,.014],["cabinet",4.818,.53],["blind",3.097,.624],["sleep",4.103,-.093]]:
		var key:String=row[0]
		p.set_view(O+Vector3(row[1],.345,row[2]),h.actions["farm_"+key].point)
		await step(18)
		await use(key,32)
		match key:
			"board":
				for i in 2:await use(key,32)
				m._expect(b.joseki==3 and not b.stones[0].visible and not b.stones[1].visible,"captured")
				await use(key,25)
				m._expect(b.joseki==0,"board reset")
			"heat":
				await step(41)
				m._expect(b.stove_on and b.ash_lamp.light_energy>.45 and b.fire.visible,"fire")
			"lights":m._expect(not b.house_lit,"lamp off")
			"brush":
				await step(237)
				m._expect(b.painted and b.print_stamp.visible and h.seated,"brush")
				h.stand()
				await use(key,24)
				m._expect(not b.painted and not b.print_stamp.visible,"blank")
			"scroll":
				m._expect(h.modal=="page","page")
				h.close()
			"seat":
				m._expect(h.seated and p.frozen,"seated")
				h.stand()
			"cabinet":
				await step(36)
				m._expect(b.cabinet_open and abs(b.cabinet_doors[0].rotation.y)>1.2,"cupboard open")
				await use(key,47)
				m._expect(not b.cabinet_open,"cupboard closed")
			"blind":
				await step(37)
				m._expect(b.shade_low and b.shades[1].scale.y>.998,"blinds")
			"sleep":
				await step(92)
				m._expect(h.seated and m.daylight.hour==6.25 and not b.drowse.visible,"dawn")
				h.stand()
	p.set_view(O+Vector3(0.,.345,1.239),O+Vector3(.0,1.468,2.49))
	await step(17)
	await use("door",42)
	m._expect(b.open,"guard threshold")
	await move(67)
	print("[Farm] outside ",p.position-O)
	m._expect(p.is_on_floor() and p.position.z-O.z>5.,"door exit")
	p.set_view(O+Vector3(0.,.345,3.389),O+Vector3(0.,1.603,2.479))
	await step(14)
	await use("door",56)
	m._expect(not b.open and b.catch.collision_layer==1,"reclose door")
	print("[Farm] done ",m.failures)


func step(n:int)->void:
	await m._wait_physics(n)

func move(n:int,dir:=1.)->void:
	p.test_drive=Vector2(0.,dir)
	await step(n)
	p.test_drive=Vector2.ZERO
	await step(17)

func use(key:String,n:int)->void:
	print("[Farm] ",key," selected ",h.choose()," ",p.position-O," feet=",p.is_on_floor())
	m._expect(h.choose()=="farm_"+key and p.is_on_floor(),"activate "+key)
	h._last_tick=-1
	h.interact()
	await step(n)

func _activate(id:String)->void:
	var chosen:String=h.choose()
	m._expect(chosen==id,"choose "+id+" got "+chosen)
	if chosen==id:
		h._last_tick=-1
		h.interact()

func _cook()->void:
	var wok=h.yard.kitchen
	h.stop_at("wok_house")
	await step(22)
	await move(45)
	print("[Cook] closed ",p.position-E," ",h.choose())
	_activate("wok_door")
	await step(53)
	await move(59)
	print("[Cook] inside ",p.position-E," ",h.choose())
	m._expect(h.zone_at(p.camera.global_position)=="wok_room" and p.is_on_floor(),"enter kitchen")
	p.set_view(p.position,h.actions.wok_stove.point)
	for i in 6:
		await step(8)
		_activate("wok_stove")
		await step(roundi(wok.LENGTH[i]*60)+7)
		print("[Cook] step ",i+1," feet ",p.position-E," next ",wok.recipe)
		m._expect(not wok.cooking and wok.recipe==(i+1)%6,"cook "+str(i+1))
	for pose in [["wok_lamp",.902,1.328],["wok_sit",1.239,.182],["wok_card",-2.172,-.191]]:
		p.set_view(E+Vector3(pose[1],.17,pose[2]),h.actions[pose[0]].point)
		await step(15)
		_activate(pose[0])
		if pose[0]=="wok_sit":
			m._expect(h.seated,"kitchen seat")
			h.stand()
		if pose[0]=="wok_card":
			m._expect(h.modal=="page","recipe card")
			h.close()
	m._expect(wok._all_ready,"kitchen loaded")

func press(key:int)->void:
	var ev:=InputEventKey.new()
	ev.keycode=key
	ev.pressed=true
	h.consume(ev)

func click(key:int)->void:
	var ev:=InputEventMouseButton.new()
	ev.pressed=true
	ev.button_index=key
	h.consume(ev)

func _garden()->void:
	var e=h.yard.editor
	m._expect(e.records.size()>=15,"initial layout")
	for j in 10:
		press(KEY_COMMA)
		h.itinerary.select(j)
		m._expect(m.hud.book.selected==80+j and p.frozen,"garden preview")
		m.hud.book.confirm()
		await step(15)
		var title:String=h.guide_ids[j]
		print("[Garden] landing ",title," ",p.position," ",h.choose())
		m._expect(p.is_on_floor() and p.position.distance_to(h.stops[title].pos)<.77,"guide "+title)
	h.stop_at("yard_build")
	await step(17)
	_activate("yard_shop")
	m._expect(e.active,"enter garden mode")
	if not e.active:e.start()
	var count:int=e.records.size()
	p.set_view(O+Vector3(0.,.038,9.071),O+Vector3(2.921,.032,10.624))
	await step(14)
	for key in h.NUMBERS+[KEY_MINUS,KEY_EQUAL]:
		press(key)
		m._expect(e.ghost and e.ghost.get_child_count()>1,"preview "+str(key))
	press(KEY_4)
	press(KEY_R)
	await step(7)
	print("[Garden] at ",e.at," allowed ",e.ok," ",e.reason)
	m._expect(e.ok and e.selected==3 and e.degrees==195.,"rotate lantern")
	if DisplayServer.get_name()!="headless":await m._capture("edit")
	click(MOUSE_BUTTON_LEFT)
	m._expect(e.records.size()==count+1,"place")
	click(MOUSE_BUTTON_LEFT)
	m._expect(e.records.size()==count+1,"reject overlap")
	click(MOUSE_BUTTON_RIGHT)
	m._expect(e.picked==count,"begin move")
	p.set_view(O+Vector3(0.,.038,9.071),O+Vector3(3.234,.039,10.328))
	await step(13)
	click(MOUSE_BUTTON_LEFT)
	m._expect(e.picked<0 and e.records.size()==count+1,"end move")
	press(KEY_DELETE)
	m._expect(e.records.size()==count,"put away")
	press(KEY_Z)
	m._expect(e.records.size()==count+1,"undo")
	press(KEY_Z)
	press(KEY_Z)
	m._expect(e.records.size()==count,"undo placement")
	press(KEY_B)
	m._expect(not e.active,"leave decorating")
	m._expect(e.check(1,Vector2(0.,6.),0.)!="" and e.check(1,Vector2(22.,3.),0.)!="","no path placement")
	for k in [0,1,2,3,6]:
		for j in e.records.size():
			if e.records[j][0]!=k:continue
			var item=e.records[j]
			var target:Vector3=h.actions["yard_entry"+str(j)].point
			var location:=target-O
			location.y=.042
			location.z+=1.161 if k!=6 else -1.24
			p.set_view(O+location,target)
			await step(18)
			print("[Garden] use ",k," ",p.position-O," ",h.choose())
			_activate("yard_entry"+str(j))
			if k==1:
				m._expect(h.seated,"bench seat")
				h.stand()
			if k==0:m._expect(e.effects[j].has("fire"),"fire lit")
			if k==6:
				await step(121)
				_activate("yard_entry"+str(j))
				m._expect(e.harvest==1,"crop harvest")
				_activate("yard_entry"+str(j))
				m._expect(item[4]==1,"plant again")
			break
	p.set_view(O+Vector3(0.,.05,11.827),h.actions.yard_gate.point)
	await step(14)
	_activate("yard_gate")
	await step(61)
	m._expect(not h.yard.gate_open and h.yard.door.collision_layer==1,"front gate closed")
	_activate("yard_gate")
	await step(62)
	await move(68)
	m._expect(p.position.z-O.z>16.61 and p.is_on_floor(),"walk from yard to shore")
	print("[Garden] shore ",p.position-O," failures ",m.failures)
