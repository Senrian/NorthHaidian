extends RefCounted
## Montane fescue and the burgundy upright heads of great burnet. The small
## golden bloom shares its layered corolla with the Baiwang woodland plant.
const Surface=preload("res://scripts/royal_gardens_surface.gd")
const U:=Vector3.UP
var rng:=RandomNumberGenerator.new()

func prepare(batch)->void:
	var dye:=ShaderMaterial.new()
	dye.shader=preload("res://scripts/alpine_ridges_turf.gdshader")
	batch.weather.append(dye)
	var source:=preload("res://scripts/baiwang_paths_herbs.gd").new()
	batch.register("globe",source._flowers(0,false,dye),null,21.,43.,false,source._flowers(0,true,dye),13.5)
	batch.register("burnet",_sanguisorba(false,dye),null,22.,51.,false,_sanguisorba(true,dye),16.)
	batch.register("tussock",_fescue(false,dye),null,20.,63.,false,_fescue(true,dye),17.)

func _rf(a:float,b:float)->float:return rng.randf_range(a,b)
func _axis(theta:float)->Vector3:return Vector3(sin(theta),0.,cos(theta))

func _fescue(low:bool,dye:Material)->Mesh:
	var s:=Surface.new()
	rng.seed=742389
	var n:=10 if low else 31
	for i in n:
		var angle:=2.399963*i+_rf(-.67,.67)
		var dir:=_axis(angle)
		var foot:=dir*_rf(.0,.157)
		var face:=_axis(angle+_rf(-1.73,1.73))
		var width:=_rf(.0042,.0082)*(1.71 if low else 1.)
		var h:=_rf(.113,.392)
		var fall:=_rf(.114,.342)
		var first:=s.positions.size()
		var sample_count:=3 if low else 5
		var straw:=_rf(.0,1.)
		var tone:=Color(.063,.148,.026,.093).lerp(Color(.296,.241,.076,.093),straw*straw)
		for j in sample_count:
			var f:=j/float(sample_count-1)
			var bend:=f*f*fall
			var middle:=foot+dir*bend+U*(h*f-.24*bend)
			var x:=face.rotated(U,.87*f)*width*(1.-.973*f*f)
			var y:=(U+dir*(.61-.74*f)).normalized()
			var value:=.314+.739*f
			var ink:=Color(tone.r*value,tone.g*value,tone.b*value,.093)
			s.vertex(middle-x,y,Vector2(.0,f),ink)
			s.vertex(middle+x,y,Vector2(1.,f),ink)
		s.stitch(first,sample_count,2)
	return s.finish(dye)

func _sanguisorba(low:bool,dye:Material)->Mesh:
	var s:=Surface.new()
	var stem:=Color(.063,.117,.021,.358)
	var ink:=Color(.104,.181,.044,.49)
	var seed:=Color(.137,.017,.016,.73)
	var glow:=Color(.314,.044,.045,.74)
	var gen:=RandomNumberGenerator.new()
	gen.seed=38812
	for i in 3:
		var dir:=_axis(i*2.39996+.51)
		var foot:=dir*.036-U*.023
		var top:=foot+U*gen.randf_range(.329,.611)+dir*gen.randf_range(.07,.187)
		var mid:=foot.lerp(top,.641)-dir*.018
		var axis:=(top-mid).normalized()
		var x:=axis.cross(Vector3.RIGHT).normalized()
		var z:=axis.cross(x)
		var w:=gen.randf_range(.0073,.0113)
		var height:=gen.randf_range(.029,.042)
		s.tube(foot,mid,.0027,.0019,stem,ink,3)
		s.tube(mid,top,.0019,.0013,ink,stem,3)
		for j in (2 if low else 4):
			var root:=foot.lerp(mid,.212+j*.188)
			var face:=_axis(i*1.57+j*2.399)
			var edge:=face.cross(U)
			var first:=s.positions.size()
			for k in 5:
				var f:=k*.25
				var leaf:=root+face*f*.119+U*(.044*f+.023*sin(f*PI))
				var size:=.0197*sin(f*PI)+.001
				s.vertex(leaf+edge*size,U,Vector2(1.,f),ink)
				s.vertex(leaf-edge*size,U,Vector2(.0,f),stem)
			s.stitch(first,5,2)
		if low:
			s.tube(top,top+axis*height,w,w*.819,seed,glow,4)
			continue
		var first:=s.positions.size()
		for j in 7:
			var f:=j/6.
			var at:=top+axis*height*f
			for k in 9:
				var theta:=k*TAU/8.+j*.28
				var face:=x*cos(theta)+z*sin(theta)
				var radius:=w*(.297+.768*pow(maxf(.0,sin(f*PI)),.441))*(.936+.138*sin(j*13.+k*3.))
				var shade:=seed.lerp(glow,f*.77)
				var n:=(face+axis*(f-.5)).normalized()
				s.vertex(at+face*radius,n,Vector2(k*.125,f),shade)
		s.stitch(first,7,9)
		for j in 12:
			var theta:=j*2.39996
			var at:=top+axis*height*(j+1.)/13.
			var out:=x*cos(theta)+z*sin(theta)
			s.tube(at+out*w*.79,at+out*w*1.21+axis*.003,.00074,.00114,glow,Color(.473,.139,.082,.783),3)
	return s.finish(dye)
