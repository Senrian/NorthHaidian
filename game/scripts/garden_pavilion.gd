extends Node3D
## Fuhai and the small pond near Lion Grove. The original water plane, paths
## and invisible waterline barriers belong to the street cache.
const Kit=preload("res://scripts/summer_eaves.gd")
const Paint=preload("res://scripts/summer_eaves_paint.gd")
const SIDES:=[-1.,1.]
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const U:=Vector3.UP
var kit:=Kit.new()
var g:Geo
var d:Geo
var f:Geo
var h

func install(hub)->void:
	h=hub
	name="LakePavilions"
	kit.install(self,h)
	g=kit.g
	d=kit.d
	f=kit.f
	_isle()
	_island_path()
	_lion()
	_dock(false)
	_dock(true)
	kit.finish()
	h.action("lion_rest",Vector3(-506.02,1.15,6.96),2.24,"在榭中倚栏看叠石",_rest)
	h.action("sea_island",Vector3(-469.8,1.74,86.5),2.6,"坐在水榭里听风",_islet_view)

func _rest()->void:
	h.sit(Vector3(-506.2,1.643,6.312),Vector3(-533.,1.98,-10.))
	h.player.camera.fov=43.

func _islet_view()->void:
	h.sit(Vector3(-469.61,1.97,86.18),Vector3(-459.,.931,47.))

func _isle()->void:
	# A central eight-sided pavilion, flanked by two low white screen walls.
	kit.begin(Vector3(-468.,.588,92.),PI)
	for i in 3:
		var r:=8.55-.19*i
		g.cyl("stone" if i!=1 else "blocks",r,r+.022,.173,U*(-.514+i*.171),8,PI*.125)
	g.cyl("flag",8.19,8.19,.042,U*-.029,8,PI*.125)
	for j in 8:
		kit.begin(Vector3.ZERO,j*PI*.25)
		var st:=5.283
		var corner:=st*.41421356
		kit.post(Vector3(-corner,0.,st),4.442,.193,"rouge",false)
		kit.beam(Vector3(0.,4.236,st),corner*2.,.497,8+(j%4),.251)
		kit.dougong(Vector3(-corner,4.51,st),.717)
		for i in [-1,0,1]:kit.dougong(Vector3(corner*i*.456,4.51,st),.513)
		for s:float in SIDES:
			kit.queti(Vector3(s*(corner-.094),3.904,st),-s,.82)
		if j%2==1:
			_bench(Vector3(.0,.0,st),corner*1.82,.0)
			kit.rail(Vector3(-3.106,0.,7.113),Vector3(3.106,0.,7.113),1.52,.827,false)
		if j%2==0:
			for s:float in SIDES:
				kit.rail(Vector3(s*3.09,0,7.113),Vector3(s*1.67,.0,7.113),1.52,.827,false)
			if j==0:
				kit.stairs(Vector3(0,-.188,8.96),Vector3(0,.006,8.126),3.28,2,false,-.389)
				kit.box(Vector3(0,-.112,7.818),Vector3(3.28,.232,.741))
				g.box("flag",Vector3(3.28,.227,.742),Vector3(0,-.11,7.818))
			else:
				kit.stairs(Vector3(0,-.489,8.994),Vector3(0,.006,7.803),3.202,3,false,-.534)
			kit.plaque(Vector3(0.,3.775,st+.236),"蓬岛瑶台",2.326,.729)
		d.box("pine",Vector3(4.33,.964,.284),Z*3.77+U*6.167)
		d.box("indigo",Vector3(4.36,.213,.304),Z*3.77+U*6.624)
		kit.beam(Vector3(0.,6.522,3.958),3.286,.357,j,.159)
		for v in 8:
			d.box("red",Vector3(.072,.826,.109),Vector3((v-3.5)*.416,6.19,3.951))
		kit.end()
	g.cyl("rouge",4.24,4.24,.557,U*5.946,8,PI*.125)
	g.cyl("oak",5.812,5.812,.19,U*4.569,8,PI*.125)
	for j in 3:
		for k in 3:
			d.card("paint",Vector3((j-1)*2.347,4.549,(k-1)*2.347),X,Z,1.157,1.157,Paint.region(14,(j+2*k)%4))
	kit.octagon(U*5.332,6.951,3.897,1.102,"grey","dark",.94)
	kit.octagon(U*7.438,5.415,.0,3.121,"grey","grey",.927)
	kit.finial(U*10.542,.669,"gold")
	kit.end()
	kit.batch("IslePavilion",594.,143.,41.)
	for s:float in SIDES:
		kit.begin(Vector3(-468.+s*12.,.147,93.41),s*.153)
		_screen(7.16,2.234)
		kit.end()
	kit.batch("WhiteGables",410.,116.,35.)

func _island_path()->void:
	# The legacy wall was on the waterline at the mainland. Keep a new
	# guard on the island as well, including the sides of the landing.
	kit.begin(Vector3(-468.,.0,92.))
	for j in 64:
		var a:=TAU*j/64.
		var b:=TAU*(j+1)/64.
		var p:=Vector3(cos(a)*21.63,.0,sin(a)*13.73)
		var q:=Vector3(cos(b)*21.63,.0,sin(b)*13.73)
		if absf((p.x+q.x)*.5)<2.16 and p.z<0.:continue
		kit.box((p+q)*.5+U*1.331,Vector3(.314,3.178,p.distance_to(q)+.18),atan2(q.x-p.x,q.z-p.z))
	kit.cylinder(U*-.146,7.818,.74)
	kit.cylinder(U*-.146,21.55,.252)
	for side:float in SIDES:
		kit.box(Vector3(side*12.,1.122,1.4),Vector3(7.17,2.39,.34),side*.153)
		kit.box(Vector3(side*2.526,.74,-12.94),Vector3(.158,1.589,2.729))
		kit.box(Vector3(side*2.329,.73,-11.23),Vector3(.226,1.65,1.39))
		kit.box(Vector3(side*1.972,.753,-9.21),Vector3(.22,1.72,2.775))
		kit.box(Vector3(side*5.62,1.301,-57.993),Vector3(5.38,2.862,.496))
	for j in 8:
		kit.begin(Vector3.ZERO,j*PI*.25)
		kit.cylinder(Vector3(5.283*.414214,.553,5.283),.197,4.38)
		if j%2==1:kit.box(Vector3(0,1.037,5.32),Vector3(3.95,.994,.535))
		kit.end()
	g.box("stone",Vector3(5.18,.36,6.37),Vector3(.0,.178,-11.918))
	for j in 23:
		g.box("oak",Vector3(5.137,.093,.267),Vector3(0,.364,-14.934+.272*j))
	for side:float in SIDES:
		kit.rail(Vector3(side*2.531,.398,-15.066),Vector3(side*2.531,.398,-8.877),1.31,.824)
	kit.box(Vector3(0,.126,-11.937),Vector3(5.18,.561,6.421))
	kit.box(Vector3(0,.561,-15.127),Vector3(5.3,1.202,.151))
	g.box("stone",Vector3(4.021,.275,1.857),Vector3(0,.261,-8.126))
	kit.box(Vector3(0,.178,-8.112),Vector3(4.09,.426,1.872))
	kit.end()
	kit.batch("IsleWalk",312.,122.,36.)

func _screen(span:float,height:float)->void:
	for s:float in SIDES:
		var w:=span*.5-.785
		var pos:=s*(.78+w*.5)*X
		g.box("marble",Vector3(w,height,.32),pos+U*height*.5)
		g.box("blocks",Vector3(w,.43,.386),pos+U*.204)
		for i in 6:
			var right:=span*.5-.11*i
			g.box("marble",Vector3(.111,.072,.325),X*right*s+U*(height+i*.069))
	for ix in 2:
		g.box("marble",Vector3(1.567,.392,.32),U*(.195+ix*(height-.392)))
	for i in 24:
		var a:=i*TAU/24.
		var b:=(i+1)*TAU/24.
		var n1:=Vector3(cos(a),sin(a),0.)
		var n2:=Vector3(cos(b),sin(b),0.)
		var center:=U*height*.5
		var p1:=center+n1*.746
		var p2:=center+n2*.746
		var q1:=center+n1*(.792/maxf(absf(n1.x),absf(n1.y)))
		var q2:=center+n2*(.792/maxf(absf(n2.x),absf(n2.y)))
		for s:float in SIDES:
			var side:=Z*.16*s
			g.quad("marble",p1+side,p2+side,q2+side,q1+side)
			g.quad("marble",p1+side,q1+side,q2+side,p2+side)
			d.cyl_between("slate",p1+side,p2+side,.064,7)
		g.quad("stone",p1-Z*.16,p2-Z*.16,p2+Z*.16,p1+Z*.16)
	for s:float in SIDES:
		for i in 46:
			var x:=(i-22.5)*span/46.
			var height0:=height+.107+.257*pow(absf(x)*2./span,7.)
			d.cyl_between("slate",Vector3(x,height0+.091,.0),Vector3(x,height0-.043,s*.335),.088,7)
		g.box("slate",Vector3(span,.161,.446),U*(height+.022)+Z*.127*s)

func _lion()->void:
	kit.begin(Vector3(-505.,.166,5.))
	g.box("stone",Vector3(6.688,.17,6.688),-U*.094)
	g.box("flag",Vector3(6.624,.061,6.624),U*-.03)
	kit.box(U*-.085,Vector3(6.68,.17,6.68))
	for a in 4:
		kit.begin(Vector3.ZERO,a*PI*.5)
		kit.post(Vector3(2.85,0.,2.85),3.521,.172,"red",false)
		kit.beam(Vector3(0,3.329,2.85),5.704,.488,a,.247)
		for s:float in SIDES:
			kit.queti(Vector3(2.684*s,3.,2.85),-s,.963)
		for i in 4:kit.dougong(Vector3((i-1.5)*1.898,3.6,2.85),.82)
		if a in [0,3]:
			_bench(Vector3(.0,.0,2.85),5.228,.0)
			kit.box(Vector3(0,.443,2.85),Vector3(5.434,.78,.4))
		else:
			kit.stairs(Vector3(0,-.162,3.735),Vector3(0,.0,3.132),4.782,1,false,-.187)
		if a==2:kit.plaque(Vector3(.0,2.938,3.018),"狮子林",1.927,.731)
		kit.end()
	for i in 3:
		for j in 3:
			d.card("paint",Vector3((i-1)*1.91,3.657,(j-1)*1.91),X,Z,.948,.948,Paint.region(14,(i+j)%4))
	g.box("pine",Vector3(5.98,.123,5.98),U*3.74)
	kit.hip(U*4.031,3.832,3.832,2.821,"green")
	kit.finial(U*6.834,.504)
	kit.end()
	kit.batch("LionPavilion",335.,133.,56.)

func _bench(p:Vector3,width:float,yaw:float)->void:
	kit.begin(p,yaw)
	g.box("rouge",Vector3(width,.115,.443),U*.434)
	for i in 12:
		var x:=(i-5.5)*width/12.
		d.cyl_between("red",X*x+U*.451+Z*.149,X*x+U*.94+Z*.335,.043,7)
	d.cyl_between("rouge",Vector3(-width*.5,.939,.335),Vector3(width*.5,.939,.335),.064,10)
	for j in 4:
		g.box("red",Vector3(.113,.437,.331),X*(j-1.5)*width*.296+U*.21)
	kit.end()

func _dock(west:bool)->void:
	var along:=9.33 if west else 10.64
	var at:=Vector3(-667.43,0.,121.5) if west else Vector3(-468.,0.,30.41)
	kit.begin(at,-PI*.5 if west else .0)
	for i in 44:
		var stride:=along/44.
		g.box("oak" if i%3 else "nut",Vector3(6.368,.127,stride-.008),Z*stride*(i+.5)+U*.286)
		for side:float in SIDES:
			f.cyl("bronze",.018,.015,.006,Vector3(2.821*side,.349,stride*(i+.5)),7)
	for s:float in SIDES:
		for i in 5:
			var p:=X*3.012*s+Z*lerpf(.207,along-.207,i*.25)
			g.cyl("nut",.094,.112,1.33,p-U*.023,11)
			g.cyl("bronze",.118,.116,.076,p+U*1.291,11)
			d.sphere("patina",.115,p+U*1.353,.517,10,5)
			if i<4:
				for y:float in [.789,1.098]:
					for k in 7:
						var a:=p+U*y+Z*(along-.414)*.25*k/7.-U*sin(k*PI/7.)*.118
						var b:=p+U*y+Z*(along-.414)*.25*(k+1.)/7.-U*sin((k+1)*PI/7.)*.118
						d.cyl_between("oak",a,b,.024,6)
		kit.box(X*3.055*s+U*.672+Z*along*.5,Vector3(.132,1.284,along-.1))
	kit.box(U*.121+Z*along*.5,Vector3(6.36,.458,along))
	kit.box(Z*along+U*.698,Vector3(6.32,1.937,.149))
	kit.stairs(-Z*1.22+U*.002,U*.35,6.324,3,false)
	if not west:
		# Retain the baked sign at the entrance, including its vector labels.
		kit.begin(Vector3(-8.4,0,-.01),PI)
		g.box("nut",Vector3(3.6,1.,.136),U*1.929+Z*.039)
		g.box("pine",Vector3(3.57,.957,.041),U*1.929+Z*.119)
		for s:float in SIDES:
			g.cyl("nut",.087,.11,2.772,X*1.561*s-U*.059-Z*.066,10)
			g.box("inlay",Vector3(3.51,.034,.022),U*(1.929+s*.414)+Z*.139)
		kit.end()
	kit.end()
	kit.batch("SummerPier" if west else "FuhaiPier",343.,103.,39.)
