extends Node3D
## Small three-storey sightseeing vessel. Local -Z is the bow.
const Craft=preload("res://scripts/craft.gd")
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const Y:=Vector3.UP
const GOLD:=Color("ffbc53")
const PALE:=Color("ffe8bb")
const GREY:=Color("e2d9c8")
const RED:=Color("b63518")
const IRON:=Color("1c2a2d")
const ROSE:=Color("672821")
const VARNISH:=Color("a8462c")
const BRASS:=Color("dc9851")
const TIMBER:=Color("864623")
const GLASS:=Color("274651")
var q:=Craft.new(self,true)
func prepare(title:String):
	_shell()
	_salons()
	_bridge()
	_crown()
	_rigging(title)
	q.finish()
func adopt(n:Node3D):
	# Shallow graphical duplicate, including the original materials.
	for child in get_children():
		var copy=child.duplicate(0)
		n.add_child(copy)
		if copy is GeometryInstance3D:copy.visibility_range_begin=0.
func update_time(dark:float):
	q.time(dark)
func _shell():
	var edges:=[[-22.81,.201],[-22.33,1.64],[-21.51,2.67],[-20.24,3.53],[-18.73,4.17],[-16.62,4.677],[-13.4,4.85],[-9.,4.9],[16.7,4.9],[19.18,4.58],[20.32,3.96],[20.85,3.43]]
	var keel:=[[-1.54,.655,.683],[-.22,.86,.82],[.235,.93,.87],[1.2,.998,1.],[1.51,1.,1.]]
	var hull:=q.mat("paint").duplicate()
	hull.cull_mode=BaseMaterial3D.CULL_DISABLED
	var v:=PackedVector3Array()
	var colors:=PackedColorArray()
	var triangles:=PackedInt32Array()
	for s:float in [-1.,1.]:
		for j in edges.size():
			var e:Array=edges[j]
			var span:float=e[1]
			var z:float=e[0]
			var sheer:=pow(maxf(.0,(-z-13.)/10.),2.)*.38
			for k in keel.size():
				var layer:Array=keel[k]
				var pt:=Vector3(span*s*layer[1],float(layer[0])+sheer,z*(layer[2] if z<0. else 1.))
				v.append(pt)
				colors.append([IRON,Color("132e48"),Color("452837"),Color("b93222"),Color("892b1b")][k])
				if k>0 and j>0:
					var l:=v.size()-1
					var a:=l-keel.size()
					triangles.append_array(PackedInt32Array([a-1,a,l,a-1,l,l-1]))
			if j>0:
				var before:Array=edges[j-1]
				var rise:=pow(maxf(.0,(-float(before[0])-13.)/10.),2.)*.38
				var a:=Vector3(before[1]*s,1.5+rise,before[0])
				var b:=Vector3(span*s,1.5+sheer,z)
				q.beam(a,b,.163,.186,IRON,"paint")
				q.tube(a+Y*.118,b+Y*.118,.027,GOLD,"glow")
				q.beam(a-Y*.318,b-Y*.318,.113,.133,GREY,"paint")
				q.beam(a-Y*.432,b-Y*.432,.08,.062,Color("ff6a32"),"strip")
				q.tube(a-Y*.852,b-Y*.852,.065,IRON)
		for k in range(9):
			var p:=Vector3(4.893*s,.951,-12.5+3.88*k)
			q.tube(p-X*s*.14,p+X*s*.13,.179,IRON)
			q.tube(p,p+X*s*.14,.125,Color("f4bb71"),"window")
		for k in range(-2,4):
			var p:=Vector3(4.99*s,.993,5.*k+.37)
			q.tube(p-Y*.48,p+Y*.468,.171,IRON)
			for j:float in [-.28,.21]:
				q.tube(p+Y*j,p+Y*(j+.054),.182,Color("cca856"))
		q.tube(Vector3(s*3.37,1.56,-17.),Vector3(s*3.37,2.26,-17.),.19,IRON)
		q.tube(Vector3(s*3.37,2.18,-17.),Vector3(s*3.37,2.29,-17.),.26,BRASS)
		q.signboard("渝  026",Vector3(s*4.872,1.,-13.6),s*PI*.5,.377,GOLD,true)
	q.box(Vector3(0.,.515,20.83),Vector3(6.9,2.03,.17),RED,"paint")
	q.surface(v,triangles,hull,colors)
	# The foredeck follows the sheer of the gunwale.
	v.clear();triangles.clear();colors.clear()
	for i in edges.size():
		var e:Array=edges[i]
		var y:=1.49+pow(maxf(.0,(-float(e[0])-13.)/10.),2.)*.38
		for side:float in [-1.,1.]:
			v.append(Vector3(side*e[1],y,e[0]))
			colors.append(Color("8f7252"))
		if i>0:
			var a:=i*2
			triangles.append_array(PackedInt32Array([a-2,a,a-1,a-1,a,a+1]))
	q.surface(v,triangles,hull,colors)
func _rail(a:Vector3,b:Vector3,close:=false):
	var n:=ceili(a.distance_to(b)/1.34)
	var t:=(b-a).normalized()
	for h:float in [.12,.27,.63,.77,1.04]:
		q.beam(a+Y*h,b+Y*h,.057,.054,RED if h<1. else BRASS,"paint")
	q.tube(a+Y*1.063,b+Y*1.063,.013,GOLD,"strip")
	for j in n+1:
		var p:=a.lerp(b,float(j)/n)
		q.box(p+Y*.545,Vector3(.073,1.09,.074),ROSE,"paint")
		q.ball(p+Y*1.116,Vector3(.088,.109,.088),BRASS,"paint")
		if j==n:break
		var m:=a.lerp(b,(j+.5)/n)+Y*.449
		for s:float in [-1.,1.]:
			q.beam(m-t*s*.219+Y*.176,m+t*s*.219-Y*.177,.029,.031,BRASS,"paint",false,74.)
			if close:
				var l:=m+t*s*.259
				q.beam(l,l-t*s*.235+Y*.175,.043,.04,VARNISH,"paint",false,74.)
				q.beam(l,l-t*s*.235-Y*.175,.043,.04,VARNISH,"paint",false,74.)
func _wheel(p:Vector3,s:float):
	for j in 16:
		var a:=j*TAU/16.
		var b:=(j+1)*TAU/16.
		q.tube(p+(Z*sin(a)+Y*cos(a))*.313,p+(Z*sin(b)+Y*cos(b))*.313,.069,GREY if (j%4==0) else Color("f34816"),"paint",96.)
	q.tube(p+Y*.319,p+Y*.56-X*s*.1,.014,IRON)
func _salons():
	for j in 2:
		var y:=1.51+j*2.935
		var high:=y+2.822
		var d:=3.477 if j==0 else 3.619
		q.box(Vector3(.0,y+1.34,1.19),Vector3(d*2.,2.7,29.23),GLASS,"glass")
		q.box(Vector3(.0,y+.313,1.19),Vector3(d*2.+.071,.63,29.62),GREY,"paint")
		q.box(Vector3(.0,high,1.36),Vector3(9.64,.214,34.39),GREY,"paint")
		q.box(Vector3(.0,high+.121,1.36),Vector3(9.5,.04,34.24),Color("80503a"))
		q.box(Vector3(.0,high-.207,1.36),Vector3(9.77,.149,34.61),ROSE,"paint")
		for side:float in [-1.,1.]:
			var outer:=X*4.8*side
			q.box(outer+Y*(high-.147)+Z*1.36,Vector3(.197,.078,34.53),GOLD,"glow")
			q.box(X*side*(d+.075)+Y*(y+2.51)+Z*1.,Vector3(.186,.224,29.84),GREY,"paint")
			_rail(outer+Y*y-Z*15.71,outer+Y*y+Z*18.58)
			for k in range(14):
				var z:=-12.483+2.111*k
				var frame:=Vector3(side*d,y+1.49,z)
				var col:=Color("cc7541") if k%4==2 else Color("e8bb86")
				q.box(frame+X*side*.043,Vector3(.095,1.691,1.823),col.darkened(.29 if k%3 else .06),"window")
				for z1:float in [-.944,.0,.941]:
					q.box(frame+X*side*.097+Z*z1,Vector3(.103,1.767,.063),ROSE,"paint")
				q.box(frame+Y*.43+X*side*.114,Vector3(.107,.044,1.906),IRON,"paint")
				q.box(frame-Z*.951,Vector3(.383,2.704,.237),GREY if k%3==0 else RED,"paint")
				q.box(frame+X*side*.65+Y*1.093,Vector3(.223,.078,.389),PALE,"lamp")
				if k%2==0:
					var lantern:=Vector3(side*4.58,y+2.199,z)
					q.tube(lantern+Y*.236,lantern+Y*.561,.02,IRON)
					q.ball(lantern,Vector3(.468,.46,.467),Color("f2350e"),"glow")
					q.tube(lantern-Y*.219,lantern-Y*.437,.043,GOLD,"strip",165.)
					q.tube(lantern+Y*.219,lantern+Y*.246,.087,BRASS)
			for z:float in [-9.,7.,14.]:_wheel(Vector3(side*4.94,y+.684,z),side)
			for z:float in [-14.93,17.1]:
				var p:=Vector3(4.43*side,y,z)
				q.tube(p,p+Y*2.85,.151,RED,"paint")
				q.box(p+Y*2.35,Vector3(.481,.562,.5),RED,"paint")
		for side:float in [-1.,1.]:
			var z:=-13.47 if side<0 else 15.91
			var p:=Vector3(0.,y+1.53,z)
			q.box(p,Vector3(6.99,1.854,.072),GLASS,"glass")
			for k in range(-3,4):
				q.box(p+X*k+Z*side*.041,Vector3(.053,1.833,.062),GREY,"paint")
			_rail(Y*y+Z*(-15.71 if side<0 else 18.58)-X*4.77,Y*y+Z*(-15.71 if side<0 else 18.58)+X*4.77)
			q.box(Y*(high-.113)+Z*(-15.937 if side<0 else 18.665),Vector3(9.82,.096,.092),GOLD,"glow")

func _roof(p:Vector3,span:float,depth:float,height:float):
	var coords:=PackedVector3Array()
	var colors:=PackedColorArray()
	var idx:=PackedInt32Array()
	var lacquer:=q.mat("paint").duplicate()
	lacquer.cull_mode=BaseMaterial3D.CULL_DISABLED
	for k in 4:
		var unit:=Basis(Y,PI*.5*k)
		var across:=depth if k%2 else span
		var d:=span if k%2 else depth
		var rays:=ceilf(across*8.)
		var ridge:=maxf(.08,across-d)
		for j in int(rays)+1:
			var t:=float(j)/rays*2.-1.
			var start:=p+unit*Vector3(t*across,pow(absf(t),6.)*.356,d)
			var end:=p+unit*Vector3(t*ridge,height,maxf(.0,d-across))
			var mid:=start.lerp(end,.67)-Y*height*.151
			var c:=Color("db9451").darkened(.104 if j%2==0 else 0.)
			coords.append_array(PackedVector3Array([start,mid,end]))
			colors.append_array(PackedColorArray([c.lightened(.12),c,c]))
			if j>0:
				var a:=coords.size()-3
				idx.append_array(PackedInt32Array([a-3,a,a-2,a-2,a,a+1,a-2,a+1,a-1,a-1,a+1,a+2]))
				var prev:=coords[a-3]
				q.beam(start-Y*.086,prev-Y*.086,.131,.159,ROSE,"paint")
				q.beam(start,prev,.152,.061,GOLD,"glow")
			if j%2==0:
				q.tube(start,mid,.039,BRASS,"paint",112.)
				q.tube(mid,end,.035,BRASS,"paint",112.)
			if j==0:
				q.tube(start,mid,.076,GOLD,"strip")
				q.tube(mid,end,.075,GOLD,"strip")
				q.tube(start,start+Y*.236+unit*Vector3(-.116,0,.163),.054,GOLD,"strip")
	q.surface(coords,idx,lacquer,colors)
func _bridge():
	for side:float in [-1.,1.]:
		var a:=Vector3(side*4.733,7.39,-15.737)
		var b:=a+Z*34.172
		_rail(a,b,true)
		_wheel(a+Z*3.1+Y*.684,side)
		_wheel(a+Z*24.89+Y*.684,side)
		var p:=Vector3(side*1.37,7.412,-6.66)
		q.box(p+Y*1.186,Vector3(.168,2.37,4.19),GREY,"paint")
		q.box(p+Y*1.48+X*side*.11,Vector3(.074,1.3,3.793),GLASS,"glass")
		for j in range(-2,3):
			q.box(p+Y*1.493+X*side*.153+Z*j*.786,Vector3(.095,1.38,.065),IRON,"paint")
		for k in range(-13,17):q.box(X*side*4.055+Z*k+Y*7.346,Vector3(1.28,.025,.021),TIMBER,"base",false,0.,71.)
		q.box(p+Y*1.69+X*side*1.44,Vector3(.21,.32,1.13),Color("eb301d") if side<0 else Color("6effaf"),"lamp")
	for z:float in [-15.747,18.429]:
		var p:=Y*7.384+Z*z
		_rail(p-X*4.77,p+X*4.77,true)
		q.box(p+Y*.048,Vector3(9.581,.086,.147),RED,"paint")
	var house:=Vector3(0.,7.38,-6.73)
	q.box(house+Y*.452,Vector3(2.91,.906,4.43),GREY,"paint")
	q.box(house+Y*1.49,Vector3(2.912,1.289,4.42),GLASS,"glass")
	q.box(house+Y*2.296,Vector3(3.09,.341,4.584),ROSE,"paint")
	for a:float in [-1.,1.]:
		for j in range(-2,3):
			q.box(house+Y*1.517+Z*2.25*a+X*.71*j,Vector3(.093,1.31,.085),GREY,"paint")
	_roof(house+Y*2.428,2.38,3.19,.977)
	for i in range(-13,14):
		q.box(X*i*.346+Y*7.352+Z*1.344,Vector3(.011,.01,34.),Color("462615"),"base",false,0.,89.)
func _crown():
	var top:=Y*7.357+Z*1.127
	for rear:float in [.0,11.25]:
		var post:=top+Z*rear
		_roof(post+Y*2.59,4.049,4.32,1.076)
		if rear==.0:
			q.box(post+Y*3.8,Vector3(3.09,.812,3.28),Color("bc8139"),"window")
			_roof(post+Y*4.304,2.1,2.19,.72)
			q.ball(post+Y*5.123,Vector3(.296,.412,.296),BRASS,"paint")
		for s:float in [-1.,1.]:
			for j:float in [-1.,1.]:
				var p:=post+Z*j*3.316+X*s*3.214
				q.tube(p,p+Y*2.674,.125,RED,"paint")
				q.tube(p,p+Y*.345,.189,Color("6d6057"))
				for high:float in [.547,2.18]:q.tube(p+Y*high,p+Y*(high+.071),.153,GOLD,"paint")
				q.beam(p+Y*1.964,p+Y*2.614-X*s*.707,.093,.098,TIMBER,"paint")
				q.beam(p+Y*1.964,p+Y*2.614-Z*j*.707,.094,.1,TIMBER,"paint")
				var seat:=post+X*1.81*s+Z*j*1.853
				q.tube(seat,seat+Y*.719,.067,IRON)
				q.tube(seat+Y*.715,seat+Y*.773,.51,TIMBER,"paint")
				q.tube(seat+Y*2.319,seat+Y*2.41,.223,PALE,"lamp")
				for d:float in [-1.,1.]:
					var stool:=seat+Z*d*.783
					q.box(stool+Y*.431,Vector3(.474,.08,.394),VARNISH,"paint",false,0.,79.)
					q.box(stool+Y*.308,Vector3(.316,.294,.253),TIMBER,"paint",false,0.,79.)
					q.box(stool+Y*.701+Z*d*.184,Vector3(.471,.526,.066),ROSE,"paint",false,0.,79.)
			q.beam(post+X*3.231*s+Y*2.413-Z*3.837,post+X*3.231*s+Y*2.413+Z*3.837,.316,.282,RED,"paint")
			q.box(post+Y*2.617+X*s*2.07,Vector3(3.9,.081,7.539),Color("6b3d24"))
func _rigging(title:String):
	for s:float in [-1.,1.]:
		var pipe:=Vector3(1.16*s,7.42,-10.29)
		q.tube(pipe,pipe+Y*5.79,.058,IRON)
		for height:float in [3.81,4.708,5.52]:
			q.tube(pipe+Y*height-X*.498,pipe+Y*height+X*.498,.024,IRON)
			q.tube(pipe+Y*height+X*.471,pipe+Y*(height+.108)+X*.471,.05,PALE,"lamp")
		q.tube(pipe,pipe+Y*1.41,.141,GREY,"paint")
		for z:float in [-.339,.336]:
			q.tube(pipe+Y*1.113,pipe+Y*.104+Z*z,.03,IRON)
		var sign:=Vector3(s*3.563,10.91,12.658)
		for side:float in [-1.,1.]:
			q.tube(sign-Y*.98+Z*side*2.13,sign+Y*.539+Z*side*2.13,.042,IRON)
			q.tube(sign+Y*.535-Z*2.13,sign+Y*.535+Z*2.13,.042,GOLD,"strip")
		q.box(sign,Vector3(.106,.987,4.27),RED,"paint")
		q.signboard(title,sign+X*.075*s,PI*.5*s,.773,PALE,true,515.)
		for j in range(21):
			var a:=j/20.
			var p:=pipe+Y*3.023+Z*a*24.01+X*2.064*s
			p.y-=sin(a*PI*3.)*.36
			q.ball(p,Vector3.ONE*.123,GOLD,"lamp")
	var mast:=Vector3(0.,7.41,17.95)
	q.tube(mast,mast+Y*3.59,.052,IRON)
	q.ball(mast+Y*3.634,Vector3.ONE*.172,PALE,"lamp")
	q.box(Y*5.934+Z*15.984,Vector3(5.106,.914,.114),RED,"paint")
	q.signboard(title+"  /  重 庆",Y*5.923+Z*16.049,.0,.447,GOLD,true,282.)
