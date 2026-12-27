extends Node3D
## Summit and Marble Boat. The arch and the hall sit on the existing sampled
## hill. The stone gangway crosses the shoreline at HdUtil ellipse section 61.
## https://summerpalace.net.cn/longevity/detailqianshan/380.html
## https://s.visitbeijing.com.cn/gallery/6688
## https://gygl.beijing.gov.cn/whgy/whgy_wsgc/201912/t20191206_885777.html
const Eaves=preload("res://scripts/summer_eaves.gd")
const Paint=preload("res://scripts/summer_eaves_paint.gd")
const TOP:=25.982
const BASE:=Vector3(-792.,TOP,-30.671)
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const S:=[-1.,1.]
const WIDTH:=9.838
const DEPTH:=4.536
const GATE:=10.361
const FRONT:=14.733
const REAR:=-7.729
const NICHES:=1110
var h
var b:=Eaves.new()
var g:Geo
var d:Geo
var f:Geo
var count:=0
var boat:=preload("res://scripts/summer_back_boat.gd").new()

func install(host)->void:
	h=host
	name="SeaOfWisdom"
	b.install(self,host)
	g=b.g
	d=b.d
	f=b.f
	_materials()
	b.begin(BASE)
	_summit()
	_ceramic_gate()
	_hall()
	b.end()
	_north_slope()
	b.batch("NorthStoneSteps",676.,176.,72.)
	b.finish()
	boat.build(self,host)
	if h.has_method("action"):
		h.action("summer_glazed",BASE+Vector3(2.004,1.481,DEPTH+.217),2.61,"细看琉璃佛龛",_read)
		h.action("summer_back_gate",BASE+Vector3(.0,2.354,GATE+.627),2.669,"读牌楼石额",_inscription)
	g=null
	d=null
	f=null
	b=null

func _read()->String:
	if h.has_method("note"):
		h.note("智慧海 · 琉璃佛龛","智慧海的墙面和屋顶由五色琉璃装饰，壁面嵌有一千一百一十尊无量寿佛。走近看，砖券上方和窗洞两旁的佛龛都逐层排列。\n\n这座殿看似木构，实际以砖石发券承重，因而也叫无梁殿。")
		return ""
	return "黄绿琉璃墙上，是一排排无量寿佛。"

func _inscription()->String:
	return "众香界　祗树林　智慧海　吉祥云"

func _materials()->void:
	for row in [["cobalt","214d72"],["aubergine","5e464e"],["ochre","c57822"],["honey","de9c39"],["verdigris","207567"],["aqua","358d85"],["lotus","e6ba65"],["midnight","171e25"]]:
		b._surface(row[0],"surface/white_plaster_02",Vector3.ONE*.794,row[1],.287,.16,.086,.031)
		b.m[row[0]].clearcoat_enabled=true
		b.m[row[0]].clearcoat=.324
		b.m[row[0]].clearcoat_roughness=.241
	# A traced ceramic surround in a square sheet. The central relief is
	# instanced separately, so its silhouette changes with the sun.
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="320" stroke-width="5" stroke-linejoin="round">'
	svg+='<path fill="#a65f21" d="M0 0H256V320H0Z"/><path d="M4 4H252V316H4Z" stroke="#f3b639" fill="#d69b39"/>'
	svg+='<path d="M20 286V142Q20 79 64 68Q68 47 92 42L128 12L164 42Q188 47 192 68Q236 79 236 142V286Z" stroke="#8b561b" fill="#377561"/>'
	svg+='<path d="M34 273V142Q35 90 81 81Q82 59 101 55L128 32L155 55Q174 59 175 81Q221 90 222 142V273Z" stroke="#e5b856" fill="#254842"/>'
	svg+='<circle cx="128" cy="146" r="70" fill="#367262" stroke="#b28c42"/><circle cx="128" cy="133" r="46" fill="#b57926" stroke="#d49a37"/>'
	svg+='<path d="M43 270Q58 223 95 217Q79 167 128 158Q177 167 161 217Q198 223 213 270Z" fill="#b7944c" stroke="#dbad44"/>'
	svg+='<path d="M18 281H238L225 301H31Z" fill="#33786b" stroke="#794e1b"/>'
	for i in 7:svg+='<path d="M%d 283q12 -28 24 0q-12 11 -24 0z" fill="#eac868" stroke="#935d27" stroke-width="2"/>'%(31+i*28)
	svg+='</svg>'
	var page:=Image.new()
	if page.load_svg_from_string(svg)==OK:
		page.generate_mipmaps()
		var mat:=StandardMaterial3D.new()
		mat.albedo_texture=ImageTexture.create_from_image(page)
		mat.roughness=.381
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		b.m["niche"]=mat
	else:b.m["niche"]=b.m.honey

func _summit()->void:
	var end_z:=-7.729
	var front_z:=18.034
	var center:=Vector3(0,0,(end_z+front_z)*.5)
	var deck:=Vector3(23.874,.221,front_z-end_z)
	g.box("flag",deck,center-U*.112)
	b.box(center-U*.112,deck)
	g.box("blocks",Vector3(23.583,12.138,deck.z-.167),center-U*6.234)
	for y:float in [-.293,-.527,-3.993,-7.462]:
		g.box("stone",Vector3(23.769,.196,deck.z-.056),center+U*y)
	for s:float in S:
		b.rail(Vector3(s*11.744,0,end_z+.081),Vector3(s*11.744,0,front_z-.143),1.873,.866)
		b.rail(Vector3(2.299*s,0,front_z-.143),Vector3(11.744*s,0,front_z-.143),1.871,.866)
		# Keep the western landing clear. It starts the descent to the north.
		g.box("stone",Vector3(.147,.038,deck.z-.31),Vector3(10.748*s,.007,center.z))
		g.box("slate",Vector3(.149,.047,13.107),Vector3(s*1.511,.004,11.366))
	b.rail(Vector3(-6.672,0,end_z+.124),Vector3(11.671,0,end_z+.124),1.881,.902)
	b.batch("HillCrown",821.,175.,64.)

func _tablet(p:Vector3,msg:String,w:float,high:float)->void:
	g.box("cobalt",Vector3(w+.213,high+.187,.15),p)
	g.box("marble",Vector3(w,high,.071),p+Z*.097)
	for s:float in S:
		d.box("lotus",Vector3(w,.043,.031),p+Vector3(0,high*.47*s,.141))
		d.box("lotus",Vector3(.047,high,.031),p+Vector3(w*.483*s,0,.141))
	var line:=""
	for j in msg.length():line+=msg[msg.length()-1-j]
	b.text(p+Z*.151,line,minf(high*.774,w*.271),"332e27")

func _arch(p:Vector3,r:float,base:float,thick:float,band:float,key:String,depth:float,keystone:=true)->void:
	# A real series of voussoirs and curved soffits. Draw an open arch from
	# two springing points at y=base and close the rectangular spandrel.
	for s:float in S:
		var q:=p+Vector3(s*(r+thick*.5),base*.5,0)
		g.box(key,Vector3(thick,base,depth),q)
		d.box("marble",Vector3(thick+.072,.143,depth+.091),q+U*(base*.5-.039))
	var mid:=p+U*base
	for j in 21:
		var a:=(j/21.-.5)*PI
		var c:=((j+1)/21.-.5)*PI
		var first:=Vector3(sin(a),cos(a),0.)
		var last:=Vector3(sin(c),cos(c),0.)
		var ia:=mid+first*r
		var ic:=mid+last*r
		var oa:=mid+first*(r+thick)
		var oc:=mid+last*(r+thick)
		var half:=Z*depth*.5
		g.quad(key,ia-half,ia+half,ic+half,ic-half)
		g.quad(key,oa-half,oa+half,oc+half,oc-half)
		for side:float in S:
			var e:=half*side
			var stone:="stone" if j%4==0 and key=="marble" else key
			g.quad(stone,ia+e,oa+e,oc+e,ic+e)
			if band>0.:
				var h:=mid.y+r+thick+band
				g.quad("ochre",oa+e,Vector3(oa.x,h,oa.z)+e,Vector3(oc.x,h,oc.z)+e,oc+e)
			var ridge:="stone" if key=="marble" else "verdigris"
			d.cyl_between(ridge,oa+e,oc+e,.039,6)
			if j%2==0:d.cyl_between(ridge,ic+e,oc+e,.013,5)
	if keystone:
		for s:float in S:d.box("stone",Vector3(thick*1.556,thick*1.253,.133),mid+Vector3(0,r+.5*thick,depth*.5*s))

func _ceramic_gate()->void:
	b.begin(Z*GATE)
	for j in 3:
		var middle:=j==1
		var x:=(j-1.)*3.924
		var half:=2.146 if middle else 1.789
		var hgt:=5.66 if middle else 4.534
		var r:=1.497 if middle else 1.071
		var rise:=2.573 if middle else 2.166
		var border:=.284
		b.begin(X*x)
		_arch(Vector3.ZERO,r,rise,border,.214,"marble",.887)
		var cornice:=rise+r+border+.214
		g.box("honey",Vector3(half*2.,hgt-cornice,.886),U*((hgt+cornice)*.5))
		for s:float in S:
			var w:=half-r-border
			var q:=X*s*(half-w*.5)
			g.box("ochre",Vector3(w+.023,hgt,.886),q+U*hgt*.5)
			b.box(Vector3(s*(r+(half-r)*.5),hgt*.5,0),Vector3(half-r,hgt,.887))
		for side:float in S:
			b.begin(Vector3.ZERO,.0 if side>0. else PI)
			b.beam(Vector3(0,hgt-.249,.488),half*2.,.335,10+j%2,.164)
			if middle:_tablet(Vector3(0,hgt-.659,.592),"眾香界" if side>0. else "祗樹林",2.153,.686)
			else:b.beam(Vector3(0,hgt-.722,.469),half*1.466,.351,8,.113)
			for k in 5:b.dougong(Vector3((k-2)*half*.429,hgt-.071,.357),.368)
			b.end()
		b.hip(U*(hgt+.484),half+.331,1.044,.814,"green")
		b.end()
	for x:float in [-5.699,-2.149,2.149,5.699]:
		var ht:=5.665 if absf(x)<3. else 4.506
		var p:=X*x
		g.box("verdigris",Vector3(.426,ht,1.071),p+U*.5*ht)
		for y:float in [.347,ht-.369]:g.box("cobalt",Vector3(.536,.341,1.191),p+U*y)
		for side:float in S:
			var root:=p+Z*.534*side
			for j in 8:
				d.card("paint",root+U*(.737+j*(ht-1.476)/7.)+Z*side*.009,X*side,U,.177,.163,Paint.region(14,j%4))
			d.box("marble",Vector3(.691,.424,.418),root+U*.212)
	b.end()
	b.batch("IncenseGate",552.,159.,65.)

func _relief()->Mesh:
	# Shallow baked-clay relief. Half-rings build up the lotus seat, folded
	# robe, shoulders, neck, face and topknot without a full hidden back.
	var piece:=Geo.new(b.m)
	var bands:=[[.046,.037,-.131],[.109,.055,-.111],[.116,.059,-.091],[.081,.054,-.068],[.063,.051,-.034],[.077,.044,.012],[.061,.043,.039],[.023,.021,.051],[.023,.027,.064],[.036,.038,.069],[.041,.041,.113],[.031,.036,.13],[.023,.023,.136],[.014,.017,.156],[.0,.0,.159]]
	for i in bands.size()-1:
		var a:Array=bands[i]
		var c:Array=bands[i+1]
		var colour:="ochre" if i in [2,6,10,12] else "lotus"
		for j in 6:
			var p:=(j/6.-.5)*PI
			var q:=((j+1.)/6.-.5)*PI
			var av:=Vector3(sin(p)*a[0],a[2],cos(p)*a[1])
			var bv:=Vector3(sin(q)*a[0],a[2],cos(q)*a[1])
			var cv:=Vector3(sin(p)*c[0],c[2],cos(p)*c[1])
			var dv:=Vector3(sin(q)*c[0],c[2],cos(q)*c[1])
			piece.tri(colour,av,cv,bv)
			if i<bands.size()-2:piece.tri(colour,bv,cv,dv)
	for s:float in S:
		piece.cyl_between("lotus",Vector3(.061*s,-.031,.027),Vector3(.0,-.047,.061),.012,5)
	return piece.to_mesh()

func _niches(p:Vector3,cols:int,rows:int,dx:float,dy:float)->void:
	for i in cols:
		for j in rows:
			var pt:=p+Vector3((i-(cols-1)*.5)*dx,j*dy,.389)
			g.card("niche",pt,X,U,dx*.498,dy*.498)
			b.repeat("Amitayus",Transform3D(Basis.from_scale(Vector3(dx/.417,dy/.502,1.)),pt+Z*.002),_relief,41.)
			count+=1

func _portals(long_side:bool,front:bool)->void:
	var n:=5 if long_side else 1
	var w:=WIDTH if long_side else DEPTH
	var pitch:=2.*w/n
	var r:=.981
	var wide:=r+.239
	var rise:=2.382
	var height:=5.127
	for i in n:
		var x:=(i-(n-1)*.5)*pitch
		_arch(X*x,r,rise,.239,height-rise-wide,"marble",.739)
		for s:float in S:
			var side:=pitch*.5-wide
			var p:=X*(x+s*(wide+side*.5))+U*height*.5
			g.box("honey",Vector3(side+.001,height,.737),p)
			b.box(p,Vector3(side,height,.771))
			g.box("stone",Vector3(side,.591,.821),Vector3(p.x,.295,0))
		if i==2 and front:
			# The central doors stand open inside the masonry reveal.
			for s:float in S:
				var p:=Vector3(s*.919,1.223,-.666)
				g.box("pillar",Vector3(.104,2.431,1.347),p)
				b.box(p,Vector3(.104,2.431,1.347))
				d.box("bronze",Vector3(.129,.167,1.354),p+U*.062)
			_tablet(Vector3(0.,3.922,.424),"智慧海",1.981,.647)
		else:
			if i==2:_tablet(Vector3(0.,3.922,.424),"吉祥雲",1.981,.647)
			var p:=Vector3(x,1.176,0.)
			g.box("rouge",Vector3(1.971,2.353,.127),p)
			b.box(p+U*.434,Vector3(2.,3.161,.126))
			for j in 10:
				var a:=j*PI/10.
				var c:=(j+1.)*PI/10.
				g.tri("indigo",Vector3(x,2.337,0),Vector3(x+cos(a),2.337+sin(a),0),Vector3(x+cos(c),2.337+sin(c),0))
			for j in 9:
				var m:=(j-4.)*.207
				var ht:=sqrt(1.-m*m)
				d.box("red",Vector3(.044,ht,.063),Vector3(x+m,2.329+ht*.5,.025))
				d.box("oxblood",Vector3(.026,2.288,.15),p+X*m)
			for y in 4:
				var dy:=.226*y
				d.box("red",Vector3(sqrt(1.-dy*dy)*2.,.056,.071),Vector3(x,2.384+dy,.079))
			for s:float in S:
				f.torus("bronze",.074,.017,p+Vector3(s*.189,.072,.129),Basis(X,PI*.5),11,5)
				f.cyl_between("gold",p+Vector3(s*.189,.14,.039),p+Vector3(s*.189,.14,.125),.05,9)
	# 224 niches on each long face and 156 on each end. The final 350
	# belong to the upper storey, all laid out around the real apertures.
	if long_side:
		for j in 4:_niches(X*(j-1.5)*pitch+U*.835,3,8,.419,.447)
		for s:float in S:_niches(X*s*(w-.403)+U*.835,2,8,.391,.447)
		_niches(U*4.417,48,2,.409,.433)
	else:
		for s:float in S:_niches(X*s*2.859+U*.835,7,8,.437,.447)
		_niches(U*4.417,22,2,.401,.433)
	for y:float in [.472,4.131,5.11]:g.box("verdigris",Vector3(2.*w+.131,.136,.836),U*y)
	for j in n+1:
		var x:=(j-n*.5)*pitch
		d.box("verdigris",Vector3(.091,4.727,.811),Vector3(x,2.813,0.))
		for i in 5:d.box("cobalt",Vector3(.119,.156,.851),Vector3(x,1.018+.897*i,0.))
	b.beam(Vector3(0,5.409,.012),w*2.,.421,10,.713)

func _upper(long_side:bool)->void:
	var w:=8.841 if long_side else 3.642
	g.box("honey",Vector3(w*2.,2.989,.712),U*1.409)
	if long_side:
		for i in 3:
			var x:=(i-1.)*5.133
			_arch(Vector3(x,.114,.474),.696,1.221,.163,.0,"marble",.218)
			d.box("indigo",Vector3(1.363,1.216,.121),Vector3(x,.715,.431))
			for j in 6:
				var a:=j*PI/6.
				var c:=(j+1.)*PI/6.
				d.tri("indigo",Vector3(x,1.32,.491),Vector3(x+.719*cos(a),1.32+.719*sin(a),.491),Vector3(x+.719*cos(c),1.32+.719*sin(c),.491))
			for j in 7:
				var dx:=(j-3.)*.192
				var ht:=1.212+sqrt(.495-dx*dx)
				d.box("aqua",Vector3(.045,ht,.079),Vector3(x+dx,.117+ht*.5,.529))
			for j in 4:d.box("verdigris",Vector3(1.389,.058,.073),Vector3(x,.298+j*.321,.564))
		_niches(Vector3(-7.278,.583,0),6,4,.441,.457)
		_niches(Vector3(7.278,.583,0),6,4,.441,.457)
		_niches(Vector3(-2.566,.583,0),8,4,.394,.457)
		_niches(Vector3(2.566,.583,0),7,4,.439,.457)
		_niches(Vector3(.0,2.402,0),3,1,.409,.414)
	else:_niches(U*.584,16,4,.414,.449)
	g.box("aqua",Vector3(w*2.+.086,.121,.842),U*.216)
	g.box("verdigris",Vector3(w*2.+.124,.216,.826),U*2.699)

func _hall()->void:
	for i in 4:
		var yaw:=i*PI*.5
		var main:=i%2==0
		var dim:=DEPTH if main else WIDTH
		b.begin((Z*dim).rotated(U,yaw),yaw)
		_portals(main,i==0)
		b.end()
		b.begin((Z*(3.642 if main else 8.841)).rotated(U,yaw)+U*6.641,yaw)
		_upper(main)
		b.end()
	assert(count==NICHES,"All 1110 glazed niches must be represented.")
	g.box("ochre",Vector3(WIDTH*2+.662,.967,DEPTH*2.+.661),U*5.821)
	g.box("verdigris",Vector3(WIDTH*2+.852,.157,DEPTH*2.+.852),U*5.748)
	g.box("indigo",Vector3(17.987,.264,7.866),U*9.621)
	b.hip(U*6.013,10.987,5.687,1.136,"green",2.109)
	b.hip(U*9.872,9.863,4.961,2.927,"yellow")
	for j in 5:
		var p:=Vector3((j-2)*2.888,13.277,0)
		g.cyl("cobalt",.341,.423,.183,p,11)
		b.finial(p+U*.173,.42 if j!=2 else .539,"aqua")
	# Physical transverse barrel vaults under the upper storey.
	g.box("slate",Vector3(18.967,.042,8.427),U*.001)
	for j in 5:
		var x:=(j-2.)*3.936
		for i in 12:
			var a:=i*PI/12.
			var c:=(i+1)*PI/12.
			var from:=Vector3(x+1.974*cos(a),3.241+1.975*sin(a),0.)
			var to:=Vector3(x+1.974*cos(c),3.241+1.975*sin(c),0.)
			d.quad("marble",from+Z*4.31,from-Z*4.31,to-Z*4.31,to+Z*4.31)
		for s:float in S:
			d.box("stone",Vector3(.167,.201,8.341),Vector3(x+s*1.886,3.282,0))
	# A long altar, lotus and flanking censers. The three-dimensional
	# ceramic sculptures share the same flame-shaped backplate as the wall.
	for i in 3:
		var x:=(i-1.)*3.956
		var p:=Vector3(x,0.,-2.627)
		b.box(p+U*.72,Vector3(3.823,1.432,2.183))
		g.box("nut",Vector3(3.895,.627,1.987),p+U*.313)
		d.box("gold",Vector3(3.935,.089,2.023),p+U*.681)
		var center:=p+U*2.267
		d.card("niche",center,X,U,1.165,1.511)
		b.repeat("Amitayus",Transform3D(Basis.from_scale(Vector3(6.926,7.626,7.132)),center+Z*.011),_relief,41.)
		for s:float in S:
			var point:=p+Vector3(s*1.437,.715,.821)
			f.cyl("bronze",.142,.086,.613,point,12)
			f.cyl("gold",.173,.075,.091,point+U*.598,12)
			f.cyl("red",.054,.051,.368,point+U*.689,9)
	if h.has_method("zone"):h.zone("summer_wisdom",AABB(BASE+Vector3(-WIDTH,.0,-DEPTH),Vector3(2.*WIDTH,5.822,2.*DEPTH)))
	b.batch("TempleOfWisdom",758.,187.,69.)

func _landing_side(x:float,z:float,depth:float,height:float,side:float)->void:
	var p:=Vector3(x,0.,z)
	g.box("blocks",Vector3(4.939,height-.143,depth-.068),p+U*(height*.5-.083))
	g.box("stone",Vector3(4.992,.233,depth+.029),p+U*(height-.119))
	g.box("marble",Vector3(5.117,.132,depth+.044),p+U*(height-.331))
	b.box(p+U*height*.5,Vector3(4.997,height,depth))
	var start:=Vector3(x+side*2.403,height,z+depth*.5-.116)
	var end:=Vector3(start.x,height,z-depth*.5+.116)
	b.rail(start,end,1.733,.854)
	b.rail(end,end-X*side*4.785,1.571,.854)
	if height<TOP-.1:b.rail(start,start-X*side*4.785,1.571,.854)
	for i in 3:
		var origin:=p+Vector3((i-1.)*1.921,0.,-depth*.5)
		g.box("blocks",Vector3(.331,height-.166,.26),origin+U*(height-.166)*.5)
		d.box("stone",Vector3(.445,.268,.324),origin+U*(height-.566))

func _north_slope()->void:
	# Descending to the north gate. Three ramp colliders span the sharp
	# lip of the old hill; at no point does a walking capsule need to jump.
	b.begin(Vector3(-792.,0.,0.))
	var x:=6.681
	var first:=-40.012
	var width:=2.936
	var part:=TOP/3.
	var change:=3.431
	for i in 3:
		var s:=-1. if i%2==0 else 1.
		var z:=first-change*i
		var a:=Vector3(s*x,TOP-i*part,z)
		var c:=Vector3(-s*x,TOP-(i+1)*part,z)
		b.stairs(a,c,width,49,false,-.09,true)
		for sign_z:float in S:
			var off:=Z*(width*.5)*sign_z
			b.rail(a+off+U*.146,c+off+U*.146,1.751,.819)
			var p:=a+off-U*.142
			var q:=c+off-U*.142
			g.quad("blocks",p,q,Vector3(q.x,-.116,q.z),Vector3(p.x,-.116,p.z))
			b._span(g,"stone",p-U*.221,q-U*.221,.224,.144)
		for k in 9:
			var mid:=a.lerp(c,(k+.5)/9.)
			var tall:=mid.y-.687
			if tall>.0:b.box(Vector3(mid.x,.5*tall,z),Vector3(2.*x/9.,tall,width))
		_landing_side(s*(x+2.495),z+(.0 if i==0 else change*.5),3.302 if i==0 else 6.651,a.y,s)
	# Final causeway to the top of the existing Four Great Continents plinth.
	g.box("flag",Vector3(4.545,.095,7.895),Vector3(8.684,-.021,-50.829))
	g.box("flag",Vector3(10.722,.098,2.991),Vector3(5.363,-.017,-54.699))
	g.box("flag",Vector3(3.833,.102,4.117),Vector3(.0,-.016,-55.881))
	b.stairs(Vector3(.0,.0,-57.841),Vector3(.0,2.,-62.021),3.838,13,true)
	b.end()
