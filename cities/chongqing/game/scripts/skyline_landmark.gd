extends "res://scripts/skyline_street.gd"

func _monument()->void:
	# The eight-sided shaft uses 2.55 metre faces and a slightly eastward
	# turn off true north. Four faces hold dials, four have slit windows.
	var p:=JFB
	var ang:=PI-.143
	var edge:=ang-PI/8.
	var r:=2.55/(2.*sin(PI/8.))
	var flat:=r*cos(PI/8.)
	var ivory:=Color("e2dac6")
	var ash:=Color("977657")
	var shade:=Color("b5a189")
	var sandstone:=Color("ab9380")
	var stone:=Color("705f54")
	var bronze:=Color("6d5138")
	# Upper and lower flower beds separated by a stone riser with inlaid rims.
	_drum(p,9.94,9.94,.24,80,stone,STONE)
	_drum(p+UP*.239,9.86,9.8,.145,80,PALE,IVORY)
	_drum(p+UP*.382,9.61,9.61,.052,80,Color("413b28"),SOIL)
	_drum(p+UP*.427,8.55,8.55,.252,72,shade,IVORY)
	_drum(p+UP*.673,8.51,8.42,.046,72,Color("703318"),SOIL)
	_drum(p+UP*.71,7.39,7.29,.305,64,ash,GILT)
	_drum(p+UP*1.01,7.09,7.09,.074,64,Color("4f612d"),SOIL)
	_drum(p+UP*1.072,6.13,5.98,.247,48,ivory,IVORY)
	_drum(p+UP*1.307,5.78,5.47,.293,48,shade,IVORY)
	_bollard(p,9.92,1.56)
	for j in 10:
		var rad:=9.48-.344*j
		var count:=ceili(TAU*rad/.331)
		var h:=.437 if j<=2 else (.722 if j<=5 else 1.082)
		for i in count:
			var alpha:=(i+j*.36)*TAU/count
			var col:=Color("dc2a20")
			if j in [2,5,9]:col=Color("ffd440")
			elif j>=6:col=Color("ef4b37") if sin(alpha*12.)>.05 else Color("f7c2a2")
			elif j<=1:col=Color("db363b") if sin(alpha*16.)>.01 else Color("f6e0ac")
			_bloom(p+_dir(alpha)*rad+UP*h,1.23+rng.randf_range(-.09,.22),col.lightened(rng.randf_range(.0,.145)))
	for i in 40:
		var a:=_dir(ang+TAU*i/40.)
		var b:=_dir(ang+TAU*(i+1)/40.)
		var x:=p+a*9.884
		_rod(x+UP*.195,x+UP*.64,.029,bronze,COPPER,CLOSE)
		_ball(x+UP*.665,Vector3.ONE*.091,BRASS,COPPER,CLOSE)
		_rod(x+UP*.582,p+b*9.884+UP*.582,.021,BRASS,COPPER,CLOSE)
		if i%5==0:
			_box(x+UP*.328+a*.032,Vector3(.531,.114,.121),GOLD,LENS,a,STREET)
	# Foot, inset bronze panels and eight projecting stone buttresses.
	_drum(p+UP*1.575,5.18,5.18,.238,8,sandstone,IVORY,edge)
	_drum(p+UP*1.79,5.05,4.63,.42,8,ivory,IVORY,edge)
	_drum(p+UP*2.2,4.59,4.51,3.37,8,sandstone,GILT,edge)
	_drum(p+UP*5.54,4.72,4.52,.334,8,ivory,IVORY,edge)
	_drum(p+UP*5.85,4.39,3.62,.622,8,shade,IVORY,edge)
	for i in 8:
		var n:=_dir(i*PI/4.+ang)
		var t:=_r(n)
		var pilaster:=_dir(i*PI/4.+edge)
		var plaque:=p+n*4.246+UP*3.83
		_box(plaque,Vector3(2.49,2.64,.143),ivory,IVORY,n,FAR)
		_box(plaque+n*.084,Vector3(2.27,2.44,.088),stone,GILT,n,FAR)
		if i==0:
			_box(plaque+n*.145,Vector3(1.91,2.31,.08),Color("523625"),TIMBER,n,BLOCK)
			for k in 6:
				_box(plaque+n*.191+t*(k-2.5)*.281,Vector3(.24,2.213,.04),Color("754b32"),TIMBER,n,BLOCK)
			for w:float in [-.17,.17]:
				_rod(plaque+n*.247+t*w-UP*.14,plaque+n*.247+t*w+UP*.166,.031,GOLD,COPPER,BLOCK)
		else:
			# Staggered relief panel. Its ribs and roundel catch the grazing wash.
			for k in 9:
				var w:=.416+.847*absf(cos(k*.743+i))
				_box(plaque+n*.156+t*(k-4)*.232,Vector3(.094,w,.056),shade,GILT,n,BLOCK)
			_rod(plaque+n*.168,plaque+n*.209,.426,bronze,COPPER,BLOCK)
			for k in 8:
				var angle:=k*TAU/8.
				var vector:=t*sin(angle)+UP*cos(angle)
				_beam(plaque+n*.224,plaque+n*.224+vector*.328,.032,BRASS,COPPER,BLOCK)
		_box(p+pilaster*4.661+UP*3.93,Vector3(.715,3.668,.936),shade,IVORY,pilaster,FAR)
		_box(p+pilaster*5.109+UP*3.75,Vector3(.523,2.697,.18),ivory,IVORY,pilaster,FAR)
		_box(p+pilaster*4.62+UP*2.42,Vector3(.896,.52,1.298),ivory,IVORY,pilaster,FAR)
		_box(p+pilaster*4.58+UP*5.67,Vector3(.849,.261,1.04),ivory,IVORY,pilaster,FAR)
	# Body and intermediate cornices.
	_drum(p+UP*6.45,3.733,3.61,.291,8,ivory,IVORY,edge)
	_drum(p+UP*6.729,r,r,13.321,8,ivory,IVORY,edge)
	for i in 8:
		var n:=_dir(i*PI/4.+ang)
		var t:=_r(n)
		var stripe:=p+n*(flat+.012)+UP*13.377
		if i%2==0:
			_box(stripe,Vector3(1.966,12.775,.063),Color("d7c7aa"),IVORY,n,FAR)
			_sign(stripe+n*.061+t*.041-UP*.052,n,1.63,11.775,110,Color("5b402b"),1,FAR)
			_sign(stripe+n*.094,n,1.586,11.73,110,Color.WHITE,4,FAR)
			for x:float in [-1.064,1.064]:
				_box(stripe+t*x+n*.031,Vector3(.093,13.31,.146),shade,GILT,n,FAR)
		else:
			_box(stripe,Vector3(1.97,13.266,.071),Color("82523c"),GILT,n,FAR)
			for j in range(2,26):
				_box(stripe+UP*(j*.5-6.74)+n*.046,Vector3(2.014,.022,.043),Color("b58b61"),GILT,n,BLOCK)
			for j in 4:
				var inset:=p+n*(flat+.087)+UP*(8.53+j*2.978)
				_box(inset,Vector3(.959,2.24,.121),sandstone,IVORY,n,FAR)
				_box(inset+n*.071,Vector3(.633,2.01,.071),Color("342c21"),METAL,n,BLOCK)
				for k:float in [-1.,1.]:
					_box(inset+n*.106+t*k*.123,Vector3(.174,1.671,.026),GOLD,WASH,n,BLOCK)
				_box(inset+n*.139+UP*.14,Vector3(.68,.11,.078),bronze,METAL,n,BLOCK)
		var cp:=_dir(i*PI/4.+edge)
		_box(p+cp*r+UP*13.377,Vector3(.267,13.278,.291),shade,IVORY,cp,FAR)
		_box(p+cp*(r+.138)+UP*13.377,Vector3(.172,13.278,.094),ivory,IVORY,cp,FAR)
	for step in [[19.94,3.53,3.64,.19],[20.12,3.72,3.72,.236],[20.34,3.6,3.52,2.94],[23.26,3.64,3.86,.24],[23.48,3.83,3.83,.283],[23.75,3.55,3.43,.19]]:
		_drum(p+UP*step[0],step[1],step[2],step[3],8,ivory,IVORY,edge)
	# The blue-white dial uses the same in-game hour as the sky.
	for i in 8:
		var n:=_dir(i*TAU/8.+ang)
		var t:=_r(n)
		var centre:=p+n*3.351+UP*21.814
		if i%2==0:
			_rod(centre-n*.091,centre+n*.13,1.232,shade,IVORY,FAR)
			_rod(centre+n*.108,centre+n*.187,1.144,bronze,COPPER,FAR)
			_sign(centre+n*.211,n,2.221,2.221,112,Color.WHITE,3,FAR)
		else:
			_box(centre,Vector3(1.722,1.89,.11),shade,GILT,n,FAR)
			for j in 7:
				_box(centre+n*.067+t*(j-3)*.222,Vector3(.082,1.654,.088),ivory,IVORY,n,BLOCK)
		var balustrade:=p+n*3.341+UP*24.267
		_box(balustrade+UP*.344,Vector3(2.781,.146,.143),ivory,IVORY,n,FAR)
		for k in 8:
			_box(balustrade+t*(k-3.5)*.344,Vector3(.095,.79,.089),ivory,IVORY,n,BLOCK)
		_box(p+n*2.154+UP*24.24,Vector3(.755,.672,.44),shade,IVORY,n,FAR)
	_drum(p+UP*23.912,2.154,2.154,.816,8,bronze,GILT,edge)
	_drum(p+UP*24.637,2.974,2.83,.207,8,ivory,IVORY,edge)
	var profile:=[[24.84,2.75],[25.16,2.63],[25.67,2.198],[26.07,1.63],[26.299,1.063],[26.45,.486]]
	for i in profile.size()-1:
		var u:Array=profile[i]
		var v:Array=profile[i+1]
		_drum(p+UP*u[0],u[1],v[1],v[0]-u[0],16,Color("998973"),IVORY,edge)
		for j in 8:
			var rib:=_dir(j*TAU/8.+edge)
			_beam(p+UP*u[0]+rib*u[1],p+UP*v[0]+rib*v[1],.099,ivory,IVORY,FAR)
	_drum(p+UP*26.438,.52,.416,.124,16,ivory,IVORY)
	_drum(p+UP*26.54,.345,.125,.56,16,bronze,COPPER)
	_ball(p+UP*27.243,Vector3(.445,.502,.445),GOLD,TRIM,FAR)
	_fill(p+UP*3.96+N*8.86,Color("ffbc77"),10.11,2.94)
	_fill(p+UP*3.96+S*8.86,Color("ffbc77"),10.11,2.94)
