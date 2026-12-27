extends RefCounted
## Life in the upper lanes. All dimensions are in metres from the adjacent floor.
const B=preload("res://scripts/quayside_batch.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const P=B.Paint
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const GREEN:=Color("284e42")
const INK:=Color("273739")
const SILVER:=Color("b0afa4")
const OXIDE:=Color("99452b")
const STONE:=Color("837c6d")
const BLUE:=Color("246479")
const TILE:=Color("414849")
const RUST:=Color("803422")
const SUN:=Color("ffc77b")
const OCHRE:=Color("986f37")
const BEIGE:=Color("d3c6ac")
const SHOPS:=[
	"老街牛肉面","山城盖碗茶","刨冰凉虾","胖哥豆花饭","江畔副食店","巷口修鞋","老院火锅",
	"万州烤鱼","手打糍粑","红油抄手","何姐干洗","龙门阵茶铺","老街理发","山城豆浆",
	"渝州旧书","麻辣串串","陈记炒货","九宫格老灶","巷口花店","刘记小面","街坊果蔬","山城冰汤圆",
	"两江面庄","板凳面馆","猫儿面","李家老卤","黄桷小馆","陈记米线","老麻抄手","手工凉糕"
]
const SHOP_TONES:=[Color("165047"),Color("8f3923"),Color("5f402c"),Color("285370"),Color("853133"),Color("3c635c")]
const SHADE:=[Color("57867c"),Color("576c78"),Color("b04e41"),Color("e8ddc2"),Color("455c60")]
var b:B
var d:Detail

func _init(batch:B,decor:Detail):
	b=batch
	d=decor

func opening(p:Vector3,axis:Vector3,w:float,h:float,lit:bool,index:int,lod:int=4)->void:
	var tint:Color
	if lit:
		tint=[Color("ffba72"),Color("e6c596"),Color("c7d4d0"),Color("f8c279"),Color("ffd9a6")][index%5]
	else:
		tint=[Color("34424a"),Color("334344"),Color("414d52"),Color("334a54"),Color("4d5352")][index%5]
	var n:=axis.cross(U)
	b.put(B.PANE,p+n*.017,Vector3(w,h,.062),P.GLASS,tint,Basis(axis,U,n),0 if lod==4 else lod,1.48 if lit else .17)

func ac(p:Vector3,axis:Vector3,index:int)->void:
	var n:=axis.cross(U)
	var c:Color=[Color("d5cebb"),Color("b9b7a8"),Color("e0ded7"),Color("bcbaa7")][index%4]
	b.cuboid(p+n*.222,.941,.513,.438,axis,P.ENAMEL,c,1)
	b.cuboid(p-axis*.147+n*.456,.466,.466,.031,axis,B.FAN,c,2)
	b.cuboid(p+axis*.301+n*.449+U*.072,.111,.054,.032,axis,P.ENAMEL,BLUE if index%2 else OXIDE,2)
	for k:float in [-.319,.319]:
		var a:=p+axis*k-U*.273
		b.beam(a,a+n*.466,.055,.041,P.METAL,INK,2)
		b.beam(a-U*.292,a+n*.373,.035,.029,P.METAL,STONE,2)
	b.beam(p+axis*.491+n*.249,p+axis*.677+U*.223,.058,.053,P.ENAMEL,BEIGE,2)

func grill(p:Vector3,axis:Vector3,w:float,h:float)->void:
	var n:=axis.cross(U)
	for k:float in [-1.,1.]:
		b.cuboid(p+U*(h*.488*k)+n*.154,w+.084,.059,.337,axis,P.METAL,STONE,1)
	var left:=p-axis*w*.5+n*.282
	var right:=p+axis*w*.5+n*.282
	b.beam(left-U*.239,right-U*.239,.029,.039,P.METAL,INK,2)
	b.beam(left+U*.408,right+U*.408,.022,.027,P.METAL,INK,2)
	for j:int in 10:
		var pillar:=left.lerp(right,float(j)/9.)
		b.box(pillar,Vector3(.021,h,.021),P.METAL,STONE,2)

func shade(p:Vector3,axis:Vector3,w:float,depth:float,col:Color,striped:bool=false,apron:bool=true)->void:
	var n:=axis.cross(U)
	var lip:=p+(n-U*.214)*depth
	b.beam(p,lip,w,.061,B.CANOPY,col,4)
	if apron:b.cuboid(lip-U*.083,w,.181,.046,axis,B.CANOPY,col.darkened(.12),1)
	if striped:
		var m:=maxi(2,roundi(w/.463))
		for j:int in m:
			var off:=axis*((j+.529)/m-.5)*w+U*.038
			b.beam(p+off,lip+off,.392*w/m,.016,B.CANOPY,Color("e0d0ab"),1)
			if apron:b.cuboid(lip+off+n*.026-U*.119,.392*w/m,.169,.018,axis,B.CANOPY,Color("ddca9e"),1)
	for side:float in [-1.,1.]:
		var o:=axis*w*.465*side
		b.beam(p+o-U*depth*.627,lip+o-U*.052,.034,.039,P.METAL,B.STEEL,1)
		b.beam(p+o-U*.047,lip+o-U*.047,.053,.043,P.METAL,B.STEEL,2)

func balcony(p:Vector3,axis:Vector3,w:float,index:int,rich:bool,covered:bool)->void:
	var n:=axis.cross(U)
	var lip:=p+n*1.096
	b.cuboid(p+n*.568,w+.155,.181,1.24,axis,P.STONE,Color("918975"),4)
	var c:Color=[GREEN,STONE,INK,OXIDE][index%4]
	if index%5==1 or index%5==2:
		b.cuboid(lip+U*.572,w,.938,.217,axis,B.SCREEN if index%5==1 else P.GLASS,Color("667a79") if index%5==1 else Color("41545b"),4,.09)
		b.cuboid(lip+U*1.083,w+.13,.116,.257,axis,P.METAL,BEIGE,1)
	else:
		b.cuboid(lip+U*.369,w,.582,.243,axis,P.WHITE,B.BUFF.darkened(.158),4)
		b.cuboid(lip+U*.682,w+.115,.087,.268,axis,P.METAL,c,4)
		b.cuboid(lip+U*1.054,w+.072,.073,.077,axis,P.METAL,c,1)
		for i:int in 8:
			b.box(lip+axis*w*(float(i)/7.-.5)+U*.866,Vector3(.034,.41,.034),P.METAL,c,2)
	for k:float in [-1.,1.]:
		var o:=axis*(w*.5-.031)*k
		b.beam(p+o+U*.386,lip+o+U*.386,.112,.677,P.WHITE,B.BUFF.darkened(.273),1)
		b.beam(p+o+U*1.057,lip+o+U*1.057,.059,.065,P.METAL,c,1)
	if covered:
		shade(p+U*2.642,axis,w+.179,1.435,SHADE[index%5],index%3==0)
	if not rich:return
	if index%3:
		var line:=lip+U*2.058+n*.144
		var off:=axis*(w*.5-.28)
		for side:float in [-1.,1.]:
			b.beam(line+off*side-n*1.235,line+off*side+n*.124,.041,.035,P.METAL,STONE,1)
		b.clothes(line-off,line+off,3+index%2,index)
	else:
		b.petals_on_rail(lip-axis*w*.43+n*.19+U*.893,lip+axis*.327+n*.19+U*.893,d,index)
		b.trail(lip+axis*w*.27+n*.148+U*1.007,1.57,d)

func street(base:Vector3,w:float,index:int,rich:bool)->void:
	var tone:Color=SHOP_TONES[index%SHOP_TONES.size()]
	var accent:Color=SHADE[index%SHADE.size()]
	var stalls:=4 if w<14.1 else 5
	var span:=(w-.46)/stalls
	var text:String=SHOPS[index%SHOPS.size()]
	b.cuboid(base+U*1.796-Z*.052,w,3.587,.272,-X,P.MASON,Color("8f8272"),4)
	for j:int in stalls:
		var a:=base+X*((j+.5)-stalls*.5)*span-Z*.195
		if j==stalls-1 or (j==0 and index%3==0):
			b.cuboid(a+U*1.493-Z*.046,span-.161,2.92,.126,-X,B.SHUTTER,Color("75817b") if j==0 else Color("898777"),1)
			b.cuboid(a+U*.06-Z*.126,span-.142,.11,.064,-X,P.METAL,INK,2)
		else:
			opening(a+U*1.449,-X,span-.17,2.831,true,index+j,4)
			b.cuboid(a+U*.298-Z*.192,span-.169,.561,.156,-X,P.WOOD,tone,1)
			b.cuboid(a+U*2.811-Z*.239,span-.156,.119,.229,-X,P.WOOD,B.FRAME,1)
			b.cuboid(a+U*2.742-Z*.351,span-.445,.047,.058,-X,P.LED,SUN,1,1.36)
			if j==1:
				for s:float in [-1.,1.]:
					b.cuboid(a+X*s*.131+U*1.264-Z*.177,.04,.529,.046,-X,P.METAL,B.BRASS,2)
		b.cuboid(a+X*span*.5+U*1.55, .183,3.1,.327,-X,P.WOOD,B.FRAME,1)
	b.cuboid(base+U*3.569-Z*.193,w-.09,.999,.316,-X,P.WOOD,tone,0)
	var label:=base+U*3.601-Z*.407
	if rich or index%4==0:
		d.plaque(text,label,minf(w-.716,text.length()*.96+1.347),1.031,tone,Detail.IVORY,true,113.)
	else:
		b.print_sign(text,label-Z*.013,.744,Detail.IVORY,PI,114.,index%2==0,.79)
		b.cuboid(label+U*.462,w-.31,.057,.106,-X,P.WOOD,B.BRASS,1)
	var n:=2 if index%2 or w>14. else 1
	for i:int in n:
		var pc:=base+X*(w/n)*((i+.5)-.5*n)
		var tint:=tone if index%4 else accent
		shade(pc+U*3.102-Z*.172,-X,w/n-.081,1.803 if index%2 else 2.359,tint,index%3==0)
	for s:float in [-1.,1.]:
		var e:=base+X*(w*.414*s)
		if index%2 or rich:d.lantern(e-Z*1.654+U*2.231,.494,false,.34,1)
		if not rich:continue
		b.planter(e-Z*.763,.361,d,true,true)
		if s>0.:
			d.banner(e+U*1.465-Z*.498,"营业中",tone,1.492,.488)
	b.contact(base-Z*.424,w*1.673,4.119,.52)

func tiled(p:Vector3,w:float,depth:float,rise:float,tint:Color,rich:bool=false)->void:
	# A shallow pitched roof. The stepped end walls close the gable beneath
	# the ridge. Each half carries real curved courses along its drip edge.
	var ridge:=p+U*rise
	b.box(ridge+U*.126,Vector3(w+.173,.214,.356),B.TILE,tint.darkened(.196))
	b.put(B.GABLE,p+U*rise*.5,Vector3(w-.828,rise,depth),P.MASON,STONE,Basis.IDENTITY,0)
	for k:float in [-1.,1.]:
		var center:=p+X*k*(w*.5-.381)
		b.box(center+U*rise*.469,Vector3(.111,rise*.949,.155),P.WOOD,B.FRAME,1)
		b.box(center+U*rise*.266,Vector3(.121,.129,depth*.719),P.WOOD,B.FRAME,1)
		for s:float in [-1.,1.]:
			b.beam(center+Z*s*depth*.442,center+U*rise*.937,.127,.123,P.WOOD,B.FRAME,4)
	for sign_d:float in [-1.,1.]:
		var out:=p+Z*(depth*.5)*sign_d
		var along:=(out-ridge).normalized()
		var right:=X*sign_d
		var normal:=along.cross(right)
		var rot:=Basis(right,normal,along)
		b.box((out+ridge)*.5,Vector3(w,.181,ridge.distance_to(out)+.053),B.TILE,tint,0,rot)
		b.box(out-U*.131,Vector3(w+.044,.142,.144),P.WOOD,INK,4)
		b.box(out+Z*(.115*sign_d)-U*.101,Vector3(w+.108,.103,.089),P.METAL,STONE,1)
		for s:float in [-1.,1.]:
			var lip:=X*(w*.5-.047)*s
			b.beam(out+lip+U*.078,ridge+lip+U*.078,.119,.154,B.TILE,tint.lightened(.1),1)
		if rich:
			var count:=ceili(w/.227)
			for j:int in count:
				var v:=X*w*((j+.5)/count-.5)+normal*.089
				b.beam(out+v+along*.049,ridge+v,.079,.07,B.TILE,tint.lightened(.11),2)

func cistern(p:Vector3,r:float,h:float,index:int)->void:
	var top:=p+U*(h+.383)
	var tint:=Color("acaea9") if index%2==0 else Color("969e9a")
	b.post(p+U*(.368+h*.5),r,h,P.METAL,tint,4)
	for j:int in 5:
		b.post(p+U*(.397+(h-.047)*j/4.),r+.051,.073,P.METAL,Color("70797a"),1)
	b.post(top,r*.467,.141,P.METAL,tint,1)
	b.post(top+U*.09,r*.399,.07,P.METAL,B.GREY,1)
	for s:float in [-1.,1.]:
		b.box(p+X*(r*.559*s)+U*.202,Vector3(.182,.404,1.661*r),P.MASON,B.GREY,1)
	var base:=p+U*.561+X*r
	b.beam(base,base+X*.492,.091,.091,P.ENAMEL,B.BUFF,2)
	b.beam(base+X*.447,p+X*(r+.447),.093,.092,P.ENAMEL,B.BUFF,2)
	b.contact(p,3.763*r,3.743*r,.43)

func heater(p:Vector3,axis:Vector3,index:int,rich:bool=true)->void:
	var n:=axis.cross(U)
	var a:=p+n*.93+U*.147
	var end:=p-n*.677+U*1.551
	var c:=Color("c0c2b7")
	var top:=end+U*.11
	b.post(top,.268,2.523,P.METAL,c,4,Basis(n,-PI*.5))
	for s:float in [-1.,1.]:
		var foot:=axis*s*1.078
		b.beam(a+foot,end+foot,.059,.071,P.METAL,SILVER,1)
		b.beam(end+foot,p+foot-n*.741,.062,.073,P.METAL,STONE,1)
		b.beam(a+foot,p+foot-n*.776,.061,.092,P.METAL,INK,1)
		b.box(p+foot+U*.072+n*.854,Vector3(.184,.14,.186),P.MASON,STONE,1)
		b.post(top+axis*s*1.241,.271,.091,P.ENAMEL,BLUE if index%2 else RUST,1,Basis(n,-PI*.5))
	b.beam(a,end,2.109,.065,P.METAL,Color("273745"),4)
	b.cuboid(a,2.288,.119,.113,axis,P.METAL,SILVER,1)
	if rich:
		for j:int in 16:
			var off:=axis*((j-7.5)*.127)+U*.061
			b.beam(a+off,end+off,.084,.071,P.METAL,Color("46657e"),2)
		b.cuboid(top+n*.264,.771,.127,.036,axis,P.ENAMEL,BLUE if index%2 else RUST,2)

func aerial(p:Vector3,axis:Vector3,h:float)->void:
	var n:=axis.cross(U)
	var top:=p+U*h
	b.post(p+U*h*.5,.039,h,P.METAL,STONE,4)
	b.beam(top-axis*.674,top+axis*.871,.042,.037,P.METAL,INK,1)
	for j:int in 6:
		var q:=top+axis*(j*.271-.571)
		var u:=n*(.813-.078*j)
		b.beam(q-u,q+u,.035,.035,P.METAL,STONE,1)
	b.beam(top-U*1.241,p+n*1.129,.018,.019,P.METAL,STONE,2)
	b.beam(top-U*1.241,p-axis*.974,.018,.019,P.METAL,STONE,2)

func pergola(p:Vector3,axis:Vector3,w:float,depth:float,index:int)->void:
	var n:=axis.cross(U)
	var top:=p+U*2.359
	for s:float in [-1.,1.]:
		var edge:=axis*(w*.5*s)
		for side:float in [-1.,1.]:
			var q:=p+edge+n*side*depth*.5
			b.post(q+U*1.188,.051,2.376,P.WOOD,B.FRAME,1)
			b.post(q+U*.187,.116,.374,P.MASON,STONE,2)
		b.beam(top+edge-n*depth*.56,top+edge+n*depth*.56,.127,.106,P.WOOD,B.FRAME,1)
		b.cuboid(top+n*s*depth*.5,w+.421,.147,.152,axis,P.WOOD,B.FRAME,4)
	for j:int in 9:
		var pos:=top+U*.113+n*depth*((j-4.)*.133)
		b.cuboid(pos,w+.386,.058,.069,axis,P.WOOD,Color("996843"),1)
		if j>6:continue
		var t:=(j+.5)/7.-.5
		var plant:=top+axis*t*w+n*depth*.45+U*.154
		d.leaves(plant,.879,10)
		if (j+index)%2:b.trail(plant+n*.244,1.368,d)
	for i:int in 3:
		var q:=p-axis*(w*.462)+n*(i-1)*.733
		b.planter(q,.301,d,i==1)
	d.lantern(top+axis*w*.351+n*depth*.469-U*.467,.527,true,.207,1)
