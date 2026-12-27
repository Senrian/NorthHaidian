extends "res://scripts/skyline_city.gd"

# The model rotates the long axis of the site to point east into the
# compressed confluence. Four inner sails carry a walkable winter garden.
const LIFT_BASE := Vector3(738.,16.,209.46)
const LIFT_GARDEN := Vector3(738.,262.,219.4)
const LIFT_EXIT := Vector3(738.,262.06,221.7)
const GROUND_EXIT := Vector3(738.,16.06,211.82)
const NORTH_END := 102.
const SOUTH_END := 350.
const PROFILE_LOFT := [
	Vector2(-.414,.5),Vector2(.241,.5),Vector2(.351,.466),Vector2(.437,.357),
	Vector2(.491,.171),Vector2(.5,0),Vector2(.491,-.171),Vector2(.437,-.357),
	Vector2(.351,-.466),Vector2(.241,-.5),Vector2(-.414,-.5),
	Vector2(-.5,-.393),Vector2(-.5,.393)]
const SECTION := [
	Vector2(14.42,-.27),Vector2(15.83,5.42),Vector2(15.82,10.7),
	Vector2(14.12,15.31),Vector2(10.91,19.34),Vector2(5.76,22.01),
	Vector2(0.,22.974),Vector2(-5.76,22.01),Vector2(-10.91,19.34),
	Vector2(-14.12,15.31),Vector2(-15.82,10.7),Vector2(-15.83,5.42),
	Vector2(-14.42,-.27)]
const RIB_TINT:=Color("e1ded0")
const WARM:=Color("ffe29e")

func _sail_ring(p:Vector3,w:float,d:float,h:float,k:float,deflect:float,pad:float=.0)->PackedVector3Array:
	var path:=PackedVector3Array()
	var curve:=deflect*k*k
	var swell:=sin(PI*k)
	var centre:=p+E*curve+UP*h*k
	for u:Vector2 in PROFILE_LOFT:
		path.append(centre+E*u.x*(w*(.936+.117*swell)+pad)+S*u.y*(d*(1.-.046*k)+pad))
	return path

func _sail(p:Vector3,w:float,d:float,h:float,mast:bool,outer:bool=false)->void:
	var tint:=Color("547782") if mast else Color("688794")
	var deflect:=20.9 if mast else (9.43 if outer else 14.21)
	var n:=19 if mast else 14
	var origin:=_sail_ring(p,w,d,h,0.,deflect)
	var base:=origin
	var seed_key:=rng.randf_range(42.,707.)
	var pitch:=4.187 if mast else 3.896
	for j in n:
		var f:=(j+1.)/n
		var next:=_sail_ring(p,w,d,h,f,deflect)
		var y:=j*h/n
		_shell(base,next,tint,CRYSTAL,seed_key,pitch,y,FAR,origin)
		for i in [0,1,2,4,6,8,9,10,11,12]:
			var a:=base[i]
			var b:=next[i]
			var u:Vector2=PROFILE_LOFT[i]
			var shift:=Vector3(u.x,0,u.y).normalized()
			var major:bool=i in [0,1,9,10]
			var tint_rib:=RIB_TINT if major else Color("a6b1ad")
			_beam(a,b,1.063 if major else .576,tint_rib,METAL,FAR)
			var offset:=shift*(.718 if major else .383)
			_beam(a+offset,b+offset,.439 if major else .254,WARM,LENS if major else TRIM,FAR)
		# Paired fins split each broad elevation. They track the actual swept
		# surface rather than rising as a single vertical line from the ground.
		for side:int in [0,9,11]:
			var idx:=side+1
			var normal:=S if side==0 else (N if side==9 else W)
			for frac:float in [.314,.381,.675,.73]:
				var q:=base[side].lerp(base[idx],frac)
				var t:=next[side].lerp(next[idx],frac)
				_beam(q+normal*.236,t+normal*.236,.68,Color("d7d7ca"),METAL,FAR)
				_beam(q+normal*.602,t+normal*.602,.135,GOLD,TRIM,FAR)
		if (j+1)%3==0 or j==n-1:
			var v:=_sail_ring(p,w,d,h,f,deflect,.522)
			_clad(_lift(v,-UP*1.133),1.161,Color("899694"),METAL,FAR,false)
			for i in v.size():
				var k:=(i+1)%v.size()
				_beam(v[i],v[k],.321,WARM,LENS if j==n-1 else TRIM,FAR)
		base=next
	_cap(base,Color("748181"),SLATE)
	# Access from the podium is exterior only. The garden floor is independent.
	_hull(origin,base,false)
	if mast or outer:
		var top:=p+UP*h+E*deflect
		var faceted:=PackedVector3Array()
		for i in base.size():
			var q:=base[i]
			var proportion:=clampf((q.x-top.x)/w+.5,.0,1.)
			var fin_h:=lerpf(3.59,14.51,proportion) if mast else lerpf(1.66,6.35,proportion)
			faceted.append(q+UP*fin_h)
		_shell(base,faceted,Color("90a1a2"),OFFICE,seed_key,pitch,h)
		_cap(faceted,STEEL,METAL)
		for k in base.size():
			var idx:=(k+1)%base.size()
			_beam(base[k],faceted[k],.377,RIB_TINT,METAL,FAR)
			_beam(faceted[k],faceted[idx],.563,WARM,LENS,FAR)
		var roof:=top+UP*(10.93 if mast else 4.76)
		_clad(_bevel(roof,w*.48,d*.55,4.81),1.83,Color("7c8981"),METAL)
		var tip:=faceted[5]
		_rod(tip,tip+UP*3.61,.105,STEEL,METAL,FAR)
		_ball(tip+UP*3.71,Vector3.ONE*.558,Color("ff3727"),RED,FAR)
		if mast:
			for side:float in [-1.,1.]:
				var letter:=top-E*3.5+S*side*(d*.477+.91)+UP*2.1
				_sign(letter,S*side,22.61,4.322,66,WHITE,5,FAR)

func _garden_centre(z:float)->Vector3:
	return Vector3(738.-.00098*(z-226.)*(z-226.),262.,z)

func _cross_section(z:float,k:int)->PackedVector3Array:
	var a:=PackedVector3Array()
	var v:=_garden_centre(z)
	var is_end:=k==0 or k==40
	var fold:=.0 if is_end else ((k%2)*.762-.381)
	for j in SECTION.size():
		var pt:Vector2=SECTION[j]
		var offset:=Vector2(pt.x,pt.y-7.).normalized()*fold
		if j==0 or j==SECTION.size()-1:offset=Vector2.ZERO
		a.append(v+Vector3(pt.x+offset.x,pt.y+offset.y,0.))
	return a

func _deck(a:Vector3,b:Vector3,half_width:float)->void:
	# Exact seam-to-seam trapezoids avoid lips where the curved floor changes
	# bearing. A second perimeter channel outlines the garden after dark.
	var path:=PackedVector3Array([b-E*half_width,b+E*half_width,a+E*half_width,a-E*half_width])
	var base:=_lift(path,-UP*3.42)
	_hull(base,path,false)
	_solid(path[0],path[3],path[2],path[1],Color("bfaf92"),SLATE)
	_solid(base[0],base[1],base[2],base[3],Color("a2957e"),METAL)
	for side:float in [-1.,1.]:
		var offset:=E*half_width*side
		var A:=a+offset
		var B:=b+offset
		_solid(A-UP*3.443,A,B,B-UP*3.443,STEEL,METAL)
		_beam(A-UP*3.282,B-UP*3.282,.48,WARM,LENS,FAR)
		_beam(A-UP*.373,B-UP*.373,.28,WARM,TRIM,FAR)
		var along:=(A-B).normalized()*side
		var z:=along.cross(UP)
		_block((A+B)*.5+UP*7.46,Vector3(A.distance_to(B)+.21,15.72,.277),z,false)
		for x:float in [4.62,5.18,11.926,12.362]:
			var t:=E*x*side
			var thickness:=.047 if x<5. else .102
			_beam(a+t,b+t,thickness,GOLD if x<5. else BRASS,SILL if x<5. else COPPER,BLOCK)
		var x0:=a+E*side*13.682
		var x1:=b+E*side*13.682
		_beam(x0+UP*.12,x1+UP*.12,.187,BRASS,COPPER,BLOCK)
		_beam(x0+UP*1.092,x1+UP*1.092,.08,STEEL,METAL,BLOCK)
		for k in 3:
			var q:=x0.lerp(x1,k/3.)
			_rod(q,q+UP*1.09,.038,BRASS,COPPER,BLOCK)
	_beam(a-E*13.85,a+E*13.85,.037,Color("746449"),METAL,BLOCK)

func _crystal()->void:
	var n:=40
	var depth:=(SOUTH_END-NORTH_END)/n
	var glass:=_sheet(GLASS)
	var top:=_sheet(FACADE)
	var span:=SECTION.size()-1
	var previous:=_cross_section(NORTH_END,0)
	var axis0:=_garden_centre(NORTH_END)
	for i in n:
		var z:=NORTH_END+(i+1)*depth
		var axis1:=_garden_centre(z)
		var next:=_cross_section(z,i+1)
		_deck(axis0,axis1,14.46)
		var d:=0.
		for k in span:
			var a:=next[k]
			var b:=next[k+1]
			var f:=previous[k+1]
			var g:=previous[k]
			var to:=d+a.distance_to(b)
			var open:bool = k==0 or k==span-1 or (k in [1,2,3,4] and i%3!=0)
			if open:
				glass.quad(a,b,f,g,Color.WHITE,Vector2.ZERO,Vector2.ONE,Vector2.ZERO)
			else:
				top.quad(a,b,f,g,_ink(Color("85a8b3"),GALLERY),Vector2(i*depth,d),Vector2((i+1)*depth,to),Vector2(204.,3.74))
				var lining:=Color("baa881") if k%2 else Color("8c9390")
				var lower:=Vector3(0,-.221,0)
				_solid(a+lower,g+lower,f+lower,b+lower,lining,SILL,BLOCK)
			_beam(a,b,.298,RIB_TINT,METAL,FAR)
			_beam(a,g,.197,STEEL,METAL,FAR)
			if not (k in [0,11] and i>=18 and i<=21):
				if i%2:
					_beam(a,f,.187,RIB_TINT,METAL,FAR)
				else:
					_beam(b,g,.187,RIB_TINT,METAL,FAR)
			if k in [0,2,5,6,9,11]:
				_beam(a-UP*.174,g-UP*.174,.12,WARM,TRIM,FAR)
			if i%4==0:
				_beam(a+UP*.082,b+UP*.082,.132,WARM,TRIM,FAR)
			d=to
		_beam(previous[span],next[span],.17,RIB_TINT,METAL,FAR)
		if i in [0,n-1]:
			var end:=previous if i==0 else next
			var mid:=axis0 if i==0 else axis1
			for j in span:
				glass.tri(mid,end[j],end[j+1],Color.WHITE)
				_beam(end[j],end[j+1],.473,WARM,LENS,FAR)
				_beam(mid+UP*8.42,end[j],.163,STEEL,METAL,FAR)
			for sign_x:float in [-1.,1.]:
				_beam(mid+UP*8.4,mid+E*sign_x*14.42,.25,STEEL,METAL,FAR)
			_block(mid+UP*8.,Vector3(32.,16.5,.376),S,false)
			_beam(mid-E*14.+UP*1.131,mid+E*14.+UP*1.131,.092,BRASS,COPPER,STREET)
		previous=next
		axis0=axis1
	for i in range(11):
		var z:=114.+i*22.
		var mid:=_garden_centre(z)
		if absf(z-222.)<13.:continue
		for side:float in [-1.,1.]:
			var offset:=E*side*(7.593+sin(z)*.733)
			_planter(mid+offset,S,5.92+sin(z)*.94,2 if i%2 else 4,false)
			_bench(mid+offset+S*3.162,E*side)
	for z:float in [112.,338.,240.]:
		_wayfinding(_garden_centre(z)-E*6.69,S if z<220. else N,114,57)


func _lift_doors(p:Vector3,z:Vector3,upper:bool)->void:
	var t:=_r(z)
	# p is the centre of the threshold. A deep steel hood, sliding bronze
	# leaves, and a lit call plate distinguish the lift from a shop entrance.
	var wall:=p-z*.85
	_box(wall+UP*2.388,Vector3(6.24,4.78,1.63),Color("495957"),METAL,z,BLOCK)
	_box(p+UP*1.879-z*.021,Vector3(3.98,3.78,.218),LEAD,METAL,z,BLOCK)
	for side:float in [-1.,1.]:
		_box(p+UP*1.658+z*.086+t*side*.757,Vector3(1.479,3.304,.164),Color("b89568"),COPPER,z,BLOCK)
		_box(p+UP*1.658+z*.18+t*side*.787,Vector3(1.277,3.042,.052),Color("967e61"),METAL,z,BLOCK)
		_box(p+UP*1.761+z*.224+t*side*1.647,Vector3(.151,3.526,.154),GOLD,TRIM,z,BLOCK)
		_box(p+UP*1.957+z*.257+t*side*2.493,Vector3(.84,3.94,.549),Color("c8b99c"),STONE,z,BLOCK)
		_box(p+UP*1.513+z*.566+t*side*2.493,Vector3(.241,.527,.067),INK,METAL,z,STREET)
		var button:=p+UP*1.51+z*.614+t*side*2.493
		_rod(button,button+z*.016,.074,GOLD,LENS,STREET)
		for dx:float in [-1.,1.]:
			var marker:=p+UP*2.203+z*.241+t*side*.753
			var arrow:=1. if not upper else -1.
			_beam(marker+UP*arrow*.144,marker-UP*arrow*.142+t*dx*.234,.064,WHITE,TRIM,STREET)
	_box(p+UP*4.06+z*.194,Vector3(6.28,1.087,.629),Color("1e383a"),METAL,z,BLOCK)
	_sign(p+UP*4.048+z*.529,z,4.264,.989,56 if upper else 57,WHITE,5,BLOCK)
	_box(p+UP*4.745+z*.35,Vector3(6.981,.32,2.04),BRASS,COPPER,z,BLOCK)
	_box(p+UP*4.572+z*1.291,Vector3(6.872,.091,.162),WARM,LENS,z,BLOCK)
	_block(p+UP*2.343-z*.611,Vector3(6.363,4.7,2.341),z,not upper)
	if upper:
		_sign(p+UP*2.31-z*1.695,-z,5.316,1.21,57,WHITE,0,BLOCK)

func _raffles_podium(north:bool)->void:
	var h:=23.846
	var z0:=112. if north else 236.
	var z1:=208. if north else 346.
	var zmid:=(z1+z0)*.5
	var p:=Vector3(725.,16.,zmid)
	var d:=z1-z0
	var w:=166.
	var lo:=_bevel(p,w,d,12.,S,5)
	var hi:=_lift(lo,UP*h)
	_shell(lo,hi,Color("6e837f"),MALL,512. if north else 514.,4.72)
	_cap(hi,Color("949685"),STONE)
	_hull(_bevel(p,w+.75,d+.75,12.,S,5),hi)
	for i in 5:
		var y:=4.8+i*4.678
		var ribbon:=_bevel(p+UP*y,w+.915,d+.915,12.,S,5)
		_clad(ribbon,.37,Color("baac95"),METAL,FAR,false)
		_clad(_bevel(p+UP*(y-.1),w+1.,d+1.,12.,S,5),.133,GOLD,TRIM,FAR,false)
	for k in lo.size():
		var a:=lo[k]
		var b:=lo[(k+1)%lo.size()]
		if a.distance_to(b)>16.:
			var z:=(b-a).normalized().cross(UP)
			var active:bool=(north and z.z>.8) or (not north and z.z<-.8)
			if active and north:
				_shop_row(a,Vector3(733.,16.,z1),12,2)
				_shop_row(Vector3(743.,16.,z1),b,5,2)
			else:
				_shop_row(a,b,(2*k+(4 if north else 19))%32,2 if active or z.x>.9 else 1)
			var t:=(b-a).normalized()
			var mid:=(a+b)*.5
			if absf(z.x)>.8:
				_box(mid+z*.894+UP*13.687,Vector3(42.1,7.411,1.223),Color("36494f"),METAL,z,FAR)
				_sign(mid+z*1.559+UP*13.624,z,31.727,5.93,47 if north else 36,WHITE,5,FAR)
				_box(mid+UP*5.12+z*2.811,Vector3(41.1,.612,5.812),BRASS,COPPER,z,BLOCK)
				_box(mid+UP*5.157+z*5.769,Vector3(41.1,.143,.171),GOLD,TRIM,z,BLOCK)
				for side:float in [-1.,1.]:
					for i in 3:
						var col:=mid+t*side*(10.6+i*4.27)+z*4.91
						_rod(col,col+UP*4.977,.245,PALE,METAL,STREET)
						_bollard(col,.245,5.)
			else:
				for side:float in [-1.,1.]:
					var centre:=mid+t*side*42.64+z*1.068+UP*14.34
					_box(centre,Vector3(22.06,16.97,1.128),LEAD,METAL,z,FAR)
					_sign(centre+z*.621,z,21.11,16.06,100+_podium_poster(side,north),Color.WHITE,2,FAR)
				var brand_centre:=mid+E*(10.849 if active and north else 0.)
				_box(brand_centre+UP*14.021+z*.912,Vector3(34.372,7.59,1.01),Color("495e5b"),METAL,z,FAR)
				_sign(brand_centre+UP*14.027+z*1.482,z,29.48,6.35,36 if north else 66,WHITE,5,FAR)
		else:
			_beam(a,a+UP*h,.429,Color("bfd0c9"),METAL,FAR)
			var v:=(b-a).normalized().cross(UP)
			_beam(a+v*.266,a+v*.266+UP*h,.126,WARM,TRIM,FAR)
	# Raised roof garden band and shaded service enclosures.
	_clad(_bevel(p+UP*h,w+.6,d+.6,12.2,S,5),.799,Color("baac97"),STONE,FAR,false)
	for side:float in [-1.,1.]:
		for k in 8:
			var pt:=p+UP*h+S*side*(d*.5-5.92)+E*(k-3.5)*17.431
			_tree(pt,4.84+.72*sin(k+side),2 if side>0. else 1)

func _podium_poster(side:float,north:bool)->int:
	return (0 if north else 4)+(2 if side>0 else 1)

func _sky_links()->void:
	# Enclosed walkways to the taller masts, aligned with the gallery floor.
	for z:float in [165.,289.]:
		var entry:=_garden_centre(z)+E*14.95
		var end:=Vector3(775.,262.,z)
		var mid:=(entry+end)*.5
		var width:=entry.distance_to(end)
		var lo:=_bevel(mid-UP*1.01,width,7.215,.0)
		var hi:=_lift(lo,UP*5.349)
		_shell(lo,hi,Color("759297"),GALLERY,529.,4.851)
		_cap(hi,STEEL,METAL)
		_cap(lo,STEEL,METAL,FAR,false)
		for side:float in [-1.,1.]:
			for y:float in [-.967,4.331]:
				_box(mid+S*side*3.61+UP*y,Vector3(width,.214,.23),WARM,TRIM,S,FAR)

func _raffles()->void:
	_set_zone("朝天门")
	_square(Vector3(751.,16.025,230.),260.,266.,1)
	_raffles_podium(true)
	_raffles_podium(false)
	for z:float in [141.,188.,256.,317.]:
		var x:=_garden_centre(z).x-14.21
		_sail(Vector3(x,39.78,z),38.613,34.051,221.451,false)
	for z:float in [153.,302.]:
		_sail(Vector3(664.,39.78,z),34.992,40.053,218.515,false,true)
	for z:float in [165.,289.]:
		_sail(Vector3(775.,39.78,z),43.515,51.21,311.61,true)
	_sky_links()
	_lift_doors(LIFT_BASE,S,false)
	_wayfinding(Vector3(732.,16.,211.),S,114,57)
	_fill(Vector3(738.,19.614,211.36),Color("ffcf89"),8.6,2.61)
	# The elevated colonnade over the east entrance, cut through at the
	# central street so the river can be seen on foot all the way across.
	for side:float in [-1.,1.]:
		for k in 8:
			var a:=Vector3(816.+9.55*sin(k*.41),16.,222.+side*(18.+k*13.821))
			var top:=a+UP*(7.35+sin(k*.51)*1.42)
			_rod(a,top,.171,STEEL,METAL,BLOCK)
			_bollard(a,.183,7.58)
			_rod(a+UP*.45,a+UP*2.085,.184,GOLD,WASH,STREET)
			if k>0:
				var b:=Vector3(816.+9.55*sin((k-1)*.41),16.,a.z-side*13.821)
				var prev:=b+UP*(7.35+sin((k-1)*.51)*1.42)
				_beam(prev,top,.36,WARM,TRIM,BLOCK)
				_beam(prev+E*3.44,top+E*3.44,.41,BRASS,COPPER,BLOCK)
				for j in range(9):
					var q:=prev.lerp(top,j/9.)
					_beam(q-E*3.,q+E*3.81,.254,PALE,METAL,STREET)
			var row:=Vector3(845.,16.,a.z)
			_planter(row,S,6.368+(k%3)*.912,2,k%2==0)
			_bench(row+S*side*3.51,E)
			_lamp(row+S*side*6.621,E,k%3==0)
			if k%2==0:
				_planter(Vector3(633.71,16.,a.z),E,7.337,1,false)
				_bench(Vector3(633.71,16.,a.z+5.33),W)
		for k in 5:
			var u:=Vector3(655.+k*30.29,16.,222.+side*9.856)
			_lamp(u,N*side)
			if k%2==0:_planter(u+E*4.811,S,6.95,2)
			if k<3:_bench(u+E*10.1,N*side)
		for k in 6:
			var u:=Vector3(870.,16.,222.+side*(23.+15.632*k))
			_lamp(u,E,true)
			_bench(u+S*3.5,E)
	_wayfinding(Vector3(863.,16.,206.),E,114,56)
	_wayfinding(Vector3(636.,16.,235.),W,114,57)
	_set_zone("水晶连廊")
	_crystal()
	_lift_doors(LIFT_GARDEN,S,true)
	_fill(LIFT_GARDEN+UP*3.41+S*2.31,Color("ffbe79"),8.,2.46)
