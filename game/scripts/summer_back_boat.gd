extends RefCounted
## Qingyanfang. Long axis is local +Z, starting at the original oval shore.
## https://gygl.beijing.gov.cn/whgy/whgy_wsgc/201912/t20191206_885544.html
## https://www.visitbeijing.com.cn/article/47QkJXCoQro
const Eaves=preload("res://scripts/summer_eaves.gd")
const SHORE:=Vector3(-892.977723,0.,83.335685)
const ANGLE:=.81362816765
const DECK:=1.574
const ABOVE:=5.046
const TOP:=8.333
const WHEEL:=15.217
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const S:=[-1.,1.]
const GEM:=["lapis","amber","ruby","aqua_glass","amber","lapis","leaf_glass","ruby"]
const TEA:=Vector3(1.391,ABOVE+.487,23.771)
const BOW:=Vector3(.0,DECK+.982,36.729)
const PROFILE:=[
	[1.321,3.134],[1.836,3.756],[2.77,4.451],[4.26,4.982],[6.33,5.179],
	[8.718,5.252],[23.899,5.252],[28.256,5.213],[30.517,5.039],
	[32.271,4.698],[33.994,4.156],[35.276,3.521],[36.207,2.666],
	[36.953,1.482],[37.321,.183]]
var b:=Eaves.new()
var h
var g:Geo
var d:Geo
var f:Geo

func _world(p:Vector3)->Vector3:
	return SHORE+p.rotated(U,ANGLE)

func build(parent:Node3D,hub)->void:
	h=hub
	b.install(parent,hub)
	g=b.g
	d=b.d
	f=b.f
	_materials()
	b.begin(SHORE,ANGLE)
	_hull()
	for s:float in S:_wheel(s)
	b.batch("QingyanMarbleBoat",815.,259.,76.)
	_house()
	_finishings()
	b.end()
	b.batch("PaddleSteamer",742.,196.,66.)
	b.finish()
	if h.has_method("action"):
		h.action("summer_stone_tea",_world(TEA),2.22,"在石舫二层看湖",_sit)
		h.action("summer_stone_bow",_world(BOW),2.459,"看船首的石雕",_bow)
	b=null
	g=null
	d=null
	f=null

func _sit()->String:
	h.sit(_world(TEA+U*.793),_world(Vector3(19.,ABOVE-.814,28.29)))
	return "窗楣上的彩色玻璃，把湖光分成了几种颜色。"

func _bow()->String:
	if h.has_method("note"):
		h.note("清晏舫","船身用大块石料砌成。原来的中式舱楼毁于一八六〇年，光绪年间重建时改为西洋式样，两侧还加了石制机轮。\n\n仔细看廊柱，舱楼的木件也漆成了大理石纹。这里的名字取自“河清海晏”。")
		return ""
	return "舱楼的木件也漆成了大理石纹。"

func _materials()->void:
	for key in ["carved","wet"]:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/summer_back_marble.gdshader")
		mat.set_shader_parameter("chalk",preload("res://assets/surface/concrete_wall_004_Diffuse.jpg"))
		mat.set_shader_parameter("stain",preload("res://assets/yard/grey_stone_path_Diffuse.jpg"))
		mat.set_shader_parameter("hull",key=="wet")
		b.m[key]=mat
	for row in [["lapis","225489"],["amber","d29342"],["ruby","a43e30"],["aqua_glass","268598"],["leaf_glass","286751"],["plain","8ab1c1"]]:
		var glass:=StandardMaterial3D.new()
		var tint:=Color(row[1])
		glass.albedo_color=Color(tint,.125 if row[0]=="plain" else .755)
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.cull_mode=BaseMaterial3D.CULL_DISABLED
		glass.emission_enabled=true
		glass.emission=tint
		glass.emission_energy_multiplier=.088 if row[0]=="plain" else .39
		glass.roughness=.174
		glass.metallic=.236
		b.m[row[0]]=glass
	b._surface("teak","surface/life_old_wooden_floor_02",Vector3.ONE*.471,"ab795a",.631,.343)
	b._surface("lead","",Vector3.ONE,"414547",.344,.0,.381)
	b._surface("rim","surface/concrete_wall_004",Vector3.ONE*.513,"898778",.799,.314)
	# Inset encaustic floor pattern. A fourfold acanthus leaf, corner
	# diamonds and alternating narrow lines repeat across the two salons.
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384">'
	svg+='<path d="M0 0H384V384H0Z" fill="#666451"/><path d="M5 5H379V379H5Z" fill="#c7b89c"/>'
	svg+='<path d="M12 12H372V372H12Z" fill="none" stroke="#827560" stroke-width="6"/>'
	for j in 4:
		svg+='<g transform="rotate(%d 192 192)">'%(90*j)
		svg+='<path d="M192 24Q178 68 116 100L164 127Q135 149 192 175Q247 149 220 127L268 100Q206 68 192 24Z" fill="#465b5c"/>'
		svg+='<path d="M192 66Q144 122 192 115Q240 122 192 66Z" fill="#ab8057"/>'
		svg+='<path d="M22 22L113 22L48 47L22 113ZM50 50L105 64L78 78L64 105Z" fill="#795240"/>'
		svg+='<path d="M192 133Q179 148 192 153Q205 148 192 133Z" fill="#dac898"/></g>'
	svg+='<circle cx="192" cy="192" r="13" fill="#81482d"/></svg>'
	var img:=Image.new()
	if img.load_svg_from_string(svg)==OK:
		img.generate_mipmaps()
		var floor_mat:=StandardMaterial3D.new()
		floor_mat.albedo_texture=ImageTexture.create_from_image(img)
		floor_mat.roughness=.488
		floor_mat.albedo_color=Color("cec9bd")
		floor_mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		b.m["porcelain"]=floor_mat
	else:b.m["porcelain"]=b.m.flag

func _lip(height:float,pos:Vector3)->void:
	g.box("carved",Vector3(.681,height,.736),pos+U*height*.5)
	d.box("marble",Vector3(.761,.161,.837),pos+U*(height-.067))
	d.cyl("carved",.156,.289,.306,pos+U*height,12)
	d.sphere("stone",.221,pos+U*(height+.297),1.067,12,6)
	b.box(pos+U*height*.5,Vector3(.681,height,.736))

func _hull()->void:
	# Only the central opening interrupts the shoreline barrier. Short
	# invisible returns seal both sides of segment 61 beside the stone jetty.
	for s:float in S:
		b.box(Vector3(s*2.324,1.493,0),Vector3(1.326,2.991,.5))
		_lip(.847,Vector3(s*1.963,.013,-5.358))
		_lip(2.432,Vector3(s*1.988,.0,1.373))
	b.stairs(Vector3(0,.0,-5.667),Vector3(0,DECK,1.372),3.411,11,true)
	g.box("wet",Vector3(6.274,DECK,.142),Vector3(0,DECK*.5,1.33))
	for s:float in S:b.rail(Vector3(s*1.771,DECK,1.426),Vector3(s*3.135,DECK,1.426),1.38,.852)
	for i in PROFILE.size()-1:
		var a:Array=PROFILE[i]
		var c:Array=PROFILE[i+1]
		var za:float=a[0]
		var zc:float=c[0]
		var wa:float=a[1]
		var wc:float=c[1]
		var p:=Vector3(0,DECK,za)
		var q:=Vector3(0,DECK,zc)
		g.quad("flag",p-X*wa,q-X*wc,q+X*wc,p+X*wa)
		b.box(Vector3(0.,DECK*.5,(za+zc)*.5),Vector3(wa+wc,DECK,zc-za+.017))
		var up_a:=smoothstep(31.,37.321,za)*.572
		var up_c:=smoothstep(31.,37.321,zc)*.572
		for s:float in S:
			var start:=p+X*(wa*s)
			var stop:=q+X*(wc*s)
			var lower:=start-U*(DECK+.163)-X*s*.302
			var end:=stop-U*(DECK+.163)-X*s*.302
			g.quad("wet",lower,start,stop,end)
			var lip:=start+U*up_a
			var tip:=stop+U*up_c
			g.quad("carved",start-U*.131,lip,tip,stop-U*.131)
			b._span(g,"stone",start-U*.417,stop-U*.417,.149,.153)
			b._span(g,"carved",lip-U*.117,tip-U*.117,.283,.252)
			b._span(d,"rim",lip-U*.24,tip-U*.24,.182,.171)
			if i!=5:b.rail(lip,tip,2.428,.788)
			else:
				for z in [12.711,17.755]:
					var at:=Vector3(wa*s,DECK,z)
					if z<14.:b.rail(lip,at,1.533,.788)
					else:b.rail(at,tip,1.671,.788)
				b.box(Vector3(wa*s,DECK+.369,WHEEL),Vector3(.296,.91,5.27))
	_lip(2.247,Vector3(0.,.0,37.135))
	# A low engraved heraldic shield on the bow and two flanking chains.
	d.blob("carved",Vector3(.0,1.648,37.39),Vector3(.731,.412,.166),14,7)
	d.torus("rim",.313,.044,Vector3(0.,1.611,37.557),Basis(X,PI*.5),18,6)
	g.box("wet",Vector3(.517,DECK,.222),Vector3(0,DECK*.5,37.24))

func _wheel(s:float)->void:
	b.begin(Vector3(5.314*s,.543,WHEEL),PI*.5*s)
	g.cyl_between("rim",Z*.021,Z*.414,.442,16)
	d.cyl_between("carved",Z*.426,Z*.541,.349,16)
	d.torus("rim",.344,.082,Z*.531,Basis(X,PI*.5),20,6)
	for i in 14:
		var a:=i*TAU/14.
		var v:=Vector3(cos(a),sin(a),0.)
		if v.y<-.31:continue
		b._span(d,"carved",v*.341+Z*.128,v*1.91+Z*.128,.129,.283)
		d.box("stone",Vector3(.288,.362,.414),v*1.865+Z*.136,.0,.0,a)
	for r:float in [.749,1.523,1.953]:
		g.torus("carved",r,.116,Z*.269,Basis(X,PI*.5),36,7)
		d.torus("rim",r-.106,.047,Z*.293,Basis(X,PI*.5),36,6)
	for i in 24:
		var a:=i*PI/24.
		var c:=(i+1.)*PI/24.
		var v:=Vector3(cos(a),sin(a),0.)
		var w:=Vector3(cos(c),sin(c),0.)
		g.quad("carved",v*1.766+Z*.433,v*2.347+Z*.433,w*2.347+Z*.433,w*1.766+Z*.433)
		g.quad("stone",v*2.347-Z*.231,v*2.347+Z*.436,w*2.347+Z*.436,w*2.347-Z*.231)
		d.cyl_between("marble",v*2.346+Z*.438,w*2.346+Z*.438,.077,6)
		f.cyl_between("rim",v*2.184+Z*.439,w*2.184+Z*.439,.029,6)
		f.cyl_between("rim",v*1.786+Z*.438,v*2.286+Z*.438,.022,6)
	b.end()

func _column(p:Vector3,height:float,r:=.116)->void:
	var r0:=r*1.482
	g.cyl("carved",r*.877,r,height-.562,p+U*.31,12)
	g.box("rim",Vector3(r0*2.341,.117,r0*2.341),p+U*.049)
	d.cyl("carved",r0,r0+.023,.166,p+U*.093,10)
	d.cyl("stone",r,r0,.136,p+U*.231,12)
	d.cyl("carved",r0*1.11,r,.218,p+U*(height-.413),12)
	g.box("carved",Vector3(r0*2.47,.169,r0*2.47),p+U*(height-.131))
	for y:float in [.328,height-.368]:
		f.torus("carved",r+.019,.025,p+U*y,Basis.IDENTITY,12,5)
	for j in 7:
		var v:=(X*sin(j*TAU/7.)+Z*cos(j*TAU/7.))
		f.cyl_between("marble",p+v*r+U*(height-.374),p+v*r0+U*(height-.169),.023,5)
	b.cylinder(p,r*1.17,height)

func _fan(p:Vector3,r:float,seed:int)->void:
	# Stained-glass fans use the real apertures. No scenery bitmap is
	# painted onto the glass: views of the lake stay parallax-correct.
	for i in 16:
		var a:=i*PI/16.
		var c:=(i+1)*PI/16.
		var u:=Vector3(cos(a),sin(a),0.)
		var v:=Vector3(cos(c),sin(c),0.)
		g.tri(GEM[(i+seed)%8],p,p+u*r*.58,p+v*r*.58)
		g.quad(GEM[(i+seed+3)%8],p+u*r*.58,p+u*r,p+v*r,p+v*r*.58)
		d.cyl_between("lead",p+u*r*.58,p+v*r*.58,.018,5)
		if i%2==0:d.cyl_between("lead",p,p+u*r,.016,5)
		g.cyl_between("carved",p+u*(r+.041),p+v*(r+.041),.073,7)
		var q:=p+u*(r+.087)
		var t:=p+v*(r+.087)
		if absf(q.x-t.x)>.00001:
			d.quad("carved",q,t,Vector3(t.x,p.y+r+.13,p.z),Vector3(q.x,p.y+r+.13,p.z))
	d.box("carved",Vector3(2.*r+.197,.091,.176),p)
	f.blob("rim",p,Vector3(.096,.119,.071),9,5)

func _bay(w:float,height:float,entry:bool,seed:int)->void:
	var radius:=minf(.933,w*.413)
	var spring:=height-.406-radius
	var rail:=.731
	var side:=w*.5-radius
	var center:=U*(spring+rail)*.5
	for s:float in S:
		var p:=X*s*(radius+side*.5)
		g.box("carved",Vector3(side,height,.214),p+U*height*.5)
		d.box("rim",Vector3(.061,spring,.242),Vector3(s*(radius+.062),spring*.5,0))
		d.box("marble",Vector3(.089,height-.318,.314),Vector3(s*(w*.5-.018),(height-.318)*.5,0))
		g.box("carved",Vector3(.236,.164,.411),Vector3(s*(radius+.122),spring-.089,0))
		if entry:b.box(p+U*height*.5,Vector3(side,height,.226))
	g.box("carved",Vector3(w,.382,.22),U*(height-.168))
	_fan(U*spring,radius,seed)
	g.box("stone",Vector3(.173,.271,.353),U*(height-.331))
	if not entry:
		b.box(U*height*.5,Vector3(w,height,.207))
		g.box("carved",Vector3(w,rail,.239),U*rail*.5)
		d.box("marble",Vector3(w+.015,.12,.328),U*rail)
		d.box("rim",Vector3(w-.093,.088,.287),U*.134)
		for j in 3:
			var x:=(j-1.)*radius*.64
			d.box("carved",Vector3(.057,spring-rail,.148),center+X*x)
		for j in 4:
			var x:=(j-1.5)*radius*.5
			d.card("plain",center+X*x,X,U,radius*.249,(spring-rail)*.487)
			if j==0 or j==3:
				d.box("lead",Vector3(.023,spring-rail,.042),center+X*(x*1.137))
				for k in 4:
					var pt:=Vector3(x*1.217,rail+(k+.5)*(spring-rail)*.25,.0)
					g.card(GEM[(j+k+seed)%8],pt,X,U,radius*.066,(spring-rail)*.121)
			f.box("marble",Vector3(.217,.335,.256),Vector3(x,.41,0))
		d.box("carved",Vector3(radius*2.,.051,.125),center+U*.145)
	else:
		for s:float in S:
			var p:=Vector3(s*(radius+.06),spring*.5,-.466)
			var turn:=-s*.315
			d.box("teak",Vector3(.066,spring,.871),p,turn)
			d.box("plain",Vector3(.071,spring*.59,.719),p+U*.192,turn)
			d.cyl("gold",.022,.022,.198,p+Vector3(-.073*s,.0,-.279),7)
		d.box("rim",Vector3(w,.052,.368),U*.012)

func _salon(base:float,high:float,half:float,start:float,stop:float,bays:int)->void:
	var span:=(stop-start)/bays
	for s:float in S:
		for j in bays:
			var p:=Vector3(s*half,base,start+span*(j+.5))
			b.begin(p,s*PI*.5)
			_bay(span,high,false,j)
			b.end()
		var pt:=Vector3(.0,base,stop if s>0. else start)
		for j in 3:
			b.begin(pt+X*(j-1)*half*2./3.,.0 if s>0. else PI)
			_bay(half*2./3.,high,j==1,j+3)
			b.end()

func _house()->void:
	# Upper landing and slab leave a true cut around the interior stairs.
	var back:=6.321
	var front:=30.141
	var half:=4.451
	for rect in [[-half,half,back,10.963],[-half,-2.518,10.963,17.245],[-.841,half,10.963,17.245],[-half,half,17.245,front]]:
		var center:=Vector3((rect[0]+rect[1])*.5,ABOVE-.14,(rect[2]+rect[3])*.5)
		var span:=Vector3(rect[1]-rect[0],.279,rect[3]-rect[2])
		g.box("carved",span,center)
		b.box(center,span)
		d.card("porcelain",center+U*.145,X,-Z,span.x*.5,span.z*.5,Rect2(Vector2(center.x,center.z),Vector2(span.x,span.z)/.612))
	d.card("porcelain",Vector3(0.,DECK+.011,17.77),X,-Z,3.341,10.671,Rect2(.0,.0,11.,35.))
	_salon(DECK,ABOVE-DECK-.278,3.263,7.217,26.418,8)
	_salon(ABOVE,TOP-ABOVE-.238,2.782,8.093,26.73,7)
	b.stairs(Vector3(-1.681,DECK,17.245),Vector3(-1.681,ABOVE,10.963),1.581,20,false,DECK)
	for s:float in S:
		var x:=-1.681+s*.814
		b.rail(Vector3(x,DECK+.063,17.245),Vector3(x,ABOVE+.063,10.963),1.37,.74)
		b.rail(Vector3(x,ABOVE,10.963),Vector3(x,ABOVE,17.245),1.32,.789)
	b.rail(Vector3(-2.523,ABOVE,17.245),Vector3(-.836,ABOVE,17.245),1.52,.789)
	# The porch is continuous around both decks.
	for s:float in S:
		for i in 9:
			var z:=lerpf(6.67,29.817,i/8.)
			_column(Vector3(s*4.181,DECK,z),ABOVE-DECK-.239)
			_column(Vector3(s*3.768,ABOVE,z),TOP-ABOVE-.26)
		for y:float in [ABOVE-.299,TOP-.305]:
			var x:=4.238 if y<ABOVE else 3.816
			g.box("carved",Vector3(.351,.226,23.494),Vector3(x*s,y,18.261))
			d.box("rim",Vector3(.391,.067,23.472),Vector3(x*s,y-.111,18.261))
		b.rail(Vector3(4.254*s,ABOVE,6.579),Vector3(4.254*s,ABOVE,29.951),1.727,.764)
	for z:float in [6.578,29.951]:
		b.rail(Vector3(-4.254,ABOVE,z),Vector3(4.254,ABOVE,z),1.668,.769)
		for s:float in S:
			_column(Vector3(1.699*s,DECK,z+.034),ABOVE-DECK-.238,.133)
			_column(Vector3(1.554*s,ABOVE,z+.034),TOP-ABOVE-.222,.126)
	g.box("carved",Vector3(8.474,.317,24.043),Vector3(0.,TOP-.116,18.241))
	g.box("rim",Vector3(8.273,.083,23.771),Vector3(0.,TOP+.064,18.241))
	for s:float in S:
		for y:float in [ABOVE,TOP]:
			var x:=4.464 if y<6. else 4.284
			g.box("marble",Vector3(.115,.173,23.982),Vector3(x*s,y-.153,18.245))
			d.box("rim",Vector3(.119,.048,23.979),Vector3(x*s,y-.178,18.245))
		_parapet(Vector3(4.078*s,TOP+.063,18.241),PI*.5*s,23.598)
		_parapet(Vector3(0,TOP+.063,18.241+11.799*s),0. if s>0. else PI,8.156)
	b.plaque(Vector3(0.,4.321,30.041),"清晏舫",2.335,.619)

func _scroll()->Mesh:
	var part:=Geo.new(b.m)
	var prev:=Vector3(.043,.024,0)
	for j in 10:
		var a:=j*.428
		var r:=.156-.009*j
		var next:=Vector3(.316+r*sin(a),.176-r*cos(a),0.)
		part.cyl_between("carved",prev,next,.038,6)
		prev=next
	part.blob("carved",Vector3(.294,.188,.0),Vector3(.043,.06,.044),6,3)
	return part.to_mesh()

func _parapet(p:Vector3,turn:float,w:float)->void:
	b.begin(p,turn)
	d.box("carved",Vector3(w,.136,.189),U*.063)
	d.box("carved",Vector3(w,.093,.215),U*.464)
	var n:=maxi(1,roundi(w/.981))
	for j in n:
		var x:=w*((j+.5)/n-.5)
		for s:float in S:
			var basis:=Basis(U,PI if s<0. else .0)
			b.repeat("Scroll",Transform3D(basis,Vector3(x,.112,0)),_scroll,89.)
		d.box("rim",Vector3(.124,.651,.194),Vector3(x,.329,.0))
		d.blob("carved",Vector3(x,.714,.0),Vector3(.134,.165,.119),8,5)
		if j%3==0:
			d.box("carved",Vector3(.316,.491,.329),Vector3(x,.447,.0))
			d.cyl("stone",.197,.164,.126,Vector3(x,.793,.0),10)
			d.blob("carved",Vector3(x,.991,.0),Vector3(.149,.153,.149),8,5)
	b.end()

func _salon_lamp(p:Vector3)->void:
	f.cyl("brass_boat",.008,.008,.281,p-U*.289,7)
	f.cyl("teak",.194,.036,.146,p-U*.386,10)
	f.blob("paper",p-U*.451,Vector3(.192,.13,.192))
	f.torus("brass_boat",.186,.018,p-U*.456,Basis.IDENTITY,12,5)
	var lamp:=OmniLight3D.new()
	lamp.position=b.g._cur()*(p-U*.538)
	lamp.light_color=Color("ffdcaa")
	lamp.omni_range=4.931
	lamp.omni_attenuation=1.539
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=18.22
	lamp.distance_fade_length=9.
	lamp.light_energy=.622
	b.parent.add_child(lamp)

func _chair(p:Vector3,yaw:float)->void:
	b.begin(p,yaw)
	d.box("teak",Vector3(.56,.083,.492),U*.427)
	d.box("oxblood",Vector3(.512,.061,.446),U*.492)
	for s:float in S:
		for t:float in S:d.box("nut",Vector3(.056,.412,.049),Vector3(.231*s,.231,.192*t))
		d.cyl("teak",.033,.032,.648,Vector3(s*.242,.431,-.211),9)
		d.box("teak",Vector3(.046,.064,.444),Vector3(s*.244,.673,.0))
		f.box("nut",Vector3(.039,.189,.044),Vector3(s*.239,.574,.144))
	d.box("teak",Vector3(.58,.132,.068),Vector3(0,1.045,-.216))
	d.box("nut",Vector3(.211,.463,.058),Vector3(.0,.774,-.207))
	f.torus("brass_boat",.078,.012,Vector3(.0,.857,-.176),Basis(X,PI*.5),12,5)
	b.box(U*.466,Vector3(.541,.936,.511))
	b.shade(U*.014,.473,.435)
	b.end()

func _tea(p:Vector3)->void:
	b.cylinder(p,.526,.819)
	d.cyl("teak",.56,.567,.091,p+U*.73,20)
	d.torus("brass_boat",.561,.016,p+U*.784,Basis.IDENTITY,20,5)
	for i in 4:
		var v:=Vector3(sin(i*PI*.5),0,cos(i*PI*.5))
		d.cyl("nut",.041,.032,.746,p+v*.406,9)
		d.cyl_between("teak",p+v*.428+U*.211,p+U*.212,.037,8)
	var p0:=p+U*.829
	f.cyl("brass_boat",.204,.229,.031,p0,16)
	f.blob("cobalt",p0+U*.124,Vector3(.119,.099,.131))
	f.cyl("marble",.071,.087,.037,p0+U*.2,15)
	f.sphere("cobalt",.026,p0+U*.244,1.,9,4)
	f.torus("cobalt",.075,.019,p0+Vector3(-.133,.137,0),Basis(X,PI*.5),14,5)
	f.cyl_between("cobalt",p0+Vector3(.079,.11,0),p0+Vector3(.192,.212,0),.024,8)
	for s:float in S:
		var cup:=p+Vector3(.143,.821,.329*s)
		f.cyl("marble",.064,.038,.068,cup,14)
		f.cyl("teak",.056,.053,.009,cup+U*.068,14)
		f.torus("cobalt",.061,.006,cup+U*.063,Basis.IDENTITY,14,5)
	b.shade(p+U*.013,.84,.79)

func _finishings()->void:
	b.m["brass_boat"]=b.m.gold
	for y:float in [DECK,ABOVE]:
		for z:float in [11.133,19.221,24.551]:
			_salon_lamp(Vector3(.517,y+2.926,z))
		var x:=1.321 if y==ABOVE else 1.661
		_tea(Vector3(x,y,22.802))
		_chair(Vector3(x+.07,y,23.771),PI+.139)
		_chair(Vector3(x-.064,y,21.812),-.149)
		_tea(Vector3(-x,y,20.149))
		_chair(Vector3(-x+.075,y,21.214),PI-.127)
		_chair(Vector3(-x-.107,y,19.224),.081)
	for s:float in S:
		for z:float in [7.366,12.672,17.758,27.951]:
			var root:=Vector3(4.111*s,ABOVE+.021,z)
			f.cyl("bronze",.054,.069,.417,root,10)
			f.torus("lead",.103,.021,root+U*.35,Basis(Z,PI*.5),12,5)
		var post:=Vector3(3.667*s,DECK,32.158)
		d.cyl("rim",.146,.163,.544,post,10)
		d.cyl("carved",.197,.142,.077,post+U*.529,10)
		b.cylinder(post,.169,.591)
		var prev:=post+U*.398
		for j in 14:
			var t:=(j+1.)/14.
			var point:=prev.lerp(Vector3(3.846*s,2.416,34.173),1./(14.-j))
			point.y=DECK+.323+.461*t-.246*sin(t*PI)
			f.cyl_between("bronze",prev,point,.029,6)
			prev=point
