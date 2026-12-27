extends RefCounted
## Both parks share a 10.5 cm lake datum in the street bake. Positive offsets
## run toward dry land on every shore, even on an island's reversed radius.
const U:=Vector3.UP
const Batch=preload("res://scripts/royal_gardens_batch.gd")
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const BASINS:=[
	[Vector2(-468.,92.),Vector2(84.,58.),.21,.47,.97],
	[Vector2(-792.,128.),Vector2(120.,82.),.218,1.01,2.84],
	[Vector2(-468.,92.),Vector2(22.,14.),.251,.34,1.28],
	[Vector2(-792.,128.),Vector2(16.,11.),.491,.32,1.17]]
# Degrees around the water, half-length, shoal depth, stalk height.
# The arrivals at Fuhai north, Kunming east, and the two ends of the bridge
# are composed around open sight lines instead of wrapping the entire lake.
const PONDS:=[
	[[8.,8.,3.2,1.03],[37.,12.,5.7,1.11],[59.,7.,2.2,.86],[91.,4.,3.5,1.02],
		[114.,13.,6.1,.96],[166.,9.,3.9,.82],[191.,16.,5.2,1.01],[223.,9.,2.8,.77],
		[239.,7.,2.7,.83],[251.,9.,4.4,1.12],[260.,4.4,3.5,.72],[279.,4.2,3.2,.75],
		[287.,10.4,5.1,1.07],[296.,6.6,3.4,.96],[322.,14.,4.6,.92],[344.,5.,2.4,.76]],
	[[3.,8.,3.5,.93],[17.,9.6,4.8,1.14],[22.,4.1,2.9,.86],[37.7,5.8,4.3,.86],
		[43.,10.,5.,1.21],[61.,12.,4.8,.95],[84.,14.,5.6,1.07],[106.,7.,4.5,.77],
		[127.,19.,7.3,1.01],[149.,13.,4.6,.93],[168.,12.,5.3,1.23],[178.,16.,5.3,1.13],
		[189.,6.7,3.2,.94],[211.,8.2,4.8,.88],[229.,13.,6.1,1.18],[237.,8.,4.6,.93],
		[249.,6.,3.3,.89],[283.,4.3,2.8,.83],[299.,12.,6.5,.92],[309.,12.,4.,.87],
		[333.,12.,6.1,.97],[349.,7.,4.6,1.11],[357.,4.5,3.,.813]],
	[[23.,4.,2.5,.79],[147.,4.,2.7,1.],[217.,5.,2.3,.88],[302.,5.,2.5,.84]],
	[[88.,4.,2.1,.79],[131.,3.3,3.2,.91],[229.,4.,2.6,.79],[341.,4.3,2.7,.96]]]
var center:Vector2
var radius:Vector2
var crest:float
var wide:float
var apron:float
var side:=1.
var index:=0
var rng:=RandomNumberGenerator.new()
var forms:Batch
var lotuses:=0
var stones:=0
var rushes:=0
var perches:Array=[]

func build(parent:Node3D,layers:Batch,which:int)->void:
	index=which
	rng.seed=78912+index*71
	forms=layers
	var site:Array=BASINS[index]
	center=site[0]
	radius=site[1]
	crest=site[2]
	wide=site[3]
	apron=site[4]
	side=1. if index<2 else -1.
	var edge:=Surface.new()
	var blocks:=Surface.new()
	var long:=TAU*(radius.x+radius.y)*.5
	var count:=ceili(long/1.225)
	var total:=count*3
	for j in total+1:_earth_row(edge,TAU*j/total)
	edge.stitch(0,total+1,10)
	var last:=0.
	for j in count:
		var a:=(j+1.+rng.randf_range(-.18,.18))*TAU/count if j<count-1 else TAU
		if _clear((a+last)*.5):_block(blocks,last,a)
		last=a
	_show(parent,"Revetment",edge.finish(forms.bank))
	_show(parent,"Coping",blocks.finish(forms.masonry))
	_points(ceili(long/1.51))
	for group in PONDS[index]:_lotus_bed(group)

func _show(parent:Node3D,title:String,shape:Mesh)->void:
	var node:=MeshInstance3D.new()
	node.name=title+str(index)
	node.mesh=shape
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end=481.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func _dir(a:float)->Vector2:return Vector2(cos(a),sin(a))

func _q(a:float,d:float)->Vector2:return center+_dir(a)*(radius+Vector2.ONE*(side*d))

func _p(a:float,d:float,y:float)->Vector3:
	var q:=_q(a,d)
	return Vector3(q.x,y,q.y)

func _scale(a:float)->float:
	return Vector2(sin(a)*radius.x,cos(a)*radius.y).length()

func _clear(a:float)->bool:
	if index==0:return absf(angle_difference(a,PI*1.5))>.086
	if index==1:return absf(angle_difference(a,.505))>.069
	if index==2:return absf(angle_difference(a,PI*1.5))>.154
	if index==3:return absf(angle_difference(a,.664))>.35
	return true

func _access(a:float)->bool:
	if not _clear(a):return false
	var p:=_q(a,.0)
	if index==0:
		return absf(angle_difference(a,PI*1.5))>.127
	if index==1:
		if absf(angle_difference(a,.505))<.094:return false
		if Rect2(-909.,64.,39.,35.).has_point(p):return false
		if absf(p.x+792.)<9.1 and p.y<77.:return false
	if index==3:
		if absf(angle_difference(a,.664))<.426:return false
		if p.y<123. and absf(p.x+792.)<5.64:return false
	return true

func _bar(a:float)->float:
	var f:=sin(5.*a+.735*index)*.41+cos(11.*a+1.9)*.384+.271*sin(a*23.+1.188)
	var rough:=.084*cos(71.*a)+.093*sin(35.*a)
	var vigor:=smoothstep(-.32,.654,f+rough)
	if index==1 and sin(a)<-.4:vigor*=.47
	if index>=2:vigor*=.634
	return vigor if _access(a) else 0.

func _earth_row(s:Surface,a:float)->void:
	var f:=_bar(a)
	var grain:=.018*cos(a*84.6)+.023*sin(a*121.)+.014*sin(a*207.)
	var extra:=f*(1.315+.57*sin(a*21.)+.18*sin(a*51.))+grain
	var top:=crest-.023+f*.129+grain*.34
	var grass:=.36+.46*f
	var base:=.053 if index==1 else .019
	if index==2:base=.077
	if index==3:base=.387
	var dry:=_dir(a)*side
	var back:=Vector3(dry.x,0,dry.y)
	var lead:=-.253 if index!=3 else -.541
	if index==2:lead=-.357
	if index==1:lead=-.113
	# The compacted soil shoulder rejoins the path before the walking strip.
	for pair in [[lead-.34-extra, .045, -.07,.0,.68],
		[lead-.153-extra*.726,.118+grain*.422,-.39,.05,.71],
		[lead-.036-extra*.343,.155+f*.054,-.53,.19,.78],
		[lead+.011-extra*.144,top-.036,-.16,grass,.79],
		[.038,top,.0,grass,.817],
		[wide*.61,top+grain*.214,.046,grass,.926],
		[wide*.936,crest-.019+f*.057,.16,grass,.92],
		[wide+.057,crest-.056+f*.047,.44,.703,.925],
		[lerpf(wide,apron,.57),lerpf(crest,base,.63)+.019*f,.276,.84,.987],
		[apron,base,.019,.731,1.]]:
		var delta:float=pair[0]
		var h:float=pair[1]
		if not _clear(a):h=minf(h,.087 if index!=3 else .203)
		var n:Vector3=(U+back*pair[2]).normalized()
		s.vertex(_p(a,delta,h),n,Vector2(a,delta),Color(pair[3],pair[4],f,1.))

func _block(s:Surface,a:float,b:float)->void:
	var base:=s.positions.size()
	var width:=(b-a)*_scale((a+b)*.5)
	var tone:=rng.randf()
	var growth:=_bar((a+b)*.5)
	var offset:=rng.randf_range(-.013,.009)+growth*.014
	var lead:float=[-.217,-.097,-.329,-.527][index]
	var top:=crest+rng.randf_range(-.005,.008)
	var near:=lead+offset
	var end:=wide+rng.randf_range(-.014,.015)
	var profile:=[[near-.006,.059,-.954,.46],[near,top-.038,-.964,.831],
		[near+.011,top-.012,-.68,.959],[near+.033,top,-.22,1.],
		[end-.046,top,.071,.983],[end-.021,top-.006,.514,.887],[end,top-.034,.966,.745],
		[end,.057,.97,.614]]
	for u in [.005,.019,.056,.942,.981,.995]:
		var phi:=lerpf(a,b,u)
		var direction:=_dir(phi)*side
		var tang:=Vector3(-sin(phi),0,cos(phi))
		var bevel:=1.-smoothstep(.003,.026,minf(u,1.-u))
		var shade:=1.-.51*bevel
		var incline:=1. if u>.5 else -1.
		var along:float=width*u+tone*7.
		for row in profile:
			var d:float=row[0]
			var y:float=row[1]-.013*bevel
			var n:=Vector3(direction.x*row[2],1.-absf(row[2]),direction.y*row[2])
			var across:=d+minf(.0,y-top)*(1. if d<.0 else -1.)
			s.vertex(_p(phi,d,y),(n+tang*.625*incline*bevel).normalized(),Vector2(along,across),Color(tone,shade*row[3],0.,1.))
	s.stitch(base,6,8)

func _stone(p:Vector3,w:float,h:float,n:=U)->void:
	var tint:=Color(rng.randf(),rng.randf_range(.35,.87),rng.randf(),rng.randf())
	var key:="riprap" if w<.881 else "stone"
	forms.place(key+str(rng.randi_range(0,5)),p,w,h,rng.randf()*TAU,tint,n)
	stones+=1

func _sprig(key:String,p:Vector3,w:float,h:float)->void:
	var shade:=Color(rng.randf_range(.712,.918),rng.randf(),rng.randf_range(.814,.964),1.)
	forms.place(key,p,w,h,rng.randf()*TAU,shade)
	rushes+=1

func _points(count:int)->void:
	for i in count:
		var a:=TAU*(i+rng.randf())/count
		if not _access(a):continue
		var b:=_bar(a)
		var cover:=b+sin(9.*a-.5)*.274+sin(24.*a)*.128
		var open:bool=index==1 and sin(a)<-.612 and absf(cos(a))<.75
		var t:=_scale(a)
		var factor:=.79 if index>=2 else 1.
		# Uncut rock ledges give way to old squared masonry at the landings.
		if rng.randf()<.066+.443*b:
			var w:=rng.randf_range(.681,2.15)*factor
			var d:=-.402-.62*b
			var tilt:=Vector3(.176*sin(a*55.),1.,.194*cos(a*69.)).normalized()
			_stone(_p(a,d,.128),w,rng.randf_range(.649,1.19),tilt)
			for j in rng.randi_range(1,3):
				var v:=w*rng.randf_range(.211,.595)
				var angle:=a+(.59 if j==0 else -.6)*w/t
				var r:=d+rng.randf_range(-.41,.28)
				_stone(_p(angle,r,.115),v,rng.randf_range(.62,1.112))
				_sprig("drape",_p(angle,-.183,.15),rng.randf_range(.476,.95),.74)
		if cover>.324:
			for j in rng.randi_range(2,5):
				var phi:=a+rng.randf_range(-.58,.58)/t
				var d:=-.257-rng.randf_range(.46,1.45)*b
				var w:=rng.randf_range(.133,.417)
				forms.place("chips",_p(phi,d,.113),w,rng.randf_range(.61,1.37),rng.randf()*TAU,Color(-87.895,0,0,rng.randf()))
		if cover>.436 or rng.randf()<.08:
			for j in rng.randi_range(3,9):
				var theta:=a+rng.randf_range(-1.27,1.282)/t
				var d:=-.417-rng.randf_range(.42,1.97)*b
				var w:=rng.randf_range(.459,1.013)*factor
				var key:="rush"
				if j<2 and cover>.631 and not open:key="straw" if rng.randf()<.262 else "reed"
				if index==0 and sin(a)<-.84:
					w*=.774
					# Leave a window between taller reeds at the overlook.
					var q:=_q(theta,d)
					if q.x> -449. and q.x< -441.:
						w*=.631
						key="rush"
				_sprig(key,_p(theta,d,.024),w,.719+.227*b)
		# Farther ashore, low ground-cover stitches the cobbles to the trail.
		if index==1 and rng.randf()<.46+cover*.37:
			for j in rng.randi_range(3,6):
				var theta:=a+rng.randf_range(-.84,.84)/t
				var d:=rng.randf_range(1.162,1.973)
				var kind:="fern" if j==1 else ("aster" if j==2 and cover>.48 else "blade")
				_sprig(kind,_p(theta,d,.124),rng.randf_range(.441,.887),rng.randf_range(.61,.861))
		elif index!=1 and cover>.46:
			if index==3 and Rect2(-804.56,119.96,25.12,14.08).has_point(_q(a,wide+.169)):continue
			_sprig("fern",_p(a,wide+.094,crest-.121),rng.randf_range(.391,.774),.824)
			_sprig("blade",_p(a,wide+.169,crest-.12),rng.randf_range(.22,.524),.633)

func _lotus_bed(group:Array)->void:
	var flowers:=PackedVector3Array()
	var a:=deg_to_rad(group[0])
	var half:float=group[1]
	var depth:float=group[2]
	var stature:float=group[3]
	var count:=ceili(half/.797)
	for i in range(-count,count+1):
		var along:=i/float(count)
		var f:=sqrt(maxf(.0,1.-along*along))
		var length:=f*(.847+.133*sin(5.273*along)+.137*cos(16.1*along))*depth
		var rows:=ceili(length/.787)
		for j in rows:
			if rng.randf()<.117:continue
			var phi:=a+(along*half+rng.randf_range(-.269,.268)+.41*(j%2))/_scale(a)
			if not _access(phi):continue
			var inner:=1.46+1.028*_bar(phi)+.287*sin(phi*46.)
			var d:=inner+(j+rng.randf_range(-.264,.237))*.767
			var q:=_q(phi,-d)
			if index==0:
				if Rect2(-481.6,36.,29.,11.).has_point(q):continue
				if q.distance_to(Vector2(-447.,67.))<4.63:continue
			if index==1:
				var jetty:=Geometry2D.get_closest_point_to_segment(q,Vector2(-897.,79.),Vector2(-865.,109.))
				if q.distance_squared_to(jetty)<72.25:continue
			if index==1 or index==3:
				var cross:=Geometry2D.get_closest_point_to_segment(q,Vector2(-779.,135.),Vector2(-686.,168.))
				if q.distance_to(cross)<4.481:continue
			var leaf_only:=rng.randf()<.61 or (j==rows-1 and rng.randf()<.85)
			var k:int=2 if leaf_only else [0,1,1,3,4,5][rng.randi_range(0,5)]
			var w:=rng.randf_range(.781,1.142)
			var ink:=Color(1.,rng.randf(),1.,1.)
			var p:=Vector3(q.x,.11,q.y)
			var stretch:=stature*rng.randf_range(.686,1.1)
			var yaw:=rng.randf()*TAU
			forms.place("lotus"+str(k),p,w,stretch,yaw,ink)
			if k!=2 and j==0:
				var tip:=p+forms.pegs[k].rotated(U,yaw)*Vector3(w,w*stretch,w)
				if flowers.is_empty() or flowers[-1].distance_to(tip)>.924:flowers.append(tip)
			lotuses+=1
	if flowers.size()>=3:
		var leg:=flowers.slice(1,flowers.size()-1)
		leg.reverse()
		flowers.append_array(leg)
		perches.append(flowers)
