extends RefCounted
## Open shop bays on the lower arcades and the fourth-floor food street.
## The upper rooms have deep jambs and folding leaf shutters.
const Work=preload("res://scripts/hongya_batch.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const P=Work.Paint
const S=Work.Shape
const WAX=Color("dfad68")
const PORCELAIN=Color("ebdec7")
const POT=Color("323935")
const SILVER=Color("a9aaa3")
const PEPPER=Color("bd2916")
const BEEF=Color("992c1c")
const LACQUER=Color("95291a")
const TEAL=Color("245149")
const JADE=Color("4f9146")
const CREAM=Color("f2ddb7")
const CRACKLE=Color("7e4a25")
const INK=Color("282727")
const GOLD=Color("f2bb67")
const COPPER=Color("bf7141")
const CUISINE:=[
	["九宫格老火锅","牛油","看看红油锅底","牛油汤在九宫格里翻滚，花椒和干辣椒浮到锅边。","锅边的小碟里备着蒜泥、香油和一撮葱花。"],
	["山城盖碗茶","茶","揭开盖碗","茶盖轻碰碗沿，嫩绿的茶叶在水里舒展开来。","盖子往旁边一拨，茶香从细缝里钻出来。"],
	["老街糯米烧麦","现蒸","揭开竹蒸笼","蒸汽扑面而来，烧麦露出油亮的糯米馅儿。","竹笼的清香混着糯米和香菇的味道。"],
	["梯坎小面","小面","拌一碗小面","筷子翻了两圈，红油、芽菜和蒜水就裹满了面条。","花生碎撒在面上，碗底还藏着几叶脆生生的青菜。"],
	["江边串串香","串串","看看串串","竹签上穿着藕片、牛肉和莴笋，锅里的汤正咕嘟作响。","柜台边放着一个竹筒，吃完的签子都插在里面。"],
	["纸盐河灯坊","花灯","端详花灯","竹篾弯成了灯骨，金线沿着红绢的折痕绕了一圈。","灯下的流苏轻轻晃动，红纸上浮出细细的竹影。"],
	["巴渝陶坊","土陶","轻敲陶罐","陶罐发出一声脆响，釉面映着窗外的灯火。","粗糙的陶底还留着一圈圈拉坯的纹路。"],
	["铜锅麦芽糖","叮叮糖","听敲糖声","小锤敲在铁片上，叮叮两声，糖块应声裂开。","浅金色的糖块上粘着几粒芝麻，麦芽香扑鼻而来。"],
	["山胡椒香料铺","花椒","闻闻青花椒","指尖轻轻一捻，青花椒清冽的香气里带着一丝麻意。","竹匾里分开晾着花椒、干辣椒和八角。"],
	["石磨老豆花","豆花","看看石磨豆花","白嫩的豆花刚刚点好，旁边配着一碗香辣蘸水。","木勺轻轻一划，豆花颤了颤，露出清亮的浆水。"]
]
const RECIPES:=[
	"红汤　鸳鸯锅　毛肚","沱茶　毛尖　茉莉","烧麦　花卷　米糕","豌杂　肥肠　牛肉","鲜藕　郡花　莴笋",
	"纱灯　竹编　剪纸","茶盏　水罐　瓦钵","麦芽　芝麻　花生","二荆条　花椒　八角","咸豆花　红糖豆花"
]
const SHOPS:=[
	"码头豆干","茶汤巷","麻花铺","江畔酒家","红油抄手","巴渝布庄","山水茶舍","白糕坊","江风书局","老街盐铺",
	"合川桃片","小巷邮亭","火锅底料","花椒面馆","旧城照相","重庆小面","皮影铺","黄桷树下","山城烤鱼","红糖糍粑",
	"冰粉凉虾","铜锣烧坊","手工糍粑","江上清茶","酉水酱园","灯影纸坊","油茶铺","山城剪纸","竹编小铺","陈皮老茶",
	"米凉粉","石板路面馆","老街锅盔","川剧脸谱","山城酸辣粉","香油铺","渝州茶行","嘉陵小酒馆","灯花铺","老城汤圆"
]
const COLORS:=[Color("76291e"),Color("1c433f"),Color("472a20"),Color("832319"),Color("31282a"),Color("913220"),Color("105854"),Color("71432a")]
const WINDOWS:=[Color("ffb752"),Color("f6cd86"),Color("ffc474"),Color("ed964d"),Color("ffe5a7"),Color("ffb868"),Color("f8d185"),Color("b0d4cb")]
var b:Work
var d:Detail
var actions:Array=[]
var people:Array[Vector3]=[]

func _init(batch:Work,detail:Detail)->void:
	b=batch
	d=detail

func _window(p:Vector3,width:float,height:float,coat:Color,tone:Color,shade:float=1.,rot:Basis=Basis.IDENTITY)->void:
	b.box(p,Vector3(width,height,.16),P.GLASS,tone,0,rot,shade)
	for k:float in [-1.,1.]:
		b.box(p+rot*Vector3(width*.5*k,0,-.08),Vector3(.104,height+.16,.158),P.WOOD,coat,1,rot)
		b.box(p+rot*Vector3(0,height*.5*k,-.08),Vector3(width+.28,.121,.172),P.WOOD,coat,0,rot)
	b.box(p+rot*Vector3(0,0,-.084),Vector3(.083,height,.095),P.WOOD,coat,1,rot)
	b.box(p+rot*Vector3(0,height*.34,-.089),Vector3(width,.062,.088),P.WOOD,coat,1,rot)

func frontage(p:Vector3,width:float,idx:int,story:int,ground:bool,projection:bool,plain:bool=false)->void:
	var tone:Color=WINDOWS[(idx+story*3)%WINDOWS.size()]
	var coat:Color=COLORS[(idx+story*5)%COLORS.size()].lerp(Work.DARK,.57)
	var illumination:=b.rng.randf_range(.38,1.02)
	if (idx+story)%7==1 and not ground:illumination=.069
	var off:=.45 if projection else .0
	var h:=2.26 if not ground else 2.95
	var middle:=1.98 if not ground else 1.59
	if plain:
		b.box(p+Vector3(0,2.15,-.045),Vector3(width,4.3,.113),P.WHITE,Color("c9b58c"))
		_window(p+Vector3(0,2.03,-.111),width*.64,1.85,Work.INK,tone,illumination*.82)
		b.box(p+Vector3(0,.49,-.10),Vector3(width,.95,.21),P.CEDAR,Work.WINE)
		b.led(p+Vector3(0,3.19,-.18),Vector3(width*.76,.059,.13),GOLD,1.35,1)
		return
	if projection:
		b.solid(p+Vector3(0,2.04,-off*.5),Vector3(width-.24,4.08,off+.18),P.CEDAR,coat)
		b.box(p+Vector3(0,.67,-off),Vector3(width-.02,.16,.54),P.WOOD,Work.DARK)
		b.box(p+Vector3(0,3.53,-off),Vector3(width,.18,.61),P.WOOD,Work.DARK)
		b.led(p+Vector3(0,.65,-off-.277),Vector3(width-.04,.062,.07),GOLD,1.68,1)
	var center:=p+Vector3(0,middle,-off-.14)
	_window(center,width-.56,h,coat,tone,illumination)
	if not ground:
		b.box(p+Vector3(0,.415,-off-.116),Vector3(width-.23,.72,.19),P.CEDAR,coat,1)
		b.box(p+Vector3(0,.519,-off-.24),Vector3(width-.58,.29,.061),P.CARVE,Work.WINE,2)
		if idx%5==2 and not projection:
			d.fernpot(p+Vector3(width*.29,0,-.49),.316)
	else:
		for k:float in [-1.,1.]:
			b.box(p+Vector3(k*.082,1.35,-.33),Vector3(.057,.61,.078),P.METAL,GOLD,2)
			b.box(p+Vector3(k*width*.229,1.68,-.268),Vector3(.132,3.02,.092),P.WOOD,coat,1)
			b.box(p+Vector3(k*width*.21,.57,-.307),Vector3(width*.39,.84,.091),P.CARVE,coat,1)
		var nameplate:String=SHOPS[(idx+story*4)%SHOPS.size()]
		d.plaque(nameplate,p+Vector3(0,3.485,-.36),minf(width-.47,4.21),.796,COLORS[idx%8],Detail.LEMON,idx%5!=0,73.)
		if idx%4==0:
			d.banner(p+Vector3(width*.42,2.04,-1.34),nameplate.left(2),COLORS[(idx+1)%8],1.72,.58,PI*.5)
			d.banner(p+Vector3(width*.42+.09,2.04,-1.34),nameplate.left(2),COLORS[(idx+1)%8],1.72,.58,-PI*.5)
			b.box(p+Vector3(width*.42,3.,-.78),Vector3(.111,.106,1.94),P.METAL,Work.IRON,1)

func stall(p:Vector3,width:float,item:int,active:bool=true)->void:
	var info:Array=CUISINE[item]
	var tone:Color=COLORS[item%8]
	var back:=p+Vector3.BACK*4.71
	var outlet:=p+Vector3(-width*.118,0,.34)
	# The side walls leave a full-depth, walk-in bay beside the service counter.
	for k:float in [-1.,1.]:
		var side:=p+Vector3(k*(width*.5-.087),2.09,2.33)
		b.solid(side,Vector3(.174,4.19,4.76),P.WHITE,Color("ba9668"))
		b.box(side-Vector3.UP*1.49,Vector3(.224,1.18,4.66),P.CEDAR,Work.WINE)
		b.box(side+Vector3(0,.01,-2.32),Vector3(.29,4.21,.29),P.WOOD,Work.DARK)
		b.box(side+Vector3(0,1.28,-.244),Vector3(.34,.15,4.67),P.WOOD,Work.INK,1)
		var leaf:=p+Vector3(k*(width*.5-.22),1.57,.54)
		b.box(leaf,Vector3(.15,3.09,1.21),P.CARVE,tone,1,Basis(Vector3.UP,-k*.24))
	var board:=p+Vector3(width*.5-.254,2.018,2.397)
	d.plaque(RECIPES[item],board,2.31,.482,Detail.SEA,CREAM,true,29.,-PI*.5,.436)
	b.box(board+Vector3(-.089,-.584,0.),Vector3(.377,.074,2.373),P.WOOD,Work.WINE,2)
	for j:int in 4:
		var can:=board+Vector3(-.151,-.402,(j-1.5)*.472)
		b.put(S.VAT,can,Vector3(.22,.264,.22),P.ENAMEL,TEAL if j%2 else CRACKLE,Basis.IDENTITY,2)
		b.post(can+Vector3.UP*.143,.089,.031,P.METAL,WAX,3)
	b.box(back+Vector3(0,2.09,0),Vector3(width,4.17,.205),P.WHITE,Color("bd9c70"))
	b.box(back+Vector3(0,.64,-.132),Vector3(width,1.26,.17),P.CEDAR,Work.WINE)
	b.box(back+Vector3(0,1.04,-.47),Vector3(width-.41,.12,.98),P.WOOD,Work.INK)
	b.body(back+Vector3(0,.54,-.43),Vector3(width-.39,1.12,1.08))
	b.box(p+Vector3(0,4.09,2.44),Vector3(width-.071,.13,4.89),P.CEDAR,Work.DARK)
	for j:int in 4:
		b.box(p+Vector3(0,3.83,.58+j*1.17),Vector3(width,.18,.18),P.WOOD,Work.INK,1)
	b.led(back+Vector3(0,2.98,-.36),Vector3(width-.32,.08,.09),Color("ffe4a7"),1.96,1)
	var rack:=back+Vector3(-width*.158,1.1,-.504)
	for j:int in 2:
		var shelf:=rack+Vector3.UP*(.73*j)
		b.box(shelf,Vector3(width*.56,.065,.486),P.WOOD,Work.DARK)
		for k:int in 5:
			var jar:=shelf+Vector3((k-2.)*.401,.228,.006)
			var ceramic:Color=[Work.INK,CRACKLE,TEAL,WAX,INK][(item+j+k)%5]
			b.put(S.VAT,jar,Vector3(.266,.37,.266),P.ENAMEL,ceramic,Basis.IDENTITY,2)
			b.post(jar+Vector3.UP*.186,.115,.045,P.CLOTH,LACQUER if (item+k)%2 else WAX,2)
			b.box(jar+Vector3(0,0,-.132),Vector3(.109,.116,.013),P.CLOTH,PEPPER if k%2 else WAX,2,Basis(Vector3.BACK,.7854))
	d.banner(back+Vector3(width*.293,2.095,-.196),str(info[1]),tone,1.72,.66)
	var canopy:=item%3!=1
	var header:=p+Vector3(0,3.344,-1.564 if canopy else -.397)
	d.plaque(str(info[0]),header,minf(width-.328,4.48),.872,tone,Detail.LEMON,true,97.)
	for side:float in [-1.,1.]:
		var hook:=header+Vector3(side*width*.35,.313,.068)
		if canopy:
			b.beam(hook,hook+Vector3(0,.116,1.566),.098,.101,P.WOOD,Work.DARK,1)
		d.lantern(header+Vector3(side*width*.341,-.832,-.196),.488,item%2==1,.17,0,true)
	d.lantern(p+Vector3(0,2.872,2.91),.647,true,.68,1)
	if item%3!=1:_awning(p+Vector3(0,3.115,-.24),width-.48,tone)
	var counter_w:=width*.553
	b.contact(outlet,counter_w*1.77,2.72,.66)
	b.solid(outlet+Vector3(0,.491,0),Vector3(counter_w,.98,.96),P.CEDAR,tone)
	b.box(outlet+Vector3(0,.97,0),Vector3(counter_w+.16,.107,1.081),P.WOOD,Work.WINE)
	b.box(outlet+Vector3(0,.576,-.492),Vector3(counter_w-.183,.485,.052),P.CARVE,Work.DARK,1)
	b.led(outlet+Vector3(0,.904,-.528),Vector3(counter_w+.114,.048,.061),GOLD,1.64,1)
	d.plaque(str(info[1]),outlet+Vector3(0,.554,-.538),minf(1.32,counter_w*.56),.52,TEAL if item%2 else LACQUER,CREAM,true,32.)
	var prep:=outlet+Vector3.UP*1.022
	match item:
		0:
			_hotpot(prep)
			_sides(prep)
		1:
			for j:int in 3:_tea(prep+Vector3((j-1.)*.441,0,0))
			_kettle(prep+Vector3(-.865,0,.167))
		2:
			for j:int in 3:_steamer(prep+Vector3((j-1.)*.669,0,.047),1+j%2)
		3:
			for j:int in 3:_noodles(prep+Vector3((j-1.)*.543,0,.06))
			_chopsticks(prep+Vector3(.919,0,.15))
		4:
			_hotpot(prep)
			_skewers(prep+Vector3(-.716,0,0))
			_skewers(prep+Vector3(.716,0,0))
		5:
			for j:int in 4:
				d.lantern(p+Vector3((j-1.5)*.51,1.73+.24*(j%2),.43),.465,j%2==0,1.5,1,j%2==1)
		6:
			for j:int in 5:
				var s:=.36+.059*(j%2)
				b.put(S.VAT,prep+Vector3((j-2.)*.43,s*.6,.041),Vector3(s,s*1.2,s),P.ENAMEL,[TEAL,WAX,INK][j%3],Basis.IDENTITY,2)
		7:
			_sweets(prep)
		8:
			for j:int in 3:_spice(prep+Vector3((j-1.)*.639,0,.025),j)
			_peppers(p+Vector3(-width*.43,2.97,.31))
		9:
			_steamer(prep+Vector3(-.374,0,.071),1)
			_noodles(prep+Vector3(.352,0,-.031),true)
			_chopsticks(prep+Vector3(.841,0,.089))
	people.append(p+Vector3(-.37,.022,1.582))
	if item in [0,1,3,4,9]:
		table(p+Vector3(-width*.21,0.,2.733),item%2==0)
	if active:
		actions.append({"pos":outlet+Vector3(0,0,-1.039),"hint":info[2],"lines":[info[3],info[4]],"step":0})
	if item in [0,2,3,5,8]:
		b.point(p+Vector3(0,2.94,1.54),Color("ffc272"),1.38,4.86)

func _awning(p:Vector3,w:float,tone:Color)->void:
	var edge:=p+Vector3(0,-.117,-1.268)
	b.beam(p,edge,w,.063,P.CLOTH,tone,1)
	b.box(edge+Vector3(0,-.106,0),Vector3(w,.232,.066),P.CLOTH,tone,1)
	b.box(edge+Vector3(0,-.183,-.044),Vector3(w,.021,.014),P.METAL,Detail.GILT,2)
	for k:float in [-1.,1.]:
		var off:=Vector3.RIGHT*(w*.48*k)
		b.beam(p+off,edge+off,.047,.079,P.WOOD,Work.DARK,2)
		b.beam(p+off-Vector3.UP*.76,edge+off,.035,.049,P.METAL,Work.IRON,2)

func _bowl(p:Vector3,diameter:float,food:Color,ceramic:Color=PORCELAIN)->void:
	var h:=diameter*.443
	b.put(S.CUP,p+Vector3.UP*h*.5,Vector3(diameter,h,diameter),P.ENAMEL,ceramic,Basis.IDENTITY,2)
	b.post(p+Vector3.UP*h*.738,diameter*.431,h*.088,P.ENAMEL,food,2)
	b.post(p+Vector3.UP*h*.067,diameter*.241,h*.108,P.ENAMEL,TEAL,3)

func _steam(p:Vector3,r:float=1.)->void:
	b.glow(p+Vector3.UP*r*.51,.82*r,1.13*r,Color("fff4db"),.37,1,2)
	b.glow(p+Vector3(.091,.68,0.)*r,.71*r,1.39*r,Color("ffead1"),.22,1,2)

func _chopsticks(p:Vector3)->void:
	b.post(p+Vector3.UP*.093,.074,.184,P.CEDAR,WAX,2)
	for j:int in 8:
		var dx:=b.rng.randf_range(-.077,.077)
		var z:=b.rng.randf_range(-.051,.051)
		b.beam(p+Vector3(0,.051,z),p+Vector3(dx,.331+b.rng.randf()*.037,z),.011,.011,P.WOOD,CRACKLE,3)

func _hotpot(p:Vector3)->void:
	b.post(p+Vector3.UP*.045,.312,.091,P.METAL,POT,2)
	b.post(p+Vector3.UP*.099,.259,.054,P.LED,Color("ff5a17"),2)
	b.post(p+Vector3.UP*.187,.376,.147,P.METAL,COPPER,2)
	b.post(p+Vector3.UP*.263,.354,.019,P.ENAMEL,Color("a5250d"),2)
	for j:float in [-1.,1.]:
		b.box(p+Vector3(.113*j,.281,0),Vector3(.012,.027,.633),P.METAL,SILVER,2)
		b.box(p+Vector3(0,.281,.113*j),Vector3(.633,.027,.012),P.METAL,SILVER,2)
		b.box(p+Vector3(.392*j,.194,0),Vector3(.124,.036,.156),P.METAL,POT,2)
	for j:int in 19:
		var a:=b.rng.randf_range(0.,TAU)
		var r:=b.rng.randf_range(.03,.29)
		b.orb(p+Vector3(cos(a)*r,.277,sin(a)*r),Vector3(.074,.035,.039),P.ENAMEL,[BEEF,JADE,PEPPER,CREAM][j%4],3,Basis(Vector3.UP,a))
	_steam(p+Vector3.UP*.277,1.24)

func _sides(p:Vector3)->void:
	for side:float in [-1.,1.]:
		for j:int in 2:
			_bowl(p+Vector3(.639*side,.0,(j-.5)*.346),.275,BEEF if j==1 else JADE)
	_chopsticks(p+Vector3(.905,0,.206))

func _skewers(p:Vector3)->void:
	b.post(p+Vector3.UP*.074,.128,.146,P.CEDAR,WAX,2)
	for j:int in 8:
		var dir:=Vector3(b.rng.randf_range(-.22,.22),b.rng.randf_range(.467,.668),b.rng.randf_range(-.18,.18))
		b.beam(p,p+dir,.016,.016,P.WOOD,WAX,2)
		for k:int in 3:
			b.orb(p+dir*(.52+.143*k),Vector3(.075,.083,.073),P.ENAMEL,[BEEF,CREAM,COPPER,JADE][j%4],3)

func _tea(p:Vector3)->void:
	b.post(p+Vector3.UP*.018,.132,.027,P.ENAMEL,TEAL,2)
	_bowl(p+Vector3.UP*.024,.198,Color("987131"))
	b.orb(p+Vector3.UP*.124,Vector3(.19,.035,.19),P.ENAMEL,PORCELAIN,2)
	b.post(p+Vector3.UP*.151,.031,.027,P.ENAMEL,TEAL,2)
	_steam(p+Vector3.UP*.137,.45)

func _kettle(p:Vector3)->void:
	b.put(S.VAT,p+Vector3.UP*.182,Vector3(.419,.367,.419),P.METAL,COPPER,Basis.IDENTITY,2)
	b.post(p+Vector3.UP*.379,.114,.029,P.METAL,GOLD,2)
	b.orb(p+Vector3.UP*.404,Vector3.ONE*.062,P.WOOD,Work.DARK,2)
	b.beam(p+Vector3(.155,.196,0),p+Vector3(.33,.372,0),.06,.064,P.METAL,COPPER,2)
	var prev:=p+Vector3(-.192,.247,0)
	for j:int in 8:
		var t:=(j+1.)/8.*PI
		var end:=p+Vector3(-.192*cos(t),.247+.39*sin(t),0.)
		b.beam(prev,end,.028,.028,P.METAL,POT,2)
		prev=end

func _steamer(p:Vector3,n:int)->void:
	for j:int in n:
		var layer:=p+Vector3.UP*j*.148
		b.post(layer+Vector3.UP*.074,.272,.148,P.WOOD,WAX,2)
		b.post(layer+Vector3.UP*.029,.278,.017,P.WOOD,CRACKLE,2)
		b.post(layer+Vector3.UP*.121,.278,.018,P.WOOD,CRACKLE,2)
	var top:=p+Vector3.UP*n*.148
	b.post(top,.247,.009,P.WOOD,CRACKLE,2)
	for j:int in 8:
		var a:=float(j)/7.*TAU
		var center:=top+Vector3(0,.037,0)
		if j<7:center+=Vector3(.166*cos(a),0.,.166*sin(a))
		b.orb(center,Vector3(.127,.107,.124),P.ENAMEL,CREAM,2)
		b.orb(center+Vector3.UP*.052,Vector3(.064,.03,.064),P.ENAMEL,WAX,3)
	_steam(top,.864)

func _noodles(p:Vector3,tofu:bool=false)->void:
	_bowl(p,.35,CREAM if tofu else PEPPER)
	for i:int in 12:
		var q:=p+Vector3(b.rng.randf_range(-.097,.097),.124,b.rng.randf_range(-.091,.091))
		b.orb(q,Vector3(.077,.047,.051),P.ENAMEL,CREAM if tofu else [JADE,CREAM,WAX][i%3],3)
	for j:int in 2:
		b.beam(p+Vector3(-.14,.157,.037*j),p+Vector3(.246,.181,.037*j),.013,.013,P.WOOD,CRACKLE,2)
	_steam(p+Vector3.UP*.143,.834)

func _spice(p:Vector3,kind:int)->void:
	var food:Color=[PEPPER,JADE,CRACKLE][kind]
	_bowl(p,.582,food,WAX)
	for j:int in 26:
		var a:=b.rng.randf()*TAU
		var r:=b.rng.randf_range(.02,.203)
		var q:=p+Vector3(cos(a)*r,.315-r*.44,sin(a)*r)
		b.orb(q,Vector3(.137,.046,.052),P.ENAMEL,food,3,Basis(Vector3.UP,a))

func _peppers(p:Vector3)->void:
	b.beam(p,p-Vector3.UP*1.09,.023,.021,P.WOOD,WAX,2)
	for k:int in 20:
		var a:=k*.846
		var q:=p+Vector3(cos(a)*.079,-.138-k*.044,sin(a)*.079)
		b.orb(q,Vector3(.066,.197,.064),P.ENAMEL,PEPPER,2,Basis(Vector3.BACK,.486*sin(a)))

func _sweets(p:Vector3)->void:
	b.box(p+Vector3.UP*.071,Vector3(1.83,.14,.58),P.WOOD,CRACKLE,2)
	for i:int in 12:
		for j:int in 4:
			b.box(p+Vector3((i-5.5)*.135,.183,(j-1.5)*.121),Vector3(.124,.083,.109),P.ENAMEL,WAX.lerp(CREAM,b.rng.randf()),3)

func table(p:Vector3,fire:bool=false)->void:
	b.contact(p,2.17,2.5,.56)
	b.post(p+Vector3.UP*.716,.514,.08,P.WOOD,Work.WINE,2)
	b.post(p+Vector3.UP*.363,.116,.68,P.WOOD,Work.DARK,2)
	b.post(p+Vector3.UP*.053,.367,.09,P.METAL,POT,2)
	b.body(p+Vector3.UP*.453,Vector3(.946,.898,.946))
	if fire:_hotpot(p+Vector3.UP*.764)
	else:
		_tea(p+Vector3(-.17,.762,0))
		_tea(p+Vector3(.17,.762,0))
	for j:float in [-1.,1.]:
		var q:=p+Vector3(0.,0,.726*j)
		b.box(q+Vector3.UP*.428,Vector3(.412,.074,.386),P.WOOD,Work.WINE,2)
		for u:float in [-1.,1.]:
			b.box(q+Vector3(.161*u,.208,0.),Vector3(.062,.416,.294),P.WOOD,Work.DARK,2)
