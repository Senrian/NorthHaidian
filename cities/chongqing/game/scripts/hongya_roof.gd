extends RefCounted
## Tiled roofs. Each pitched plane is swept from a flared eave to the ridge.
## Use metres for both axes of the covers so individual clay courses line up.
const Work=preload("res://scripts/hongya_batch.gd")
const P=Work.Paint
const DUSK=Color("454848")
const RIDGE=Color("4c4841")
const LIP=Color("45261b")
const COPPER=Color("bd7840")
const UNDER=Color("754124")
const AMBER=Color("ffad36")
const GLINT=Color("ffdf7f")
var b:Work

func _init(batch:Work)->void:
	b=batch

func _finish(sheet:Work.Sheet,start:int,cols:int,rows:int,outward:Vector3)->void:
	var step:=cols+1
	for j:int in rows+1:
		for i:int in cols+1:
			var idx:=start+j*step+i
			var v:Vector3=sheet.points[idx+int(i<cols)]-sheet.points[idx-int(i>0)]
			var u:Vector3=sheet.points[idx+step*int(j<rows)]-sheet.points[idx-step*int(j>0)]
			var n:=u.cross(v)
			if n.length_squared()<1.e-8:
				n=outward
			var flip:=n.dot(outward)<0.
			sheet.normals[idx]=n.normalized()*(-1. if flip else 1.)
			if j>0 and i>0:
				sheet.cell(idx-step-1,idx-step,idx,idx-1,flip)

func _point(c:Vector3,a:float,d:float,ridge:float,h:float,lift:float,edge:int,u:float,v:float)->Vector3:
	var bend:=pow(absf(u),4.25)
	var wave:=bend*pow(1.-v,2.55)
	var z:=d*(1.-v)+wave*.26
	var x:=lerpf(a,ridge,v)+wave*.27
	var p:=Vector3(x*u,0.,-z)
	if edge==1:p=Vector3(x,0.,z*u)
	elif edge==2:p=Vector3(-x*u,0.,z)
	elif edge==3:p=Vector3(-x,0.,-z*u)
	p.y=h*v*(.35+.65*v)+lift*wave
	return c+p

func _trim(a:Vector3,p:Vector3,w:float=.22,thickness:float=.19,power:float=2.)->void:
	b.beam(a,p,w,thickness,P.WOOD,LIP)
	b.beam(a+Vector3.UP*thickness*.4,p+Vector3.UP*thickness*.4,w*1.19,.085,P.LED,AMBER,0,power)
	b.beam(a-Vector3.UP*thickness*.48,p-Vector3.UP*thickness*.48,w*.94,.046,P.METAL,COPPER,1)

func _finial(tip:Vector3,dir:Vector3,scale:float)->void:
	var p:=tip+Vector3.UP*.05
	for j:int in 5:
		var u:=float(j+1)/5.
		var q:=tip+(dir*(.13*u+.52*sin(u*1.84))+Vector3.UP*(.055+.94*u*u))*scale
		b.beam(p,q,(.18-.08*u)*scale,(.24-.165*u)*scale,P.METAL,RIDGE)
		var step:=Vector3.UP*(.12-.073*u)*scale
		b.beam(p+step,q+step,.052*scale,.059*scale,P.LED,GLINT,0,1.72)
		p=q
	var chime:=tip+dir*.2-Vector3.UP*.61*scale
	b.beam(tip,chime,.019,.019,P.METAL,Work.IRON,2)
	b.post(chime,.067*scale,.13*scale,P.METAL,Work.BRASS,2)
	b.post(chime-Vector3.UP*.075*scale,.105*scale,.046*scale,P.METAL,Work.BRASS,2)
	b.orb(chime-Vector3.UP*.146*scale,Vector3.ONE*.042,P.METAL,COPPER,2)
	b.glow(tip,.94,.94,AMBER,.26,0,1)

func hip(c:Vector3,width:float,depth:float,height:float,lift:float=.87,tone:Color=DUSK,crest:bool=true)->void:
	var a:=width*.5
	var d:=depth*.5
	var ridge:=maxf(.03,a-d*.83)
	var sheet:=b.sample(2,c.x)
	var col:=tone.srgb_to_linear()
	for edge:int in 4:
		var start:=sheet.points.size()
		var half:float=d if edge%2 else a
		var cols:int=maxi(8,ceili(half*1.74))
		var rows:=6
		var prev:=Vector3.ZERO
		for j:int in rows+1:
			var v:=float(j)/rows
			for i:int in cols+1:
				var u:=float(i)/cols*2.-1.
				var p:=_point(c,a,d,ridge,height,lift,edge,u,v)
				sheet.add(p,Vector2(p.z if edge%2 else p.x,v*sqrt(d*d+height*height)),Vector3.UP,col)
				if j==0:
					if i>0:
						_trim(prev,p,.245,.27,3.47)
					prev=p
		_finish(sheet,start,cols,rows,Vector3.UP)
		# Raised diagonals and beast-shaped tips at the four wet corners.
		prev=_point(c,a,d,ridge,height,lift,edge,1.,0.)
		var outward:=Vector3(prev.x-c.x,0,prev.z-c.z).normalized()
		_finial(prev,outward,clampf(width*.061,.62,1.24))
		for j:int in rows:
			var q:=_point(c,a,d,ridge,height,lift,edge,1.,float(j+1)/rows)
			b.beam(prev+Vector3.UP*.06,q+Vector3.UP*.06,.255,.19,P.METAL,RIDGE)
			b.beam(prev+Vector3.UP*.17,q+Vector3.UP*.17,.078,.051,P.LED,AMBER,0,1.67)
			prev=q
		# End tiles are modelled in relief at walking distance, including the nail.
		if edge==0 or edge==2:
			var count:int=ceili(half*7.65)
			for k:int in count:
				var u:=(float(k)+.5)/count*2.-1.
				var zsign:=1. if edge==2 else -1.
				var p:=_point(c,a,d,ridge,height,lift,edge,u,0.)+Vector3(0,.148,zsign*.036)
				b.post(p,.071,.24,P.METAL,RIDGE,2,Basis(Vector3.RIGHT,PI*.5))
				if k%4==0:b.post(p+Vector3(0,0,zsign*.127),.027,.025,P.METAL,COPPER,3,Basis(Vector3.RIGHT,PI*.5))
		# An underside closes the overhang, rather than showing the sky through it.
		start=sheet.points.size()
		var bottom:=UNDER.srgb_to_linear()
		bottom.a=.8
		for j:int in 2:
			for i:int in cols+1:
				var u:=float(i)/cols*2.-1.
				var p:=_point(c,a,d,ridge,height,lift,edge,u,float(j)*.63)
				p.y=c.y+lift*pow(absf(u),4.25)*pow(1.-float(j),2.)-.11+float(j)*.035
				sheet.add(p,Vector2(half*u,d*float(j)),Vector3.DOWN,bottom)
		_finish(sheet,start,cols,1,Vector3.DOWN)
	var top:=c+Vector3.UP*(height+.12)
	b.box(top,Vector3(ridge*2.+.34,.29,.39),P.CARVE,RIDGE)
	b.led(top+Vector3.UP*.16,Vector3(ridge*2.+.26,.067,.18),AMBER,2.1)
	if not crest:return
	for sign_x:float in [-1.,1.]:
		var end:=top+Vector3.RIGHT*ridge*sign_x
		var last:=end
		for k:int in 6:
			var t:=float(k+1)/6.
			var p:=end+Vector3(sign_x*(.09+sin(PI*t*.74)*.57),t*.87,0.)
			b.beam(last,p,.21,.28-.18*t,P.METAL,RIDGE)
			b.beam(last+Vector3.UP*.13,p+Vector3.UP*.13,.08,.066,P.LED,GLINT,0,1.86)
			last=p
		for j:int in 3:
			var p:=end-Vector3.RIGHT*(.35+j*.36)*sign_x
			b.orb(p+Vector3.UP*(.23-j*.034),Vector3(.18,.37-j*.044,.21),P.METAL,COPPER,1)

# Shorter tiled skirts wrap the galleries between taller, independent roofs.
func skirt(x0:float,x1:float,y:float,z:float,depth:float,rise:float,lift:float=.49,accent:bool=false)->void:
	var half:=(x1-x0)*.5
	var cx:=(x1+x0)*.5
	var s:=b.sample(2,cx)
	var cols:=maxi(10,ceili(half*1.61))
	var prev:=Vector3.ZERO
	for side:int in 2:
		var start:=s.points.size()
		var rows:=4 if side==0 else 1
		var c:=DUSK.srgb_to_linear() if side==0 else UNDER.srgb_to_linear()
		if side:c.a=.8
		for j:int in rows+1:
			var v:=float(j)/rows
			for i:int in cols+1:
				var u:=float(i)/cols*2.-1.
				var bend:=pow(absf(u),4.9)*pow(1.-v,2.15)
				var p:=Vector3(cx+u*(half+.18*bend-.4*v),y+rise*v*(.46+.54*v)+lift*bend-side*.12,z+v*depth-.23*bend)
				s.add(p,Vector2(p.x,v*depth),Vector3.UP,c)
				if side==0 and j==0:
					if i>0:
						_trim(prev,p,.18,.17,2.52 if accent else 1.86)
						if accent:
							b.beam(prev-Vector3.UP*.175,p-Vector3.UP*.175,.125,.042,P.LED,AMBER,1,1.64)
					prev=p
			if side==0:
				for idx:int in [start+j*(cols+1),start+j*(cols+1)+cols]:
					if j==0:
						var dir:=Vector3(signf(s.points[idx].x-cx),0,-1).normalized()
						if accent:_finial(s.points[idx],dir,.59)
					else:
						b.beam(s.points[idx-cols-1],s.points[idx],.135,.126,P.METAL,RIDGE)
						b.beam(s.points[idx-cols-1]+Vector3.UP*.075,s.points[idx]+Vector3.UP*.075,.057,.048,P.LED,AMBER,1,1.73)
		_finish(s,start,cols,rows,Vector3.UP if side==0 else Vector3.DOWN)
	var count:int=ceili(half*7.64)
	for i:int in count:
		var u:=(float(i)+.5)/count*2.-1.
		var bend:=pow(absf(u),4.9)
		var p:=Vector3(cx+u*(half+.18*bend),y+lift*bend+.106,z-.23*bend-.04)
		if i%3==0:
			b.post(p,.061,.15,P.METAL,RIDGE,2,Basis(Vector3.RIGHT,PI*.5))

func attic(c:Vector3,w:float,d:float,h:float,lit:bool=true)->void:
	# A short inhabited lantern storey separates the two hipped crowns.
	b.box(c+Vector3.UP*h*.5,Vector3(w,h,d),P.CEDAR,Work.WINE)
	for k:int in 4:
		var ang:=PI*.5*k
		var basis:=Basis(Vector3.UP,ang)
		var length:=d if k%2 else w
		var back:=w if k%2 else d
		var p:=c+basis*Vector3(0,h*.52,-back*.5-.05)
		var cols:=maxi(2,roundi(length/2.5))
		var size:=length/cols
		for j:int in cols:
			var loc:=p+basis*Vector3((j+.5)*size-length*.5,0,0)
			b.box(loc,Vector3(size-.24,h*.69,.12),P.GLASS,Color("ffc16a"),0,basis,.89 if lit else .27)
			b.box(loc+basis*Vector3(size*.5,0.,-.12),Vector3(.2,h,.24),P.WOOD,Work.VER,0,basis)
		b.box(p+basis*Vector3(0,-h*.37,-.13),Vector3(length,.055,.12),P.LED,AMBER,0,basis,2.1)
	hip(c+Vector3.UP*(h-.13),w+2.55,d+2.15,clampf(w*.245,1.74,3.8),.74)
