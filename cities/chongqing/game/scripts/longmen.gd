extends Node3D
## Longmenhao — a continuous climb from Nanbin Road to the river lookout.
const Detail=preload("res://scripts/longmen_detail.gd")
const House=preload("res://scripts/longmen_house.gd")
const Places=preload("res://scripts/longmen_places.gd")
const Walk=preload("res://scripts/longmen_walk.gd")
const Kit=preload("res://scripts/transit_mesh.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GOLD:=0xffce84

# Each row lists the two plot limits, storey count (zero is a brick arcade),
# construction type and main merchant sign. The breaks correspond to paths.
const PLOTS:=[
	[
		[-46.4,-27.4,3,1,24],[-2.0,17.6,2,0,8],[21.4,37.9,0,4,7],
		[40.8,59.4,2,3,10],[66.3,88.1,3,1,12],[125.4,143.5,0,0,23],
		[146.3,163.4,2,2,6],[169.9,186.7,3,4,19],[189.4,201.2,0,0,7],
		[205.9,225.8,2,3,9],[284.7,310.4,3,1,14]
	],
	[
		[-46.3,-26.2,2,3,5],[-0.8,20.6,0,0,21],[24.2,42.9,2,1,12],
		[46.3,68.2,3,0,10],[72.5,90.8,2,3,13],[117.9,138.6,2,2,16],
		[142.7,164.9,2,0,29],[170.1,185.9,0,4,22],[190.1,205.2,2,3,15],
		[232.8,252.7,3,4,7],[256.9,276.4,2,5,18],[286.2,309.4,2,0,23]
	],
	[
		[-46.3,-27.4,2,0,23],[-1.6,17.9,3,2,11],[23.3,39.5,2,3,28],
		[43.5,67.8,0,0,12],[72.8,86.3,2,4,22],[90.5,111.7,3,3,5],
		[139.2,162.6,0,1,16],[167.6,183.3,2,0,10],[211.1,236.4,2,1,20],
		[240.9,263.6,3,3,17],[270.7,290.1,2,0,26],[296.5,311.3,2,2,24]
	],
	[
		[-46.6,-25.9,3,2,24],[0.2,22.8,2,4,4],[27.0,45.5,0,0,6],
		[48.4,71.1,3,0,9],[78.8,98.7,2,1,14],[103.2,128.7,2,3,30],
		[157.3,177.2,0,4,24],[207.7,229.4,3,2,17],[233.1,253.8,2,4,19],
		[258.2,274.8,0,1,13],[282.7,309.7,2,3,21]
	],
	[
		[-46.2,-27.2,2,4,27],[-0.9,19.7,2,0,15],[24.6,36.6,2,2,12],
		[40.9,58.8,0,4,4],[63.3,82.5,2,3,9],[87.3,107.7,3,1,30],
		[111.2,126.2,2,2,11],[180.5,201.6,2,3,16],[229.9,250.2,0,0,25],
		[254.8,277.8,2,0,24],[283.6,310.2,3,4,8]
	]
]
const UPPER:=[
	[-32.3,1120.92,22.8,9.4,2,1,24,-0.063],
	[-6.2,1123.53,21.1,9.8,3,0,14,0.091],
	[20.2,1120.13,20.2,10.1,2,3,27,-0.057],
	[78.5,1121.94,25.4,9.3,3,4,10,0.046],
	[107.6,1119.68,22.8,11.8,2,3,31,-0.058],
	[135.8,1122.77,20.1,8.3,2,0,18,0.058],
	[194.7,1122.52,22.9,9.6,3,1,24,-0.085],
	[225.6,1120.36,24.8,10.6,2,2,26,0.028],
	[285.1,1121.44,22.7,8.9,2,0,8,0.084],
	[-32.6,1144.42,25.8,11.0,3,3,30,0.064],
	[-5.7,1142.85,21.5,13.2,2,2,15,-0.064],
	[26.4,1146.77,28.4,11.2,3,1,27,0.085],
	[63.3,1144.57,28.6,11.5,2,0,10,-0.042],
	[120.2,1143.27,20.8,11.4,2,3,16,0.063],
	[151.8,1145.31,26.1,10.7,3,1,22,-0.076],
	[186.3,1142.14,21.8,13.6,2,0,28,-0.096],
	[217.1,1146.52,27.2,11.2,3,2,20,0.114],
	[244.2,1148.11,19.9,10.1,2,3,13,0.046],
	[287.8,1145.37,31.5,11.2,3,4,8,-0.082]
]
const SEALS:=["浩口邮戳","川江船影","开埠旧事"]
const TEXTS:=[
	"旧邮筒旁的邮戳，印着从江边通往老街的石阶。",
	"这条木船搁在船架上，篷下曾堆着茶箱和布匹。",
	"沿江开埠后，洋行、仓库与山地民居在这里相邻。"
]
const STAMPS:=[Places.POST,Places.BOAT+Vector3(1.45,0,-1.95),Places.ARCHIVE-Vector3(0,0,1.19)]
var riding:=false
var arrival:=Vector3.INF
var f:Detail
var h:House
var sights:Places
var _chair:Dictionary={}
var stamp_mask:int=0:
	set(value):
		stamp_mask=value&7
		_refresh_ink()
var _pulse:=0.0
var _timer:=0.0
var _timbre:=AudioStreamPlayer3D.new()
var _paper:=AudioStreamPlayer.new()
var _w

func build(w)->void:
	_w=w
	f=Detail.new(self,w)
	h=House.new(f)
	Walk.new(f)
	sights=Places.new(f,h)
	_refresh_ink()
	_frontages()
	_courts()
	_sound()
	set_process(false)

func _frontages()->void:
	for k in range(5):
		var z:=Walk.ROAD+Walk.DEEP*k
		var y:=7.0+k*Walk.DROP
		var row:Array=PLOTS[k]
		for i in row.size():
			var data:Array=row[i]
			var a:float=data[0]
			var b:float=data[1]
			var length:=b-a
			var x:=(a+b)*0.5
			var front:=z+f.rng.randf_range(4.95,5.88)
			var stories:int=data[2]
			var wall:int=data[3]
			var id:int=data[4]
			if stories==0:
				h.arcade(Vector3(x,y,front),length,z+10.117-front,roundi(length/5.537),id)
			else:
				h.house(Vector3(x,y,front),length,z+9.717-front,stories,wall,id,0.0,k<2 or i%2==0)
			if i%3==0:
				f.strings(Vector3(a,y+4.56,z+2.87),Vector3(b,y+4.56,z+2.87),0.916,i%2==1)
				for tip in [a,b]:
					f.g.b(tip,y+4.563,z+4.221,0.061,0.067,2.998,0x413329,11,0.239)
					f.g.beam(Vector3(tip,y+3.562,z+5.132),Vector3(tip,y+4.541,z+3.355),0.054,0.063,0x544130,11)
			if (k+i)%3==0:
				f.lamp(Vector3(a+1.739,y,z+0.893))
			if i<row.size()-1:
				var next:float=row[i+1][0]
				var gap:=next-b
				if gap<13.0:
					var p:=Vector3(b+gap*0.496,y,z+7.591)
					f.basket(p,0.721,true)
					_w.tree(p+Y*0.148,f.rng.randf_range(5.33,12.486),5 if i%3==0 else 1)
					f.ivy.run(Vector3(b+0.16,y+6.943,z+9.74),Vector3(next-0.23,y+6.943,z+9.74),3.576,1.062,0.746)
			if i%3==2 or i==row.size()-1:
				f.emit("RiversideShophouses",812.0)
				f.flush()
	for i in UPPER.size():
		var p:Array=UPPER[i]
		h.house(Vector3(p[0],42.0,p[1]),p[2],p[3],p[4],p[5],p[6],p[7],i%2==0)
		if i%3==2 or i==UPPER.size()-1:
			f.emit("UpperCourtyard",1028.0)
			f.flush()

func _courts()->void:
	var g:=f.g
	for p in [
		Vector3(-17.4,42,1117.54),Vector3(32.24,42,1117.835),Vector3(59.871,42,1118.374),
		Vector3(96.04,42,1117.71),Vector3(130.625,42,1117.81),Vector3(153.219,42,1118.8),
		Vector3(180.553,42,1117.947),Vector3(211.12,42,1118.72),Vector3(235.003,42,1117.66),
		Vector3(271.597,42,1117.731),Vector3(299.799,42,1118.243)
	]:
		f.lamp(p)
	for x in [-42.681,-13.673,9.163,40.15,64.745,78.041,107.218,137.48,168.497,204.165,233.17,278.972,304.16]:
		f.lamp(Vector3(x,42.024,1136.363))
	for x in [-18.139,8.451,33.384,61.62,94.416,121.713,148.288,181.311,209.551,244.481,273.712,302.811]:
		var pos:=Vector3(x,42,1126.019+f.rng.randf_range(-2.43,3.111))
		g.rod(pos,pos+Y*0.575,1.204,0x86755b,14,0.166,12,1.188,true)
		g.rod(pos+Y*0.579,pos+Y*0.654,1.253,0xb4a486,1,0.233,12,1.262,true)
		g.rod(pos+Y*0.663,pos+Y*0.703,1.123,0x566337,10,0.146,12,1.121,true)
		g.wall(pos.x,pos.y+0.336,pos.z,2.336,0.677,2.251)
		_w.tree(pos+Y*0.666,f.rng.randf_range(9.72,18.01),5 if x>98 else 4)
		for j in range(4):
			var off:=Vector3(cos(j*PI*0.5),0,sin(j*PI*0.5))
			f.basket(pos+Y*0.749+off*0.747,0.227,j%2==1)
	for x in [-16.047,8.408,45.252,80.21,105.726,134.097,169.137,201.553,232.217,264.091]:
		_w.tree(Vector3(x,42.021,1151.733),f.rng.randf_range(11.517,22.469),5 if x>124.0 else 3)
	for x in [30.128,137.843,238.631]:
		f.strings(Vector3(x-9.865,47.194,1131.089),Vector3(x+7.227,47.136,1144.52),1.047,true)
		f.strings(Vector3(x+7.227,47.136,1144.52),Vector3(x+9.915,46.971,1131.127),0.969)
		f.strings(Vector3(x+9.915,46.971,1131.127),Vector3(x+17.842,47.311,1144.71),0.997,true)
	for x in [47.423,68.153,174.437,191.335]:
		var p:=Vector3(x,42.043,1138.384)
		f.market_parasol(p,1.894,0x873129 if x<100 else 0x295440)
		f.table(p-X*0.973,0.0,true)
		f.table(p+X*0.968,0.0)
	for x in [-33.213,64.214,203.916,286.66]:
		f.lamp(Vector3(x,7.017,1065.195))
		_w.tree(Vector3(x+1.389,7.056,1067.8),f.rng.randf_range(5.936,11.741),5 if x<130 else 1)
	f.emit("LanternCourtyards",432.0)
	f.flush()
	# Riverside gallery mural and iron bollards marking the historic wharf.
	g.b(268.791,10.634,1073.964,17.642,5.392,0.208,0x62563d,11,0.266)
	g.panel(Vector3(268.798,10.666,1073.826),-Z,17.271,5.153,48,0.732)
	for i in range(7):
		var x:=254.222+i*4.569
		g.rod(Vector3(x,7.042,1068.022),Vector3(x,7.681,1068.022),0.106,0x433b35,6,0.299,8,0.101,true)
		g.rod(Vector3(x,7.663,1068.022),Vector3(x,7.749,1068.022),0.172,0x65513a,6,0.257,8,0.173,true)
		if i==3 or i==6:continue
		var p:=Vector3(x,7.582,1068.022)
		for j in range(6):
			var q:=Vector3(x+(j+1)*4.569/6.0,7.582-0.313*sin((j+1)*PI/6.0),1068.022)
			g.rod(p,q,0.038,0xa48456,11,0.272,6)
			p=q
		g.wall(x+2.286,7.359,1068.022,4.629,0.72,0.221)
	f.emit("PortRelics",362.0)

func update_time(_hour:float,dark:float)->void:
	for mat:ShaderMaterial in f.g.mat:mat.set_shader_parameter("night",dark)

func stops()->Array:
	return [
		{"name":"龙门浩 · 老街石门","pos":Vector3(122.873,7.103,1042.571),"look":Vector3(116.31,15.946,1067.8),"desc":"沿南滨路走进青砖门楼，敲一声大鼓，再循石阶上山。"},
		{"name":"龙门浩 · 梯坎巷","pos":Vector3(93.674,14.112,1076.36),"look":Vector3(105.528,18.463,1081.141),"desc":"穿过屋檐下的灯笼，沿石阶在街巷间转弯。"},
		{"name":"龙门浩 · 揽月台","pos":Vector3(166.677,42.109,1111.518),"look":Vector3(71.64,55.0,362.13),"desc":"从玻璃栈台俯看南滨路，隔江望渝中半岛。"},
		{"name":"龙门浩 · 老茶铺","pos":Vector3(168.037,42.094,1123.612),"look":Vector3(166.414,43.01,1121.748),"desc":"在窗边落座，喝一碗热茶。出门便是揽月台。"}
	]

func _choice(p:Vector3)->int:
	if p.z<1063.0 or p.z>1154.0 or p.x< -48 or p.x>313.0:return -1
	if p.distance_to(Places.DRUM)<3.04:return 0
	for i in STAMPS.size():
		if p.distance_to(STAMPS[i])<2.669:return i+1
	for i in sights.stands.size():
		var at:Vector3=sights.stands[i].at
		if p.distance_to(at+Z*0.741)<2.12:return i+4
	return -1

func _refresh_ink()->void:
	if not sights:return
	for i in sights.impressions.size():sights.impressions[i].visible=has_stamp(i)

func has_stamp(index:int)->bool:
	return (stamp_mask&(1<<index))!=0

func stamp_count()->int:
	return int(has_stamp(0))+int(has_stamp(1))+int(has_stamp(2))

func hint(p:Vector3)->String:
	if riding:return "盖碗茶  ·  起身" if _chair.tea else "山雾咖啡  ·  起身"
	var i:=_choice(p)
	if i<0:return ""
	if i==0:return "敲响老街大鼓"
	if i<4:
		return ("查看" if has_stamp(i-1) else "盖章")+"  ·  "+SEALS[i-1]+"  %d / 3"%stamp_count()
	return "坐下喝盖碗茶" if sights.stands[i-4].tea else "坐下喝咖啡"

func interact(p:Vector3)->String:
	if riding:return ""
	var i:=_choice(p)
	if i<0:return ""
	if i==0:
		_pulse=0.461
		if DisplayServer.get_name()!="headless":_timbre.play()
		set_process(true)
		return "鼓声沿着门洞传向江面"
	if i<4:
		if DisplayServer.get_name()!="headless":_paper.play()
		var fresh:=not has_stamp(i-1)
		stamp_mask|=1<<(i-1)
		if stamp_count()==3 and fresh:return "老街三枚纪念章已集齐  ·  浩口邮戳、川江船影、开埠旧事"
		return "「"+SEALS[i-1]+"」  "+TEXTS[i-1]
	_chair=sights.stands[i-4]
	riding=true
	arrival=p+Y*0.055
	_timer=0.0
	set_process(true)
	return "盖碗茶已上桌" if _chair.tea else "一杯手冲咖啡，慢慢喝"

func ride_view()->Transform3D:
	var table:Vector3=_chair.at
	var pos:=table+Vector3(0.021,1.246+0.004*sin(_timer*1.603),0.976)
	var direction:=Vector3(-0.034,-0.196,-1.0).normalized()
	return Transform3D(Basis.looking_at(direction,Y),pos)

func leave()->Vector3:
	riding=false
	if _pulse<=0.0:set_process(false)
	return arrival

func _process(delta:float)->void:
	if riding:_timer+=delta
	if _pulse>0.0:
		_pulse=maxf(0.0,_pulse-delta)
		sights.drum.position.z=Places.DRUM.z+0.088*sin(_pulse*50.0)*_pulse
		if _pulse<=0 and not riding:set_process(false)

func _sound()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=418991
	for k in 2:
		var wav:=AudioStreamWAV.new()
		wav.mix_rate=22050
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var count:=33100 if k==0 else 4960
		var pcm:=PackedByteArray()
		pcm.resize(count*2)
		var low:=0.0
		for i in count:
			var t:=float(i)/22050.0
			var raw:=rng.randf_range(-1.0,1.0)
			low=lerpf(low,raw,0.244)
			var s:=0.0
			if k==0:
				var phase:=TAU*(74.5*t+1.19*(1-exp(-34.0*t)))
				s=0.636*sin(phase)*exp(-4.82*t)+0.261*sin(phase*1.554)*exp(-6.741*t)
				s+=0.174*sin(phase*2.143)*exp(-9.13*t)+0.971*low*exp(-48.0*t)
			else:
				s=low*1.5*exp(-27.14*t)+0.283*sin(327.8*t*TAU)*exp(-29*t)
			pcm.encode_s16(i*2,roundi(clampf(s*smoothstep(0.0,0.002,t),-0.99,0.99)*32767.0))
		wav.data=pcm
		if k==0:_timbre.stream=wav
		else:_paper.stream=wav
	_timbre.position=Places.DRUM+Y*1.839
	_timbre.volume_db=-10
	_timbre.unit_size=4.11
	_timbre.max_distance=64
	_paper.volume_db=-13.0
	add_child(_timbre)
	add_child(_paper)
