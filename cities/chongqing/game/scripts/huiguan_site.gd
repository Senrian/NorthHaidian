extends RefCounted
## Three offset courtyards climbing away from the river. The alignment of the
## gates is intentional. The east entrance is reached from the alley below.
const Frame=preload("res://scripts/huiguan_frame.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const Roof=preload("res://scripts/hongya_roof.gd")
const Folk=preload("res://scripts/huiguan_folk.gd")
const Bluff=preload("res://scripts/huiguan_bluff.gd")
const P=Frame.Paint
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("2c1c17")
const TEAL:=Color("154139")
const RED:=Color("882818")
const INK:=Color("261c1c")
const GOLD:=Color("e2ad56")
const DAWN:=Color("ffd486")
const WARM:=Color("ffbb78")
const BRICK:=Color("867762")
const SLATE:=Color("938874")
const IVORY:=Color("f3e4bd")
const YELLOW:=Color("efb337")
const OCHRE:=Color("dfa432")
const ROUGH:=Color("b4a890")
const STAGE:=Vector3(434.5,13.38,482.8)
var b:Frame
var d:Detail
var roof:Roof
var f:Folk
var world
var seats:Array[Vector3]=[]
var markers:Array[Dictionary]=[]

func _init(w,batch:Frame):
	world=w
	b=batch
	d=Detail.new(b)
	roof=Roof.new(b)
	f=Folk.new(b,d,roof)

func construct()->void:
	_yuwang()
	_qian()
	_guangdong()
	_alley()
	_street()
	Bluff.new(b,d,world).build()

func _tree(p:Vector3,h:float,kind:int)->void:
	if world and world.has_method("tree"):world.tree(p,h,kind)
	b.contact(p,4.13,4.13,.63)

func _marker(p:Vector3,title:String,body:String,yaw:float=0.)->void:
	var rot:=Basis(Y,yaw)
	d.plaque(title,p+Y*1.116,1.842,.574,TEAL,DAWN,true,32.,yaw,.524)
	for k:float in [-1.,1.]:
		var base:=p+rot.x*k*.69
		b.post(base+Y*.449,.051,.891,P.WOOD,DARK,1)
		b.box(base+Y*.083,Vector3(.316,.165,.356),P.SLATE,BRICK,1,rot)
	b.body(p+Y*.61,Vector3(1.759,1.237,.142),rot)
	markers.append({"pt":p+rot.z*.834,"title":title,"body":body})

func _paving(a:Vector3,end:Vector3,tone:Color=SLATE)->void:
	var size:=end-a
	b.box((a+end)*.5+Y*.001,Vector3(absf(size.x),.017,absf(size.z)),P.SLATE,tone)

func _colonnade(x:float,y:float,z0:float,z1:float,face:float,levels:int=1)->void:
	var axis:=-Z*face
	var n:=axis.cross(Y)
	var sep:=z1-z0
	var c:=Vector3(x,y,(z0+z1)*.5)
	var count:=maxi(2,roundi(sep/3.62))
	for k:int in levels:
		var floor_point:=c+Y*(3.595*k)
		var post_line:=floor_point+n*1.218
		var rear:=floor_point-n*1.397
		if k>0:
			b.box(floor_point,Vector3(3.242,.218,sep+.286),P.CEDAR,DARK)
			d.rail(post_line-Z*sep*.5,post_line+Z*sep*.5,2.251,false,false)
		for i:int in count+1:
			var offset:=Z*((float(i)/count-.5)*sep)
			d.pillar(post_line+offset,3.518,RED,k==0)
			if i==count:continue
			var q:=rear+offset+Z*sep/(count*2.)
			b.panels(q,sep/count-.027,3.336,axis,.427+.054*((i+k)%3))
			if (i+k)%2==0:d.lantern(q+n*2.554+Y*2.524,.519,k>0,.516,1)
		b.band(post_line+Y*3.318,sep+.214,.385,TEAL,axis,false)
	b.body(c-n*1.398+Y*1.623,Vector3(.193,3.249,sep))
	b.gable(c+Y*(levels*3.595),sep+.57,4.429,1.116,Z,.239)

func _grove(p:Vector3,h:float,kind:int)->void:
	_tree(p,h,kind)
	b.body(p+Y*.275,Vector3(1.354,.538,1.354))
	b.post(p+Y*.232,.876,.434,P.MASON,BRICK,1)
	b.post(p+Y*.444,.918,.121,P.SLATE,ROUGH,1)
	b.post(p+Y*.514,.777,.044,P.CEDAR,DARK,1)
	for j:int in 5:
		var a:=j*TAU/5.
		d.leaves(p+Vector3(.567*cos(a),.591,.567*sin(a)),.338,4,1)

func _lion(p:Vector3,k:float)->void:
	b.solid(p+Y*.34,Vector3(1.178,.681,1.222),P.SLATE,BRICK)
	b.box(p+Y*.635,Vector3(1.306,.17,1.308),P.SLATE,ROUGH)
	b.box(p+Y*.128,Vector3(1.324,.162,1.316),P.SLATE,SLATE,1)
	b.box(p+Y*.232,Vector3(1.229,.073,1.271),P.SLATE,ROUGH,1)
	b.box(p+Y*.505,Vector3(1.241,.063,1.275),P.SLATE,ROUGH,1)
	b.rosette(p+Y*.389+Z*.623,.131)
	b.carving.lion(p+Y*.728,k)
	b.contact(p,2.221,2.291,.71)

func _yuwang()->void:
	_paving(Vector3(455.,7.,469.),Vector3(501.,7.,530.))
	var p:=Vector3(477.,7.,530.)
	var gap:=4.85
	f.gate(p,X,2.55,2.223,7.478,"湖广会馆")
	b.wall(Vector3(455.,7.,530.),p-X*gap,6.092,1,4.393,YELLOW)
	b.wall(p+X*gap,Vector3(501.,7.,530.),6.238,2,4.353,YELLOW)
	b.wall(Vector3(455.,7.,469.),Vector3(455.,7.,505.83),6.36,2,5.368,OCHRE)
	b.wall(Vector3(455.,7.,514.17),Vector3(455.,7.,530.),6.134,1,3.118)
	b.wall(Vector3(455.,7.,469.),Vector3(501.,7.,469.),7.19,1,5.416,OCHRE)
	b.wall(Vector3(501.,7.,469.),Vector3(501.,7.,499.),7.511,2,4.347,YELLOW)
	b.wall(Vector3(501.,7.,499.),Vector3(501.,7.,530.),6.218,1,6.912,OCHRE)
	f.gate(Vector3(455.,7.,510.),Z,1.87,2.06,6.101,"禹王宫",OCHRE)
	b.gable(Vector3(455.,13.166,510.),9.271,3.642,1.042,Z)
	f.tiled_roof(p+Y*7.554,14.563,5.956,2.135,.827,Frame.TILE)
	b.box(p+Y*7.379,Vector3(11.581,.237,3.351),P.CEDAR,DARK)
	d.plaque("西行至齐安公所",Vector3(455.365,12.025,510.),3.584,.778,TEAL,DAWN,true,57.,PI*.5)
	for k:float in [-1.,1.]:
		f.round_window(p+X*k*11.124+Y*3.81+Z*.275,1.02)
		d.banner(p+X*k*3.709+Y*2.566+Z*.948,"同舟千里客" if k>0. else "共饮一江水",RED,3.038,.611,0.,false)
		_lion(p+X*k*4.167+Z*2.568,k)
		d.fernpot(p+X*6.747*k+Z*.654,.424,true)
		b.band(p+X*7.853*k+Z*.345+Y*1.153,4.237,.121,Frame.FIR,X,false)
		b.gable(p+X*7.834*k-Z*2.792+Y*5.154,5.866,4.753,1.528,X)
		b.box(p+X*7.831*k-Z*1.92+Y*2.505,Vector3(5.318,5.01,3.536),P.CEDAR,DARK)
		b.body(p+X*7.831*k-Z*1.92+Y*2.504,Vector3(5.318,5.01,3.536))
		b.panels(p+X*7.831*k-Z*3.763,5.214,4.228,-X,.625)
		d.lantern(p+X*4.851*k-Z*1.916+Y*4.012,.704,true,.867,1,true)
		f.waterpot(Vector3(477.+k*8.12,7.,519.42),.831)
		_grove(Vector3(477.+k*12.465,7.,514.548),8.936,4 if k<0. else 5)
		_grove(Vector3(477.+k*15.989,7.,503.749),9.163,1)
		f.waterpot(Vector3(477.+k*6.511,7.,501.142),.706)
		var q:=Vector3(477.+k*3.916,7.014,506.192)
		b.box(q+Z*11.499,Vector3(.209,.021,22.998),P.SLATE,BRICK,1)
		b.box(q+Z*11.499-X*.184*k,Vector3(.086,.022,22.998),P.SLATE,ROUGH,1)
	_colonnade(457.041,7.,474.417,499.247,1.)
	_colonnade(498.976,7.,477.785,496.738,-1.)
	_colonnade(498.976,7.,502.051,527.958,-1.)
	_colonnade(457.041,7.,517.391,527.958,1.)
	_marker(Vector3(483.583,7.,521.906),"黄墙黛瓦","禹王宫的墙顶有起伏如水的曲线，也有层层抬高的五花山墙。隔着街巷看，两边的封火墙轮廓各不相同。")
	_marker(Vector3(471.274,7.,503.124),"山地会馆","三座院落依山抬高。登阶入禹王宫，沿左侧小巷还可到齐安公所看戏，再往西上行就到广东公所。")
	b.point(Vector3(477.,11.881,514.643),WARM,4.76,16.163)
	_palace()

func _palace()->void:
	b.floor_panel(Vector3(462.,9.05,471.),Vector3(492.,9.05,499.),ROUGH)
	b.steps(Vector3(477.,7.,505.),Vector3(477.,9.05,499.),8.55)
	var c:=Vector3(477.,9.05,485.615)
	var h:=7.376
	var roofline:=c+Y*h
	b.wall(c+Vector3(-13.,0.,-10.842),c+Vector3(13.,0.,-10.842),h,0,0.,OCHRE)
	f.tiled_roof(roofline,32.303,25.286,4.479,1.029,Frame.TILE)
	b.box(roofline-Y*.242,Vector3(27.302,.523,21.839),P.CEDAR,DARK)
	for k:float in [-1.,1.]:
		b.wall(c+Vector3(k*13.,0.,-10.842),c+Vector3(k*13.,0.,5.512),h,4,3.538,OCHRE)
		var rail_start:=Vector3(477.+k*4.208,9.05,498.868)
		var rail_tip:=Vector3(477.+k*14.886,9.05,498.868)
		d.rail(rail_start,rail_tip,2.003,true,false,true)
		d.rail(rail_tip,rail_tip-Z*27.577,2.783,true,false,true)
		b.panels(c+X*k*8.242+Z*5.188,9.553,6.754,X,.622)
		b.body(c+X*k*8.242+Z*5.188+Y*3.312,Vector3(9.534,6.624,.171))
		b.band(c+X*k*8.229+Z*5.261+Y*6.548,9.528,.782,RED)
		d.lantern(c+X*k*5.703+Z*8.636+Y*4.855,1.003,false,1.665)
		d.banner(c+X*k*3.55+Z*10.444+Y*3.139,"万顷江流通禹迹" if k>0. else "千家灯火照巴山",INK,4.763,.636,0.,false)
		var offering:=c+X*9.471*k+Z*8.018
		f.vase(offering,1.597,1.979,Color("247376"))
		b.body(offering+Y*.867,Vector3(1.353,1.738,1.353))
		d.leaves(offering+Y*2.042,.926,14)
		_grove(Vector3(477.+k*14.,9.05,473.324),7.211,1)
	for dx:float in [-12.601,-8.374,-3.55,3.55,8.374,12.601]:
		for z:float in [10.134,5.269,-4.01,-9.131]:
			var p:=c+X*dx+Z*z
			d.pillar(p,h-.218,RED,true,true)
			b.post(p+Y*3.711,.277,6.707,P.WOOD,RED)
			if z>9.:f.brackets(p+Y*(h-.168))
		b.beam(roofline+X*dx+Vector3(0.,-.494,-9.486),roofline+X*dx+Vector3(0.,-.494,10.548),.447,.617,P.WOOD,Frame.DARKWOOD)
	b.band(c+Z*10.247+Y*6.584,26.342,.918,TEAL)
	b.band(c+Z*10.251+Y*6.083,26.469,.193,RED,X,false)
	d.plaque("禹王宫",c+Z*10.799+Y*5.795,5.193,2.033,INK,DAWN,true,112.,0.,1.286)
	for j:int in 5:
		f.brackets(roofline+X*(j-2)*5.137+Z*10.226)
	d.rail(Vector3(462.11,9.05,471.241),Vector3(491.889,9.05,471.241),2.572,true,false,true)
	b.point(c+Z*10.812+Y*3.761,WARM,6.087,11.667)
	_altar(c-Z*7.189)
	_marker(c+X*3.539-Z*.892,"泽润巴渝","禹王宫供奉治水的大禹。抬头看大殿的粗柱与额枋，它们托起宽阔的灰瓦屋顶。")

func _altar(p:Vector3)->void:
	b.solid(p+Y*3.392,Vector3(15.181,6.783,.364),P.CEDAR,DARK)
	b.band(p+Y*6.167+Z*.227,15.293,.864,RED)
	b.band(p+Y*.798+Z*.227,15.293,.748,RED)
	b.rosette(p+Y*3.718+Z*.243,2.104,Z,12)
	d.plaque("禹",p+Y*3.694+Z*.49,1.577,1.834,INK,DAWN,true,48.,0.,1.127)
	for k:float in [-1.,1.]:
		d.banner(p+X*3.423*k+Z*.261+Y*3.771,"水土既平" if k>0. else "万邦咸宁",RED,3.835,.791,0.,false)
		d.lantern(p+X*4.877*k+Z*1.877+Y*4.524,1.059,true,2.318,1)
		f.vase(p+X*2.253*k+Z*1.478+Y*1.28,.717,1.048,Color("8fc7b6"))
		var lower:=p+X*(5.317*k)+Z*.33
		for j:int in 9:
			b.box(lower+X*k*(j*.223)+Y*3.55,Vector3(.091,4.537,.105),P.METAL,Frame.GILT,1)
	b.solid(p+Y*.582+Z*1.524,Vector3(6.146,1.168,1.112),P.CEDAR,Frame.FIR)
	b.box(p+Y*1.202+Z*1.524,Vector3(6.374,.156,1.278),P.WOOD,RED)
	b.band(p+Y*.786+Z*2.121,6.238,.621,TEAL)
	var burner:=p+Z*4.21
	b.post(burner+Y*.121,1.087,.242,P.SLATE,BRICK)
	b.post(burner+Y*.241,1.,.096,P.SLATE,ROUGH)
	for i:int in 3:
		var a:=i*TAU/3.+PI*.5
		var leg:=burner+Vector3(.568*cos(a),.513,.568*sin(a))
		b.post(leg,.103,.458,P.METAL,Folk.BRONZE,1)
	b.orb(burner+Y*.979,Vector3(1.732,.94,1.732),P.METAL,Color("686141"),1)
	b.post(burner+Y*1.349,.823,.114,P.METAL,Frame.GILT,1)
	b.post(burner+Y*1.416,.655,.076,P.CLOTH,BRICK,1)
	b.body(burner+Y*.712,Vector3(1.661,1.438,1.661))
	for j:int in 13:
		var a:=j*TAU/13.
		var q:=burner+Vector3(cos(a)*.417,1.444,sin(a)*.417)
		var glow:=q+Vector3(cos(a)*.107,.382+.124*cos(a*6.),sin(a)*.107)
		b.beam(q,glow,.014,.014,P.WOOD,RED,2)
		b.orb(glow,Vector3.ONE*.026,P.LED,Folk.POPPY,2)
		if j%4==0:b.glow(glow+Y*.524,1.238,1.427,IVORY,.181,1,2)
	b.point(p+Z*3.381+Y*4.091,WARM,6.952,9.494)


func _qian()->void:
	var low:=Vector3(422.,9.35,469.)
	var high:=Vector3(446.,9.35,524.)
	b.floor_panel(low,high,Color("9c907e"))
	b.wall(low,Vector3(446.,9.35,469.),8.457,3,4.681)
	b.wall(Vector3(446.,9.35,469.),Vector3(446.,9.35,505.81),7.147,3,3.978,YELLOW)
	b.wall(Vector3(446.,9.35,514.19),high,5.864,1,3.173)
	b.wall(Vector3(422.,9.35,524.),high,6.253,3,4.017,OCHRE)
	b.wall(Vector3(422.,9.35,512.),Vector3(422.,9.35,524.),6.511,1,2.811)
	var door:=Vector3(446.,9.35,510.)
	f.gate(door,-Z,1.89,2.168,6.483,"齐安公所")
	b.gable(door+Y*6.601,10.531,4.37,1.416,Z,.59)
	b.steps(Vector3(449.084,7.,510.),door,3.773)
	for k:float in [-1.,1.]:
		d.banner(door+X*.952+Z*k*3.051+Y*2.482,"楚水连巴水" if k<0. else "乡音入戏声",TEAL,2.898,.486,PI*.5,false)
		f.round_window(Vector3(434.+k*6.494,12.674,524.251),1.067)
	_qian_stage()
	_colonnade(443.851,9.35,486.614,504.391,-1.,2)
	_colonnade(424.139,9.35,486.614,497.672,1.,2)
	for k:float in [-1.,1.]:
		var start:=Vector3(434.5+k*8.04,16.118,488.247)
		d.garland(start,start+Z*12.004,7,.496,.483,true)
		f.waterpot(Vector3(434.5+6.88*k,9.35,503.563),.595)
	for j:int in 3:
		for k:float in [-1.,1.]:
			var p:=Vector3(434.5+k*4.442,9.35,492.201+j*3.378)
			f.table(p)
			seats.append(p+Z*.881)
	var center:=Vector3(434.5,9.35,491.812)
	f.table(center)
	seats.append(center+Z*.881)
	_marker(Vector3(437.651,9.35,502.731),"盐船靠岸","本出灯影戏为游戏原创。帆船收桨，挑夫抬脚越过石坎。靠近茶桌长凳，坐下细看扁担两端如何随步子晃动。")
	_marker(Vector3(441.933,9.35,513.271),"东向的门楼","齐安公所的门朝向东方。旧时商旅从江岸拾级而上，在这里和同乡说家乡话、看家乡戏。")
	_grove(Vector3(427.288,9.35,510.162),8.711,5)
	_grove(Vector3(440.672,9.35,518.191),6.623,4)
	_grove(Vector3(425.333,9.35,519.141),6.225,1)
	# A small south-facing reception hall opens out into the rear light well.
	var rear:=Vector3(433.766,9.35,520.912)
	b.gable(rear+Y*4.444,15.15,6.832,1.861,X)
	for i:int in 5:
		d.pillar(rear+X*(i-2)*3.225-Z*2.438,4.392,Frame.DARKWOOD)
		if i>0:
			b.panels(rear+X*(i-2.5)*3.225+Z*2.348,3.196,3.737,-X,.355)
			d.lantern(rear+X*(i-2.5)*3.225-Z*2.465+Y*3.091,.613,false,.893,1)
	b.band(rear+Y*4.057-Z*2.481,13.374,.554,RED,-X)
	d.plaque("乡音",rear+Y*3.939-Z*2.768,2.388,.943,INK,DAWN,true,38.,PI)
	b.point(Vector3(434.5,13.211,497.364),WARM,5.863,12.811)

func _qian_stage()->void:
	var p:=Vector3(STAGE.x,10.72,485.)
	var h:=7.322
	b.floor_panel(Vector3(422.51,10.72,469.5),Vector3(445.542,10.72,485.),Frame.ESTONE)
	b.box(p-Z*5.303+Y*.012,Vector3(22.871,.047,10.633),P.CEDAR,Frame.FIR)
	b.body(p-Z*8.818+Y*2.843,Vector3(22.261,5.718,12.928))
	b.box(p-Z*2.552+Y*h*.499,Vector3(20.394,h,.388),P.CEDAR,DARK)
	b.box(p-Z*7.179+Y*(h-.167),Vector3(21.181,.294,13.781),P.CEDAR,TEAL)
	f.tiled_roof(p+Y*h-Z*6.325,23.9,16.292,3.013,1.349,Frame.TILE)
	b.band(p+Y*6.822-Z*.394,21.113,.656,TEAL)
	b.band(p+Y*6.209-Z*.408,21.037,.471,RED)
	b.band(p-Y*.638+Z*.051,22.117,.746,RED)
	b.box(p+Z*.067-Y*.133,Vector3(22.519,.188,.217),P.WOOD,DARK)
	# A warm woven screen is fitted behind the raised proscenium, not on the wall.
	b.box(STAGE-Z*.187,Vector3(10.518,4.881,.291),P.WOOD,DARK)
	b.body(STAGE-Z*.01,Vector3(10.743,5.344,.351))
	for k:float in [-1.,1.]:
		b.box(STAGE+Y*2.316*k+Z*.126,Vector3(10.244,.136,.261),P.CARVE,RED)
		b.box(STAGE+X*5.052*k+Z*.126,Vector3(.135,4.671,.261),P.WOOD,Frame.FIR)
		var side:=p+X*k*8.188
		b.panels(side-Z*2.239,4.031,5.727,X,.26)
		f.round_window(side+Y*3.179-Z*1.913,.936)
		for dx:float in [6.592,9.659]:
			var foot:=p+X*dx*k-Z*1.123
			d.pillar(foot,h-.241,RED,true,true)
			f.brackets(foot+Y*(h-.273))
		d.banner(p+X*6.591*k-Z*.859+Y*2.847,"满眼灯花明水巷" if k>0. else "一肩烟雨入山城",INK,4.497,.651,0.,false)
		d.lantern(p+X*k*8.276-Z*.319+Y*4.927,.862,false,.81,0,true)
		d.lantern(p+X*k*4.693+Z*.419+Y*5.432,.546,true,.873,1,true)
		d.fernpot(p+X*5.731*k-Z*1.187,.438,true)
		b.point(p+X*5.551*k+Y*3.642+Z*.892,WARM,4.12,8.21)
		b.rosette(p+X*2.448*k+Y*6.427-Z*.251,.333)
	d.plaque("齐安戏楼",p+Y*6.429-Z*.118,4.186,1.344,INK,DAWN,true,91.,0.,1.077)
	f.curtain(STAGE+Vector3(0.,.22,.324),9.857,5.732)
	f.drum(p-X*8.224-Z*1.239,.618)
	b.steps(Vector3(442.356,9.35,488.502),Vector3(442.356,10.72,485.),2.027,false)
	b.point(p+Y*2.365+Z*1.309,WARM,4.665,9.711)
	# A hand-painted title and vermilion seal occupy the upper left of the paper.
	b.print_sign("盐\n船\n靠\n岸",STAGE+Vector3(-4.412,1.303,.245),.294,Color("61211f"),0.,37.,true,.447)
	b.box(STAGE+Vector3(-4.401,.536,.241),Vector3(.241,.229,.024),P.CLOTH,Color("a22316"),2)
	b.print_sign("渝",STAGE+Vector3(-4.401,.537,.261),.178,DAWN,0.,32.,true,.736)


func _guangdong()->void:
	var p:=Vector3(407.5,11.4,512.)
	b.floor_panel(Vector3(394.,11.4,469.),Vector3(422.,11.4,512.),Color("988b75"))
	b.wall(Vector3(394.,11.4,469.),Vector3(394.,11.4,512.),7.837,5,3.099,OCHRE)
	b.wall(Vector3(394.,11.4,469.),Vector3(422.,11.4,469.),9.968,0)
	b.wall(Vector3(422.,11.4,469.),Vector3(422.,11.4,496.871),8.194,5,2.261)
	b.wall(Vector3(422.,11.4,505.129),Vector3(422.,11.4,512.),7.629,0)
	b.wall(Vector3(394.,11.4,512.),p-X*4.494,7.891,5,1.217)
	b.wall(p+X*4.494,Vector3(422.,11.4,512.),7.891,5,1.217)
	f.gate(p,X,2.194,2.361,7.821,"广东公所",OCHRE)
	b.steps(Vector3(407.5,7.,523.),p,5.682)
	b.gable(p+Y*7.876,12.557,4.719,1.537,X)
	f.gate(Vector3(422.,11.4,501.),-Z,1.829,2.186,6.738,"广东公所")
	b.gable(Vector3(422.,18.188,501.),9.361,3.462,1.068,Z)
	b.steps(Vector3(426.5,9.35,501.),Vector3(422.,11.4,501.),3.536)
	for k:float in [-1.,1.]:
		var a:=p+X*3.764*k
		var end:=a+X*1.825*k+Z*2.168
		var rot:=Basis((end-a).normalized(),Y,(end-a).normalized().cross(Y))
		b.solid((a+end)*.5+Y*1.973,Vector3(a.distance_to(end),3.913,.458),P.SLATE,BRICK,rot)
		b.beam(a+Y*3.957,end+Y*3.957,.573,.238,P.CARVE,DARK)
		f.round_window(p+X*8.764*k+Z*.269+Y*3.928,1.287)
		f.waterpot(p+X*7.452*k-Z*5.117,.786)
		_grove(p+X*9.184*k-Z*15.558,8.465,4 if k<0. else 1)
		d.garland(p+X*9.81*k+Y*5.898-Z*2.102,p+X*9.81*k+Y*6.497-Z*25.927,10,1.79,.559)
		d.fernpot(p+X*4.416*k-Z*2.754,.48,true)
		b.box(p+X*4.113*k-Z*7.762+Y*.018,Vector3(.184,.026,15.427),P.SLATE,BRICK,1)
	_colonnade(396.052,11.4,487.961,509.558,1.)
	_marker(Vector3(411.242,11.4,490.729),"八角藻井","从戏台边的石阶走上去，抬头看八个转角之间的莲花。旧时商帮在会馆听戏、聚会，也在这里安放乡愁。")
	_guangdong_stage()
	b.point(Vector3(407.5,15.136,498.181),WARM,5.191,12.581)

func _guangdong_stage()->void:
	var p:=Vector3(408.,12.743,486.)
	var h:=7.931
	b.floor_panel(Vector3(394.55,12.743,469.6),Vector3(421.45,12.743,486.),BRICK)
	b.box(p-Z*7.577+Y*.014,Vector3(26.563,.026,15.178),P.CEDAR,Frame.FIR)
	b.steps(p+Vector3(8.683,-1.343,3.134),p+X*8.683,2.996,false)
	b.band(p-Y*.694+Z*.082,26.561,.874,TEAL)
	b.box(p+Z*.056-Y*.127,Vector3(26.926,.189,.182),P.CARVE,Frame.FIR)
	b.body(p-Z*12.296+Y*3.484,Vector3(25.193,6.97,8.221))
	var c:=p-Z*8.14
	b.box(c+Y*3.577,Vector3(25.349,7.194,.313),P.CEDAR,DARK)
	b.band(c+Y*6.682+Z*.239,25.891,.884,RED)
	b.band(c+Y*.469+Z*.247,25.894,.681,RED)
	b.rosette(c+Y*3.622+Z*.231,2.791,Z,16)
	b.rosette(c+Y*3.622+Z*.411,1.221,Z,9)
	b.rosette(c+Y*3.622+Z*.593,.628,Z,8)
	d.plaque("粤音",c+Y*3.621+Z*.838,1.365,.824,RED,DAWN,true,63.,0.,1.16)
	b.box(p-Z*7.981+Y*(h-.039),Vector3(24.711,.188,15.295),P.CEDAR,DARK)
	f.tiled_roof(p-Z*7.846+Y*h,26.784,18.043,3.151,.876,Frame.TILE)
	f.caisson(p-Z*4.132+Y*(h-.186),3.682)
	for k:float in [-1.,1.]:
		for dx:float in [6.747,10.897]:
			# Tall dressed plinths under the theatre columns.
			var foot:=p+X*dx*k-Z*.929
			d.pillar(foot,h-.174,RED,true,true)
			b.post(foot+Y*.386,.329,.248,P.SLATE,ROUGH,1)
			b.post(foot+Y*.484,.287,.117,P.METAL,GOLD,1)
			b.rosette(foot+Y*.319+Z*.316,.137)
			f.brackets(foot+Y*(h-.115))
			d.pillar(foot-Z*6.362,h-.166,Frame.FIR,true,true)
		d.banner(p+X*k*6.747+Y*3.524-Z*.628,"一曲慢板连乡梦" if k>0. else "两岸嘉陵起晚风",TEAL,5.203,.653,0.,false)
		f.drum(c+X*k*5.146+Z*3.737,.921)
		d.lantern(p+X*k*4.927+Y*5.679-Z*1.121,1.056,false,1.244,1,true)
		d.lantern(p+X*k*8.693+Y*5.482-Z*2.977,.934,true,1.475,1,true)
		b.panels(c+X*k*8.438+Z*.247,7.483,6.189,X,.445)
		d.banner(c+X*k*4.074+Z*.292+Y*3.548,"风调" if k>0. else "雨顺",RED,3.7,.958,0.,false)
		f.waterpot(p+X*k*10.874-Z*4.633,.639,false)
		d.rail(p+X*k*12.148-Z*.141,p+X*k*12.148-Z*8.029,2.57,true,false)
	b.band(p+Y*7.336-Z*.984,23.961,.872,TEAL)
	b.band(p+Y*6.686-Z*.964,23.796,.382,RED)
	d.plaque("岭南雅韵",p+Y*6.585-Z*.584,4.506,1.397,INK,DAWN,true,87.,0.,1.094)
	b.point(p+Y*4.288-Z*3.282,WARM,7.146,10.864)

func _alley()->void:
	_paving(Vector3(446.,7.,469.),Vector3(455.,7.,531.723),Color("827c71"))
	b.wall(Vector3(446.,7.,469.),Vector3(455.,7.,469.),6.628,1,2.143)
	d.plaque("齐安戏楼",Vector3(446.472,11.393,520.467),3.175,.914,RED,DAWN,true,51.,PI*.5)
	d.plaque("广东公所",Vector3(425.974,11.068,524.375),3.291,.976,TEAL,DAWN,true,49.,0.)
	d.banner(Vector3(446.58,10.724,523.568),"古戏台",RED,3.079,.991,0.)
	d.garland(Vector3(446.,14.651,521.851),Vector3(455.,13.117,524.797),8,.529,.515,true)
	d.garland(Vector3(446.,14.521,503.152),Vector3(455.,12.47,505.879),6,.778,.569,false)
	b.point(Vector3(450.47,10.966,514.153),WARM,3.899,9.634)
	_tree(Vector3(451.331,7.,473.191),11.686,5)
	for j:int in 4:
		var x:=447.054 if j%2 else 453.743
		var p:=Vector3(x,7.,481.19+j*5.836)
		_grove(p,6.987-j*.554,1 if j%2 else 4)
		f.waterpot(p+Z*2.576,.658)
		f.round_window(p+Y*3.673+X*(-.763 if j%2 else .991),.89,X if j%2 else -X)
	_marker(Vector3(452.771,7.,529.647),"寻戏上行","从两排灯笼下穿过，左手边的石阶通往齐安戏楼。进门后往右走，就能看到戏台前的茶座。")
	for j:int in 4:
		var p:=Vector3(449.992,7.019,529.39-j*4.525)
		b.box(p,Vector3(1.01,.019,.133),P.SLATE,ROUGH,2)
		for k:int in [-1,1]:
			var tip:=p-Z*.572
			b.beam(tip,tip+X*k*.348+Z*.272,.099,.02,P.SLATE,ROUGH,2)

func _street()->void:
	f.street_shop(Vector3(398.791,7.,531.272),8.929,"老街茶果",true)
	f.street_shop(Vector3(417.395,7.,531.315),8.718,"山城酒坊",false)
	f.porter_cart(Vector3(425.839,7.,530.021))
	f.porter_cart(Vector3(490.381,7.,533.611))
	_grove(Vector3(434.734,7.,530.246),8.901,5)
	_grove(Vector3(460.041,7.,532.539),9.466,4)
	_grove(Vector3(498.74,7.,532.991),8.041,1)
	_grove(Vector3(441.863,7.,527.479),7.542,4)
	f.waterpot(Vector3(403.249,7.,526.044),.623)
	f.waterpot(Vector3(412.379,7.,526.846),.781)
	d.garland(Vector3(402.863,11.13,532.339),Vector3(413.816,11.18,532.451),8,.612,.47,true)
	d.garland(Vector3(402.962,11.13,527.736),Vector3(413.885,11.178,527.719),7,.573,.576,false)
	d.banner(Vector3(403.067,9.534,530.791),"盖碗茶",RED,1.846,.664,PI*.5)
	_marker(Vector3(411.841,7.,523.978),"广东公所","顺着石阶往上，门楼两侧的石墙向外斜展，俯看像个八字。穿过门洞，还能登上庭院尽头的老戏台。")
	var tea:=Vector3(431.291,7.,534.055)
	f.table(tea)
	f.table(tea+X*5.787)
	d.plaque("东水门正街",Vector3(496.775,9.713,530.349),2.174,.794,TEAL,IVORY,false,39.,0.)
