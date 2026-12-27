extends Control
## Plate illustrations for the three angling sites. All coordinates are in
## logical pixels. The body, rays, scales and markings redraw at canvas DPI.
## Index order follows valley_fishing.SHOALS, left to right then top to bottom.
enum {CRUCIAN,GRASS,KOI,CHUB,HORSE,CATFISH,BLEAK,CARP,MANDARIN}
const INK:=Color("#11211d")
const MILK:=Color("#fff8d9")
const WATER:=Color("#efffff")
const SHAPE:=Color("#41605b")
const BASE:=Vector2(80,42)
const X:=[3.,4.2,7.,11.,16.,23.,31.,39.,47.,54.,59.,62.3]
# Upper and lower contours, iris radius, dorsal origin/length/height and tail.
const BODY:=[
	[[22.,20.2,17.2,14.4,11.5,9.,8.1,9.6,12.3,15.4,16.7,17.2],
	 [23.,24.3,26.6,28.8,30.7,32.2,32.6,31.2,28.6,25.5,24.2,23.7],1.84,25.,23.,6.7,10.6,6.4],
	[[21.5,19.6,17.8,16.,14.6,13.5,12.8,13.,14.4,16.1,17.4,17.8],
	 [23.,24.,25.8,27.,28.,28.7,29.4,29.1,27.8,25.8,24.3,23.8],1.57,33.,9.6,7.4,9.3,8.3],
	[[22.3,20.3,17.8,15.4,13.4,11.1,10.3,10.8,12.9,15.,17.4,17.7],
	 [23.4,24.8,26.8,28.2,29.4,30.7,31.3,30.3,28.,25.5,24.3,24.1],1.66,25.,23.,7.2,10.5,5.7],
	[[20.3,18.8,17.2,15.6,14.3,13.1,12.1,12.7,14.8,17.,18.1,18.6],
	 [21.6,23.,24.8,26.1,27.4,28.5,29.,28.3,26.9,25.,23.4,23.2],1.76,32.,10.7,8.6,10.7,8.1],
	[[19.,17.9,16.8,15.5,14.6,13.9,13.7,14.2,15.6,17.2,18.5,18.8],
	 [20.8,22.6,23.8,25.1,26.,27.4,28.1,27.8,26.2,24.8,23.6,23.3],1.53,34.3,9.,6.6,9.2,7.7],
	[[20.,18.7,17.4,16.3,15.2,13.9,14.,15.1,16.,16.7,17.8,18.4],
	 [22.1,23.6,25.,26.3,27.2,27.9,27.8,27.6,26.6,25.9,24.9,24.4],1.06,22.,6.,4.8,7.7,-1.4],
	[[18.7,18.2,17.1,16.,14.8,13.8,13.2,14.2,15.4,17.2,18.5,18.8],
	 [19.8,21.7,23.5,25.,26.1,27.1,27.9,27.3,26.1,24.5,23.4,23.1],1.82,36.,8.,6.3,9.2,8.4],
	[[23.7,22.,19.,16.6,15.,11.5,10.,10.5,12.8,15.,16.6,17.2],
	 [25.,26.,27.4,28.8,29.7,31.,31.7,30.8,28.3,25.7,24.4,24.2],1.46,25.,25.,7.8,10.2,6.7],
	[[20.8,19.7,17.7,15.5,13.8,10.9,9.,9.6,11.7,15.1,16.6,16.9],
	 [22.6,24.3,26.6,28.6,30.4,31.6,32.3,31.8,29.2,26.,25.1,24.7],1.83,21.4,31.,7.4,9.2,-1.5]]
# Back, shoulder, iridescent flank, underside, fin membrane, iris.
const INKS:=[
	["364e4c","899989","c5bf96","f3e6c6","90795e","f3cb72"],
	["213f3c","627657","94a276","e7dfb4","516457","ceb76c"],
	["716351","e9dfb7","fff4de","fef4dc","e1ad6d","fcbd4d"],
	["2d4541","378f95","67d0cb","fff0c5","dc7053","edd58e"],
	["253e4a","507b7b","a9c2b6","f7eacc","da6d3c","e1c06c"],
	["24282a","55483b","877354","d4bc88","6a5743","deaf61"],
	["194253","437788","bbdee0","f3f8ed","6b929a","f7e5a5"],
	["514134","977447","dca554","f8dda4","c06130","f9bf45"],
	["343b2b","71794c","b0aa66","e1d4a1","989353","f1bd50"]]

var species:=0
var known:=false
var colors:Array[Color]=[]
var form:Array

func _init()->void:
	custom_minimum_size=BASE
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func configure(id:int,discovered:bool)->void:
	species=clampi(id,0,BODY.size()-1)
	known=discovered
	queue_redraw()

func _draw()->void:
	var z:=minf(size.x/BASE.x,size.y/BASE.y)
	if z<=0.:return
	draw_set_transform((size-BASE*z)*.5,.0,Vector2.ONE*z)
	form=BODY[species]
	colors.clear()
	for c:String in INKS[species]:colors.append(Color(c))
	_tail()
	_fin(form[3],form[4],form[5],-1.,true)
	if species==CATFISH:
		_fin(28.8,30.,5.,1.,false)
	else:
		_fin(37.1 if species==BLEAK else 44.,15.6 if species==BLEAK else 8.7,9.6 if species==CHUB else 5.9,1.,false)
		_fin(30.5,4.6,7.7 if species==CHUB else 5.5,1.,false)
	_flank()
	if known:
		_markings()
		_scales()
		_head()
	_pectoral()
	if species in [CARP,KOI,CATFISH]:_barbels()
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)

func _point(x:float,v:float)->Vector2:
	var i:=0
	while i<X.size()-2 and X[i+1]<x:i+=1
	var k:=clampf((x-X[i])/(X[i+1]-X[i]),.0,1.)
	return Vector2(x,lerpf(lerpf(form[0][i],form[0][i+1],k),lerpf(form[1][i],form[1][i+1],k),v))

func _curve(a:Vector2,b:Vector2,c:Vector2,d:Vector2,paint:Color,width:float)->void:
	var pts:=PackedVector2Array()
	for i in 13:pts.append(a.bezier_interpolate(b,c,d,i/12.))
	draw_polyline(pts,paint,width,true)

func _flank()->void:
	var t:=[.0,.09,.256,.398,.473,.614,.863,.954,1.]
	var tones:=[colors[0],colors[0].lerp(colors[1],.565),colors[1],colors[1].lerp(colors[2],.562),
		colors[2].lerp(WATER,.137),colors[2],colors[3],colors[3].darkened(.063),colors[3].darkened(.381)]
	var edge:=PackedVector2Array()
	var belly:=PackedVector2Array()
	# Round the shoulder and taper the wrist without softening the jaw tip.
	for k in X.size()-1:
		for i in 3:
			var t0:=i/3.
			var a:=maxi(k-1,0)
			var b:=mini(k+2,X.size()-1)
			edge.append(_point(X[k],.0).cubic_interpolate(_point(X[k+1],.0),_point(X[a],.0),_point(X[b],.0),t0))
			belly.append(_point(X[k],1.).cubic_interpolate(_point(X[k+1],1.),_point(X[a],1.),_point(X[b],1.),t0))
	edge.append(_point(X[-1],.0))
	belly.append(_point(X[-1],1.))
	if not known:
		var shape:=edge.duplicate()
		belly.reverse()
		shape.append_array(belly)
		draw_colored_polygon(shape,SHAPE)
		draw_polyline(edge,Color("#608077"),.51,true)
		return
	for i in t.size()-1:
		var v:=PackedVector2Array()
		var dye:=PackedColorArray()
		for j in 2:
			for k in edge.size():
				var m:=k if j==0 else edge.size()-1-k
				var x:=edge[m].x
				v.append(edge[m].lerp(belly[m],t[i+j]))
				var glow:=.846+.17*sin((x-3.)/59.*PI)
				var color:Color=tones[i+j]
				dye.append(color.darkened(1.-glow))
		draw_polygon(v,dye)
	draw_polyline(edge,Color(colors[1].lightened(.28),.94),.47,true)
	draw_polyline(belly,Color(colors[3],.672),.34,true)


# Radiating fin rays sit just inside a translucent-looking, scalloped web.
func _fan(base:PackedVector2Array,tips:PackedVector2Array,c:Color,spotted:=false)->void:
	var rim:=c.lerp(MILK,.38)
	var ray:=c.darkened(.36)
	for i in range(1,base.size()):
		var a:=base[i-1]
		var b:=tips[i-1]
		var d:=base[i]
		var e:=tips[i]
		var dip:=.077 if spotted else .019
		var mid:=b.lerp(e,.5).lerp(a.lerp(d,.5),dip)
		var wing:=PackedVector2Array([a,b,mid,e,d])
		if not known:draw_colored_polygon(wing,SHAPE)
		else:
			var hue:=c.darkened(.142+.076*cos(i*1.73))
			draw_polygon(wing,PackedColorArray([ray,hue,rim,hue,ray]))
			draw_line(a,b,Color(ray,.698),.36,true)
			draw_line(a.lerp(d,.22),b.lerp(mid,.231),Color(rim,.513),.211,true)
			if spotted and i%2==1:
				draw_circle(a.lerp(b,.716),.45,INK,false,.31,true)
				draw_circle(a.lerp(b,.411),.318,INK,true,-1.,true)
	if known:
		draw_polyline(tips,Color(rim,.68),.34,true)
		draw_line(base[0],tips[0],rim,.51,true)

func _tail()->void:
	var feet:=PackedVector2Array()
	var outer:=PackedVector2Array()
	var scale:float=form[6]
	var fork:float=form[7]
	var hinge:=_point(61.,.5)
	for i in 19:
		var v:=i/9.-1.
		var a:=absf(v)
		feet.append(_point(59.7+.84*(1.-a),.5+.425*v))
		var x:=76.7-fork*(1.-pow(a,1.337))-.87*pow(a,14.)
		if fork<0.:x-=6.3*pow(a,3.03)
		outer.append(Vector2(x,hinge.y+v*scale-.82*a*a))
	var ink:=colors[4]
	if species==KOI:ink=Color("#f4d6a4")
	if species==CHUB:ink=Color("#cf7556")
	_fan(feet,outer,ink,species==MANDARIN)

func _fin(x:float,length:float,height:float,direction:float,back:bool)->void:
	var base:=PackedVector2Array()
	var tips:=PackedVector2Array()
	var n:=clampi(ceili(length*.61),6,19)
	var spines:=species==MANDARIN and back
	for i in n+1:
		var u:=float(i)/n
		var root:=_point(x+length*u,.061 if back else .924)
		var h:=height*(.992-.654*u-.18*sin(PI*u))
		var lean:=3.4+pow(u,.593)*3.37-1.97*pow(u,4.)
		if not back:
			h=height*(1.-.521*u+.131*sin(u*PI))
			lean=6.19+2.74*u-2.76*pow(u,3.72)
			if species==CATFISH:
				h*=.64+.15*sin(PI*u)
				lean=3.36
			if species==CHUB and x>39.:
				h*=1.015-.287*u
				lean=7.2+2.32*u
		if spines:
			h=height*(.994-.28*u-.323*exp(-pow((u-.574)*6.,2.))+.22*sin(u*PI*3.2))
			if u>.783:h*=1.-(u-.783)*2.02
			lean=2.36+3.84*u
		if i==n:h*=.558
		var tip:=root+Vector2(lean,direction*h)
		tip.y=clampf(tip.y,1.171,40.66)
		base.append(root)
		tips.append(tip)
	var dye:=colors[4]
	if back and species in [CRUCIAN,GRASS,CARP]:dye=dye.lerp(colors[0],.56)
	if species==KOI and back:dye=Color("#e3893f")
	if species==CHUB and back:dye=Color("#4f9d99")
	_fan(base,tips,dye,species==MANDARIN)
	if spines and known:
		for i in range(1,11):
			var p:=tips[i]
			draw_line(p,p+(p-base[i]).normalized()*1.13,Color("#d8cd8c"),.54,true)

func _pectoral()->void:
	var feet:=PackedVector2Array()
	var tip:=PackedVector2Array()
	var x:=20.73 if species==MANDARIN else 17.94
	var len:=13.48 if species in [HORSE,CHUB,BLEAK] else 11.48
	var rise:=6.67 if species in [CARP,MANDARIN] else 4.61
	var root:=_point(x,.642)
	for i in 9:
		var t:=i/8.
		feet.append(root+Vector2(-.751*t,t*2.396))
		tip.append(root+Vector2(len*(1.-.515*t+.111*sin(PI*t)),rise*(.361+.912*t+.332*sin(t*PI))))
	var tone:=colors[4]
	if species==KOI:tone=Color("#e89e53")
	if species==CHUB:tone=Color("#e49f5c")
	_fan(feet,tip,tone,species in [CHUB,MANDARIN])

func _barbels()->void:
	var col:=colors[1].lerp(colors[3],.431) if known else SHAPE
	var o:=_point(5.4,.635)
	if species==CATFISH:
		_curve(o,Vector2(-1.34,21.7),Vector2(3.,33.8),Vector2(15.9,36.2),col,.779)
		_curve(o,Vector2(2.9,23.),Vector2(9.3,33.),Vector2(26.9,32.3),col,.632)
		_curve(o,Vector2(9.,21.9),Vector2(14.8,29.),Vector2(24.5,25.2),col,.542)
	else:
		_curve(o,o+Vector2(-1.31,1.29),o+Vector2(1.17,5.85),o+Vector2(4.44,5.69),col,.632)
		_curve(o,o+Vector2(-2.,1.36),o+Vector2(-1.5,3.37),o+Vector2(-.6,4.38),col,.51)


# All markings are specified in flank coordinates so they narrow at the wrist.
func _blotch(x:float,y:float,w:float,h:float,c:Color,seed:float,slant:=.0)->void:
	var edge:=PackedVector2Array()
	for j in 17:
		var a:=j*TAU/17.
		var r:=.93+.123*sin(3.*a+seed)+.061*sin(5.*a-1.21*seed)
		var u:=x+w*(cos(a)*r+sin(a)*slant)
		var v:=y+h*sin(a)*r
		edge.append(_point(u,v))
	draw_colored_polygon(edge,c)

func _stripe(v:float,w:float,tint:Color)->void:
	var path:=PackedVector2Array()
	for x:float in X.slice(3):
		path.append(_point(x,v+.021*sin(x*.148)))
	draw_polyline(path,tint,w,true)

func _markings()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=61378+species
	match species:
		KOI:
			var red:=Color("#e64915")
			var soot:=Color("#312d26")
			for r in [[10.64,.342,3.54,.31],[17.,.173,4.21,.156],[22.6,.329,5.46,.32],
				[24.9,.51,4.1,.233],[30.,.25,3.18,.226],[39.,.319,5.18,.31],
				[42.,.534,4.36,.271],[50.5,.374,3.93,.33],[55.1,.22,3.19,.191]]:
				_blotch(r[0],r[1],r[2],r[3],red,r[0],-.24)
			for r in [[15.9,.505,1.33,.112],[29.4,.43,2.34,.169],[34.7,.189,2.81,.14],
				[36.2,.661,2.66,.116],[43.7,.281,1.48,.124],[49.7,.446,1.81,.179],[57.6,.379,1.76,.319]]:
				_blotch(r[0],r[1],r[2],r[3],soot,r[0],.27)
		CHUB,HORSE:
			_stripe(.542,2.71 if species==CHUB else 1.56,Color("#e86c41e0"))
			for i in (8 if species==CHUB else 11):
				var x:=19.+(5.5 if species==CHUB else 4.)*i
				var w:float=(2.06 if species==CHUB else .937)*rng.randf_range(.72,1.14)
				_blotch(x,.414,w,rng.randf_range(.252,.344),Color("#0b4856db") if species==CHUB else Color("#395962a8"),i*.61,.3)
			if species==CHUB:_stripe(.762,.89,Color("#1eb9b4cc"))
		MANDARIN:
			var charcoal:=Color("#212f26de")
			for r in [[13.2,.386,1.7,.311],[18.3,.18,2.1,.14],[22.1,.376,2.43,.362],
				[27.6,.592,2.04,.267],[29.8,.242,3.68,.213],[37.2,.32,3.,.303],
				[40.3,.596,1.9,.266],[45.3,.311,2.56,.298],[50.9,.623,2.21,.237],
				[53.8,.234,1.86,.227],[58.6,.431,1.65,.357]]:
				_blotch(r[0],r[1],r[2],r[3],charcoal,r[0],-.581)
			for i in 61:
				var x:=rng.randf_range(12.4,60.)
				_blotch(x,rng.randf_range(.14,.844),rng.randf_range(.216,1.03),rng.randf_range(.011,.057),charcoal,x)
		CATFISH:
			for i in 78:
				var x:=rng.randf_range(8.4,60.)
				_blotch(x,rng.randf_range(.145,.767),rng.randf_range(.269,1.711),rng.randf_range(.017,.108),
					Color("#211d195e") if i%3 else Color("#e3c27a43"),x)
			_stripe(.339,.673,Color("#a9baad6c"))
		BLEAK:
			_stripe(.43,1.26,Color("#275264b3"))
			_stripe(.535,1.15,Color("#eafdffff"))
		GRASS:
			_stripe(.501,.81,Color("#454b2c55"))
		_:
			_stripe(.529,.574,Color("#633f1f69"))
	_stripe(.324,.667,Color("#fffac639"))
	_stripe(.826,.449,Color("#fffbd27d"))

func _scales()->void:
	if species==CATFISH:return
	var shade:=PackedVector2Array()
	var light:=PackedVector2Array()
	var glints:=PackedVector2Array()
	var width:float=[2.42,2.61,2.12,1.83,1.94,1.,1.91,2.89,1.98][species]
	var rows:=10 if species in [CARP,CRUCIAN,KOI,MANDARIN] else 7
	for j in range(1,rows):
		var v:=float(j)/rows
		var x:=18.1+float(j%2)*width*.49
		while x<60.:
			var y:=v+.037*sin(x*.116)
			var a:=_point(x,y-.508/rows)
			var b:=_point(x+.256*width,y)
			var c:=_point(x,y+.509/rows)
			var s:=_point(x+.216*width,y-.236/rows)
			var u:=_point(x+.216*width,y+.246/rows)
			var d:=Vector2(-.32,.101)
			shade.append_array(PackedVector2Array([a,s,s,u,u,c]))
			light.append(u+d)
			light.append(c+d)
			if sin(x*32.17+3.41*j)>.749 and v>.2 and v<.84:
				glints.append(a+d)
				glints.append(b+d)
			x+=width
	var contrast:=species in [CARP,GRASS,CRUCIAN]
	draw_multiline(shade,Color(INK,.226 if contrast else .119),.396,true)
	draw_multiline(light,Color(MILK,.347 if contrast else .219),.319,true)
	draw_multiline(glints,Color(WATER,.556),.502,true)

func _head()->void:
	var large:=species in [HORSE,MANDARIN,CATFISH]
	var x:=19.77 if species==MANDARIN else 17.36
	var g:=_point(x,.518)
	var top:=_point(x-1.92,.237)
	var bottom:=_point(x-4.,.887)
	var h:=g+Vector2(2.16,-1.61)
	var k:=_point(x,1.)
	_curve(top,h,k,bottom,Color(INK,.861),.881)
	var d:=Vector2(-.841,-.051)
	_curve(top+d,h+d,k+d,bottom+d,Color(MILK,.717),.551)
	_curve(_point(x-4.,.418),_point(x-2.51,.512),_point(x-3.45,.715),bottom,Color(INK,.43),.42)
	var jaw:=_point(12.31 if large else 8.33,.638)
	var mouth:=_point(3.,.513)
	_curve(mouth,mouth+Vector2(1.,1.22),jaw+Vector2(-.56,.127),jaw,Color(INK,.986),.724)
	_curve(mouth+Vector2(.143,.813),mouth+Vector2(.624,1.14),jaw+Vector2(-1.,.991),jaw+Vector2(.43,.538),Color(MILK,.92),.452)
	draw_circle(_point(6.51,.271),.348,INK,true,-1.,true)
	var eye:=_point(11.52 if species==MANDARIN else 10.329,.354)
	var r:float=form[2]
	draw_circle(eye,r+.398,Color("#172323"),true,-1.,true)
	draw_circle(eye,r,colors[5],true,-1.,true)
	draw_circle(eye+Vector2(-.129,-.016),r*.686,Color("#081d22"),true,-1.,true)
	draw_circle(eye+Vector2(-.29,-.38)*r,r*.253,WATER,true,-1.,true)
	draw_arc(eye,r+.62,3.4,5.82,9,Color(MILK,.688),.461,true)
