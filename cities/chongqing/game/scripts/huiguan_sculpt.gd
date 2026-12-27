extends RefCounted
## Small reliefs made directly in mesh space. Stone, cut wood and gold leaf
## share one weathering shader, with the material encoded in the spare channel.
const Batch=preload("res://scripts/hongya_batch.gd")
const SLOT:=8
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const STONE:=Color("b1ada0")
const SHADE:=Color("737061")
const IVORY:=Color("d8cab4")
const EYE:=Color("3e3b31")
const GOLD:=Color("efbe66")
const GILT:=Color("e89134")
const BRASS:=Color("bc7a32")
const CINNABAR:=Color("a02410")
const INLAY:=Color("164f4a")
const WALNUT:=Color("512816")
var b:Batch
var sheet:Batch.Sheet
var origin:=Vector3.ZERO
var frame:=Basis.IDENTITY

func _init(batch:Batch)->void:
	b=batch
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/huiguan_sculpt.gdshader")
	material.set_shader_parameter("weather",load("res://art/hongya_rock.jpg"))
	material.set_shader_parameter("grain",load("res://art/hongya_rock_n.jpg"))
	b.surfaces.append(material)

func _color(c:Color)->Color:
	var tint:=c.srgb_to_linear()
	tint.a=1. if c==GOLD or c==GILT or c==BRASS else .21
	return tint

func _oval(c:Vector3,r:Vector3,tint:Color,rot:Basis=Basis.IDENTITY,cols:int=9,rows:int=5)->void:
	var pigment:=_color(tint)
	var ax:=frame*rot
	var base:=origin+frame*c
	for j:int in rows+1:
		var v:=float(j)/rows*PI-.5*PI
		for i:int in cols+1:
			var a:=float(i)/cols*TAU
			var q:=Vector3(cos(v)*cos(a),sin(v),cos(v)*sin(a))
			var point:=base+ax*(q*r)
			var normal:=(ax*(q/r)).normalized()
			sheet.add(point,Vector2.ZERO,normal,pigment)
			if j>0 and i>0:
				var id:=sheet.points.size()-1
				sheet.cell(id-cols-2,id-cols-1,id,id-1)

func _cord(path:Array,r:float,tint:Color,segments:int=5,pinch:float=.0)->void:
	var pigment:=_color(tint)
	var last_axis:=Vector3.ZERO
	var count:=path.size()
	for j:int in count:
		var p:Vector3=path[j]
		var d:Vector3=(path[mini(j+1,count-1)]-path[maxi(0,j-1)]).normalized()
		var side:=d.cross(Z)
		if side.length_squared()<.002:side=d.cross(U)
		side=side.normalized()
		if j>0:
			var carry:=last_axis-d*last_axis.dot(d)
			if carry.length_squared()>.0001:side=carry.normalized()
		last_axis=side
		var up:=side.cross(d)
		var s:=r*(1.-pinch*pow(absf(float(j)/(count-1)*2.-1.),2.))
		var base:=origin+frame*p
		for i:int in segments+1:
			var a:=TAU*float(i)/segments
			var n:=frame*(side*cos(a)+up*sin(a))
			sheet.add(base+n*s,Vector2.ZERO,n,pigment)
			if i>0 and j>0:
				var id:=sheet.points.size()-1
				sheet.cell(id-segments-2,id-segments-1,id,id-1)

func _arc(c:Vector3,r:Vector2,a:float,end:float,thickness:float,tint:Color,points:int=16,fall:float=.0)->void:
	var path:=[]
	for j:int in points+1:
		var t:=float(j)/points
		var theta:=lerpf(a,end,t)
		var q:=Vector3(r.x*cos(theta),r.y*sin(theta),.0)*(1.-fall*t)
		path.append(c+q)
	_cord(path,thickness,tint,5,minf(.76,fall*1.293))

func lion(p:Vector3,side:float)->void:
	sheet=b.sample(SLOT,p.x,1)
	origin=p
	frame=Basis(U,-.183*side)
	var buff:=STONE.lerp(SHADE,.33)
	# Haunches, raised chest, curling tail and the mane below the stone collar.
	_oval(Vector3(0.,.337,-.137),Vector3(.398,.391,.412),buff,Basis(X,.127),14,7)
	_oval(Vector3(0.,.669,-.037),Vector3(.352,.478,.327),STONE,Basis(X,.288),14,7)
	_cord([Vector3(.035,.254,-.414),Vector3(.18*side,.267,-.548),Vector3(.376*side,.436,-.537),Vector3(.398*side,.577,-.419),Vector3(.241*side,.722,-.401)],.064,SHADE,7,.325)
	for k:float in [-1.,1.]:
		_oval(Vector3(k*.285,.282,-.187),Vector3(.201,.267,.329),STONE,Basis(X,.374),11,6)
		_oval(Vector3(k*.343,.086,-.031),Vector3(.129,.078,.197),STONE)
		_arc(Vector3(k*.306,.423,.068),Vector2(.113,.123),-.56,5.207,.023,SHADE,12,.686)
		var raised:=1. if side==k else .0
		var ankle:=Vector3(k*.206,.164+.246*raised,.364)
		_cord([Vector3(k*.219,.72,.055),Vector3(k*.243,.513,.153),Vector3(k*.22,.336+.183*raised,.231),ankle],.103,STONE,9,.101)
		_oval(ankle+Z*.066-U*.058,Vector3(.133,.093,.166),STONE)
		for i:int in 3:
			_oval(ankle+Vector3((i-1)*.079,-.076,.177),Vector3(.046,.063,.072),IVORY,Basis(X,.229),7,4)
		if raised>0.:
			var ball:=ankle-U*.251+Z*.061
			_oval(ball,Vector3.ONE*.171,SHADE,Basis.IDENTITY,12,6)
			_arc(ball+Z*.117,Vector2.ONE*.111,.0,TAU,.025,STONE)
			for i:int in 6:
				var a:=TAU*i/6.
				var leaf:=ball+Vector3(.057*cos(a),.057*sin(a),.147)
				_oval(leaf,Vector3(.04,.015,.017),IVORY,Basis(Z,a),6,3)
	var throat:=Vector3(.0,.709,.236)
	_cord([Vector3(-.309,.86,.059),throat-X*.213,throat-U*.11+Z*.046,throat+X*.213,Vector3(.309,.86,.059)],.036,SHADE,8)
	for i:int in 7:
		var x:=(i-3)*.081
		_oval(throat+Vector3(x,-.163+absf(x)*.5,.025),Vector3(.042,.074,.048),IVORY)
	var head:=Vector3(.0,1.083,.119)
	_oval(head,Vector3(.394,.369,.351),STONE,Basis(X,-.097),16,9)
	# Conch-shaped curls and raised ears around the crown.
	for j:int in 17:
		var a:=-1.261+5.688*float(j)/16.
		var q:=head+Vector3(.399*cos(a),.373*sin(a),-.046)
		_oval(q,Vector3(.124,.129,.146),buff,Basis(Z,a),9,5)
		_arc(q+Z*.113,Vector2.ONE*.097,a,a+7.543,.023,STONE,12,.886)
	for k:float in [-1.,1.]:
		_oval(head+Vector3(.316*k,.271,-.014),Vector3(.139,.154,.081),STONE,Basis(Z,-.429*k))
		_oval(head+Vector3(.33*k,.264,.067),Vector3(.081,.109,.014),SHADE,Basis(Z,-.429*k))
		_oval(head+Vector3(.198*k,-.076,.211),Vector3(.164,.157,.144),buff)
		for j:int in 3:
			var cheek:=head+Vector3(.231*k,-.171-.061*j,.212)
			_cord([cheek+U*.103,cheek+X*k*.064+Z*.066,cheek+X*k*.114+U*.091+Z*.041,cheek+X*k*.146+U*.158],.031,IVORY,5,.706)
		var eye:=head+Vector3(.156*k,.092,.292)
		_oval(eye,Vector3(.116,.109,.086),SHADE,Basis(Z,.128*k),11,6)
		_oval(eye+Z*.043,Vector3(.091,.078,.069),IVORY,Basis.IDENTITY,10,6)
		_oval(eye+Z*.102-X*.014*k,Vector3(.042,.051,.025),EYE)
		_oval(eye+Z*.127-X*.023*k+U*.016,Vector3.ONE*.009,IVORY)
		var brow:=eye+U*.112
		_cord([brow-X*.103*k-U*.042,brow-X*.061*k+U*.026,brow+X*.068*k+U*.069,brow+X*.166*k+U*.115,brow+X*.204*k+U*.089],.053,STONE,7,.747)
		_arc(eye+Vector3(.136*k,-.124,.058),Vector2(.078,.062),.0,7.738,.016,IVORY,11,.851)
		_oval(head+Vector3(.121*k,-.096,.342),Vector3(.103,.074,.093),IVORY)
		_oval(head+Vector3(.066*k,-.028,.431),Vector3(.038,.023,.015),EYE,Basis(Z,.523*k))
	var chin:=head+Vector3(.0,-.221,.261)
	_oval(chin,Vector3(.229,.132,.139),STONE)
	_oval(chin+U*.049+Z*.096,Vector3(.199,.095,.066),EYE)
	_oval(chin+U*.002+Z*.146,Vector3(.102,.037,.036),SHADE)
	for k:float in [-1.,1.]:
		_oval(chin+Vector3(k*.141,.066,.144),Vector3(.028,.056,.028),IVORY,Basis(Z,-.301*k))
	for i:int in 5:
		var x:=(i-2)*.039
		_oval(chin+Vector3(x,.097,.152),Vector3(.022,.023,.021),IVORY)
	_oval(head+Vector3(0.,-.028,.361),Vector3(.138,.069,.073),SHADE,Basis.IDENTITY,11,5)
	for j:int in 5:
		var x:=(j-2)*.066
		var s:=chin+Vector3(x,-.079,.031)
		_cord([s,s+Vector3(.0,-.095,.066),s+Vector3(.041,-.124,.046),s+Vector3(.051,-.149,.017)],.035,STONE,5,.663)


func ornament(c:Vector3,r:float,normal:Vector3,petals:int)->void:
	sheet=b.sample(SLOT,c.x,1)
	var first:=(U.cross(normal)).normalized() if absf(normal.y)<.996 else X
	origin=c
	frame=Basis(first,normal.cross(first),normal)
	var front:=Z*.009
	_oval(front,Vector3(r*.996,r*.996,.052),WALNUT,Basis.IDENTITY,48,4)
	_oval(front+Z*.049,Vector3(r*.929,r*.929,.031),INLAY,Basis.IDENTITY,48,4)
	_arc(front+Z*.032,Vector2.ONE*r*.987,.0,TAU,.018*r,BRASS,64)
	_arc(front+Z*.047,Vector2.ONE*r*.939,.0,TAU,.014*r,GOLD,64)
	_arc(front+Z*.091,Vector2.ONE*r*.684,.0,TAU,.019*r,GILT,48)
	_arc(front+Z*.091,Vector2.ONE*r*.611,.0,TAU,.013*r,BRASS,48)
	for j:int in petals:
		var a:=TAU*float(j)/petals
		var radial:=Vector3(cos(a),sin(a),.0)
		var crossway:=Z.cross(radial)
		var bud:=front+radial*r*.809+Z*.098
		_arc(bud,Vector2.ONE*r*.112,a+.839,a+8.401,r*.017,GOLD,14,.859)
		_oval(bud+crossway*.129*r,Vector3(r*.061,r*.021,.028),GILT,Basis(Z,a-.392),6,3)
		_oval(bud,Vector3.ONE*r*.021,CINNABAR,Basis.IDENTITY,6,3)
		var t:=front+Z*.113
		var p1:=t+radial*.231*r
		var p2:=t+radial*.414*r
		var p3:=t+radial*.597*r
		_oval(p2,Vector3(.176*r,.078*r,.056),GILT,Basis(Z,a),7,4)
		for k:int in [-1,1]:
			var path:=[p1,p1+crossway*r*.068*k+radial*r*.078,p2+crossway*r*.091*k,p3+crossway*r*.056*k-radial*.046*r,p3]
			_cord(path,r*.014,GOLD,4,.521)
		_oval(p2+Z*.058,Vector3(.091*r,.024*r,.027),GOLD,Basis(Z,a),7,3)
	_oval(front+Z*.112,Vector3(.247*r,.247*r,.056),CINNABAR,Basis.IDENTITY,21,4)
	_arc(front+Z*.137,Vector2.ONE*.239*r,0.,TAU,.024*r,GOLD,28)

func lattice(c:Vector3,r:float,normal:Vector3)->void:
	sheet=b.sample(SLOT,c.x,1)
	origin=c
	var first:=U.cross(normal).normalized()
	frame=Basis(first,U,normal)
	var base:=Z*.081
	_arc(base+Z*.016,Vector2.ONE*r,.0,TAU,.075*r,SHADE,40)
	_arc(base+Z*.083,Vector2.ONE*r*.925,.0,TAU,.036*r,STONE,36)
	_arc(base+Z*.127,Vector2.ONE*r*.879,.0,TAU,.058*r,WALNUT,36)
	_arc(base+Z*.163,Vector2.ONE*r*.862,.0,TAU,.019*r,BRASS,36)
	_arc(base+Z*.177,Vector2.ONE*r*.692,.0,TAU,.026*r,WALNUT,36)
	for i:int in 12:
		var a:=i*PI/6.
		var axis:=Vector3(cos(a),sin(a),.0)
		var side:=Z.cross(axis)
		var t:=base+Z*.177
		var foot:=t+axis*.692*r
		var tip:=t+axis*.855*r
		_cord([foot,foot+side*r*.131,tip+side*r*.131,tip],r*.024,WALNUT,4)
		_cord([foot,foot-side*r*.04,tip-side*r*.04,tip],r*.023,WALNUT,4)
		_oval(foot,Vector3.ONE*.027*r,GOLD,Basis.IDENTITY,6,3)
