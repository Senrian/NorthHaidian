extends RefCounted
## Chinese lotus. Petioles meet the underside of a shield-shaped blade at its
## centre. A single shoot can carry a bud, an open flower, or a ripening pod.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const UP:=Vector3.UP
var rng:=RandomNumberGenerator.new()
var s:Surface
var coarse:=false
var tip_offset:=Vector3.ZERO

func clump(index:int,far:bool,m:Material)->ArrayMesh:
	rng.seed=151979+217*index
	s=Surface.new()
	coarse=far
	var count:=5 if index!=2 else 4
	for j in count:
		var a:=TAU*(j+rng.randf_range(-.16,.16))/float(count)
		var v:=Vector3(cos(a),0,sin(a))
		var height:=rng.randf_range(.097,.423)
		if j%3==1:height=.026+rng.randf()*.015
		var radius:=rng.randf_range(.178,.299)
		if index==2:
			height=.024 if j<3 else .072
			radius*=.83
		var p:=v*rng.randf_range(.244,.373)+UP*height
		_leaf(p,v,radius,rng.randf(),rng.randf())
	if index!=2:
		var center:=Vector3(rng.randf_range(-.092,.127),rng.randf_range(.419,.682),rng.randf_range(-.049,.109))
		tip_offset=center+UP*.129
		_flower(center,index)
	return s.finish(m)

func _petiole(head:Vector3,radius:float,pigment:float)->void:
	var tip:=Color(.0,pigment,.79,0.)
	var foot:=Color(.0,pigment,.251,0.)
	var p:=Vector3(head.x*.45,-.062,head.z*.45)
	if coarse:s.tube(p,head,radius,radius*.831,foot,tip,3)
	else:
		var q:=Vector3(head.x*.688,head.y*.49,head.z*.81)
		var mid:=foot.lerp(tip,.49)
		s.tube(p,q+UP*.009,radius,radius*.932,foot,mid)
		s.tube(q,head,radius*.957,radius*.762,mid,tip)

func _leaf(at:Vector3,axis:Vector3,r:float,seed:float,phase:float)->void:
	var flat:=at.y<.07
	if not flat:_petiole(at,.00535,seed)
	var segments:=9 if coarse else 25
	var circles:=1 if coarse else 4
	var spin:=Basis(UP,TAU*phase)
	var tip:=.052 if flat else .189+.515*phase
	var turn:=Basis(axis,tip)*spin
	var start:=s.positions.size()
	for j in circles+1:
		var u:=maxf(.003,j/float(circles))
		for i in segments+1:
			var v:=i/float(segments)
			var theta:=v*TAU
			var radial:=Vector3(cos(theta),0,sin(theta))
			var lobes:=.047*cos(4.*theta+phase*4.2)+.044*sin(theta*7.+phase*6.)
			var crimp:=.027*cos(theta*11.+seed*6.)+.029*sin(theta*6.+1.4)+.059*sin(theta*2.)
			var curl:=.046+.061*phase if flat else .162+.197*phase
			var height:=u*u*(curl+crimp*(.35 if flat else 1.))+.047*sin(u*PI)
			var lifted:Vector3=turn*(radial*(u+.053*u*u*u*sin(2.*theta)+u*u*lobes)+UP*height)
			var normal:=turn*(UP-radial*(2.*u*curl+.124*cos(PI*u)+2.*crimp*u)).normalized()
			s.vertex(at+lifted*r,normal,Vector2(v,u),Color(.125,seed,.54+u*.42,phase))
	s.stitch(start,circles+1,segments+1)

func _flower(at:Vector3,index:int)->void:
	_petiole(at,.0064,.44)
	var open:=index!=1
	var bloom:float=[.419,.739,.0,.142,.986,.617][index]
	var turn:=Basis(Vector3.FORWARD,.16*sin(at.y*16.))
	var count:=(8 if coarse else 19) if open else (5 if coarse else 9)
	if index==4:count=0
	for n in count:
		var near:=n/float(count)
		var phi:=n*2.3999632
		var out:=turn*Vector3(cos(phi),0.,sin(phi))
		var tang:=out.cross(UP).normalized()
		var wide:=lerpf(.042,.022,near) if open else .018
		var spread:=lerpf(.126,.044,near) if open else .011
		var tall:=(lerpf(.028,.108,near) if open else .119)+.013*sin(n*7.177)
		var bow:=.021 if open else .035
		var rows:=3 if coarse else 7
		var columns:=3 if coarse else 5
		var base:=s.positions.size()
		for j in rows:
			var v:=j/float(rows-1)
			var taper:=pow(maxf(.0,sin(PI*v)),.71)
			var loose:=.13+.85*taper
			var p:=at+out*(.012+spread*v+bow*taper)+UP*(v*tall-.018*sin(PI*v))
			var tangent:=out*(spread+PI*bow*cos(v*PI))+UP*(tall-.048*cos(v*PI))
			for i in columns:
				var u:=2.*i/float(columns-1)-1.
				var normal:=tang.cross(tangent).normalized()
				var q:=p+u*wide*loose*tang+normal*.014*loose*u*u
				s.vertex(q,(normal-tang*u*.67).normalized(),Vector2(u,v),Color(.25,bloom,.68+.26*v,near))
		s.stitch(base,rows,columns)
	if not open:return
	var pod:=index==4
	var radius:=.035 if pod else .0193
	var head:=at+UP*(.061 if pod else .047)
	var paint:=Color(.375,.41 if pod else .99,.91,.0)
	s.tube(at,head,.01,radius,paint,paint,8 if coarse else 16)
	s.tube(head,head+UP*.003,radius,.0001,paint,paint,8 if coarse else 16)
	if coarse:return
	for j in 15:
		var a:=j*2.39996
		var eye:=head+Vector3(cos(a),.0,sin(a))*sqrt(.049*j)*radius
		var ink:=Color(.5,.336,.879,.0)
		s.tube(eye,eye+UP*.005,radius*.139,radius*.104,ink,ink,5)
	if pod:return
	for j in 31:
		var a:=j*2.39996
		var d:=Vector3(cos(a),.0,sin(a))
		var p:=at+UP*(.042+.008*sin(4.*j))+d*(.024+.008*sin(2.41*j))
		var gold:=Color(.625,.724,.845,.0)
		s.tube(at+d*.016,p,.0014,.0011,gold,gold,3)
		s.tube(p,p+UP*.007,.0027,.0014,gold,gold,4)
