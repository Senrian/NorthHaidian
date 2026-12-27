extends RefCounted
## Retained sandstone cut behind the three temple roofs. The masonry belongs to
## the larger city. Irregular strata, plantings and galleries soften its edge.
const Frame=preload("res://scripts/huiguan_frame.gd")
const Detail=preload("res://scripts/hongya_details.gd")
const P=Frame.Paint
const X:=Vector3.RIGHT
const U:=Vector3.UP
const Z:=Vector3.BACK
const LOW:=7.038
const HIGH:=51.536
const LEFT:=393.247
const RIGHT:=503.761
const EARTH:=Color("90765c")
const BASALT:=Color("56514a")
const MOSS:=Color("536044")
const LEAF:=Color("b3d383")
var b:Frame
var d:Detail
var city
var n:=FastNoiseLite.new()

func _init(batch:Frame,detail:Detail,w)->void:
	b=batch
	d=detail
	city=w
	n.seed=499152
	n.frequency=.103
	n.fractal_octaves=4

func _face(x:float,y:float)->Vector3:
	var v:=(y-LOW)/(HIGH-LOW)
	var a:=sin(x*.128+1.666)*.531
	var strata:=sin(y*2.358+a*2.39)+.431*sin(y*4.19+a*2.77)
	var carved:=absf(n.get_noise_2d(x*1.289,y*1.899))
	var cap:=smoothstep(14.923,23.5,y)
	var z:=467.126+.386*cap-.381*v+n.get_noise_2d(x,y*.466)*1.155+strata*.208+carved*.693
	z+=cap*maxf(.0,.61+n.get_noise_2d(x*.762,y*.769))
	return Vector3(x,y,clampf(z,466.184,468.946+cap*1.224))

func build()->void:
	var surface:=b.sample(2,446.)
	var nx:=141
	var ny:=71
	for j:int in ny+1:
		for i:int in nx+1:
			var y:=lerpf(LOW,HIGH,float(j)/ny)
			var x:=lerpf(LEFT,RIGHT,float(i)/nx)
			if j>0 and j<ny:y+=b.rng.randf_range(-.132,.132)
			if i>0 and i<nx:x+=b.rng.randf_range(-.177,.177)
			var p:=_face(x,y)
			var across:=_face(x+.077,y)-p
			var rise:=_face(x,y+.077)-p
			var normal:=across.cross(rise).normalized()
			var moss:=smoothstep(-.181,.393,n.get_noise_2d(x+.229,y*1.311))
			var tint:=BASALT.lerp(EARTH,.668+.298*sin(y*1.018+n.get_noise_2d(x,y)*1.391))
			tint=tint.lerp(MOSS,moss*.801).srgb_to_linear()
			tint.a=.34
			if i==0 or i==nx:p.z=466.02
			if j==ny:p.z=466.385
			surface.add(p,Vector2(x,-y),normal,tint)
			if i>0 and j>0:
				var id:=surface.points.size()-1
				surface.cell(id-nx-2,id-nx-1,id,id-1,true)
	b.body(Vector3(447.504,12.651,467.425),Vector3(106.896,11.312,3.15))
	for j:int in 132:
		var x:=b.rng.randf_range(395.761,501.298)
		var y:=b.rng.randf_range(16.994,49.436)
		var p:=_face(x,y)
		var r:=b.rng.randf_range(.731,1.722)
		b.stone(p,Vector3(2.185*r,1.233*r,1.173*r),EARTH.lerp(BASALT,b.rng.randf()))
		if j%3==0:
			var shoot:=p+Vector3(.153,.412,.715)*r
			d.leaves(shoot,r*.983,8)
			_trailer(shoot,r*b.rng.randf_range(1.62,4.83))
			if j%6==0:
				_trailer(shoot+X*r*.87,r*1.429)
				_trailer(shoot-X*r*.61,r*2.816)
	for j:int in 23:
		var x:=396.859+4.658*j+b.rng.randf_range(-.656,.656)
		var y:=23.536+1.591*sin(x*.374)+4.39*n.get_noise_2d(x*.441,434.)
		if x>451. and x<465.:y+=5.832
		var p:=_face(x,y)
		var r:=b.rng.randf_range(.875,1.291)
		b.stone(p,Vector3(4.169,1.986,2.934)*r,EARTH.lerp(MOSS,b.rng.randf()))
		d.leaves(p+Z*1.241,r*2.141,10)
		if city and city.has_method("tree") and j%2==0:
			city.tree(p+Z*.563+U*.51,b.rng.randf_range(5.477,9.493),5 if j%3 else 1)
		_trailer(p+Z*1.133,r*3.763)
	b.box(Vector3(448.484,51.877,466.509),Vector3(109.49,1.088,1.073),P.MASON,Color("78695c"))
	for i:int in 34:
		var p:=Vector3(395.641+i*3.174,52.448,467.093)
		d.leaves(p,1.293,7)
		if i%2:_trailer(p,b.rng.randf_range(2.556,5.983))
	# Two staggered galleries, tucked into a natural break in the cliff.
	_gallery(397.672,417.151,32.474,Color("d9cdb7"),true)
	_gallery(417.07,429.643,29.066,Color("dabb85"),false)
	_gallery(442.981,459.227,32.147,Color("d6c3a9"),false)
	_gallery(459.213,480.834,28.611,Color("ede3ce"),true)
	_gallery(480.816,493.631,30.495,Frame.SAND,false)

func _trailer(p:Vector3,h:float)->void:
	var count:=maxi(4,ceili(h*1.854))
	var prev:=p
	var seed:=p.x*.754
	for j:int in count:
		var t:=(j+1.)/count
		var x:=.473*sin(seed+3.277*t)
		var q:=p+Vector3(x,-h*t,.463+t*.171)
		b.beam(prev,q,.042,.043,P.WOOD,Color("6b552a"),1)
		var scale:=1.-t*.385
		var outer:=(1. if j%2 else -1.)
		d.leaf_card(q+X*.287*outer,Vector3(.677,.0,.127)*scale,Vector3(.081*outer,-.982,-.11)*scale,LEAF.lerp(Color("e7eaac"),b.rng.randf()*.61),1)
		prev=q

func _gallery(x0:float,x1:float,y:float,tint:Color,high:bool)->void:
	var width:=x1-x0
	var c:=Vector3((x0+x1)*.5,y,468.625)
	var n_piers:=maxi(3,roundi(width/3.482))
	var h:=4.263 if high else 3.633
	b.box(c+U*h*.5,Vector3(width,h,3.129),P.WHITE,tint)
	b.gable(c+U*h+Z*.752,width+.436,6.269,1.354,X,.307)
	b.box(c+Z*.941,Vector3(width,.37,4.463),P.WOOD,Frame.DARKWOOD)
	b.band(c+Z*2.958+U*(h-.257),width,.352,Frame.FIR,X,false)
	d.rail(c-X*width*.5+Z*2.896,c+X*width*.5+Z*2.896,2.998,false,false)
	for j:int in n_piers+1:
		var p:=c+X*(float(j)/n_piers-.5)*width
		var length:=b.rng.randf_range(4.774,7.119)
		b.box(p+Z*2.591+U*h*.5,Vector3(.176,h,.163),P.WOOD,Frame.DARKWOOD)
		b.beam(p-U*.164+Z*2.972,p-U*length-Z*1.671,.346,.328,P.WOOD,Frame.DARKWOOD)
		b.beam(p-U*.161+Z*2.172,p-U*(length*.773)-Z*.918,.181,.234,P.WOOD,Frame.FIR,1)
		if j==n_piers:continue
		var panel_center:=p+X*.5*width/n_piers+Z*1.699
		b.panels(panel_center,width/n_piers*.822,h*.853,X,.362)
		if j%2==0:d.lantern(panel_center+Z*1.376+U*(h-1.123),.581,false,.705,1)
