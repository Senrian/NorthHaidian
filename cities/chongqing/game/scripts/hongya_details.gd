extends RefCounted
const Work=preload("res://scripts/hongya_batch.gd")
const P=Work.Paint
const TEA=Color("60331f")
const INK=Color("302222")
const WINE=Color("782f23")
const BLACK=Color("231e1e")
const SEA=Color("1a4945")
const CLAY=Color("ac3d29")
const IVORY=Color("efd5a1")
const GILT=Color("d8a65c")
const LEMON=Color("ffdf87")
const AMBER=Color("ffac39")
const RED=Color("ef3216")
const SKY=Color("9ad9cf")
const DL=Color("c67937")
var b:Work

func _init(batch:Work)->void:
	b=batch

func lantern(p:Vector3,diameter:float=.62,warm:bool=false,cord:float=.4,lod:int=0,tall:bool=false)->void:
	var h:=diameter*(1.42 if tall else .92)
	var t:=Color("ffab43") if warm else RED
	var top:=p+Vector3.UP*h*.5
	var foot:=p-Vector3.UP*h*.5
	if cord>.015:b.post(top+Vector3.UP*cord*.5,.018,cord,P.METAL,BLACK,1)
	b.put(Work.Shape.SILK_BALL,p,Vector3(diameter,h,diameter),P.SILK,t,Basis.IDENTITY,lod,1.06 if warm else .94)
	b.post(top,diameter*.214,h*.106,P.METAL,INK,1)
	b.post(foot,diameter*.216,h*.122,P.METAL,INK,1)
	b.post(top+Vector3.UP*h*.056,diameter*.224,h*.046,P.METAL,GILT,2)
	b.post(foot+Vector3.DOWN*h*.062,diameter*.217,h*.035,P.METAL,GILT,2)
	b.post(foot+Vector3.DOWN*h*.186,.036*diameter,h*.235,P.CLOTH,DL,1)
	b.orb(foot-Vector3.UP*h*.274,Vector3.ONE*diameter*.123,P.METAL,AMBER,2)
	b.post(foot+Vector3.DOWN*h*.417,diameter*.063,h*.24,P.CLOTH,Color("c3180f"),1)
	if lod<2:b.glow(p,diameter*3.1,h*3.1,Color("ff571d") if not warm else AMBER,.35,0,lod)

func garland(a:Vector3,end:Vector3,n:int,sag:float,diameter:float=.56,alternating:bool=false)->void:
	var prev:=a
	for j:int in n+1:
		var u:=float(j)/n
		var p:=a.lerp(end,u)+Vector3.DOWN*(sag*4.*u*(1.-u))
		if j>0:b.beam(prev,p,.035,.034,P.METAL,BLACK,1)
		if j>0 and j<n:lantern(p-Vector3.UP*(diameter*.56+.11),diameter,alternating and j%2==0,.13)
		prev=p

func drops(p:Vector3,count:int,spacing:float=.92,diameter:float=.65,warm:bool=false)->void:
	for i:int in count:
		lantern(p-Vector3.UP*spacing*i,diameter,warm,maxf(.09,spacing-diameter*.87))

func rail(a:Vector3,end:Vector3,spacing:float=2.21,guard:bool=true,bright:bool=true,stone:bool=false)->void:
	var length:=a.distance_to(end)
	if length<.13:return
	var axis:Vector3=(end-a).normalized()
	var side:=axis.cross(Vector3.UP).normalized()
	var n:=maxi(1,ceili(length/spacing))
	var mat:=P.SLATE if stone else P.WOOD
	var tint:=Color("a4917d") if stone else WINE
	var trim:=Color("887c6f") if stone else TEA
	if guard:
		b.body((a+end)*.5+Vector3.UP*.62,Vector3(length,1.32,.165),Basis(axis,side.cross(axis),side))
	b.beam(a+Vector3.UP*.19,end+Vector3.UP*.19,.117,.116,mat,trim)
	b.beam(a+Vector3.UP*.835,end+Vector3.UP*.835,.09,.085,mat,tint,1)
	b.beam(a+Vector3.UP*1.028,end+Vector3.UP*1.028,.145,.13,mat,trim)
	if bright:
		b.beam(a+Vector3.UP*.954,end+Vector3.UP*.954,.145,.035,P.LED,AMBER,0,1.19)
	for i:int in n+1:
		var p:=a.lerp(end,float(i)/n)
		b.box(p+Vector3.UP*.576,Vector3(.137,1.16,.137),mat,trim)
		b.box(p+Vector3.UP*1.16,Vector3(.177,.084,.177),P.METAL if not stone else mat,GILT if not stone else tint,2)
		if i==n:continue
		var u:=p+axis*(length/float(n))
		var m:=(p+u)*.5
		var dh:=Vector3.UP*.525
		var dv:=Vector3.UP*.288
		# Open double lozenges, with a smaller knot inset at arm's length.
		for sign_k:float in [-1.,1.]:
			var left:=m+axis*(length/n*.455*sign_k)+dh
			b.beam(left,m+dh+dv,.061,.058,mat,tint,1)
			b.beam(left,m+dh-dv,.061,.058,mat,tint,1)
			var knot:=m+axis*(.179*sign_k)+dh
			b.beam(knot,m+dh+dv*.51,.063,.035,P.METAL if not stone else mat,GILT if not stone else trim,2)
			b.beam(knot,m+dh-dv*.51,.063,.035,P.METAL if not stone else mat,GILT if not stone else trim,2)
		b.box(m+dh,Vector3(.056,.53,.056),mat,tint,2)
		if stone:b.orb(p+Vector3.UP*1.238,Vector3(.188,.193,.188),P.SLATE,tint,2)

func pillar(p:Vector3,h:float,tone:Color=TEA,guard:bool=true,heavy:bool=false,lanterns:bool=false)->void:
	var r:=.235 if heavy else .153
	b.contact(p,r*9.,r*9.,.48)
	b.post(p+Vector3.UP*h*.5,r,h,P.WOOD,tone)
	if guard:b.body(p+Vector3.UP*h*.47,Vector3(r*1.91,h*.94,r*1.91))
	b.box(p+Vector3.UP*.092,Vector3(3.1*r,.182,3.1*r),P.SLATE,Color("a49a89"),1)
	b.post(p+Vector3.UP*.237,r*1.39,.185,P.SLATE,Color("81796d"),1)
	b.post(p+Vector3.UP*.364,r*1.14,.071,P.METAL,GILT,2)
	b.post(p+Vector3.UP*(h-.65),r*1.15,.081,P.METAL,GILT,2)
	var top:=p+Vector3.UP*h
	b.box(top-Vector3.UP*.53,Vector3(r*3.3,.18,r*3.1),P.WOOD,WINE,1)
	b.box(top-Vector3.UP*.37,Vector3(1.19,.184,.42),P.CARVE,TEA)
	b.box(top-Vector3.UP*.228,Vector3(.47,.168,1.02),P.WOOD,tone,1)
	b.box(top-Vector3.UP*.061,Vector3(1.72,.173,.47),P.WOOD,INK,1)
	for sign_k:float in [-1.,1.]:
		var q:=top+Vector3.RIGHT*sign_k*.7
		b.beam(top-Vector3.UP*.91,q-Vector3.UP*.216,.131,.141,P.WOOD,WINE,1)
		b.box(q-Vector3.UP*.187,Vector3(.236,.118,.31),P.METAL,DL,2)
		b.box(q-Vector3.UP*.32,Vector3(.11,.16,.137),P.WOOD,tone,2)
	if lanterns:
		b.box(top+Vector3(0,-.31,-.52),Vector3(.135,.143,1.25),P.WOOD,WINE,1)
		lantern(top+Vector3(0,-1.017,-.915),.65,false,.36)

func plaque(text:String,p:Vector3,w:float,h:float,c:Color=INK,ink:Color=LEMON,serif:bool=true,range_m:float=83.,yaw:float=PI,shine:float=.94)->void:
	var basis:=Basis(Vector3.UP,yaw)
	b.box(p,Vector3(w,h,.123),P.WOOD,c,0,basis)
	b.box(p+basis*Vector3(0,0,.072),Vector3(w-.08,h-.08,.05),P.ENAMEL,c,1,basis)
	for q:float in [-1.,1.]:
		b.box(p+basis*Vector3(0,(h*.5-.048)*q,.105),Vector3(w-.044,.041,.037),P.METAL,GILT,1,basis)
		b.box(p+basis*Vector3((w*.5-.049)*q,0,.105),Vector3(.04,h-.066,.037),P.METAL,GILT,1,basis)
		for v:float in [-1.,1.]:
			var corner:=p+basis*Vector3((w*.5-.117)*q,(h*.5-.109)*v,.115)
			b.orb(corner,Vector3(.069,.061,.042),P.METAL,DL,2,basis)
	var em:=minf(h*.716,(w-.3)/maxf(1.,float(text.length())*.99))
	b.print_sign(text,p+basis*Vector3(0,0,.133),em,ink,yaw,range_m,serif,shine)

func banner(p:Vector3,word:String,c:Color=CLAY,h:float=1.88,w:float=.62,yaw:float=PI,cloth:bool=true)->void:
	var basis:=Basis(Vector3.UP,yaw)
	var body:=P.CLOTH if cloth else P.ENAMEL
	b.box(p,Vector3(w,h,.062),body,c,1,basis)
	for sign_k:float in [-1.,1.]:
		b.box(p+basis*Vector3(w*.461*sign_k,0,0),Vector3(.025,h,.073),P.METAL,GILT,2,basis)
		b.box(p+basis*Vector3(0,h*.5*sign_k,0),Vector3(w+.116,.061,.091),P.WOOD,INK,1,basis)
	var em:=minf(w*.81,h/(word.length()*1.18))
	var letters:="\n".join(PackedStringArray(word.split("")))
	b.print_sign(letters,p+basis*Vector3(0,0,.051),em,IVORY,yaw,495. if h>4. else 67.,true,.72)

func lianting(a:Vector3,end:Vector3,height:float,scale:float=1.)->void:
	# Slender rails and oblique timber props seen from below the galleries.
	var n:=maxi(2,ceili(a.distance_to(end)/3.3))
	for k:int in n+1:
		var p:=a.lerp(end,float(k)/n)
		var t:=p+Vector3.UP*height
		b.box(p+Vector3.UP*height*.5,Vector3(.19*scale,height,.23*scale),P.WOOD,TEA)
		b.beam(t-Vector3.UP*minf(2.2,height*.74),t+Vector3.FORWARD*1.19,.16,.16,P.WOOD,WINE)
		if k<n:
			var q:=a.lerp(end,float(k+1)/n)
			b.beam(p+Vector3.UP*.15,q+Vector3.UP*(height-.16),.12,.144,P.WOOD,TEA,1)

func leaf_card(p:Vector3,u:Vector3,v:Vector3,tint:Color,lod:int=1)->void:
	var sheet:=b.sample(4,p.x,lod)
	var j:=sheet.points.size()
	var n:=v.cross(u).normalized().lerp(Vector3.UP,.45).normalized()
	var col:=tint.srgb_to_linear()
	sheet.add(p-u-v,Vector2(0.,0.),n,col)
	sheet.add(p+u-v,Vector2(1.,0.),n,col)
	sheet.add(p+u+v,Vector2(1.,1.),n,col)
	sheet.add(p-u+v,Vector2(0.,1.),n,col)
	sheet.cell(j,j+1,j+2,j+3)

func leaves(p:Vector3,r:float,density:int=8,lod:int=1)->void:
	for j:int in density:
		var a:=b.rng.randf_range(0.,TAU)
		var h:=b.rng.randf_range(-.56,.33)
		var dir:=Vector3(cos(a),h,sin(a)).normalized()
		var u:=dir.cross(Vector3.UP).normalized()*r*b.rng.randf_range(.42,.76)
		var v:=(dir*.45+Vector3.DOWN*.74)*r*b.rng.randf_range(.46,.91)
		leaf_card(p+dir*r*.41+Vector3.DOWN*r*h,u,v,Color("e5f5ad").lerp(Color("809e58"),b.rng.randf()*.72),lod)

func fernpot(p:Vector3,r:float=.416,guard:bool=false)->void:
	b.contact(p,r*3.47,r*3.47,.65)
	b.put(Work.Shape.CUP,p+Vector3.UP*.61*r,Vector3(2.*r,1.22*r,2.*r),P.ENAMEL,TEA,Basis.IDENTITY,1)
	b.post(p+Vector3.UP*r*1.13,r*.91,r*.12,P.SLATE,BLACK,2)
	if guard:b.body(p+Vector3.UP*.49*r,Vector3(1.56*r,r,1.56*r))
	leaves(p+Vector3.UP*r*1.66,r*1.51,11,1)
