extends RefCounted
## Shallow-draught pavilion boat. Build one set of reusable meshes for
## each colour scheme, with a flared clinker hull and swept stem posts.
const Kit=preload("res://scripts/summer_eaves.gd")
const Paint=preload("res://scripts/summer_eaves_paint.gd")
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const U:=Vector3.UP
const S:=[-1.,1.]
var kit:=Kit.new()
var g:Geo
var d:Geo
var f:Geo

func launch(owner:Node3D,h,royal:bool)->Node3D:
	var root:=Node3D.new()
	root.name="KunmingBarge" if royal else "FuhaiBarge"
	owner.add_child(root)
	kit.install(root,h)
	g=kit.g
	d=kit.d
	f=kit.f
	_bottom(royal)
	_roof(royal)
	_furniture(royal)
	kit.batch("Barge",363.,86.,36.)
	kit.finish()
	for obj in root.get_children():
		if obj is StaticBody3D and not obj.get_child_count():obj.free()
	return root

func _edge(t:float,l:float,sign0:float)->Vector3:
	var x:=1.654*(1.-.977*pow(absf(t),4.67))
	var lip:=.378*pow(absf(t),4.28)
	var h:=lerpf(-.616,.654,l)+lip
	var flare:=.691+.309*sin(1.49*l)
	return Vector3(sign0*x*flare,h,t*(6.557+.487*l))

func _bottom(royal:bool)->void:
	for i in 34:
		var a:=i/17.-1.
		var b:=(i+1)/17.-1.
		for s:float in S:
			for l in 8:
				var y:=float(l)*.125
				var p:=_edge(a,y,s)
				var q:=_edge(b,y,s)
				var r:=_edge(b,y+.125,s)
				var t:=_edge(a,y+.125,s)
				var key:="indigo" if l==0 or l==1 else ("oxblood" if royal else "nut")
				if s<0.:g.quad(key,q,p,t,r)
				else:g.quad(key,p,q,r,t)
				if l>=4:
					var j:=s*.015*X
					d.cyl_between("nut" if l!=6 else "inlay",p+j,q+j,.018 if l!=6 else .029,6)
			var p:=_edge(a,1.,s)
			var q:=_edge(b,1.,s)
			g.cyl_between("gold" if royal else "oak",p,q,.061,8)
			if i<8 or i>=26:
				d.cyl_between("rouge",p+U*.458,q+U*.458,.042,8)
				d.cyl_between("pine",p+U*.21,q+U*.21,.024,6)
				d.cyl_between("nut",p,p+U*.474,.033,7)
		var p:=_edge(a,1.,1.)
		var q:=_edge(b,1.,1.)
		var r:=_edge(b,1.,-1.)
		var t:=_edge(a,1.,-1.)
		g.quad("oak",t,p,q,r)
		d.cyl_between("nut",p,t,.011,6)
	for s:float in S:
		var stem:=_edge(s,1.,1.)
		g.cyl_between("rouge",stem-Z*.31*s-U*.691,stem+Z*.06*s+U*.505,.1,9)
		d.sphere("gold",.101,stem+Z*.05*s+U*.528,1.31,12,6)
		for i in [-1,1]:
			var p:=Vector3(.571*s,.779,4.79*i)
			g.cyl("nut",.053,.061,.327,p,9)
			for j in 5:f.torus("oak",.074,.013,p+U*(.042*j+.067),Basis.IDENTITY,10,4)
		for j in 4:
			var at:=Vector3(1.699*s,.307,(j-1.5)*1.938)
			d.torus("soot",.222,.069,at,Basis(U,PI*.5),20,7)
			for i in S:
				d.cyl_between("oak",at+U*.204,at+U*.477+Z*i*.176,.013,6)

func _roof(royal:bool)->void:
	var post:="rouge" if royal else "nut"
	var crown:="yellow" if royal else "grey"
	for s:float in S:
		kit.begin(Vector3.ZERO,PI*.5*s)
		for j in 6:
			var x:=(j-2.5)*1.534
			var b:=X*x+Z*1.412
			kit.post(b+U*.661,2.344,.063,post,false)
			d.cyl("gold",.079,.079,.066,b+U*1.242,9)
			d.cyl("gold",.079,.079,.028,b+U*2.552,9)
			if j==5:continue
			kit.beam(b+X*.767+U*2.86,1.546,.23,8+j%4,.107)
			kit.queti(b+U*2.728,1,.347)
			kit.queti(b+X*1.534+U*2.728,-1,.347)
			if j==2:continue
			g.box(post,Vector3(1.543,.083,.087),b+X*.767+U*1.351)
			g.box("jade",Vector3(1.524,.092,.101),b+X*.767+U*.768)
			for k in 8:
				var c:=b+U*1.059+X*(k*.176+.149)
				d.box(post,Vector3(.027,.508,.043),c)
				if k%2==0:
					for a:float in S:
						f.cyl_between("gold",c+U*.223*a,c+X*.087,.012,5)
						f.cyl_between("gold",c+X*.087,c+X*.176+U*.223*a,.012,5)
		kit.end()
		kit.begin(Vector3.ZERO,0. if s>0. else PI)
		kit.beam(Vector3(0.,2.854,3.835),2.93,.286,2,.131)
		for a:float in S:
			var p:=Vector3(a*1.187,2.443,4.076)
			g.sphere("red",.164,p,1.28,12,7)
			for v in 10:
				var axis:=Vector3(cos(v*TAU/10.),0.,sin(v*TAU/10.))
				for i in 7:
					var t0:=i*PI/7.
					var t1:=(i+1)*PI/7.
					f.cyl_between("inlay",p+axis*.165*sin(t0)+U*.209*cos(t0),p+axis*.165*sin(t1)+U*.209*cos(t1),.0047,4)
			for v in S:g.cyl("gold",.069,.078,.049,p+U*(v*.198-.024),9)
			d.cyl("red",.031,.061,.176,p-U*.404,8)
			d.cyl("nut",.015,.018,.47,p+U*.215,6)
		kit.end()
	g.box("pine",Vector3(3.01,.123,7.97),U*3.038)
	for i in 6:
		for j in 2:
			f.card("paint",Vector3((j-.5)*1.453,2.971,(i-2.5)*1.297),X,Z,.706,.631,Paint.region(14,(j+2*i)%4))
	kit.begin(U*3.146,PI*.5)
	kit.hip(Vector3.ZERO,4.42,1.82,.934,crown)
	kit.end()

func _furniture(royal:bool)->void:
	for s:float in S:
		for b:float in S:
			var p:=Vector3(1.134*s,1.03,2.366*b)
			for k in 4:g.box("oak",Vector3(.092,.081,2.67),p+X*(k-1.5)*.104)
			for a:float in S:
				d.box("nut",Vector3(.319,.373,.093),p-U*.191+Z*1.161*a)
			var at:=Vector3(1.442*s,1.301,2.946*b)
			var rot:=Basis(U,PI*.5)
			d.torus("rouge",.294,.071,at,rot,24,7)
			for j in 4:
				var c:=j*PI*.5
				var v:=U*cos(c)+Z*sin(c)
				f.cyl_between("marble",at+v*.293-Z*.033*sin(-c+PI*.5)-U*.033*sin(c),at+v*.293+Z*.033*cos(c)+U*.033*sin(c),.074,8)
		var key:="gold" if royal else "patina"
		g.box("oak",Vector3(.88,.079,.648),Vector3(0,1.292,2.344*s))
		g.cyl("nut",.087,.163,.618,Vector3(0,.65,2.344*s),10)
		for j in S:
			var p:=Vector3(.211*j,1.336,2.344*s)
			f.cyl(key,.083,.091,.009,p,13)
			f.cyl("marble",.052,.038,.086,p+U*.008,13)
			f.cyl("nut",.048,.048,.008,p+U*.094,13)
