extends RefCounted
## Reference notes for the compressed trail and observation garden.
## 重庆市政府 · 青石路、休息亭、茶馆和石凳
## https://www.cq.gov.cn/ywdt/jrcq/202101/t20210131_8862580.html
## 重庆市地方志办公室 · 黄葛树荫、山地石板和商旅古道
## https://dfz.cq.gov.cn/zqlswh/rwby_417819/202511/t20251128_15196810.html
## 南岸区政府 · 一棵树观景园、观景台、阁、亭和品茗
## https://www.cqna.gov.cn/zjna/ns/hlns/nsjd/202601/t20260129_15363050.html
## Exterior photographs used as visual references for lanterns, tea settings
## and the bands of the circular viewing tower. No web photos are embedded.
## https://th.trip.com/travel-guide/attraction/chongqing/huangge-ancient-path-31658739/
## https://you.ctrip.com/sight/chongqing158/45792.html

const Craft=preload("res://scripts/craft.gd")
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const TOP_HEIGHT:=19.74
const TEA:=Vector3(455.76,42.117,1175.56)
const INK:=Color("304443")
const PINE:=Color("935136")
const MAHOGANY:=Color("572c20")
const GOLD:=Color("bb8e53")
const GILT:=Color("ffdb96")
const TILE:=Color("46575d")
const GREY:=Color("a4a196")
const ROCK:=Color("cabca6")
const WHITE:=Color("ffe6bb")
const LAMP:=Color("f84420")
var q:Craft
var lamps:Array[OmniLight3D]=[]
var tables:=PackedVector3Array()
var vista:Vector3
var shelter:Vector3

func prepare(host:Node3D)->void:
	q=host.q
	var p:PackedVector3Array=host.points
	vista=p[310]+_side(p,310)*6.318+U*.203
	shelter=p[151]+_side(p,151)*5.297+U*.105

func _side(points:PackedVector3Array,i:int)->Vector3:
	return (points[i+1]-points[i-1]).cross(U).normalized()

func night(dark:float)->void:
	for l in lamps:
		l.visible=dark>.047
		l.light_energy=dark*1.687

func _light(p:Vector3,r:float)->void:
	var light:=OmniLight3D.new()
	light.visible=false
	light.omni_range=r
	light.omni_attenuation=1.389
	light.light_color=Color("ffb264")
	light.light_specular=.387
	light.shadow_enabled=false
	light.distance_fade_enabled=true
	light.distance_fade_begin=34.
	light.distance_fade_length=22.
	light.position=p
	q.root.add_child(light)
	lamps.append(light)

func _yaw(z:Vector3)->float:return atan2(z.x,z.z)
func _at(p:Vector3,z:Vector3,d:Vector3,c:Color,k:String="base",solid:bool=false,reach:float=126.)->void:
	q.box(p,d,c,k,solid,_yaw(z),reach)

func _sign(p:Vector3,z:Vector3,title:String,h:float,c:Color=GILT,range_m:float=96.)->void:
	q.signboard(title,p,_yaw(z),h,c,true,range_m)

func _board(p:Vector3,z:Vector3,w:float,title:String,size:float)->void:
	var h:=size*1.647
	_at(p,z,Vector3(w+.086,h+.086,.121),GOLD,"metal")
	_at(p+z*.056,z,Vector3(w,h,.095),MAHOGANY,"wood")
	_sign(p+z*.111,z,title,size)

func _lamp(p:Vector3,d:float,drop:float)->void:
	var at:=p-U*drop
	q.tube(p,at+U*d*.463,.014,INK,"metal",96.)
	q.ball(at,Vector3(d,d*1.114,d),LAMP,"lamp",138.)
	for side:float in [-1.,1.]:
		q.tube(at+U*d*.413*side,at+U*d*.581*side,d*.223,GOLD,"metal",96.)
		q.tube(at+U*d*.396*side,at+U*d*.433*side,d*.296,GILT,"strip",96.)
	q.tube(at-U*d*.542,at-U*d*.995,.023,GOLD,"metal",96.)
	q.tube(at-U*d*.77,at-U*d*1.064,.044,LAMP,"lamp",138.)

func _roof(p:Vector3,z:Vector3,w:float,d:float,h:float)->void:
	var t:=U.cross(z)
	for side:float in [-1.,1.]:
		var out:=z*side
		var count:=roundi(w/.174)
		var bars:=PackedVector3Array()
		for k in count+1:
			var unit:=float(k)*2./count-1.
			var boundary:=pow(absf(unit),6.)
			var old:=p+t*w*.5*unit+out*d*.5+U*(boundary*.311)
			bars.append(old)
			for j in range(1,5):
				var u:=j*.25
				var raise:=h*(u*.431+u*u*.569)+boundary*(.311-.132*u)
				var high:=p+t*(w*.5-u*.24)*unit+out*d*.5*(1.-u)+U*raise
				q.beam(old,high,.212,.124,TILE,"base",false,148.)
				q.tube(old+U*.069,high+U*.069,.034,Color("647478"),"base",92.)
				old=high
			if k%3==0:
				var eave:=bars[k]-U*.143-out*.118
				q.beam(eave+out*.179,eave-out*.944+U*.273,.105,.102,PINE,"wood",false,126.)
				_at(eave+out*.206,z,Vector3(.079,.068,.028),GOLD,"metal",false,88.)
		for k in count:
			q.beam(bars[k]-U*.131,bars[k+1]-U*.131,.126,.183,MAHOGANY,"wood",false,126.)
		for edge:float in [-1.,1.]:
			var e:=t*edge
			var point:=p+e*w*.5+out*d*.5+U*.311
			q.beam(point,point+e*.213+out*.142+U*.179,.136,.127,TILE,"base",false,148.)
			var tail:=p+e*(w*.5-.233)+U*(h+.133)
			q.beam(point-U*.13,tail-U*.13,.154,.215,MAHOGANY,"wood",false,126.)
	_at(p-U*.138,z,Vector3(w-.404,.175,d-.352),MAHOGANY,"wood",false,126.)
	q.tube(p-t*w*.49+U*(h+.102),p+t*w*.49+U*(h+.102),.147,TILE,"base",148.)
	for edge:float in [-1.,1.]:
		var e:=t*edge
		var ridge:=p+e*w*.49+U*(h+.114)
		q.tube(ridge,ridge+e*.216+U*.256,.128,TILE,"base",148.)
		var dir:=z*d*.5
		var outer:=p+e*(w*.5-.423)
		for i in 12:
			var distance:=(i-5.5)/6.
			var pos:=outer+dir*distance*.974
			var height:=(h+.149)*(1.-absf(distance)*.892)
			_at(pos+U*(.44*height),z,Vector3(.109,height+.224,d*.093),PINE,"wood",false,126.)

func _bench(p:Vector3,z:Vector3,w:float)->void:
	var t:=U.cross(z)
	for i in 4:
		_at(p+U*.456+z*(i-1.5)*.136,z,Vector3(w,.092,.123),PINE,"wood",false,126.)
	for s:float in [-1.,1.]:
		var leg:=p+t*s*w*.356
		_at(leg+U*.207,z,Vector3(.167,.414,.476),ROCK,"rock",false,126.)
		q.beam(leg-z*.143+U*.352,leg-z*.296+U*.847,.089,.103,MAHOGANY,"wood",false,126.)
	for i in 2:
		_at(p+U*(.693+.141*i)-z*(.257+i*.043),z,Vector3(w-.086,.127,.072),PINE,"wood",false,126.)
	q.collider(p+U*.361,Vector3(w,.762,.571),Basis(U,_yaw(z)))

func _cup(p:Vector3)->void:
	q.tube(p,p+U*.023,.105,WHITE,"paint",62.)
	q.tube(p+U*.021,p+U*.084,.063,Color("adc1b1"),"paint",62.)
	q.tube(p+U*.077,p+U*.104,.083,WHITE,"paint",62.)
	q.tube(p+U*.101,p+U*.112,.081,Color("805025"),"paint",62.)
	q.ball(p+U*.102,Vector3(.142,.073,.142),WHITE,"paint",62.)
	q.tube(p+U*.129,p+U*.152,.029,INK,"paint",62.)

func _tea(p:Vector3,z:Vector3)->void:
	var t:=U.cross(z)
	var top:=p+U*.849
	tables.append(p)
	_at(top-U*.074,z,Vector3(1.542,.148,.92),PINE,"wood",false,126.)
	q.collider(p+U*.417,Vector3(1.571,.841,.95),Basis(U,_yaw(z)))
	for side:float in [-1.,1.]:
		var base:=p+t*side*.613
		_at(base+U*.123,z,Vector3(.165,.217,.792),MAHOGANY,"wood",false,126.)
		for s:float in [-1.,1.]:
			_at(base+U*.394+z*s*.32,z,Vector3(.106,.732,.116),PINE,"wood",false,126.)
			_cup(top+t*.48*side+z*.219*s)
		var chair:=p+t*side*1.068
		_at(chair+U*.39,z,Vector3(.448,.078,.43),PINE,"wood",false,126.)
		_at(chair+U*.192,z,Vector3(.235,.384,.269),MAHOGANY,"wood",true,126.)
	for k in 6:
		_at(top+z*(k-2.5)*.058+U*.018,z,Vector3(.696,.031,.048),GOLD,"wood",false,62.)
	var tray:=top+U*.035
	q.ball(tray+U*.141,Vector3(.338,.251,.285),Color("772e1d"),"paint",62.)
	q.tube(tray+U*.238,tray+U*.27,.119,MAHOGANY,"paint",62.)
	q.ball(tray+U*.282,Vector3(.071,.064,.071),MAHOGANY,"paint",62.)
	q.tube(tray+t*.121+U*.15,tray+t*.266+U*.259,.043,MAHOGANY,"paint",62.)
	var handle:=tray-t*.128+U*.148
	for i in 7:
		var a:=PI*i/7.
		var b:=PI*(i+1)/7.
		q.tube(handle+U*.081*cos(a)-t*.131*sin(a),handle+U*.081*cos(b)-t*.131*sin(b),.019,MAHOGANY,"paint",62.)

func _sit(p:Vector3,z:Vector3,tea:bool)->void:
	var t:=U.cross(z)
	var width:=7.32 if tea else 5.721
	var depth:=5.668 if tea else 4.852
	var span:=width*.5
	var run:=depth*.5
	_at(p-U*.234,z,Vector3(width+.092,.46,depth+.104),ROCK,"stone",true,190.)
	_at(p-U*.089,z,Vector3(width+.112,.191,depth+.145),Color("cec4b6"),"tile",false,126.)
	for side:float in [-1.,1.]:
		var edge:=p+t*side*(span-.447)
		for d:float in [-1.,1.]:
			var at:=edge+z*(run-.437)*d
			q.tube(at-U*4.8,at-U*.352,.251,PINE,"bark",126.)
			q.tube(at,at+U*.426,.226,ROCK,"rock",126.)
			q.tube(at+U*.376,at+U*3.493,.154,PINE,"wood",126.)
			q.tube(at+U*.424,at+U*.59,.183,GOLD,"metal",96.)
			q.collider(at+U*1.65,Vector3(.302,3.296,.311))
			for dir:Vector3 in [-t*side,-z*d]:
				q.beam(at+U*2.516,at+U*3.257+dir*.811,.122,.132,MAHOGANY,"wood",false,126.)
			_at(at+U*3.16,z,Vector3(.806,.197,.672),PINE,"wood")
			_at(at+U*3.284,z,Vector3(1.123,.102,.846),GOLD,"metal")
		var lintel:=p+z*(run-.249)*side
		_at(lintel+U*3.279,z,Vector3(width,.362,.316),MAHOGANY,"wood")
		_at(edge+U*3.219,z,Vector3(.266,.311,depth),PINE,"wood")
		_lamp(lintel+U*3.192+t*(span-.983),.446,.583)
		_lamp(lintel+U*3.192-t*(span-.983),.446,.583)
		_lamp(edge+U*3.172-t*.09*side,.471,.696)
		_at(lintel+U*3.082,z,Vector3(width-.291,.054,.094),GILT,"strip",false,96.)
	_roof(p+U*3.651,z,width+.984,depth+.921,1.418)
	_board(p+z*(run+.128)+U*3.017,z,2.673,"古 道 茶 棚" if tea else "风 雨 亭",.339)
	_board(p+t*(span-.218)+U*2.975,t,2.223,"老 荫 茶" if tea else "黄 葛 古 道",.285)
	_bench(p-z*(run-.612),z,width*.47)
	if tea:
		_at(p-z*(run-.168)+U*1.483,z,Vector3(width-.931,2.968,.162),MAHOGANY,"wood",true)
		for i in 17:
			var q0:=p-z*(run-.291)+t*(i-8)*.34
			_at(q0+U*1.575,z,Vector3(.059,2.956,.086),PINE,"wood")
		for side:float in [-1.,1.]:
			for k in 3:
				var at:=p-z*(run-.39)+t*1.948*side+U*(.967+.537*k)
				_at(at,z,Vector3(1.451,.074,.417),PINE,"wood")
				for i in 5:
					var can:=at+t*(i-2)*.242
					var die:Color=[Color("752619"),Color("51452f"),INK][(i+k)%3]
					q.tube(can+U*.04,can+U*.367,.103,die,"paint",62.)
					q.tube(can+U*.369,can+U*.394,.111,GOLD,"metal",62.)
					_at(can+z*.098+U*.203,z,Vector3(.092,.142,.023),WHITE,"paint",false,62.)
		_board(p-z*(run-.298)+U*2.43,z,2.093,"一 碗 山 茶",.265)
		_tea(p+t*1.103+z*.499,z)
		_tea(p-t*1.547+z*.499,z)
	else:
		_tea(p-z*.647,z)
		_bench(p-t*(span-.427),t,2.131)
		for i in range(-2,3):
			var post:=p-z*(run-.113)+t*(span-.481)*i*.5
			_at(post+U*.572,z,Vector3(.101,1.155,.105),MAHOGANY,"wood")
		for i in 3:
			_at(p-z*(run-.103)+U*(.361+.359*i),z,Vector3(width-.396,.093,.138),PINE,"wood")
		q.collider(p-z*run+U*.532,Vector3(width,1.127,.114),Basis(U,_yaw(z)))
	_light(p+U*2.581,7.854)


func _fence(a:Vector3,b:Vector3)->void:
	var axis:=b-a
	var t:=axis.normalized()
	var z:=t.cross(U)
	var posts:=ceili(axis.length()/1.624)
	for k in posts+1:
		var anchor:=a.lerp(b,float(k)/posts)
		q.tube(anchor,anchor+U*1.024,.041,INK,"metal",182.)
		q.tube(anchor,anchor+U*.123,.099,GOLD,"metal",96.)
		q.tube(anchor+U*.886,anchor+U*.934,.052,GOLD,"metal",96.)
	for h:float in [.119,.402,.715,1.017]:
		q.tube(a+U*h,b+U*h,.032 if h>1. else .012,GOLD if h>1. else INK,"metal",182.)
	q.collider((a+b)*.5+U*.532,Vector3(axis.length()+.032,1.118,.085),Basis(U,_yaw(z)))

func _scope(p:Vector3,z:Vector3)->void:
	var t:=U.cross(z)
	q.tube(p,p+U*.101,.313,INK,"metal",96.)
	q.tube(p+U*.088,p+U*1.301,.079,TILE,"metal",96.)
	q.tube(p+U*.101,p+U*.278,.114,GOLD,"metal",96.)
	q.tube(p+U*1.19,p+U*1.279,.104,GOLD,"metal",96.)
	var axis:=p+U*1.384
	q.tube(axis-t*.221,axis+t*.221,.068,INK,"metal",96.)
	for side:float in [-1.,1.]:
		var b:=axis+t*.144*side+U*.092
		var ray:=(z-U*.164).normalized()
		q.tube(b-ray*.177,b+ray*.289,.118,GREY,"metal",96.)
		q.tube(b+ray*.248,b+ray*.332,.137,GOLD,"metal",96.)
		q.tube(b+ray*.333,b+ray*.342,.109,Color("1b3e49"),"glass",96.)
		q.tube(b-ray*.267,b-ray*.159,.063,INK,"metal",96.)
		q.tube(b-ray*.275,b-ray*.259,.056,Color("195465"),"glass",96.)
		q.tube(b-t*.051*side,b+t*.172*side-U*.203,.024,TILE,"metal",96.)
	q.collider(p+U*.803,Vector3(.53,1.641,.441),Basis(U,_yaw(z)))

func _deck(points:PackedVector3Array)->void:
	var z:=_side(points,310)
	var t:=U.cross(z)
	var a:=points[310]+U*.111
	var p:=a+z*4.329
	var w:=6.238
	_at(p-U*.271,z,Vector3(w,.54,5.221),ROCK,"rock",true,146.)
	_at(p-U*.076,z,Vector3(w+.103,.176,5.279),PINE,"wood",false,126.)
	q.beam(a+z*1.402-U*.117,a+z*2.531-U*.117,1.842,.227,PINE,"wood",true,126.)
	var left:=p-t*(w*.5-.071)
	var right:=p+t*(w*.5-.071)
	_fence(left+z*2.481,right+z*2.481)
	for side:float in [-1.,1.]:
		var edge:=p+t*side*(w*.5-.071)
		_fence(edge-z*2.317,edge+z*2.481)
		q.tube(edge+z*2.204-U*7.974,edge+z*2.204-U*.168,.159,MAHOGANY,"bark",126.)
		q.beam(edge+z*2.204-U*3.629,edge-z*1.275-U*.238,.235,.231,MAHOGANY,"bark",false,126.)
		q.beam(edge+z*2.351-U*4.283,p+z*2.351-U*.309,.212,.216,PINE,"wood",false,126.)
		var mark:=p+t*side*2.123+z*2.219
		_at(mark-U*.127,z,Vector3(1.715,.052,.091),GILT,"strip",false,96.)
	_scope(p+z*1.535+t*2.107,-Z)
	_bench(left+t*.624,-z,1.102)
	_light(p+U*2.358,5.116)

func _trail_marker(p:Vector3,z:Vector3)->void:
	var t:=U.cross(z)
	var poly:=PackedVector3Array([
		p-t*.749,p-t*.718+U*1.887,p-t*.536+U*2.729,p-t*.224+U*2.854,
		p+t*.346+U*2.731,p+t*.589+U*2.418,p+t*.711+U*1.041,p+t*.672])
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.,1.]:
		var offset:=z*.267*side
		for i in range(1,poly.size()-1):
			for k in ([0,i,i+1] if side>0. else [0,i+1,i]):
				mesh.set_color(Color("c8c2af").srgb_to_linear())
				mesh.add_vertex(poly[k]+offset)
	for i in poly.size():
		var start:=poly[i]
		var end:=poly[(i+1)%poly.size()]
		var x:=z*.267
		for a in [start+x,start-x,end-x,start+x,end-x,end+x]:
			mesh.set_color(Color("aca58f").srgb_to_linear())
			mesh.add_vertex(a)
	mesh.generate_normals()
	var obj:=MeshInstance3D.new()
	obj.mesh=mesh.commit()
	var mat:=q.mat("rock").duplicate() as StandardMaterial3D
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(1.31,1.273,1.22)
	obj.material_override=mat
	obj.visibility_range_end=118.
	q.root.add_child(obj)
	q.collider(p+U*1.254,Vector3(1.317,2.563,.53),Basis(U,_yaw(z)))
	_at(p+U*.134,z,Vector3(1.833,.286,1.06),GREY,"rock",false,146.)
	_sign(p+z*.279+U*1.506,z,"黄\n葛\n古\n道",.399,Color("f6dab0"))
	_at(p+z*.289+U*.623+t*.351,z,Vector3(.173,.254,.022),Color("b9351d"),"base")
	_sign(p+z*.314+U*.623+t*.351,z,"南\n山",.082,WHITE)
	_at(p+z*.421+U*.284,z,Vector3(.738,.052,.076),GILT,"strip",false,96.)

func hillside(host:Node3D)->void:
	_sit(TEA,-Z,true)
	_board(TEA+X*3.488+U*2.969,X,2.003,"黄 葛 茶 驿",.273)
	q.beam(TEA+X*3.124-U*.116,TEA+X*5.723-U*.076,2.013,.227,ROCK,"stone",true,146.)
	_trail_marker(host.START+Vector3(2.519,.014,1.086),(-Z-X*.198).normalized())
	for side:float in [-1.,1.]:
		var p:Vector3=host.START+X*side*(3.491 if side>0. else 9.033)+Z*.68
		host.w.tree(p-U*.217,10.433 if side>0 else 11.742,5)
		q.collider(p+U*1.135,Vector3(.494,2.26,.484))
		for i in 4:
			var radius:=(i+1)*.34
			var pt:=p+X*(side*radius)+Z*.497
			host.w.tree(pt,.68+.142*i,8)
	var path:PackedVector3Array=host.points
	var d:=_side(path,151)
	_sit(shelter,-d,false)
	q.beam(path[151]+d*1.239-U*.03,shelter-d*1.94-U*.03,1.649,.241,ROCK,"stone",true,146.)
	_deck(path)
	var n:=_side(path,437)
	var t:=U.cross(n)
	var pause:=path[437]+n*3.463+U*.1
	_at(pause-U*.335,n,Vector3(4.212,.668,3.285),ROCK,"stone",true,146.)
	_bench(pause+n*.861,-n,2.34)
	_fence(pause+n*1.591-t*2.071,pause+n*1.591+t*2.071)
	for side:float in [-1.,1.]:
		var corner:=pause+t*side*2.071
		_fence(corner-n*1.601,corner+n*1.592)
	for i in [30,102,195,264,380,452]:
		var p:=path[i]
		var s:=_side(path,i)
		if s.z>0.:s=-s
		var edge:=p+s*2.258
		_at(edge+U*.5,s,Vector3(.382,2.244,.239),PINE,"wood")
		_board(edge+U*1.451-s*.164,-s,1.078,"南 山" if i>310 else "古 道",.205)
		_at(edge+U*.992-s*.156,s,Vector3(.117,.117,.083),GILT,"strip",false,96.)

func tower(tower_base:Vector3)->Array:
	var p:=tower_base
	var height:=TOP_HEIGHT
	var floor_h:=height/6.
	var circle:=40
	var crown:=p+U*height
	q.tube(p,p+U*height,4.638,Color("3d5456"),"glass",478.)
	var wall:=CollisionShape3D.new()
	wall.shape=CylinderShape3D.new()
	wall.shape.radius=4.71
	wall.shape.height=height
	wall.position=p+U*height*.5
	q.body.add_child(wall)
	for i in circle:
		var ang:=TAU*i/circle
		var v:=Vector3(sin(ang),0.,-cos(ang))
		var end:=Vector3(sin(ang+TAU/circle),0.,-cos(ang+TAU/circle))
		var at:=p+v*4.633
		q.tube(at+v*.122,at+v*.122+U*(height-.49),.037,GOLD,"metal",231.)
		if i%4==0:q.tube(at+v*.156,at+v*.156+U*(height-.498),.04,GILT,"strip",236.)
		for j in 6:
			if j==0 and (i<2 or i>37):continue
			var pos:=at+U*(j*floor_h+.72)
			var pos_end:=p+end*4.633+U*(j*floor_h+.72)
			var hue:=Color("6d868a") if (i*23+j*17)%7<5 else Color("d4b890")
			q.beam(pos+U*.956,pos_end+U*.956,.139,2.011,hue,"glass" if hue.r<.74 else "window",false,228.)
			q.beam(pos+U*.164,pos_end+U*.164,.187,.107,INK,"metal",false,182.)
			q.beam(pos+U*1.623,pos_end+U*1.623,.199,.058,INK,"metal",false,182.)
			if j>3:q.beam(pos+v*.963,pos_end+end*.963,.108,.061,TILE,"metal",false,182.)
		var roof_a:=crown+v*6.69
		var roof_b:=crown+end*6.69
		_fence(roof_a,roof_b)
		q.beam(roof_a-U*.44,roof_b-U*.44,.784,.377,ROCK,"stone",false,227.)
		if i%2==0:
			q.beam(crown-U*1.883+v*4.612,crown-U*.296+v*6.889,.193,.225,ROCK,"stone",false,227.)
	for j in 6:
		var base:=p+U*(j*floor_h)
		var radius:=4.896 if j<3 else (5.173 if j==3 else 5.934)
		q.tube(base,base+U*.342,radius,Color("ded3b4"),"stone",478.)
		q.tube(base+U*.11,base+U*.245,radius+.018,Color("ffddad"),"strip",478.)
		if j>=3:q.tube(base+U*.34,base+U*.446,radius-.225,GOLD,"metal",231.)
	q.tube(crown-U*.51,crown,6.967,Color("d3c6b4"),"tile",478.)
	q.tube(crown-U*.322,crown-U*.217,7.019,WHITE,"strip",478.)
	var floor:=CollisionShape3D.new()
	floor.shape=CylinderShape3D.new()
	floor.shape.radius=6.936
	floor.shape.height=.481
	floor.position=crown-U*.241
	q.body.add_child(floor)
	for i in 4:
		var phi:=i*PI*.5
		var dir:=Vector3(sin(phi),0,-cos(phi))
		for j in 26:
			var a0:=phi+PI*j/52.
			var a1:=phi+PI*(j+1)/52.
			var first:=Vector3(sin(a0),0.,-cos(a0))
			var second:=Vector3(sin(a1),0.,-cos(a1))
			q.beam(crown+first*5.794+U*.003,crown+second*5.794+U*.003,.069,.018,GOLD,"metal",false,96.)
		_at(crown+dir*5.277+U*.009,dir,Vector3(.056,.022,.932),GOLD,"metal",false,96.)
	# Door at ground level. The lift deposits the visitor on the glazed ring.
	_at(p+U*1.602-Z*4.726,-Z,Vector3(2.722,3.241,.352),INK,"metal",true)
	for s:float in [-1.,1.]:
		_at(p+X*s*.553+U*1.429-Z*4.917,-Z,Vector3(1.084,2.848,.079),Color("9c947f"),"metal")
		_at(p+X*s*1.16+U*1.458-Z*4.964,-Z,Vector3(.035,2.899,.037),WHITE,"strip")
		_at(p+X*s*1.271+U*1.414-Z*4.952,-Z,Vector3(.144,.463,.044),GOLD,"metal")
	_at(p+U*3.329-Z*5.077,-Z,Vector3(4.174,.216,1.389),GOLD,"metal")
	_board(p+U*3.996-Z*4.986,-Z,4.704,"南 山 一 棵 树",.596)
	var exitbox:=crown+Z*2.826
	_at(exitbox+U*1.463,-Z,Vector3(2.721,2.933,2.587),ROCK,"wall",true)
	_at(exitbox+U*1.332-Z*1.352,-Z,Vector3(1.993,2.662,.152),INK,"metal")
	_at(exitbox+U*3.039,-Z,Vector3(3.273,.264,3.222),GOLD,"metal")
	_board(exitbox+U*2.317-Z*1.468,-Z,1.767,"返回树下",.294)
	for s:float in [-1.,1.]:
		_at(exitbox+U*.991+X*s*.431-Z*1.439,-Z,Vector3(.828,1.975,.087),Color("a4997d"),"metal")
		_scope(crown+X*s*4.619-Z*2.261,(-Z+X*s*.445).normalized())
		_bench(crown+X*s*3.54+Z*2.073,-Z,1.777)
	_light(exitbox-Z*2.034+U*2.311,5.881)
	_light(p-Z*5.321+U*2.837,6.317)
	return [p-Z*6.132,crown-Z*.155]

func summit(top:Vector3)->void:
	for side:float in [-1.,1.]:
		var a:=top+Vector3(12.764*side,0.,-8.161)
		_scope(a,(-Z+X*side*.248).normalized())
		var b:=top+Vector3(11.117*side,0.,-5.361)
		_bench(b,-Z,2.168)
		for j in 2:
			var p:=top+Vector3(side*(13.971+j*.522),0.,-2.63+j*5.049)
			q.tube(p,p+U*.423,.833,ROCK,"rock",126.)
			q.tube(p+U*.421,p+U*.473,.756,MAHOGANY,"base",126.)
			q.collider(p+U*.264,Vector3(1.427,.534,1.425))
			for k in 4:
				q.add("fern",p+Vector3(cos(k*1.57),0.,sin(k*1.57))*.373+U*.431,Vector3.ONE*1.169,Color("80a042"),"wild",Basis(U,k*.716),44.)
	q.tube(top,top+U*3.276,.067,GOLD,"metal",96.)
	q.tube(top,top+U*.224,.211,INK,"metal",96.)
	q.collider(top+U*1.36,Vector3(.187,2.72,.19))
	_board(top+U*2.749-Z*.122,-Z,2.441,"←  观 景 阁",.326)
	_board(top+U*2.177-Z*.122,-Z,2.413,"黄 葛 树  →",.304)
	_light(top-X*4.444-Z*1.613+U*4.729,9.841)
