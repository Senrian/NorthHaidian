extends Node3D
## The three shop rows are already in the district mesh. Coordinates below
## follow HdUtil.shop_row's datum (centred on the wall, positive Z outside).
## Displays live on the 1.4 m deep shop aprons, clear of the pedestrian lane.
const STATION:=["便利店","北京小吃","咖啡烘焙","花店","面馆","药房"]
const BEIQING:=["早点","图文快印","眼镜店","社区药房","茶馆","包子铺","便利店"]
const CAMPUS:=["超市","咖啡","理发店","文具店","饺子馆","洗衣","米粉"]
const SHOP_NOTES:={
	"便利店":["便利","水 饮 · 零 食","鲜奶\n酸奶\n冷藏饮料","lake"],
	"北京小吃":["京味","焦 圈 · 烧 饼","现烙热饼\n五元一张\n趁热吃","persimmon"],
	"咖啡烘焙":["烘焙","手 冲 · 烘 焙","现磨咖啡\n肉桂卷\n黄油面包","coffee"],
	"花店":["花房","鲜 花 · 盆 栽","切花\n绿植\n定制花束","cedar"],
	"面馆":["手擀","炸 酱 · 打 卤","炸酱面\n西红柿卤\n麻酱凉面","persimmon"],
	"药房":["药品","日 用 · 护 理","家庭药箱\n医用口罩\n创口贴","cedar"],
	"早点":["早市","豆 浆 · 热 饼","现烙热饼\n五元一张\n趁热吃","persimmon"],
	"图文快印":["快印","彩 印 · 装 订","标书\n写真喷绘\n工程图","lake"],
	"眼镜店":["眼镜","验 光 · 配 镜","镜架\n太阳镜\n清洗保养","lake"],
	"社区药房":["药房","日 用 · 护 理","日用护理\n社区服务\n家庭药箱","cedar"],
	"茶馆":["茗茶","花 茶 · 清 茶","热茶\n三元一杯\n可带走","cedar"],
	"包子铺":["包子","现 包 · 现 蒸","猪肉大葱\n香菇油菜\n三鲜","persimmon"],
	"超市":["百货","粮 油 · 副 食","新到\n当季鲜果\n果蔬","cedar"],
	"咖啡":["手冲","现 磨 · 手 冲","拿铁\n美式\n冷萃","coffee"],
	"理发店":["理发","洗 剪 · 造 型","剪发\n烫发\n造型","lake"],
	"文具店":["文具","文 房 · 书 画","速写本\n钢笔\n水彩颜料","coffee"],
	"饺子馆":["水饺","手 工 · 现 包","鲜虾三鲜\n韭菜鸡蛋\n猪肉白菜","persimmon"],
	"洗衣":["熨烫","干 洗 · 织 补","干洗\n皮衣养护\n熨烫","lake"],
	"米粉":["小锅","米 粉 · 拌 粉","酸辣粉\n牛肉粉\n小锅米线","persimmon"]
}
const DISPLAY:={
	"便利店":["新 到","便 民 服 务","快 递 代 收"],
	"北京小吃":["豆 汁 儿","炸 糕","趁 热 享 用"],
	"咖啡烘焙":["肉 桂 卷","核 桃 吐 司","今 日 出 炉"],
	"花店":["洋 桔 梗","小 雏 菊","按 枝 包 装"],
	"面馆":["刀 削 面","扯 面","热 汤 自 取"],
	"药房":["药 品","医 用 耗 材","便 民 窗 口"],
	"早点":["糖 油 饼","豆 腐 脑","每 日 现 做"],
	"图文快印":["彩 色 复 印","证 件 照","来 图 定 制"],
	"眼镜店":["护 眼","镜 片 加 工","镜 架 校 正"],
	"社区药房":["家 庭 护 理","日 用 品","便 民 窗 口"],
	"茶馆":["碧 螺 春","茉 莉 银 毫","北 京 花 茶"],
	"包子铺":["三 鲜","鲜 肉","刚 刚 出 笼"],
	"超市":["果 蔬","副 食","每 日 到 货"],
	"咖啡":["浅 烘","深 烘","自 选 咖 啡 豆"],
	"理发店":["男 士","女 士","到 店 取 号"],
	"文具店":["钢 笔","速 写 本","书 写 试 样"],
	"饺子馆":["素 三 鲜","茴 香 肉","热 汤 自 取"],
	"洗衣":["皮 具 护 理","衣 物 熨 烫","凭 票 取 衣"],
	"米粉":["红 烧 牛 肉","番 茄 肥 牛","加 粉 加 菜"]
}
const FLOOR:=.1465
const WARM:=Color("ffefd0")
const FRONT:=Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
var h
var y
var mats:Dictionary
var g:Geo
var t:Geo
var lamps:Array[OmniLight3D]=[]
var rng:=RandomNumberGenerator.new()
var offset:=Vector3.ZERO
var district:=0
var span:=.0
var width:=.0
var face:=.0
var door:=.98
var pane:=.0
var idx:=0
var outlet:=""
var shop:=""
var accent:=""
var next_light:=.0
var _last_order:=-900
var _last_store:=""
var _level:=-1.

static func install(hub)->void:
	for j in 3:
		var row:=new()
		row.name=["XierqiWindows","BeiqingWindows","CampusWindows"][j]
		row.h=hub
		row.y=hub.yard
		row.district=j
		row.position=[Vector3(-323.,0.,-920.),Vector3(-942.,0.,-1231.),Vector3(-731.,0.,-1022.)][j]
		if j==0:row.rotation.y=-PI*.5
		hub.add_child(row)
		row._build()

func _build()->void:
	_palette()
	rng.seed=337+district*873
	var titles:Array=[STATION,BEIQING,CAMPUS][district]
	span=84. if district==0 else 83.
	width=span/titles.size()
	face=.43*width
	door=minf(.98,width*.13)
	pane=(face-door)/3.
	g=Geo.new(mats)
	t=Geo.new(mats)
	_paving()
	_commit_detail("PavingJoints",72.)
	for i in titles.size():
		idx=i
		shop=titles[i]
		accent=SHOP_NOTES[shop][3]
		outlet=["西二旗 · ","北清路 · ","软件园 · "][district]+shop
		offset=Vector3(width*(i+.5)-span*.5,0.,0.)
		g.push_tr(offset)
		t.push_tr(offset)
		_frame()
		_wares()
		if district==0 and idx in [1,3]:_neighbours(idx==3)
		_roof()
		t.pop()
		g.pop()
		# Keep the near-detail AABBs close to their actual windows. A single
		# 83 m row would disappear near the very first and last counters.
		if i%2==1 or i==titles.size()-1:_commit_detail("Details"+str(i),24.)
	y.mesh(g,self,"WindowFramesAndMarquees",90.)
	g=null
	t=null
	_lighting()

func _commit_detail(title:String,distance:float)->void:
	var fine:MeshInstance3D=y.mesh(t,self,title,distance)
	fine.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t=Geo.new(mats)

func _palette()->void:
	mats=y.kitchen.m.duplicate()
	mats["streetbrick"]=y.mats.brick
	mats["writing"]=y.main_room.m.shanshui
	mats["patio"]=y.mats.paving
	for p in [["persimmon","973b29"],["cedar","295342"],["lake","22495a"],["coffee","553928"],["stonewhite","d4cebe"],["chalk","25342f"],["charcoal","1d2729"],["board","be9864"],["iris","a6b2ae"],["brown","88502d"],["petal","d6867f"],["linenwhite","eee4d0"]]:
		var cloth:StandardMaterial3D=mats.linen.duplicate()
		cloth.albedo_color=Color(p[1])
		cloth.uv1_scale=Vector3.ONE*.813
		cloth.roughness=.69
		mats[p[0]]=cloth
	for p in [["rice","fff0c3",.56],["redglow","dc3b21",.612],["cyan","8cc081",.86]]:
		var lamp:=StandardMaterial3D.new()
		lamp.albedo_color=Color(p[1])
		lamp.emission_enabled=true
		lamp.emission=Color(p[1])
		lamp.emission_energy_multiplier=p[2]
		mats[p[0]]=lamp
	var panel:StandardMaterial3D=mats.pane.duplicate()
	panel.albedo_color=Color(.43,.62,.71,.184)
	panel.roughness=.185
	panel.metallic=.117
	panel.cull_mode=BaseMaterial3D.CULL_BACK
	mats["showglass"]=panel

func _paving()->void:
	# The northern strips end before the arterial pavement. Continue the
	# stone course at existing ground level, leaving the avenue trees alone.
	var depth:=4.799 if district==2 else (3.799 if district==1 else 4.176)
	g.box("slab",Vector3(span,.069,depth),Vector3(0.,.039,depth*.5))
	g.box("stone",Vector3(span,.053,.151),Vector3(0.,.088,1.347))
	for i in (5 if district==2 else 4):
		g.box("stone",Vector3(span,.005,.018),Vector3(0,.074,1.477+i*.731))
	for i in 73:
		t.box("stone",Vector3(.014,.005,depth-1.4),Vector3((i/72.-.5)*span,.075,(depth+1.4)*.5))
	# Cast drain grates beside the kerb.
	for j in 6:
		var p:=Vector3((j/5.-.5)*(span-.834),.078,1.81)
		g.box("iron",Vector3(.586,.012,.292),p)
		for i in 13:t.box("tin",Vector3(.017,.007,.234),p+Vector3((i-6)*.041,.009,0))
	var rain=h.world.get_node_or_null("Showers")
	if rain:
		var a:=to_global(Vector3(-span*.5,0,0))
		var b:=to_global(Vector3(span*.5,0,1.449))
		rain._roof(Rect2(Vector2(a.x,a.z),Vector2(b.x-a.x,b.z-a.z)).abs(),2.981)

func _text(copy:String,p:Vector3,size:float,color:=WARM,yaw:=0.,pitch:=0.,serif:=false)->Label3D:
	var lb:Label3D=h.world._label(self,copy,offset+p,size,color,"serif_bold" if serif else "sans_medium",yaw)
	lb.rotation.x=pitch
	lb.line_spacing=-5.
	lb.visibility_range_end=clampf(size*218.,6.,43.)
	lb.visibility_range_end_margin=.747
	lb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lb

func _hit(p:Vector3,size:Vector3)->void:
	y.body(self,p+offset,size)

func _shadow(p:Vector3,w:float,d:float)->void:
	t.card("touch",p+Vector3.UP*.004,Vector3.RIGHT,Vector3.FORWARD,w,d)

func _light(p:Vector3,reach:float,energy:float,cool:=false)->void:
	var l:=OmniLight3D.new()
	l.position=offset+p
	l.omni_attenuation=1.287
	l.omni_range=reach
	l.light_color=Color("ecf5eb" if cool else "ffd6a0")
	l.distance_fade_enabled=true
	l.distance_fade_begin=18.81
	l.distance_fade_length=8.469
	l.light_specular=.374
	l.set_meta("rating",energy)
	add_child(l)
	lamps.append(l)

func _lighting()->void:
	var hr:float=h.main.daylight.hour
	var level:=1.-smoothstep(5.7,7.13,hr)+smoothstep(17.04,19.04,hr)
	if absf(level-_level)<.024:return
	_level=level
	for l in lamps:
		l.light_energy=float(l.get_meta("rating"))*(.19+.813*level)
	mats.rice.emission_energy_multiplier=.633+.884*level
	mats.redglow.emission_energy_multiplier=.547+.713*level

func _process(dt:float)->void:
	next_light-=dt
	if next_light>.0:return
	next_light=.53
	if h.player.global_position.distance_squared_to(global_position)<100.*100.:_lighting()

func _roof()->void:
	var anchor:=5. if district==0 else 4.9
	var x:=(width*.5-.161)
	# Sheet-metal cap, drip beads, service cable and tied rainwater leader.
	g.box("tin",Vector3(width-.006,.092,.214),Vector3(0.,anchor+.314,.236))
	g.box("iron",Vector3(width-.006,.112,.211),Vector3(0.,anchor+.031,.237))
	g.box("streetbrick",Vector3(width-.006,.41,.044),Vector3(0.,anchor-.263,.04))
	g.cyl_between("charcoal",Vector3(-width*.5,anchor-.247,.092),Vector3(width*.5,anchor-.247,.092),.025,6)
	if idx%2==0:
		g.cyl("tin",.058,.054,anchor-.12,Vector3(x,.122,.122),10)
		g.cyl_between("tin",Vector3(x,.234,.122),Vector3(x,.123,.287),.061,10)
		for j in 5:
			t.cyl("iron",.067,.067,.057,Vector3(x,.391+1.061*j,.12),9)
			t.box("tin",Vector3(.172,.046,.137),Vector3(x,.413+1.061*j,.042))
	# Roof equipment is only on shops with vented appliances.
	if shop not in ["咖啡烘焙","面馆","包子铺","茶馆","早点","理发店","洗衣","饺子馆"]:return
	var p:=Vector3(width*.254,anchor+.458,-.781)
	for s:float in [-1.,1.]:
		g.box("iron",Vector3(.103,.113,.618),p+Vector3(.366*s,-.053,0))
	g.box("stonewhite",Vector3(1.128,.717,.474),p+Vector3(0,.355,0))
	g.box("iris",Vector3(1.155,.057,.492),p+Vector3(0,.74,0))
	g.box("tin",Vector3(.243,.481,.013),p+Vector3(.375,.364,.251))
	var hub:=p+Vector3(-.169,.36,.256)
	g.cyl_between("charcoal",hub,hub+Vector3.BACK*.031,.313,20)
	for r in 6:t.torus("iris",.057+r*.049,.007,hub+Vector3.BACK*.036,FRONT,22,4)
	for i in 5:
		var arc:=i*TAU/5.
		t.cyl_between("iris",hub+Vector3.BACK*.039,hub+Vector3(.317*cos(arc),.317*sin(arc),.039),.009,5)
	g.cyl_between("tin",p+Vector3(.491,.084,.073),p+Vector3(.631,.084,.073),.026,7)

func _frame()->void:
	var trim:="tin" if accent=="lake" else "brass"
	var shade:="post" if accent in ["coffee","persimmon"] else "charcoal"
	var aw:=face*2.09
	# Keep original lettering and paint visible. Add a stepped edge and
	# a proper folding awning over its original substrate.
	g.box(shade,Vector3(.946*width,.118,.392),Vector3(0,4.389,.189))
	g.box(trim,Vector3(.948*width,.042,.406),Vector3(0,4.435,.207))
	g.box(shade,Vector3(.934*width,.096,.317),Vector3(0,3.209,.151))
	g.box("rice",Vector3(.926*width,.023,.049),Vector3(0,4.321,.36))
	g.box("stone",Vector3(aw,.065,.114),Vector3(0,3.167,.067))
	var stripes:=24 if district==0 else 21
	var strip:=aw/stripes
	for j in stripes:
		var x:=(j+.5-stripes*.5)*strip
		var key:="linenwhite" if (j%3==1 and shop in ["咖啡烘焙","面馆","花店","包子铺","咖啡","洗衣","文具店"]) else accent
		g.box(key,Vector3(strip-.001,.027,1.453),Vector3(x,3.056,.738),0.,.189)
		g.box(key,Vector3(strip-.001,.294,.068),Vector3(x,2.776,1.451))
		# Scalloped valance and a thin, bound hem.
		if shop in ["花店","咖啡烘焙","米粉","咖啡","茶馆","文具店","洗衣"]:
			for k in 6:
				var u0:=k/6.
				var u1:=(k+1)/6.
				var a:=Vector3(x+strip*(u0-.5),2.643,1.484)
				var b:=Vector3(x+strip*(u1-.5),2.643,1.484)
				var c:=a-Vector3.UP*(.036+.062*sin(PI*u0))
				var d:=b-Vector3.UP*(.036+.062*sin(PI*u1))
				g.quad(key,a,b,d,c)
				t.cyl_between("linenwhite",c,d,.007,4)
		if j%3==0:
			t.box("board",Vector3(.008,.011,1.449),Vector3(x-strip*.5,3.071,.738),0.,.189)
	g.cyl_between("tin",Vector3(-aw*.5,2.871,1.363),Vector3(aw*.5,2.871,1.363),.046,9)
	for side:float in [-1.,1.]:
		var a:=Vector3(side*(aw*.5-.173),2.741,.237)
		var b:=a+Vector3(0,.107,1.144)
		t.cyl_between(trim,a,b,.022,7)
		t.cyl_between("tin",a+Vector3.DOWN*.263,a.lerp(b,.542),.019,7)
		g.box("streetbrick",Vector3(.588,3.119,.086),Vector3(side*(face+.476),1.627,.048))
		g.box("stone",Vector3(.601,.397,.124),Vector3(side*(face+.476),.284,.065))
		g.box(shade,Vector3(.066,1.129,.312),Vector3(side*width*.461,3.783,.144))
		# Glazed projecting showcase sealed against the existing mullions.
		var span_w:=face-door
		var m:=side*(face+door)*.5
		g.box(shade,Vector3(span_w,.409,.432),Vector3(m,.349,.296))
		g.box(trim,Vector3(span_w,.043,.477),Vector3(m,.561,.316))
		g.box("showglass",Vector3(span_w-.054,1.88,.018),Vector3(m,1.527,.496))
		g.box("iris",Vector3(span_w,.137,.311),Vector3(m,2.522,.355))
		g.box("rice",Vector3(span_w-.17,.027,.059),Vector3(m,2.439,.404))
		for j in 4:
			var x:=side*(door+j*pane)
			g.box(shade,Vector3(.053,1.961,.273),Vector3(x,1.51,.381))
			t.box(trim,Vector3(.018,1.919,.017),Vector3(x,1.52,.524))
		g.box(shade,Vector3(span_w,.093,.039),Vector3(m,.606,.513))
		_hit(Vector3(m,1.275,.242),Vector3(span_w,2.525,.526))
		_window(side)
		_light(Vector3(side*width*.204,2.32,1.083),4.867,1.863,accent=="lake" or "药房" in shop)
	# A small raised threshold and rubber mat, without closing the doorway.
	g.box("charcoal",Vector3(door*1.983,.016,.767),Vector3(0,.176,.747))
	for j in 13:t.box("rag",Vector3(door*1.86,.007,.019),Vector3(0,.187,.423+.054*j))
	_marquee()
	if idx%2==0:_chalkboard()
	else:_service_plaque()

func _marquee()->void:
	# Signs facing pedestrians remain below the parapet. Continuous simple
	# lettering on the original shop is deliberately left unobstructed.
	var side:=1. if (idx+district)%2==0 else -1.
	var sign_x:=side*(face+.341)
	if idx%3!=1:
		var p:=Vector3(sign_x,3.538,.988)
		g.box("iron",Vector3(.154,.849,.104),Vector3(sign_x,3.855,.135))
		g.cyl_between("iron",Vector3(sign_x,4.191,.161),Vector3(sign_x,4.191,1.413),.039,7)
		g.cyl_between("iron",Vector3(sign_x,3.834,.135),Vector3(sign_x,4.19,.646),.023,7)
		for s:float in [-1.,1.]:
			g.cyl_between("brass",p+Vector3(0,.337,.17*s),p+Vector3(0,.68,.17*s),.019,6)
		g.cyl_between("iron",p-Vector3.RIGHT*.109,p+Vector3.RIGHT*.109,.423,26)
		g.cyl_between(accent,p-Vector3.RIGHT*.113,p+Vector3.RIGHT*.113,.393,26)
		for s:float in [-1.,1.]:
			g.torus("rice",.343,.014,p+Vector3.RIGHT*.117*s,Basis(Vector3.BACK,PI*.5),24,4)
			_text(SHOP_NOTES[shop][0],p+Vector3.RIGHT*.125*s,.191,WARM,s*PI*.5,0.,true)
	if shop in ["面馆","饺子馆","早点","米粉","包子铺","北京小吃"]:
		for s:float in [-1.,1.]:
			_lantern(Vector3(s*(door+1.61*pane),2.286,.94))
			# Small lacquer seals keep the large original fascia legible.
			var seal:=Vector3(s*width*.312,3.806,.251)
			t.box("wine",Vector3(.416,.511,.022),seal)
			for k:float in [-1.,1.]:
				t.box("rope",Vector3(.361,.014,.012),seal+Vector3(0,k*.218,.015))
				t.box("rope",Vector3(.014,.445,.012),seal+Vector3(k*.177,0,.015))
			_text("鲜" if s<0. else "香",seal+Vector3.BACK*.026,.21,WARM,0,0,true)
	elif shop in ["药房","社区药房"]:
		for s:float in [-1.,1.]:
			var p:=Vector3(s*width*.241,3.824,.279)
			g.box("cyan",Vector3(.581,.167,.079),p)
			g.box("cyan",Vector3(.165,.587,.073),p)
	elif shop=="理发店":_barber_pole()
	elif shop in ["眼镜店","图文快印","文具店","洗衣"]:
		_icon()
	elif shop in ["咖啡烘焙","咖啡","茶馆","花店"]:
		_boughs()

func _icon()->void:
	# One simple backlit pictogram each side of the shop name.
	for s:float in [-1.,1.]:
		var p:=Vector3(s*width*.242,3.812,.284)
		if shop=="眼镜店":
			for k:float in [-1.,1.]:
				t.torus("rice",.212,.021,p+Vector3(k*.257,0,0),FRONT,17,5)
			t.box("rice",Vector3(.136,.037,.026),p)
		elif shop=="洗衣":
			t.box("rice",Vector3(.463,.582,.052),p)
			t.cyl_between("lake",p+Vector3(0,-.05,.022),p+Vector3(0,-.05,.039),.188,18)
			t.box("lake",Vector3(.239,.047,.033),p+Vector3(-.071,.208,.023))
		else:
			for k in 3:
				t.box("rice",Vector3(.091,.511,.031),p+Vector3(.16*(k-1),0,0),0,0,-.286 if k==2 else .0)

func _barber_pole()->void:
	var p:=Vector3(-face+.295,1.265,.824)
	for ht:float in [.0,.867]:
		t.cyl_between("tin",p+Vector3(0,ht,-.343),p+Vector3(0,ht,0),.024,8)
		t.cyl("tin",.124,.124,.074,p+Vector3.UP*(ht-.037),13)
	g.cyl("rice",.095,.095,.802,p+Vector3.UP*.034,17)
	for i in 2:
		for j in 58:
			var a:=j*TAU/16.+i*PI
			var b:=a+TAU/16.
			var p0:=p+Vector3(.097*sin(a),.048+j*.0129,.097*cos(a))
			var p1:=p+Vector3(.097*sin(b),.048+(j+1)*.0129,.097*cos(b))
			t.quad("blue" if i==0 else "red",p0+Vector3.UP*.035,p1+Vector3.UP*.035,p1,p0)
	g.cyl("showglass",.107,.107,.826,p+Vector3.UP*.027,19)

func _boughs()->void:
	var base:=Vector3(0.,3.801,.268)
	for s:float in [-1.,1.]:
		t.push_tr(base+Vector3(s*width*.256,0,0),0.,0.,s*.744)
		t.cyl_between("brass",Vector3(0,-.339,0),Vector3(0,.322,0),.014,5)
		for j in 4:
			for side:float in [-1.,1.]:
				t.push_tr(Vector3(side*.077,j*.126-.197,0),0.,0.,-side*.691)
				t.blob("brass",Vector3.ZERO,Vector3(.046,.107,.017),7,3)
				t.pop()
		t.pop()

func _lantern(p:Vector3)->void:
	g.cyl("iron",.012,.012,.304,p+Vector3.UP*.23,6)
	g.blob("redglow",p,Vector3(.221,.219,.214),15,7)
	for s:float in [-1.,1.]:
		g.cyl("brass",.118,.118,.042,p+Vector3(0,s*.202-.021,0),12)
		t.torus("wine",.147,.013,p+Vector3.UP*(s*.161),Basis.IDENTITY,11,5)
	for j in 5:
		var u:=(j-2)*.052
		t.torus("red",sqrt(.221*.221-u*u),.006,p+Vector3.UP*u,Basis.IDENTITY,16,4)
	g.cyl("grain",.016,.026,.078,p+Vector3.DOWN*.286,8)
	g.cyl("red",.016,.037,.078,p+Vector3.DOWN*.357,9)

func _chalkboard()->void:
	var p:=Vector3(face-.55,.724,1.209)
	t.box("chalk",Vector3(.631,.89,.014),p,.0,-.23)
	for s:float in [-1.,1.]:
		t.box("rope",Vector3(.559,.006,.012),p+Vector3(0.,.385*s,-.091*s+.013),.0,-.23)
	t.box("grain",Vector3(.319,.008,.012),p+Vector3(0,.128,-.017),.0,-.23)
	_text("今 日",p+Vector3(0,.247,-.039),.101,Color("f8d297"),0.,-.23,true)
	_text(SHOP_NOTES[shop][2],p+Vector3(0,-.121,.049),.064,WARM,0.,-.23)
	_shadow(Vector3(p.x,FLOOR,.958),.581,.357)

func _service_plaque()->void:
	var p:=Vector3(door+pane*.5,1.65,.545)
	for s:float in [-1.,1.]:
		t.cyl_between("rope",p+Vector3(.26*s,.116,0.),p+Vector3(0,.368,0.),.005,5)
	t.box("tin",Vector3(.036,.039,.089),p+Vector3(0,.368,-.025))
	t.box("bamboo",Vector3(.718,.227,.024),p,.0,.0,-.044)
	t.box(accent,Vector3(.688,.195,.021),p+Vector3.BACK*.012,.0,.0,-.044)
	var lb:=_text(DISPLAY[shop][2],p+Vector3.BACK*.032,.071)
	lb.rotation.z=-.044

func _neighbours(florist:bool)->void:
	# Place the shopkeeper at the open end of the display instead of
	# trying to put a person between the showcase and the wall behind it.
	var people=h.get_node_or_null("CityPeople")
	if not people:return
	var keeper:=Vector3(.878,FLOOR,.874) if florist else Vector3(-1.018,FLOOR,.941)
	var customer:=Vector3(.423,.074,2.147) if florist else Vector3(-.495,.074,2.202)
	var a:=to_global(offset+keeper)
	var b:=to_global(offset+customer)
	var yaw:=atan2(b.x-a.x,b.z-a.z)
	people.stationary(a,yaw+(.151 if florist else -.216),3 if florist else 0,true,Color("415f51" if florist else "914838"))
	people.stationary(b,yaw+PI+(.33 if florist else .201),2 if florist else 1,false)
	people._pair(people.catalog[-2],people.catalog[-1])
	if florist:
		var second:=offset+Vector3(-1.885,.074,2.212)
		people.stationary(to_global(second),rotation.y-2.508,4,false)
		people.catalog[-1].city_look.rain=false
		people.catalog[-1].city_look.hold=0

func _window(s:float)->void:
	var x:=s*(door+2.5*pane)
	# Fit a fresh paper backing over the original dummy lines in the outer bay.
	g.box("elm",Vector3(pane-.118,1.288,.081),Vector3(x,1.679,.318))
	g.box("linenwhite",Vector3(pane-.174,1.239,.034),Vector3(x,1.679,.379))
	var board:=Vector3(x,1.679,.421)
	if s>0.:
		g.box(accent,Vector3(pane-.198,.286,.032),board+Vector3.UP*.447)
		var botanical:=shop in ["花店","茶馆","咖啡","咖啡烘焙"]
		var line:String="今 日 推 荐" if idx%2==1 else DISPLAY[shop][2]
		if botanical:line="枝 叶 标 本"
		elif shop=="文具店":line="水 墨 习 作"
		_text(line,board+Vector3(0.,.447,.028),.099)
		if botanical:
			_specimen(board+Vector3(0,-.141,.021))
		elif shop=="文具店":
			t.card("writing",board+Vector3(0,-.136,.011),Vector3.RIGHT,Vector3.UP,(pane-.289)*.5,.383)
		else:
			var summary:String=SHOP_NOTES[shop][2] if idx%2 else (DISPLAY[shop][0]+"\n"+DISPLAY[shop][1])
			_text(summary,board+Vector3(0,-.108,0),.119,Color("493e32"),0,0,true)
	else:
		# A framed inset, lit from above, gets a shelf of actual merchandise.
		g.box("post",Vector3(pane-.184,1.276,.032),board)
		t.box("rice",Vector3(pane-.238,.023,.056),board+Vector3(0,.591,.035))
		for j in 2:
			var p:=board+Vector3(0,-.494+j*.526,.042)
			g.box("bamboo",Vector3(pane-.168,.042,.141),p)
			for k in 4:
				var xx:=x+(k-1.5)*(pane-.346)/4.
				var key:String=[accent,"husk","iris","chalk"][(j+idx+k)%4]
				var ht:=.215+.036*((j+k)%3)
				var pos:=Vector3(xx,p.y+.021,.453)
				if accent=="persimmon" or accent=="coffee":
					_jar(pos,ht,k)
				elif shop=="花店":
					_vase(pos,ht,k+j)
				else:
					g.box(key,Vector3((pane-.442)*.191,ht,.054),pos+Vector3.UP*(ht*.5))
					t.box("linenwhite",Vector3((pane-.46)*.141,.062,.014),pos+Vector3(0,ht*.476,.024))
	# Crown lights over the two central shelf bays.
	for j in 2:
		var mid:=Vector3(s*(door+(.5+j)*pane),1.923,.303)
		# Paper bands and shelf-edge ticket strips sit directly on the
		# original HdUtil.shop_row cartons and glass bottles.
		for layer in 2:
			var ledge:=.63+layer*.51
			t.box("bamboo",Vector3(pane-.038,.058,.042),Vector3(mid.x,ledge,.431))
			for k in 5:
				var x0:=mid.x+(k-2)*pane*.179
				var swatch:="linenwhite" if (k+layer)%3 else "rope"
				if (idx+j)%2:
					t.box(swatch,Vector3(.101*pane,.073,.006),Vector3(x0,ledge+.142,.376))
					t.box(accent,Vector3(.066*pane,.012,.007),Vector3(x0,ledge+.191,.377))
				else:
					t.cyl(swatch,.072,.076,.068,Vector3(x0,ledge+.095,.296),8)
				if k%2==0:t.box("linenwhite",Vector3(.112,.039,.006),Vector3(x0,ledge,.455))
		if shop in ["便利店","超市","茶馆","药房","社区药房","图文快印","文具店"]:
			t.box("bamboo",Vector3(pane-.048,.034,.239),mid-Vector3.UP*.244)
			for k in 6:
				var q:=mid+Vector3((k-2.5)*(pane-.142)/6.,-.227,0)
				var key:String=[accent,"red","cedar","lake","stonewhite"][(j+idx+k)%5]
				if shop in ["文具店","图文快印","药房","社区药房"]:
					t.box(key,Vector3(.165,.336,.128),q+Vector3.UP*.168)
					t.box("linenwhite",Vector3(.147,.121,.007),q+Vector3(0,.139,.067))
					t.box("iris",Vector3(.121,.019,.007),q+Vector3(0,.269,.067))
				else:
					t.cyl(key,.077,.077,.281,q,9)
					t.cyl("brass",.082,.082,.034,q+Vector3.UP*.281,9)
					t.cyl("linenwhite",.078,.078,.097,q+Vector3.UP*.09,9)
		elif j==1:
			g.box("bamboo",Vector3(pane-.092,.584,.051),mid+Vector3.BACK*.101)
			g.box(accent,Vector3(pane-.133,.543,.042),mid+Vector3.BACK*.117)
			_text(DISPLAY[shop][0 if s<0 else 1],mid+Vector3.BACK*.15,.169,WARM,0,0,true)
			t.box("grain",Vector3(pane*.441,.014,.016),mid+Vector3(0,-.177,.143))
		elif shop=="花店":
			_iris_panel(mid)
		else:
			g.box("chalk",Vector3(pane-.116,.689,.054),mid+Vector3.BACK*.067)
			g.box("bamboo",Vector3(pane-.074,.046,.136),mid+Vector3(0.,-.314,.126))
			for i in 5:
				var q:=mid+Vector3((i-2)*.171*pane,-.289,.143)
				_jar(q,.216+.046*cos(i*2.396),i)
			g.box("rice",Vector3(pane-.224,.028,.077),mid+Vector3(0.,.313,.126))

func _specimen(p:Vector3)->void:
	# Pressed botanical sample behind the glass, on a warm linen backing.
	var flower:=shop=="花店"
	var tea:=shop=="茶馆"
	for i in 3:
		var a:=p+Vector3(-.142+i*.141,-.372,.0)
		var b:=p+Vector3(-.296+i*.309,.217+.104*sin(2.818*i),.0)
		t.cyl_between("brown",a,b,.006,5)
		for j in 6:
			var side:=1. if j%2 else -1.
			var mid:=a.lerp(b,.117+j*.127)
			var tip:=mid+Vector3(side*(.107+.031*sin(i+j)),.147,0.)
			t.push_tr((tip+mid)*.5,0.,0.,-side*.714)
			t.blob("green" if (j+i)%2 else "leaf",Vector3.ZERO,Vector3(.029 if tea else .047,.099,.009),7,3)
			t.pop()
			t.cyl_between("seeds",mid+Vector3.BACK*.009,tip+Vector3.BACK*.009,.0024,4)
			if not flower and not tea and j%2:
				t.blob("chili",mid+Vector3(.026,.017,.017),Vector3(.023,.031,.019),7,4)
		if flower:
			for j in 8:
				var ang:=TAU*j/8.
				t.push_tr(b+Vector3(.049*sin(ang),.049*cos(ang),.009),0.,0.,-ang)
				t.blob("petal",Vector3.ZERO,Vector3(.028,.052,.011),7,4)
				t.pop()
			t.blob("husk",b+Vector3.BACK*.019,Vector3(.034,.034,.012),8,4)

func _jar(p:Vector3,ht:float,n:int)->void:
	var hue:String=["iris","elm","chili","cedar","coffee"][(n+idx)%5]
	g.push_tr(p)
	g.push(Transform3D(Basis.from_scale(Vector3(1.,1.,.341)),Vector3.ZERO))
	g.cyl(hue,.078,.087,ht,Vector3.ZERO,10)
	g.cyl("bamboo",.091,.089,.034,Vector3.UP*ht,10)
	g.pop()
	g.pop()
	t.box("linenwhite",Vector3(.082,.099,.012),p+Vector3(0,ht*.492,.027))
	t.box("brown",Vector3(.049,.019,.008),p+Vector3(0,ht*.548,.034))

func _vase(p:Vector3,ht:float,n:int)->void:
	g.blob("iris" if n%2 else "linenwhite",p+Vector3.UP*.059,Vector3(.064,.061,.031),9,4)
	t.cyl("iris",.021,.031,.043,p+Vector3.UP*.098,8)
	for i in 3:
		var q:=p+Vector3((i-1)*.068,ht+.052*cos(i+n)+.083,.0)
		t.cyl_between("green",p+Vector3.UP*.12,q,.004,5)
		t.blob("petal" if (i+n)%2 else "grain",q,Vector3(.031,.033,.022),7,4)

func _iris_panel(p:Vector3)->void:
	g.box("cedar",Vector3(pane-.112,.691,.044),p+Vector3.BACK*.076)
	g.box("bamboo",Vector3(pane-.071,.045,.094),p+Vector3(0.,-.314,.117))
	for i in 5:_vase(p+Vector3((i-2)*.179*pane,-.291,.141),.328+.053*cos(i*2.796),i)

func _wares()->void:
	var base:=Vector3(-door-1.079*pane,FLOOR,.969)
	match shop:
		"北京小吃","早点","包子铺","饺子馆":
			var top:=_counter(base,2.504,.804,"elm")
			_steamers(top+Vector3(.154,.0,.032),shop=="饺子馆")
			_urn(top+Vector3(-.918,.0,-.043),"enamel")
			_cups(top+Vector3(-.605,.0,.106))
			if shop in ["早点","北京小吃"]:
				_cakes(top+Vector3(.933,0.,0.))
				_sale(top+Vector3(.851,.091,.38),false)
			else:
				_sauces(top+Vector3(.903,0.,0.))
			_spice_braid(Vector3(door+.417,1.728,.687))
		"米粉","面馆":
			var top:=_counter(base,2.232,.781,"door")
			_sauces(top+Vector3(-.778,.0,.0))
			for j in 3:
				_bowl(top+Vector3(-.224+.374*j,0.,.062*cos(j*3.411)))
			_chopsticks(top+Vector3(.881,.0,.0))
			_spice_braid(Vector3(door+.484,1.718,.642))
		"茶馆":
			var top:=_counter(base,2.286,.764,"post")
			y.model(self,"furniture/antique_ceramic_vase_01",offset+top+Vector3(-.855,0.,-.086),.437,.644,-1,23.)
			_urn(top+Vector3(.797,0.,-.038),"tin")
			_cups(top+Vector3(.464,0.,.081))
			_teapot(top+Vector3(-.17,0.,0.))
			_sale(top+Vector3(.341,.084,.379),true)
		"咖啡","咖啡烘焙":
			var top:=_counter(base,2.678,.829,"coffee")
			_espresso(top+Vector3(-.852,.0,-.016))
			_cups(top+Vector3(-.314,.0,.0))
			_pastries(top+Vector3(.648,0.,0.))
		"便利店":
			_chiller(base+Vector3(-.186,0.,-.073))
			_parcels(base+Vector3(.819,0.,0.))
		"超市":
			_greengrocer(base)
		"花店":
			_florist(base)
		"眼镜店":
			var top:=_counter(base,2.329,.844,"lake")
			_spectacles(top)
		"文具店","图文快印":
			var top:=_counter(base,1.887,.781,"oak")
			_books(top)
			_posters(base-Vector3.RIGHT*1.256)
		"洗衣":
			_hangers(base)
		"社区药房","药房":
			_cabinet(base)
		"理发店":
			_hair(base)
	if shop in ["面馆","早点","米粉","茶馆","北京小吃","咖啡烘焙"]:
		_stools(Vector3(door+.973*pane,FLOOR,.971))

func _counter(base:Vector3,w:float,height:float,material:String)->Vector3:
	var axis:=base+Vector3.UP*height
	g.box(material,Vector3(w-.049,height-.096,.633),base+Vector3.UP*height*.51)
	g.box("charcoal",Vector3(w-.135,.061,.589),base+Vector3.UP*.035)
	g.box("bamboo",Vector3(w,.058,.723),axis-Vector3.UP*.029)
	g.box("brass",Vector3(w-.036,.027,.012),axis+Vector3(0,-.063,.334))
	for i in 17:
		t.box("post",Vector3(.028,height-.202,.026),base+Vector3((i-8.)*(w-.162)/16.,height*.511,.324))
	t.box(accent,Vector3(1.123,.302,.043),base+Vector3(0.,height*.534,.356))
	_text(SHOP_NOTES[shop][1],base+Vector3(0.,height*.536,.387),.122,WARM,.0,.0,true)
	_shadow(base,w*.731,.437)
	_hit(base+Vector3.UP*height*.5,Vector3(w,height,.701))
	return axis

func _sale(p:Vector3,tea:bool)->void:
	var target:=to_global(offset+p)
	var label:="买一杯茶水  ·  3 元" if tea else "买一张热饼  ·  5 元"
	t.box("board",Vector3(.599,.254,.042),p)
	t.box("persimmon",Vector3(.566,.223,.023),p+Vector3.BACK*.021)
	_text("热 茶    3 元" if tea else "热 饼    5 元",p+Vector3.BACK*.038,.077)
	h.action("street_%d_%d"%[district,idx],target,2.459,label,_buy.bind(outlet,tea,target))

func _buy(title:String,tea:bool,p:Vector3)->String:
	var account=h.market.account
	if not account or not account.data.has("inventory"):return "摊主还在备货，稍后再来"
	var now:=Time.get_ticks_msec()
	if title==_last_store and now-_last_order<836:return ""
	_last_order=now
	_last_store=title
	var reply:String=account.buy(2,2,title) if tea else account.buy(0,0,title)
	if account.last_ok:h.sound("click",p)
	return reply

func _steam(p:Vector3,w:float)->void:
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(w,w*1.461)
	var vapor:=ShaderMaterial.new()
	vapor.shader=preload("res://shaders/lake_vapour.gdshader")
	mesh.material=vapor
	var cloud:=MeshInstance3D.new()
	cloud.position=offset+p+Vector3.UP*w*.69
	cloud.mesh=mesh
	cloud.visibility_range_end=23.
	cloud.extra_cull_margin=w
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud)

func _steamers(p:Vector3,dumplings:bool)->void:
	for j in 2:
		var base:=p+Vector3((j-.5)*.548,0.,-.037)
		g.cyl("tin",.249,.233,.148,base,18)
		var count:=5 if j==0 else 2
		for i in count:
			var q:=base+Vector3.UP*(.146+i*.113)
			g.cyl("bamboo",.246,.246,.109,q,19)
			for dy:float in [.006,.092]:
				t.cyl("elm",.251,.251,.01,q+Vector3.UP*dy,20)
			for k in 4:
				var a:=k*PI*.5+.541+i*.494
				t.box("grain",Vector3(.018,.089,.006),q+Vector3(.249*sin(a),.054,.249*cos(a)),a)
		var top:=base+Vector3.UP*(.146+.113*count)
		if j==0:
			g.cyl("oak",.239,.242,.013,top,22)
			t.torus("bamboo",.045,.007,top+Vector3.UP*.031,FRONT,12,4)
			for k in 13:
				var x:=(k-6)*.034
				t.box("bamboo",Vector3(.024,.008,2.*sqrt(.236*.236-x*x)),top+Vector3(x,.016,0))
			_steam(top+Vector3(-.14,.011,.11),.343)
		else:
			g.cyl("linenwhite",.22,.221,.011,top,20)
			t.torus("bamboo",.233,.016,top+Vector3.UP*.014,Basis.IDENTITY,18,5)
			for i in 10:
				var a:=i*TAU/8.
				var b:=top+Vector3(.151*sin(a),.012,.151*cos(a))
				if i>7:b=top+Vector3((i-8.5)*.106,.012,.0)
				t.push_tr(b,a+.243)
				if dumplings:
					t.blob("flour",Vector3(0.,.029,0.),Vector3(.056,.032,.033),9,4)
					for k in 5:t.blob("garlic",Vector3((k-2)*.018,.055-.004*absf(k-2),.006*cos(k)),Vector3(.012,.014,.008),6,3)
				else:
					t.blob("flour",Vector3(0,.036,.0),Vector3(.052,.041,.053),11,5)
					for k in 6:
						t.push_tr(Vector3.ZERO,k*TAU/6.)
						t.blob("garlic",Vector3(0.,.067,.017),Vector3(.011,.012,.021),6,3)
						t.pop()
				t.pop()
			_steam(top+Vector3(.056,.033,.0),.463)
		_shadow(base,.307,.287)

func _cakes(p:Vector3)->void:
	g.cyl("elm",.214,.207,.033,p,18)
	t.torus("rope",.201,.009,p+Vector3.UP*.033,Basis.IDENTITY,20,4)
	for i in 4:
		var q:=p+Vector3(.023*sin(i*2.),.049+.03*i,.012*cos(i*2.))
		t.blob("husk",q,Vector3(.173,.022,.156),19,5)
		if i==3:
			for j in 29:
				var a:=TAU*rng.randf()
				var r:=rng.randf_range(.012,.142)
				var pt:=q+Vector3(r*sin(a),.022-.59*r*r,r*cos(a))
				t.blob("flour" if j%4 else "brown",pt,Vector3(.005,.002,.003),5,3)

func _urn(p:Vector3,finish:String)->void:
	g.cyl("iron",.164,.169,.061,p,18)
	g.cyl(finish,.171,.168,.397,p+Vector3.UP*.06,18)
	t.cyl("tin",.177,.174,.028,p+Vector3.UP*.456,18)
	t.cyl("charcoal",.033,.024,.035,p+Vector3.UP*.481,11)
	t.cyl_between("tin",p+Vector3(0,.154,.152),p+Vector3(0,.154,.249),.018,7)
	t.box("red",Vector3(.022,.029,.073),p+Vector3(0,.19,.226))
	for s:float in [-1.,1.]:
		t.box("charcoal",Vector3(.083,.036,.104),p+Vector3(.196*s,.411,.0))
	_shadow(p,.214,.21)

func _cups(p:Vector3)->void:
	for j in 2:
		var q:=p+Vector3(.021*j,0.,-.152*j)
		g.cyl("linenwhite",.047,.032,.103,q,11)
		for i in 5+j*4:t.cyl("enamel",.05,.049,.007,q+Vector3.UP*(.103+i*.013),12)
		t.cyl("board",.044,.044,.003,q+Vector3.UP*(.097+(4+j*4)*.013),12)
		_shadow(q,.066,.058)

func _bowl(p:Vector3)->void:
	g.cyl("cream",.144,.073,.122,p,18)
	t.torus("blue",.143,.004,p+Vector3.UP*.122,Basis.IDENTITY,18,4)
	t.cyl("soy",.129,.13,.011,p+Vector3.UP*.113,18)
	for j in 5:
		t.torus("grain",.043,.005,p+Vector3(.053*cos(j*1.7),.125,.051*sin(1.7*j)),Basis(Vector3.RIGHT,.221*sin(j*1.62)),12,4)
	for j in 10:
		t.cyl("leaf" if j%3 else "chili",.008,.008,.011,p+Vector3(.064*cos(j*2.91),.127,.042*sin(j*.778)),5)
	for dx:float in [-.01,.01]:
		t.cyl_between("post",p+Vector3(-.07,.133,-.104+dx),p+Vector3(.153,.159,.089+dx),.005,6)
	_shadow(p,.192,.169)

func _sauces(p:Vector3)->void:
	t.box("post",Vector3(.398,.027,.297),p+Vector3.UP*.014)
	for j in 2:
		var q:=p+Vector3((j-.5)*.179,.027,.048)
		t.blob("soy" if j==0 else "chili",q+Vector3.UP*.067,Vector3(.079,.073,.073),10,5)
		t.cyl("jar",.069,.074,.015,q+Vector3.UP*.118,11)
		t.cyl("jar",.021,.013,.029,q+Vector3.UP*.132,9)
	_chopsticks(p+Vector3(0,.024,-.099))

func _chopsticks(p:Vector3)->void:
	g.cyl("bamboo",.063,.059,.139,p,12)
	for i in 11:
		var a:=i*TAU/11.
		t.cyl_between("post",p+Vector3(.032*cos(a),.083,.032*sin(a)),p+Vector3(.058*cos(a),.282+.014*cos(4.*a),.062*sin(a)),.006,5)

func _spice_braid(p:Vector3)->void:
	t.cyl_between("rope",p-Vector3.UP*.352,p+Vector3.UP*.727,.007,5)
	t.cyl_between("tin",p+Vector3.UP*.727,p+Vector3(0.,.727,-.287),.011,5)
	for i in 18:
		var ht:=.261-i*.033
		t.push_tr(p+Vector3.UP*ht,i*2.472)
		t.cyl_between("leaf",Vector3.ZERO,Vector3(0,-.017,.054),.007,5)
		t.blob("chili" if i%3 else "red",Vector3(0,-.052,.062),Vector3(.021,.049,.018),7,4)
		t.cyl_between("red",Vector3(0,-.075,.062),Vector3(.006,-.124,.094),.012,5)
		t.pop()

func _teapot(p:Vector3)->void:
	t.box("elm",Vector3(.831,.056,.459),p+Vector3.UP*.028)
	for j in 14:
		t.box("post",Vector3(.027,.008,.397),p+Vector3((j-6.5)*.052,.054,0))
	var q:=p+Vector3(-.096,.057,-.016)
	g.blob("jar",q+Vector3.UP*.108,Vector3(.144,.12,.137),14,7)
	t.cyl("jar",.078,.117,.025,q+Vector3.UP*.192,16)
	t.torus("jar",.083,.019,q+Vector3(.138,.112,.0),FRONT,14,5)
	t.cyl_between("jar",q+Vector3(-.104,.103,0),q+Vector3(-.238,.198,0.),.027,8)
	t.blob("jar",q+Vector3.UP*.231,Vector3(.031,.023,.031),8,4)
	_steam(q+Vector3(-.239,.198,.0),.19)
	for j in 2:
		var cup:=q+Vector3(.378,.0,.19*j-.088)
		t.cyl("enamel",.071,.041,.083,cup,13)
		t.cyl("soy",.063,.063,.003,cup+Vector3.UP*.082,13)

func _espresso(p:Vector3)->void:
	g.box("iron",Vector3(.756,.09,.511),p+Vector3.UP*.047)
	g.box("tin",Vector3(.749,.447,.184),p+Vector3(0,.295,-.174))
	g.box("lake",Vector3(.782,.218,.535),p+Vector3(0,.495,.0))
	t.box("tin",Vector3(.791,.043,.538),p+Vector3.UP*.616)
	for j in 12:t.box("tin",Vector3(.026,.012,.321),p+Vector3((j-5.5)*.051,.095,.089))
	for dir:float in [-1.,1.]:
		var q:=p+Vector3(dir*.17,0,.119)
		t.cyl("tin",.087,.067,.076,q+Vector3.UP*.319,11)
		t.cyl_between("charcoal",q+Vector3(0,.339,.027),q+Vector3(.146*dir,.329,.18),.018,7)
		t.cyl("linenwhite",.057,.041,.089,q+Vector3.UP*.104,10)
		t.torus("enamel",.03,.009,q+Vector3(.064,.15,.0),FRONT,10,5)
		t.torus("tin",.058,.014,q+Vector3(0,.517,.147),FRONT,12,5)
		t.cyl_between("enamel",q+Vector3(0,.517,.147),q+Vector3(0,.517,.152),.055,14)
		t.cyl_between("red",q+Vector3(0,.517,.156),q+Vector3(-.022,.553,.156),.003,5)
	for j in 4:
		t.cyl("linenwhite",.056,.067,.123,p+Vector3((j-1.5)*.173,.64,-.049),12)
		t.torus("enamel",.031,.009,p+Vector3((j-1.5)*.173+.067,.693,-.049),FRONT,10,4)

func _pastries(p:Vector3)->void:
	g.box("post",Vector3(1.149,.076,.556),p+Vector3.UP*.039)
	g.box("showglass",Vector3(1.106,.626,.507),p+Vector3.UP*.393)
	g.box("tin",Vector3(1.135,.042,.539),p+Vector3.UP*.71)
	t.box("rice",Vector3(.994,.021,.076),p+Vector3(0,.682,.167))
	for s:float in [-1.,1.]:
		g.box("brass",Vector3(.023,.621,.487),p+Vector3(.558*s,.385,.0))
	for k in 2:
		var q:=p+Vector3.UP*(.091+k*.291)
		t.box("elm",Vector3(1.076,.026,.456),q)
		for i in 4:
			for j in 2:
				var center:=q+Vector3((i-1.5)*.253,.023,(j-.5)*.212)
				t.push_tr(center,rng.randf_range(-.148,.148))
				if k==0:
					t.blob("husk",Vector3(0,.043,0.),Vector3(.108,.059,.076),10,5)
					for cut in 3:
						t.blob("flour",Vector3((cut-1)*.038,.098-.009*absf(cut-1),0),Vector3(.007,.008,.042),7,3)
				else:
					for f in 5:
						var r:=.053-.012*absf(f-2)
						t.blob("husk" if f%2 else "brown",Vector3((f-2)*.042,r,.011*(f-2)*(f-2)),Vector3(.037,r,r*1.49),8,4)
				t.pop()

func _stools(base:Vector3)->void:
	for j in 2:
		var p:=base+Vector3((j-.5)*.792,.0,.07*cos(j*2.16))
		var angle:=-.223+j*.441
		var ht:=.397+j*.036
		g.box("elm",Vector3(.499,.052,.369),p+Vector3.UP*ht,angle)
		t.push_tr(p,angle)
		for s:float in [-1.,1.]:
			for z:float in [-1.,1.]:
				t.box("post",Vector3(.043,ht,.039),Vector3(s*.189,ht*.5,z*.133),0.,-.093*z,.164*s)
			t.box("elm",Vector3(.044,.063,.282),Vector3(s*.202,ht*.353,0.))
		t.box("post",Vector3(.416,.049,.047),Vector3(0.,ht*.321,.0))
		t.pop()
		_shadow(p,.368,.318)
		_hit(p+Vector3.UP*ht*.5,Vector3(.521,ht+.024,.394))

func _chiller(base:Vector3)->void:
	var p:=base+Vector3.UP*1.091
	g.box("stonewhite",Vector3(1.139,2.164,.674),p)
	g.box("charcoal",Vector3(1.07,1.712,.236),p+Vector3(0,.037,.249))
	g.box(accent,Vector3(1.067,.222,.116),p+Vector3(0,.921,.308))
	_text("冰 柜   ·   冷 饮",p+Vector3(0,.934,.378),.112)
	for j in 6:t.box("iris",Vector3(.836,.013,.023),p+Vector3(0,-1.021+.027*j,.336))
	# Recess for bottle silhouettes inside the illuminated glass.
	for s:float in [-1.,1.]:
		t.box("rice",Vector3(.015,1.482,.018),p+Vector3(.501*s,.0,.381))
		t.box("tin",Vector3(.018,1.563,.024),p+Vector3(.53*s,.0,.446))
	for j in 5:
		var q:=p+Vector3(0,-.723+.306*j,.388)
		g.box("iris",Vector3(1.052,.027,.094),q)
		for k in 9:
			var tone:String=["teal","red","lake","grain","chili","green"][(floori(k/3.)+j)%6]
			var bottle:=q+Vector3((k-4)*.109,.013,.017)
			t.cyl(tone,.043,.043,.169,bottle,8)
			t.cyl(tone,.022,.043,.059,bottle+Vector3.UP*.169,8)
			t.cyl("enamel",.024,.024,.021,bottle+Vector3.UP*.228,8)
			t.cyl("linenwhite",.044,.044,.061,bottle+Vector3.UP*.074,8)
	g.box("showglass",Vector3(1.063,1.549,.014),p+Vector3(0,.0,.465))
	t.box("tin",Vector3(.021,1.576,.025),p+Vector3(0.,0.,.475))
	t.box("tin",Vector3(.029,.336,.043),p+Vector3(.043,-.018,.498))
	_shadow(base,.796,.421)
	_hit(p+Vector3.BACK*.061,Vector3(1.124,2.172,.831))

func _parcels(base:Vector3)->void:
	for j in 3:
		var q:=base+Vector3(.041*sin(j*3.54),j*.324,.036*cos(j))
		var w:=.686-j*.079
		t.push_tr(q,-.12+j*.117)
		t.box("board",Vector3(w,.321,.459),Vector3(0,.162,0))
		t.box("rope",Vector3(.066,.327,.46),Vector3(.0,.162,0))
		t.box("linenwhite",Vector3(.207,.132,.008),Vector3(.111,.173,.235))
		for i in 4:t.box("brown",Vector3(.139,.008,.006),Vector3(.11,.135+.021*i,.239))
		t.pop()
	_shadow(base,.523,.358)
	_hit(base+Vector3.UP*.483,Vector3(.689,.971,.509))

func _greengrocer(base:Vector3)->void:
	var p:=_counter(base,2.338,.567,"oak")
	for j in 3:
		var q:=p+Vector3((j-1.)*.749,0.,0.)
		t.box("elm",Vector3(.71,.056,.54),q+Vector3.UP*.029)
		for s:float in [-1.,1.]:
			for i in 2:
				t.box("bamboo",Vector3(.717,.052,.022),q+Vector3(0,.07+i*.069,s*.259))
				t.box("elm",Vector3(.028,.048,.541),q+Vector3(s*.349,.063+i*.069,0))
		for z in 4:
			for x in 6:
				var pt:=q+Vector3((x-2.5)*.107,.109+.016*rng.randf(),(z-1.5)*.112)
				var tint:String=[["chili","red"],["grain","husk"],["persimmon","chili"]][j][rng.randi()%2]
				t.blob(tint,pt,Vector3(.055,.057,.051),9,5)
				t.cyl_between("post",pt+Vector3.UP*.049,pt+Vector3(.012,.073,.0),.004,5)
		var fruit:String=["food_apple_01","food_pears_asian_01","food_pomegranate_01"][j]
		y.model(self,"wok_props/"+fruit,q+offset+Vector3(.125,.151,-.033),.116,j*1.96,0,17.)
		t.box("linenwhite",Vector3(.336,.154,.012),q+Vector3(0,.151,.285),0.,-.19)
		_text(["苹 果","雪 梨","石 榴"][j],q+Vector3(0.,.15,.299),.073,Color("512921"),0.,-.19,true)

func _florist(base:Vector3)->void:
	var q:=_counter(base,2.658,.438,"elm")
	for j in 6:
		var p:=q+Vector3((j-2.5)*.428,.0,-.046+.069*sin(3.6*j))
		_bouquet(p,.338+.057*sin(j),j)
	for j in 3:
		var p:=Vector3(door+.684+j*.751,FLOOR,.963+.098*cos(j*2.53))
		g.cyl("clay",.211,.148,.321,p,16)
		t.cyl("elm",.207,.207,.019,p+Vector3.UP*.318,15)
		t.torus("clay",.211,.017,p+Vector3.UP*.318,Basis.IDENTITY,16,5)
		for k in 3:
			y.model(self,"furniture/flower_gazania",offset+p+Vector3(.077*cos(k*2.094),.292,.074*sin(k*2.094)),.351+.089*sin(j*3.562+k),j*2.701+k*1.29,4+(k+j*3)%4,22.)
		_shadow(p,.373,.366)
		_hit(p+Vector3.UP*.288,Vector3(.419,.585,.422))

func _bouquet(p:Vector3,ht:float,seed_:int)->void:
	g.cyl("tin" if seed_%2 else "enamel",.166,.116,ht,p,14)
	t.torus("tin",.166,.011,p+Vector3.UP*ht,Basis.IDENTITY,16,5)
	t.cyl("charcoal",.158,.162,.003,p+Vector3.UP*ht,15)
	for k in 13:
		var a:=k*2.397+.167*seed_
		var r:=sqrt(k/13.)*.263
		var head:=p+Vector3(r*sin(a),ht+.443-.49*r+rng.randf_range(-.068,.028),r*cos(a))
		var root:=p+Vector3(.367*r*sin(a),ht,.367*r*cos(a))
		t.cyl_between("green",root,head,.006,5)
		for side:float in [-1.,1.]:
			var leaf:=root.lerp(head,.37)+Vector3(.057*side,.038,0)
			t.push_tr(leaf,a,.0,-side*.858)
			t.blob("leaf" if k%2 else "green",Vector3.ZERO,Vector3(.023,.09,.022),6,3)
			t.pop()
		var hue:String=["grain","petal","linenwhite","red","flour","husk"][seed_]
		t.push_tr(head,a,-.317-.236*sin(a))
		for j in 6:
			t.push_tr(Vector3.ZERO,TAU*j/6.,-.299)
			t.blob(hue,Vector3(0,.0,.029),Vector3(.024,.014,.033),6,3)
			t.pop()
		t.blob("husk",Vector3(.0,.011,.0),Vector3(.021,.017,.021),7,3)
		t.pop()

func _spectacles(p:Vector3)->void:
	g.box("showglass",Vector3(2.264,.566,.64),p+Vector3.UP*.292)
	g.box("iris",Vector3(2.266,.04,.653),p+Vector3.UP*.568)
	t.box("rice",Vector3(2.195,.02,.049),p+Vector3(0,.539,.193))
	for s:float in [-1.,1.]:
		t.box("tin",Vector3(.036,.536,.638),p+Vector3(s*1.121,.272,0.))
	for j in 3:
		var q:=p+Vector3(0,.086+j*.129,.197-.189*j)
		g.box("stonewhite",Vector3(2.209,.074,.191),q-Vector3.UP*.037)
		for k in 7:
			var c:=q+Vector3((k-3)*.288,.045,.064)
			var key:String=["coffee","brass","tin","charcoal"][(k+3*j)%4]
			for s:float in [-1.,1.]:
				var center:=c+Vector3(.057*s,0,0)
				t.torus(key,.044,.005,center,FRONT,14,4)
				t.cyl_between("showglass" if j!=2 else "lake",center-Vector3.BACK*.003,center+Vector3.BACK*.003,.041,14)
				t.cyl_between(key,c+Vector3(.101*s,.0,.0),c+Vector3(.11*s,-.04,-.128),.004,5)
			t.box(key,Vector3(.029,.007,.006),c+Vector3.UP*.009)

func _books(p:Vector3)->void:
	for k in 4:
		var q:=p+Vector3((k-1.5)*.409,0.,.013*cos(k))
		for j in 3+(k+idx)%4:
			var key:String=["red","lake","persimmon","cedar","coffee"][(j+k+idx)%5]
			t.push_tr(q+Vector3.UP*(j*.062),.124*cos(j*2.418+k))
			t.box("linenwhite",Vector3(.344,.054,.436),Vector3.UP*.031)
			t.box(key,Vector3(.354,.006,.447),Vector3.UP*.059)
			t.box(key,Vector3(.015,.061,.443),Vector3(-.17,.031,0))
			t.box(key,Vector3(.354,.006,.447),Vector3.UP*.003)
			t.box("brass",Vector3(.187,.002,.014),Vector3(.011,.062,-.093))
			t.pop()
		_shadow(q,.235,.335)

func _posters(p:Vector3)->void:
	g.cyl("board",.227,.183,.563,p,15)
	t.torus("tin",.226,.011,p+Vector3.UP*.563,Basis.IDENTITY,15,4)
	for j in 8:
		var angle:=j*TAU/8.
		var key:="linenwhite" if j%3 else "iris"
		var ht:=.744+.251*absf(cos(j*3.97))
		t.push_tr(p+Vector3(sin(angle)*.103,0.,cos(angle)*.1),angle,.136)
		t.cyl(key,.047,.039,ht,Vector3.ZERO,12)
		t.cyl("coffee",.037,.041,.006,Vector3.UP*ht,9)
		t.cyl("rope",.048,.046,.022,Vector3.UP*.615,11)
		t.pop()
	_shadow(p,.329,.281)
	_hit(p+Vector3.UP*.426,Vector3(.454,.871,.467))

func _hangers(p:Vector3)->void:
	# Garments on individually hooked triangular hangers with long
	# pleated sleeves and narrow button plackets.
	for s:float in [-1.,1.]:
		var base:=p+Vector3(s*1.082,.051,.0)
		g.box("tin",Vector3(.061,.067,.592),base)
		g.cyl("tin",.027,.027,1.703,base,9)
		for d:float in [-1.,1.]:
			t.cyl_between("charcoal",base+Vector3(-.033,-.014,d*.231),base+Vector3(.033,-.014,d*.231),.037,9)
	g.cyl_between("tin",p+Vector3(-1.109,1.742,0),p+Vector3(1.109,1.742,0),.027,9)
	for j in 8:
		var q:=p+Vector3((j-3.5)*.247,1.581,.0)
		var key:String=["lake","iris","linenwhite","coffee","stonewhite","cedar","chalk","board"][j]
		g.push_tr(q,-1.137+.069*sin(j*2.331))
		t.push_tr(q,-1.137+.069*sin(j*2.331))
		t.torus("tin",.043,.008,Vector3.UP*.165,FRONT,11,4)
		t.cyl("tin",.007,.007,.13,Vector3.ZERO,6)
		t.cyl_between("elm",Vector3(-.238,-.126,0),Vector3(.238,-.126,0),.012,5)
		var ht:=.73+.286*absf(cos(j*.894))
		for s:float in [-1.,1.]:
			t.cyl_between("elm",Vector3.ZERO,Vector3(s*.238,-.126,0),.014,5)
			t.push_tr(Vector3(.258*s,-.409,0),0.,0.,s*.163)
			t.blob(key,Vector3.ZERO,Vector3(.079,.306,.054),9,5)
			t.pop()
			t.box("linenwhite",Vector3(.071,.089,.014),Vector3(.047*s,-.107,.065),0,0,-s*.406)
		# Slightly bowed vertical folds from the shoulder down to the hem.
		for i in 9:
			var a:=Vector3((i-4.5)*.049,-.071-.017*absf(i-4.5),.037+.023*cos(i*2.316))
			var b:=Vector3((i-3.5)*.049,-.071-.017*absf(i-3.5),.037+.023*cos((i+1)*2.316))
			var c:=Vector3(b.x*1.1,-ht+.039*sin(i+1),b.z*1.187)
			var d:=Vector3(a.x*1.1,-ht+.039*sin(i),a.z*1.187)
			g.quad(key,a,b,c,d)
			g.quad(key,d,c,b,a)
		t.box(key,Vector3(.029,ht-.106,.013),Vector3(0.,-ht*.5-.04,.066))
		for k in 5:t.blob("enamel",Vector3(.0,-.19-.11*k,.073),Vector3(.007,.007,.004),6,3)
		g.pop()
		t.pop()
	_shadow(p,1.39,.456)
	_hit(p+Vector3.UP*.856,Vector3(2.212,1.714,.596))

func _cabinet(p:Vector3)->void:
	var top:=_counter(p,2.076,.769,"cedar")
	g.box("showglass",Vector3(1.966,.798,.593),top+Vector3.UP*.401)
	g.box("iris",Vector3(2.,.054,.614),top+Vector3.UP*.808)
	for s:float in [-1.,1.]:
		g.box("iris",Vector3(.042,.78,.58),top+Vector3(s*.978,.39,0.))
		t.box("rice",Vector3(.013,.744,.047),top+Vector3(s*.948,.394,-.067))
	for j in 3:
		var center:=top+Vector3(0.,.015+.258*j,.0)
		t.box("enamel",Vector3(1.923,.023,.54),center)
		for k in 8:
			var key:String=["cedar","red","lake","husk"][(k+j)%4]
			var q:=center+Vector3((k-3.5)*.232,.011,.095)
			if k%3:
				for i in 3:
					var r:=q+Vector3(0,.037+.071*i,.0)
					t.box("linenwhite",Vector3(.21,.069,.188),r)
					t.box(key,Vector3(.039,.067,.012),r+Vector3(-.078,.0,.094))
					t.box("iris",Vector3(.126,.019,.012),r+Vector3(.028,.006,.094))
			else:
				for s:float in [-1.,1.]:
					g.cyl("enamel",.043,.043,.145,q+Vector3(s*.052,0.,.0),9)
					t.cyl("iris",.032,.032,.043,q+Vector3(s*.052,.145,.0),9)
					t.cyl(key,.044,.044,.041,q+Vector3(s*.052,.062,.0),9)
	_hit(top+Vector3.UP*.377,Vector3(2.012,.792,.576))

func _hair(p:Vector3)->void:
	var top:=_counter(p,2.063,.817,"lake")
	var q:=top+Vector3(-.463,.416,-.198)
	g.cyl_between("tin",q,q+Vector3.BACK*.073,.383,27)
	g.cyl_between("showglass",q+Vector3.BACK*.073,q+Vector3.BACK*.086,.37,27)
	t.torus("rice",.369,.012,q+Vector3.BACK*.082,FRONT,28,5)
	t.box("tin",Vector3(.087,.129,.058),q+Vector3(0,-.361,.021))
	for j in 5:
		var base:=top+Vector3(.112+j*.178,.0,-.169)
		var key:="lake" if j%2==0 else "linenwhite"
		t.cyl(key,.064,.063,.179,base,10)
		t.cyl(key,.032,.064,.043,base+Vector3.UP*.179,10)
		t.cyl("charcoal",.021,.021,.052,base+Vector3.UP*.221,8)
		t.box("charcoal",Vector3(.102,.013,.019),base+Vector3(.02,.273,0.))
	for j in 4:
		t.box("linenwhite" if j%2 else "iris",Vector3(.517,.067,.251),top+Vector3(.532,.033+j*.067,.137))
		t.cyl_between("stonewhite",top+Vector3(.276,.033+j*.067,.262),top+Vector3(.783,.033+j*.067,.262),.035,9)
	t.box("post",Vector3(.396,.016,.053),top+Vector3(-.226,.012,.176))
	for i in 31:t.box("post",Vector3(.005,.012,.039),top+Vector3(-.376+i*.011,.011,.208))
