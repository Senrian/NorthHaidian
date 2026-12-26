extends RefCounted
## A clinker-built skiff. Forward in the boat's frame is -Z.
## Each strake follows the station widths and sheer at both edges.
const UP:=Vector3.UP
var c:Dictionary={}
var r:=RandomNumberGenerator.new()
var h
func init(life)->void:
	h=life
	c=life.yard.mats.duplicate()
	r.seed=11897
	for e in [["old","86513a"],["oak","c49c73"],["hemp","d3bb96"],["slat","b97e4d"],["gunwale","592d19"],["sea","276264"],["skim","e9cea6"],["stain","233c3b"],["pitch","281d17"],["rim","a73b25"]]:
		var a:StandardMaterial3D=c.worn.duplicate()
		a.albedo_color=Color(e[1])
		a.cull_mode=BaseMaterial3D.CULL_DISABLED
		a.uv1_scale=Vector3(.912,1.26,.774) if e[0]!="hemp" else Vector3.ONE*3.6
		a.roughness=.82
		c[e[0]]=a
	for e in [["fitting","a17643",.635],["iron","342e27",.387],["eyelet","6f7874",.592]]:
		var a:=StandardMaterial3D.new()
		a.albedo_color=Color(e[1])
		a.roughness=.462
		a.metallic=e[2]
		c[e[0]]=a

func _profile(t:float,level:float,side:float,inside:=.0)->Vector3:
	var hull:=.771*(1.-.922*pow(absf(t),2.27))
	var upturn:=(.21-.051*t)*pow(absf(t),2.65)
	var beam:=hull*(.653+.362*pow(level,.61))
	return Vector3(side*(beam-inside),-.181+.578*level+upturn,t*2.163)

func plank(g:Geo,a:Vector3,b:Vector3,d:Vector3,w:Vector3,key:String)->void:
	g.quad(key,a,b,d,w)

func joint(g:Geo,kind:String,a:Vector3,b:Vector3,rad:float,n:=8)->void:
	g.cyl_between(kind,a,b,rad,n)
	g.sphere(kind,rad*1.021,b,1.,n,4)

func hull(parent:Node3D)->void:
	var g:=Geo.new(c)
	# Bent frames, inside and outside planks, narrow painted strake and rub rail.
	for t in 21:
		var z:=t/10.-1.
		if t>0:
			var za:=z-.1
			for side in [-1.,1.]:
				for j in 6:
					var u:=j/6.
					var v:=(j+1)/6.
					var a:=_profile(za,u,side)
					var b:=_profile(z,u,side)
					var d:=_profile(z,v,side)
					var w:=_profile(za,v,side)
					var lift:=Vector3(.008*side,-.006,0.)
					plank(g,a+lift,b+lift,d,w,["stain","stain","sea","sea","skim","rim"][j])
					plank(g,_profile(za,u,side,.031),_profile(z,u,side,.031),_profile(z,v,side,.031),_profile(za,v,side,.031),"old" if j%2 else "slat")
					g.cyl_between("pitch",a,b,.0048,5)
					g.cyl_between("pitch",_profile(za,u,side,.031),_profile(z,u,side,.031),.0032,4)
				joint(g,"gunwale",_profile(za,1.,side),_profile(z,1.,side),.042,10)
				g.cyl_between("oak",_profile(za,.978,side,.039),_profile(z,.978,side,.039),.014,7)
				g.cyl_between("sea",_profile(za,.68,side),_profile(z,.68,side),.011,6)
				if t%2==0:
					for j in 3:
						var a:=_profile(z,j/3.,side,.052)
						var b:=_profile(z,(j+1.)/3.,side,.052)
						g.cyl_between("oak",a,b,.021,7)
						g.sphere("iron",.0123,b-Vector3.RIGHT*side*.014,1.,7,4)
				if t%3==0:
					g.sphere("fitting",.0156,_profile(z,1.,side)+UP*.036,.644,9,6)
			plank(g,_profile(za,0.,1.),_profile(z,0.,1.),_profile(z,0.,-1.),_profile(za,0.,-1.),"pitch")
			var u:=.413+.14*pow(absf(z),2.)
			var v:=.413+.14*pow(absf(za),2.)
			var y:=(z+za)*.5
			var deck1:=_profile(z,u,1.,.024)
			var deck2:=_profile(za,v,1.,.024)
			if absf(y)>.76:
				deck1=_profile(z,.942,1.,.014)
				deck2=_profile(za,.942,1.,.014)
			for j in 8:
				var f:=(j-4.)*.25
				var a:=Vector3(deck1.x*f,deck1.y,deck1.z)
				var b:=Vector3(deck2.x*f,deck2.y,deck2.z)
				plank(g,a,b,b+Vector3.RIGHT*deck2.x*.25,a+Vector3.RIGHT*deck1.x*.25,"slat" if j%3 else "oak")
				g.cyl_between("pitch",a,b,.0036,5)
			if absf(y)>.76 and absf(y)<.81:
				var p:=_profile(-.8 if y<0. else .8,.956,1.,.024)
				g.box("old",Vector3(2.*p.x,.45,.038),Vector3(0.,p.y-.225,p.z))
	for side in [-1.,1.]:
		var a:=_profile(side,.0,1.)
		g.box("old",Vector3(.136,.592,.051),Vector3(0.,a.y+.291,a.z))
		g.box("gunwale",Vector3(.167,.122,.114),Vector3(0.,a.y+.605,a.z))
		g.torus("fitting",.046,.012,Vector3(0.,a.y+.69,a.z),Basis(Vector3.RIGHT,PI*.5),14,7)
	for seat in [-1.103,.488,1.27]:
		var width:=_profile(seat/2.163,.72,1.).x-.077
		for j in [-1.,1.]:
			g.box("slat",Vector3(width*2.,.055,.14),Vector3(0,.285,seat+j*.072))
			g.box("old",Vector3(.063,.221,.225),Vector3(width*j*.83,.168,seat))
			for n in [-1.,1.]:
				g.sphere("iron",.009,Vector3(n*width*.829,.315,seat+j*.079),.355,7,4)
	for side in [-1.,1.]:
		var base:=Vector3(.774*side,.4,-.035)
		g.cyl("fitting",.037,.048,.096,base,12)
		g.torus("iron",.048,.011,base+UP*.111,Basis(Vector3.BACK,PI*.5),22,7)
		for j in 3:
			g.torus("hemp",.048,.0082,Vector3(.642*side,.28,1.082+float(j)*.014),Basis(Vector3.RIGHT,PI*.5),15,5)
	# Thin coil at the bow, low cleat and a real wicker basket on the bench.
	var last=Vector3.ZERO
	for j in 141:
		var angle:=float(j)*TAU/28.
		var radius:=.097+j*.00062
		var z:=-1.876+sin(angle)*radius*.651
		var p:=Vector3(.014+cos(angle)*radius,.378+.263*pow(absf(z)/2.163,2.65)+.003*sin(4.*angle),z)
		if j>0:g.cyl_between("hemp",last,p,.0105,6)
		last=p
	g.cyl("iron",.024,.052,.149,Vector3(0.,.454,-1.971),10)
	g.cyl_between("fitting",Vector3(-.089,.586,-1.971),Vector3(.089,.586,-1.971),.016)
	var deck:=g.commit(parent,"LakeSkiff")
	deck.visibility_range_end=119.
	var basket:Node3D=h.yard.model(parent,"wok_props/wicker_basket_01",Vector3(.161,.314,-1.109),.15,.27,-1,22.)
	basket.rotation.x=0.
	h.yard.model(parent,"wok_props/food_pears_asian_01",Vector3(.15,.336,-1.124),.203,.184,-1,13.)
	h.yard.model(parent,"wooden_lantern_01",Vector3(-.292,.314,-1.082),.249,.187,-1,22.)

func paddle(parent:Node3D,signx:float)->Node3D:
	var o:=Node3D.new()
	parent.add_child(o)
	o.position=Vector3(.774*signx,.511,-.035)
	var g:=Geo.new(c)
	g.cyl_between("oak",Vector3(-.541*signx,0.,0.),Vector3(1.22*signx,0.,0.),.025,14)
	g.cyl_between("gunwale",Vector3(-.701*signx,0.,0.),Vector3(-.531*signx,0.,0.),.018,22)
	for v in [-.69,-.552]:
		g.torus("hemp",.018,.0027,Vector3(v*signx,0.,0.),Basis(Vector3.BACK,PI*.5),16,6)
	for j in 11:
		g.torus("hemp",.0256,.0046,Vector3((-.052+j*.009)*signx,0.,0.),Basis(Vector3.BACK,PI*.5),12,6)
	for j in 9:
		var s:=j/9.
		var t:=(j+1.)/9.
		var a:=Vector3((1.053+.624*s)*signx,0.,0.)
		var b:=Vector3((1.053+.624*t)*signx,0.,0.)
		var u:=Vector3.BACK*(.016+.087*pow(sin(2.665*s),.626))
		var v:=Vector3.BACK*(.016+.087*pow(sin(2.665*t),.626))
		for side in [-1.,1.]:
			var lift:Vector3=Vector3.UP*side*.014
			plank(g,a+lift,b+lift,b+v,a+u,"sea" if j>6 else "slat")
			plank(g,a+lift,b+lift,b-v,a-u,"sea" if j>6 else "oak")
	g.commit(o,"Scull")
	return o

func landing(parent:Node3D,idx:int)->void:
	# The nose of the dock ends just across the lake's invisible collision
	# line. The player boards from the inland half, clear of the old wall.
	var g:=Geo.new(c)
	for j in range(2,15):
		var z:=1.84-float(j)*.218
		g.box(["oak","old","slat","old"][j%4],Vector3(2.131,.094,.211),Vector3(.0,.129,z),rf(-.004,.004))
		for x in [-.778,.778]:g.sphere("iron",.011,Vector3(x,.177,z),.54,7,4)
	for x in [-.927,.927]:
		g.box("old",Vector3(.138,.109,3.42),Vector3(x,.041,.345))
		var top:=Vector3.ZERO
		for j in 3:
			var z:=(j-1)*1.446+.18
			var p:=Vector3(x,-.22,z)
			g.cyl("elm",.083,.125,.975,p,14)
			g.cyl("fitting",.093,.092,.039,p+UP*.95,17)
			if j:
				var mid:=(top+p)*.5+UP*.674
				joint(g,"hemp",top+UP*.87,mid,.027)
				joint(g,"hemp",mid,p+UP*.87,.027)
			for k in 3:g.torus("hemp",.089,.012,p+UP*(.848+k*.022),Basis.IDENTITY,18,6)
			top=p
			h.yard.body(parent,Vector3(x,.339,z),Vector3(.211,.821,.211))
	h.yard.body(parent,Vector3(0.,.049,.102),Vector3(2.14,.243,2.837))
	# A continuous walkable apron reaches the actual shore rather than
	# requiring the actor to climb over a vertical board edge.
	var pitch:=atan(.18/1.348)
	var slope:StaticBody3D=h.yard.body(parent,Vector3(0.,.021,2.146),Vector3(2.128,.135,1.446))
	slope.rotation.x=pitch
	for j in 8:
		var offset:=(j+.5)*.17
		var p:=Vector3(0.,.135-offset*sin(pitch),1.512+offset*cos(pitch))
		g.box("oak" if j%4==0 else "old",Vector3(2.129,.084,.163),p,0.,pitch)
		for side in [-.786,.786]:g.sphere("iron",.011,p+Vector3(side,.042,.0),.54,7,4)
	g.box("old",Vector3(.159,1.748,.173),Vector3(-1.29,.859,1.152))
	g.box("gunwale",Vector3(1.315,.472,.1),Vector3(-1.34,1.533,1.111))
	g.box("sea",Vector3(1.25,.42,.1),Vector3(-1.34,1.533,1.137))
	g.box("old",Vector3(1.487,.057,.242),Vector3(-1.34,1.781,1.127))
	h.world._label(parent,["北渡口  ·  去茶舍","南渡口  ·  去小院"][idx],Vector3(-1.34,1.534,1.192),.115,Color("fcddae"),"serif_bold",0.)
	h.yard.body(parent,Vector3(-1.293,.843,1.151),Vector3(.194,1.741,.193))
	h.yard.mesh(g,parent,"Pier",159.)
func rf(a:float,b:float)->float:return r.randf_range(a,b)
