extends RefCounted
## Woodwork and small objects of an old Yangtze trading house.
const Frame=preload("res://scripts/huiguan_frame.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const Roof=preload("res://scripts/hongya_roof.gd")
const P=Frame.Paint
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BLACK:=Color("2a201c")
const PINE:=Color("10413e")
const TEA:=Color("8b5226")
const RED:=Color("9d271b")
const POPPY:=Color("d73819")
const DAWN:=Color("ffd187")
const GOLD:=Color("d89c46")
const BRONZE:=Color("795236")
const SAND:=Color("a09883")
const JADE:=Color("729788")
var b:Frame
var d:Detail
var roof:Roof
var relief:=StandardMaterial3D.new()

func _init(w:Frame,carving:Detail,top:Roof):
	b=w
	d=carving
	roof=top

func brackets(p:Vector3,axis:Vector3=X)->void:
	var n:=axis.cross(Y)
	var rot:=Basis(axis,Y,n)
	for j:int in 3:
		var center:=p+Y*(j*.212-.525)+n*(.156+j*.317)
		var tint:=PINE if j%2 else RED
		b.box(center,Vector3(1.025+j*.451,.18,.411),P.CARVE,tint,1,rot)
		b.box(center-n*.287+Y*.078,Vector3(.205,.253,1.007),P.CARVE,BLACK,1,rot)
		b.box(center+n*.253,Vector3(.109,.136,.082),P.METAL,GOLD,2,rot)
		for k:float in [-1.,1.]:
			var point:=center+axis*(.444+.215*j)*k
			b.box(point+Y*.074,Vector3(.177,.186,.343),P.WOOD,TEA,1,rot)
			b.box(point+Y*.114,Vector3(.196,.049,.361),P.METAL,GOLD,2,rot)
		b.beam(center+n*.411,center-Y*.393-n*.463,.19,.172,P.CARVE,tint,1)

func bell(p:Vector3,r:float)->void:
	b.post(p+Y*r*1.5,.024,2.64*r,P.METAL,BLACK,2)
	b.post(p+Y*r*.194,.68*r,r*1.19,P.METAL,BRONZE,1)
	b.orb(p+Y*r*.724,Vector3(1.31*r,.91*r,r*1.31),P.METAL,BRONZE,2)
	b.post(p-Y*r*.434,.795*r,r*.215,P.METAL,GOLD,1)
	b.post(p-Y*r*.682,r,r*.295,P.METAL,BRONZE,1)
	b.orb(p-Y*r,Vector3.ONE*.42*r,P.METAL,GOLD,2)
	b.box(p-Y*r*1.97,Vector3(r*.52,r*1.24,r*.085),P.CLOTH,RED,2)

func gate(p:Vector3,axis:Vector3,r:float,spring_h:float,top:float,title:String,tint:Color=Frame.YELLOW)->void:
	var n:=axis.cross(Y)
	var yaw:=atan2(n.x,n.z)
	var rot:=Basis(axis,Y,n)
	b.arch(p,axis,r,spring_h,top,tint)
	var side:=r+1.157
	for k:float in [-1.,1.]:
		b.wall(p+axis*r*k,p+axis*(r+2.3)*k,top,0,0.,tint)
		var foot:=p+axis*side*k+n*.688
		d.pillar(foot,top-.136,RED,true,true)
		brackets(foot+Y*(top-.128),axis)
		d.lantern(foot+n*.972+Y*(top-1.786),.859,false,.821,0,true)
		b.rosette(foot+Y*(spring_h+.629)-n*.349-axis*k*.681,.393,n)
		bell(foot+n*1.23+axis*.929*k+Y*(top-.566),.145)
		# Bronze-bound leaves folded open on the courtyard face.
		var door:=p+axis*k*(r+.059)-n*1.261
		b.solid(door+Y*(spring_h*.5),Vector3(.133,spring_h,1.708),P.CEDAR,RED,rot)
		for i:int in 4:
			var q:=door-axis*k*.074+Y*spring_h*(.125+i*.25)
			b.box(q,Vector3(.051,.153,1.766),P.WOOD,BLACK,1,rot)
			for j:int in 4:
				b.orb(q+n*(j-.1)*.416-n*.578-axis*.027*k,Vector3.ONE*.089,P.METAL,GOLD,2)
		b.rosette(door-axis*k*.097-n*.465+Y*1.196,.124,-axis*k,6)
	b.band(p+Y*(top-.398)+n*.605,2.*r+4.856,.75,PINE,axis)
	var sign:=p+n*.926+Y*(top+spring_h+r-.22)*.5
	d.plaque(title if title!="湖广会馆" else "",sign,2.*r+.449,minf(1.64,top-spring_h-r-.205),BLACK,DAWN,true,123.,yaw,.88)
	if title=="湖广会馆":
		relief.albedo_color=Color("ffce7a")
		relief.roughness=.415
		relief.metallic=.428
		relief.emission_enabled=true
		relief.emission=DAWN
		relief.emission_energy_multiplier=.324
		var letters:=MeshInstance3D.new()
		letters.mesh=preload("res://art/huiguan_title.res")
		letters.material_override=relief
		letters.position=sign+n*.182
		letters.visibility_range_end=101.
		letters.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.holder.add_child(letters)
	b.point(p+n*1.513+Y*(top-2.011),DAWN,5.22,8.23)
	b.contact(p+n*.4,2.*r+4.,3.,.34)

func waterpot(p:Vector3,r:float,lotus:bool=true)->void:
	var h:=r*1.306
	b.contact(p,3.51*r,3.51*r,.617)
	b.post(p+Y*.083,r*.797,.171,P.SLATE,SAND,1)
	b.put(Frame.Shape.CUP,p+Y*(h*.5+.144),Vector3(r*2.,h,r*2.),P.ENAMEL,Color("345251"),Basis.IDENTITY,1)
	b.post(p+Y*(h+.084),.821*r,.049,P.WATER,Color("32786d"),1)
	b.post(p+Y*(h*.885+.144),.491*r*2.,.031,P.METAL,BRONZE,2)
	b.body(p+Y*.634,Vector3(1.719*r,h,1.719*r))
	if not lotus:return
	var water:=p+Y*(h+.116)
	for i:int in 6:
		var a:=i*2.43
		var pt:=water+Vector3(cos(a),.0,sin(a))*r*sqrt((i+1.)/6.)*.61
		b.orb(pt,Vector3(.63*r,.038,r*.51),P.JADE,Color("337440"),2,Basis(Y,a))
		if i%2:continue
		var flower:=pt+Y*(.16+i*.066)*r
		b.beam(pt,flower,.017,.018,P.WOOD,JADE,2)
		for j:int in 5:
			var rot:=Basis(Y,j*TAU/5.)*Basis(X,-.79)
			b.orb(flower+rot.z*r*.077,Vector3(.111*r,.056*r,.242*r),P.ENAMEL,Color("fcacc2"),2,rot)
		b.orb(flower+Y*r*.058,Vector3.ONE*.112*r,P.ENAMEL,GOLD,2)

func vase(p:Vector3,diameter:float,h:float,tone:Color,cap:bool=false)->void:
	b.put(Frame.Shape.VAT,p+Y*.5*h,Vector3(diameter,h,diameter),P.ENAMEL,tone,Basis.IDENTITY,1)
	b.post(p+Y*h*.836,diameter*.323,h*.066,P.CLOTH,BRONZE,2)
	if cap:
		b.orb(p+Y*.973*h,Vector3(.72*diameter,.19*h,.72*diameter),P.CLOTH,POPPY,2)
		b.post(p+Y*h*.906,diameter*.365,h*.022,P.WOOD,GOLD,2)

func teacup(p:Vector3,ceramic:Color=Color("e6dfc7"))->void:
	b.post(p+Y*.014,.106,.025,P.ENAMEL,ceramic,2)
	b.put(Frame.Shape.CUP,p+Y*.074,Vector3(.184,.118,.184),P.ENAMEL,ceramic,Basis.IDENTITY,2)
	b.post(p+Y*.113,.081,.013,P.ENAMEL,PINE,2)
	b.orb(p+Y*.136,Vector3(.165,.058,.165),P.ENAMEL,ceramic,2)
	b.post(p+Y*.167,.028,.028,P.ENAMEL,PINE,2)
	b.glow(p+Y*.308,.235,.466,Color("efd6aa"),.15,1,3)

func table(p:Vector3)->void:
	var top:=p+Y*.803
	b.box(top-Y*.061,Vector3(1.577,.122,.797),P.WOOD,TEA,1)
	b.box(top-Y*.183,Vector3(1.493,.134,.693),P.CARVE,Frame.DARKWOOD,1)
	b.contact(p,2.55,1.647,.57)
	b.body(p+Y*.4,Vector3(1.528,.81,.763))
	b.body(p+Y*.254+Z*.874,Vector3(1.361,.49,.34))
	b.box(p+Y*.441+Z*.881,Vector3(1.428,.082,.363),P.WOOD,TEA,1)
	b.contact(p+Z*.882,1.79,1.073,.61)
	for k:float in [-1.,1.]:
		for j:float in [-1.,1.]:
			b.beam(p+Vector3(.672*k,0.,.317*j),p+Vector3(.633*k,.738,.286*j),.091,.098,P.WOOD,Frame.FIR,1)
		var pt:=p+X*.546*k+Z*.888
		b.box(pt+Y*.201,Vector3(.156,.402,.274),P.WOOD,Frame.FIR,1)
		teacup(top+Vector3(.482*k,0.,b.rng.randf_range(.093,.233)))
	var tray:=top+Vector3(.033,.032,-.111)
	b.post(tray,.19,.061,P.ENAMEL,SAND,2)
	for j:int in 11:
		var a:=j*2.411
		var piece:=tray+Vector3(cos(a)*.117,.056,sin(a)*.117)*(.617+.09*sin(a*5.1))
		b.orb(piece,Vector3(.081,.083,.118),P.CLOTH,TEA.lerp(GOLD,.2*j),2,Basis(Y,a))

func drum(p:Vector3,r:float)->void:
	var top:=p+Y*(1.593*r)
	for k:float in [-1.,1.]:
		b.beam(p+X*.718*k*r,top-X*.643*k*r,r*.27,r*.197,P.WOOD,Frame.FIR,1)
		b.box(p+Vector3(.711*k,.1,0)*r,Vector3(.236,.2,.939)*r,P.WOOD,BLACK,1)
	b.orb(top,Vector3(1.976,1.976,1.341)*r,P.ENAMEL,RED,1)
	var rot:=Basis(X,PI*.5)
	b.post(top,r*.819,r*.915,P.CLOTH,Frame.ECRU,1,rot)
	b.post(top+Z*r*.469,r*.644,r*.023,P.ENAMEL,BRONZE,2,rot)
	b.post(top+Z*r*.49,r*.61,r*.015,P.ENAMEL,Frame.ECRU,2,rot)
	for i:int in 22:
		var a:=i*TAU/22.
		b.orb(top+Vector3(cos(a)*.716,sin(a)*.716,.468)*r,Vector3.ONE*r*.056,P.METAL,GOLD,2)
	b.contact(p,2.71*r,1.755*r,.58)
	b.body(p+Y*r*.901,Vector3(1.566,1.798,1.)*r)

func caisson(p:Vector3,r:float)->void:
	# A coffered octagon with a lotus boss and a cascade of concentric brackets.
	b.post(p+Y*.044,r,.087,P.WOOD,PINE,1)
	var delta:=PI/4.
	for j:int in 5:
		var rad:=r*(1.-.158*j)
		var y:=-(.458+j*.149)
		for i:int in 8:
			var a:=delta*(i+.5)+j*.115
			var dir:=Vector3(cos(a),0.,sin(a))
			var q:=p+dir*rad+Y*y
			var next:=p+Vector3(cos(a+delta),0.,sin(a+delta))*rad+Y*y
			var c:=GOLD if j%2==0 else RED
			b.beam(q,next,.18,.235,P.CARVE,c,1)
			b.beam(q-Y*.116,next-Y*.116,.21,.048,P.METAL,GOLD,1)
			b.beam(q,p+dir*(rad-.682)-Y*.085,.168,.134,P.CARVE,c,1)
			b.post(q-Y*.136,.096,.18,P.METAL,GOLD,2)
	b.rosette(p-Y*1.019,r*.331,Vector3.DOWN,12)

func curtain(center:Vector3,span:float,height:float)->void:
	# Two tied-back lengths of silk and a scalloped valance over the proscenium.
	var cloth:=b.sample(Frame.Velvet,center.x,1)
	for k:float in [-1.,1.]:
		var start:=cloth.points.size()
		for j:int in 19:
			var along:=float(j)/18.
			var tie:=exp(-pow(absf(along-.636)*5.3,2.))
			var hem:=pow(absf(along-.657),2.)
			var width:=1.43-.913*tie+.857*hem
			var x:=span*.5+width*.44+.728*tie
			for i:int in 31:
				var u:=float(i)/30.
				var phase:=u*TAU*5.
				var dx:=(x+(u-.5)*width)*k
				var y:=height*(.5-along)+.072*cos(phase)*along*along
				var z:=.247+.172*cos(phase)*(1.-tie*.75)+hem*.405
				var q:=center+Vector3(dx,y,z)
				var col:=Color("ad130d").srgb_to_linear()
				cloth.add(q,Vector2(u*5.,along),Vector3(sin(phase)*3.*k,0.,1.).normalized(),col)
				if j>0 and i>0:
					var id:=start+31*j+i
					cloth.cell(id-32,id-31,id,id-1,k<0.)
		var knot:=center+Vector3(k*(span*.5+.965),-.136*height,.286)
		b.orb(knot,Vector3(.698,.173,.328),P.METAL,GOLD,1)
		for side:float in [-1.,1.]:
			var end:=knot+Vector3(side*.123,-.584,.159)
			b.beam(knot,end,.024,.022,P.METAL,GOLD,2)
			b.post(end,.048,.182,P.SILK,DAWN,2)
	var start:=cloth.points.size()
	for j:int in 5:
		var t:=j*.25
		for i:int in 113:
			var u:=float(i)/112.
			var arc:=sin(PI*4.*u)
			var y:=height*.5+.337-t*(.276+.551*arc*arc)
			var x:=(u-.5)*(span+2.747)
			var z:=.489+cos(u*TAU*14.)*.073
			var q:=center+Vector3(x,y,z)
			var col:=Color("8b170f").srgb_to_linear()
			cloth.add(q,Vector2(u*14.,t),Vector3(.886*sin(u*TAU*14.),0.,1.).normalized(),col)
			if j>0 and i>0:
				var id:=start+j*113+i
				cloth.cell(id-114,id-113,id,id-1)
			if j==4:
				if i>0:b.beam(cloth.points[cloth.points.size()-2],q,.043,.059,P.METAL,GOLD,1)
				if i%4==0:b.post(q-Y*.088,.028,.168,P.SILK,DAWN,2)

func round_window(p:Vector3,r:float,normal:Vector3=Z)->void:
	var axis:=Y.cross(normal)
	var rot:=Basis(Quaternion(Y,normal))
	b.post(p,r*.984,.123,P.SLATE,SAND,1,rot)
	b.post(p+normal*.091,r*.898,.101,P.ENAMEL,BLACK,1,rot)
	b.post(p+normal*.147,r*.847,.033,P.GLASS,DAWN,1,rot)
	b.carving.lattice(p,r,normal)
	var c:=p+normal*.204
	for i:int in 4:
		var a:=float(i)*PI*.25
		var end:=c+axis*r*.871*cos(a)+Y*r*.871*sin(a)
		b.beam(c-(end-c),end,.075,.094,P.WOOD,Frame.DARKWOOD,1)
	b.rosette(c+normal*.061,r*.364,normal)
	for i:int in 8:
		var a:=i*PI*.25
		var q:=c+(axis*cos(a)+Y*sin(a))*r*.619
		b.orb(q,Vector3.ONE*r*.148,P.METAL,GOLD,2)

func street_shop(p:Vector3,width:float,title:String,tea:bool)->void:
	var tone:=PINE if tea else RED
	var w:=width*.5
	b.gable(p+Y*4.342-Z*2.17,width+.651,7.659,1.417)
	b.wall(p-X*w-Z*5.,p+X*w-Z*5.,4.28,0)
	b.band(p+Y*3.83+Z*.28,width,.698,tone)
	b.box(p+Y*4.051-Z*2.16,Vector3(width,.44,5.59),P.CEDAR,BLACK)
	d.plaque(title,p+Y*3.592+Z*.553,3.783,1.052,BLACK,DAWN,true,56.,0.,.91)
	for k:float in [-1.,1.]:
		b.wall(p+X*w*k-Z*5.,p+X*k*w+Z*.71,4.237,4,1.307)
		d.pillar(p+X*k*(w-.41)+Z*.307,4.103,Frame.DARKWOOD)
		d.lantern(p+X*k*(w-.776)+Z*1.103+Y*3.027,.659,tea,.634,1,true)
		b.panels(p+X*w*.5*k-Z*4.616,w-.376,3.831,X,.597)
		d.banner(p+X*k*(w-.41)+Z*.539+Y*2.025,"手工" if k>0. else ("茶菓" if tea else "窖藏"),RED,1.402,.441,0.)
		d.fernpot(p+X*k*(w-.479)+Z*1.224,.395,true)
	var counter:=p+Z*.355
	var length:=width-2.369
	b.solid(counter+Y*.488,Vector3(length,.975,.897),P.CEDAR,Frame.FIR)
	b.box(counter+Y*.975,Vector3(length+.216,.086,1.044),P.WOOD,BLACK,1)
	b.band(counter+Y*.403+Z*.439,length,.511,tone)
	b.contact(counter,length+.86,2.192,.68)
	b.point(counter+Y*2.26-Z*1.475,DAWN,3.3,6.1)
	if tea:
		# Woven trays of cherries, dried peel and walnuts, and a bamboo balance.
		for k:int in 3:
			var c:=counter+X*(k-1)*1.27+Y*1.022
			var col:Color=[Color("b72c1c"),Color("c58939"),Color("613c26")][k]
			b.post(c+Y*.038,.414,.077,P.CLOTH,TEA,1)
			b.post(c+Y*.092,.455,.039,P.WOOD,GOLD,2)
			for j:int in 34:
				var a:=j*2.401
				var r:=sqrt((j+1.)/34.)*.389
				b.orb(c+Vector3(cos(a)*r,.222-.322*r,sin(a)*r),Vector3(.14,.153,.137),P.CLOTH,col.lerp(DAWN,b.rng.randf()*.168),3,Basis(Y,a))
			var label:String=["山楂","陈皮","核桃"][k]
			d.plaque(label,c+Z*.488-Y*.056,.667,.315,BLACK,DAWN,true,21.,0.)
		var bar:=p+Y*2.702-Z*.233+X*.56
		b.beam(bar-X*1.42,bar+X*1.829,.057,.053,P.WOOD,GOLD,1)
		b.beam(bar-X*.453,bar-X*.453+Y*1.337,.024,.021,P.METAL,BLACK,2)
		for k:float in [-1.,1.]:
			var pan:=bar+Vector3(k*1.246,-.694,.0)
			b.orb(pan,Vector3(.659,.124,.597),P.METAL,GOLD,2)
			for j:int in 3:
				var a:=j*TAU/3.
				b.beam(pan+Vector3(.279*cos(a),0.,.28*sin(a)),pan+Y*.697,.013,.013,P.METAL,BLACK,2)
	else:
		for i:int in 8:
			var q:=counter+X*((i-3.5)*.69)+Y*1.019+Z*.086*(1. if i%2 else -1.)
			vase(q,.548,.647 if i%2 else .773,Color("47291d") if i%3 else Color("55361d"),true)
			b.box(q+Z*.269+Y*.361,Vector3(.186,.186,.027),P.CLOTH,RED,2,Basis(Z,.785))
			b.print_sign("酒",q+Z*.288+Y*.359,.139,DAWN,0.,16.)
		for i:int in 4:
			var q:=p+X*(i*1.954-2.974)-Z*2.39
			vase(q,1.116,1.212,Color("523629"),true)

func porter_cart(p:Vector3)->void:
	b.solid(p+Y*.691,Vector3(2.312,.137,1.177),P.CEDAR,Frame.FIR)
	b.body(p+Y*.697,Vector3(2.37,1.34,1.368))
	b.contact(p,3.717,2.279,.57)
	var rot:=Basis(X,PI*.5)
	for k:float in [-1.,1.]:
		var c:=p+Z*k*.676+Y*.544
		for i:int in 14:
			var a:=i*TAU/14.
			var q:=c+Vector3(.521*cos(a),.521*sin(a),0.)
			var next:=c+Vector3(.521*cos(a+TAU/14.),.521*sin(a+TAU/14.),0.)
			b.beam(q,next,.148,.091,P.WOOD,Frame.DARKWOOD,1)
			b.beam(c,q,.054,.056,P.WOOD,Frame.FIR,1)
		b.post(c,.119,.229,P.METAL,BRONZE,1,rot)
		b.beam(p-X*1.118+Z*.454*k+Y*.602,p+X*2.191+Z*.454*k+Y*.861,.081,.123,P.WOOD,TEA,1)
		b.box(p+X*.847+Z*.426*k+Y*.341,Vector3(.106,.682,.119),P.WOOD,Frame.FIR,1)
		for j:int in 3:
			var q:=p+X*(j-1)*.629+Z*.24*k+Y*.869
			b.orb(q,Vector3(.798,.444,.669),P.CLOTH,Color("ab8d66"),1)
			b.box(q,Vector3(.067,.432,.627),P.WOOD,Frame.FIR,2)
	for i:int in 2:
		var q:=p+Y*1.263+X*(i-.5)*.759
		b.put(Frame.Shape.VAT,q,Vector3(.716,.718,.716),P.CLOTH,Color("b69766"),Basis.IDENTITY,1)
		b.post(q+Y*.271,.203,.067,P.WOOD,BRONZE,2)

func tiled_roof(c:Vector3,width:float,depth:float,h:float,lift:float,tone:Color)->void:
	roof.hip(c,width,depth,h,lift,tone)
	# Visible tails of the rafters follow the flaring corners of the hip.
	var ridge:=maxf(.03,width*.5-depth*.415)
	for edge:int in [1,2,3]:
		var count:=ceili((width if edge==2 else depth)*2.318)
		var prev:=Vector3.ZERO
		for j:int in count+1:
			var t:=(float(j)/count*2.-1.)*.985
			var tip:=roof._point(c,width*.5,depth*.5,ridge,h,lift,edge,t,0.)
			var back:=roof._point(c,width*.5,depth*.5,ridge,h,lift,edge,t,.63)
			tip.y-=.229
			back.y=c.y-.21
			var toward:=(back-tip).normalized()
			var run:=minf(tip.distance_to(back)*.94,3.923)
			var wood:=Frame.DARKWOOD if j%4 else TEA
			b.beam(tip+toward*.119,tip+toward*run,.122,.166,P.WOOD,wood,1)
			var brace:=tip+toward*.459-Y*.095
			if j>0:b.beam(prev,brace,.17,.146,P.CARVE,BLACK,1)
			prev=brace
			if j%2==0:
				b.post(tip+toward*.117,.059,.05,P.METAL,BRONZE,2,Basis(Quaternion(Y,toward)))
			if j%5==0:
				b.box(brace-Y*.059,Vector3(.171,.087,.168),P.METAL,GOLD,2)
