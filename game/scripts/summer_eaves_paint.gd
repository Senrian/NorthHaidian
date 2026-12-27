extends RefCounted
## A vector pattern book drawn for the summer palace. One atlas for the entire
## gallery, made once at scene construction. Width 1024 logical units per bay,
## height 256. All figures are drawn locally, no external images are requested.
const GOLD:="eab96a"
const LIME:="f5dca4"
const INK:="182f37"
const LAKE:="336576"
var rng:=RandomNumberGenerator.new()
var marks:=PackedStringArray()

static func region(i:int,part:=-1)->Rect2:
	var x:=(i%2)*1024.+5.
	var y:=floorf(i*.5)*256.+5.
	if part>=0:return Rect2((x+256.*part)/2048.,y/2048.,246./2048.,246./2048.)
	return Rect2(x/2048.,y/2048.,1014./2048.,246./2048.)

func atlas()->ImageTexture:
	rng.seed=189111
	marks.append('<svg width="2048" height="2048" xmlns="http://www.w3.org/2000/svg" stroke-linejoin="round" stroke-linecap="round">')
	for i in 16:
		_origin((i%2)*1024.,floorf(i*.5)*256.)
		match i:
			0,1,2,3,4,5,6,7:_river(i)
			8,9:_cloud_dragons(i-8)
			10,11:_vine(i-10)
			12:_marble()
			13:_carved()
			14,15:_roundels(i==15)
		_close()
	marks.append("</svg>")
	var page:=Image.new()
	var err:=page.load_svg_from_string("".join(marks))
	marks.clear()
	if err!=OK:
		push_error("Summer palace SVG atlas: "+error_string(err))
		page=Image.create(4,4,false,Image.FORMAT_RGBA8)
		page.fill(Color("315969"))
	page.generate_mipmaps()
	return ImageTexture.create_from_image(page)

func _origin(x:float,y:float,a:=1.,b:=1.,turn:=.0)->void:
	marks.append('<g transform="translate(%.1f %.1f) rotate(%.1f) scale(%.3f %.3f)">'%[x,y,turn,a,b])

func _close()->void:marks.append("</g>")

func _path(path:String,fill:String="",stroke:="",w:=1.)->void:
	marks.append('<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f"/>'%[path,"#"+fill if fill else "none","#"+stroke if stroke else "none",w])

func _dot(x:float,y:float,r:float,colour:String)->void:
	marks.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#%s"/>'%[x,y,r,colour])

func _rect(x:float,y:float,w:float,h:float,colour:String)->void:
	marks.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#%s"/>'%[x,y,w,h,colour])

func _ground(deep:String,border:String,edge:String)->void:
	_rect(0,0,1024,256,deep)
	_path("M10 10H1014V246H10Z","",border,6.)
	_path("M16 16H1008V240H16Z","",edge,2.)
	for x in [24,1000]:
		for y in [24,232]:
			_origin(x,y,1. if x==24 else -1.,1. if y==24 else -1.)
			_path("M0 65V0H67M8 42V8H42V27H18V17H32","",edge,3.4)
			_close()

func _flower(x:float,y:float,size:float,base:String,edge:String,accent:String)->void:
	_origin(x,y,size,size)
	for j in 8:
		_origin(0,0,1.,1.,45.*j)
		_path("M0 0C-3 -7 -19 -28 0 -39C19 -28 3 -7 0 0Z",base,edge,1.8)
		_path("M-1 -12Q-10 -24 0 -33Q10 -24 1 -12Q2 -24 0 -28","",accent,2.)
		_close()
	_dot(0,0,12.,edge)
	_dot(0,0,8.,base)
	_dot(0,0,4.4,accent)
	_close()

func _tails(x:float,s:float,red:String)->void:
	_origin(x,128,s,1.)
	for flip in [1.,-1.]:
		_origin(0,0,1.,flip)
		_path("M0 0C42 -5 69 -88 26 -96C64 -101 91 -79 95 -66C97 -78 127 -101 166 -96C114 -54 143 -30 188 -11L188 0","173c51",LIME,3.7)
		_path("M1 0C60 -9 44 -65 91 -39C109 -56 130 -49 141 -26Q167 -34 188 0","3b806b",GOLD,3.)
		_path("M27 -16C49 -15 73 -61 90 -23C106 -36 124 -40 130 -9C152 -26 167 -11 173 -4","",LIME,2.1)
		_path("M66 -86C89 -79 90 -51 63 -60C82 -42 101 -49 96 -64C113 -49 138 -65 135 -83C126 -62 112 -73 107 -85Q99 -102 84 -84","4b9585",GOLD,2.4)
		_close()
	_flower(94,0,.98,red,GOLD,LIME)
	_close()

func _river(i:int)->void:
	var winter:=i in [2,5]
	var leaf:String=["4a7655","687843","40575b","53774c","a75029","79846e","6e975c","a75549"][i]
	var sky:String=["efc488","dbd0ac","c9cfba","e2ca9c","ebc297","b1c5c3","f2d1a3","eed1bb"][i]
	_ground("2c6e63" if i%2 else "335678",GOLD,LIME)
	_rect(187,36,650,184,sky)
	_dot(356.+46.*i,80.,19., "f1e3ca" if winter else "c25738")
	for layer in 3:
		var tint:String=["a2aaa0","778f88","466d6f"][layer]
		var line:="M187 202"
		for n in 65:
			var x:=187+10*n
			var y:=92.+layer*26.-18.*cos(i*.73+n*.176+.64*layer)-14.*sin(n*.382+i*3.7+layer*1.37)-rng.randf()*11.
			if n<3 or n>61:y=131.+rng.randf()*17.
			line+="L%d %d"%[x,y]
			if layer<2 and n>7 and n<58:
				_path("M%d %dl-10 12 6 -1 -12 17 13 -9 6 -10 3 4z"%[x,y+3],"e7dcc6" if winter else "c1c2a5")
		_path(line+"L837 133V211H187Z",tint,"405960",1.6)
	_rect(187,159,650,60,"bed0bc" if winter else "b0c2aa")
	for j in 41:
		var x:=rng.randi_range(258,734)
		var y:=rng.randi_range(163,214)
		_path("M%d %dq14 -1 25 0l-8 1 23 2"%[x,y],"","55787b" if j%3 else "f4dfb5",rng.randf_range(.7,1.9))
	var mirror:=-1. if i%2 else 1.
	_origin(512.,0,mirror)
	_path("M-320 121Q-299 110 -256 142L-212 142L-164 111L-130 127L-87 169L-189 175L-232 188L-316 193Z","7b7b55",INK,1.4)
	_path("M289 141L228 134L186 185L100 195L86 204L284 214Z","5f7353",INK,1.6)
	for j in 9:
		var px:=rng.randf_range(133.,254.)
		var tall:=rng.randf_range(29.,100.)
		_origin(px,197.-(px-130.)*.202,tall*.01,tall*.01)
		_path("M-14 3Q-5 -1 -4 -53L-22 -78L-4 -60L-3 -100L4 -50L19 -70L5 -40L9 -3Z","393d33")
		for k in 13:
			var x:=rng.randf_range(-24.,23.)
			var y:=rng.randf_range(-99.,-52.)
			var r:=rng.randf_range(5.,15.)
			_dot(x,y,r,INK)
			_dot(x+.7,y-2.5,r*.872,leaf)
			_dot(x+1.8,y-r*.61,r*.412,"e2d8bd" if winter else "aeae6d")
		_close()
	_origin(-158.,138.,.67,.67)
	for j in 2+(i%3):
		_origin(0,-j*31.,1.-j*.132,1.)
		_rect(-26,-29,52,28,"b46442")
		for t in [-22,-11,0,11,22]:_rect(t,-27,5,23,INK)
		_path("M-51 -35Q-27 -27 -13 -42L0 -53L14 -42Q32 -28 51 -35Q38 -19 0 -21Q-38 -19 -51 -35",INK,"20292b",1.1)
		_path("M-43 -31Q0 -21 43 -31","","cfb274",1.8)
		_close()
	_close()
	_path("M-127 175Q-57 111 31 170L31 177Q-54 125 -123 180Z","d5c69e",INK,2.)
	for n in 7:
		var x:=-116.+21.*n
		var y:=145.+pow((x+51.)*.07,2.)
		_path("M%d %dv-10"%[x,y],"",INK,2.7)
	_origin(41.+i*3.83,192.)
	_path("M-37 -9Q-23 -3 41 -9L33 -3L-33 0Z",INK,INK)
	_path("M-18 -9Q-18 -25 -2 -23L17 -21L20 -9Z","ae6d42",INK,1.4)
	_rect(-5,-17,11,9,INK)
	_path("M23 -9L27 -27L39 1","",INK,1.5)
	_close()
	for j in 4:
		_origin(16+j*18.,72+j*5.+rng.randf()*7.,.65,.65)
		_path("M-12 -6Q-4 -6 0 0Q4 -7 13 -9","",INK,2.3)
		_close()
	_close()
	for s in [1.,-1.]:
		_origin(512,128,s,1.)
		_path("M0 -106H349V106H0V91H234Q262 86 268 63Q282 62 285 43Q318 34 322 0Q318 -34 285 -43Q282 -62 268 -63Q262 -86 234 -91H0Z","32635f",GOLD,4.)
		_path("M0 -85H234Q258 -77 262 -56Q273 -54 278 -37Q308 -31 314 0Q308 31 278 37Q273 54 262 56Q258 77 234 85H0","",INK,3.)
		_close()
	_tails(27.,1.,"aa4437")
	_tails(997.,-1.,"aa4437")

func _cloud_dragons(i:int)->void:
	_ground("154065" if i==0 else "194e42",GOLD,LIME)
	_rect(189,29,646,198,"194e42" if i==0 else "154065")
	_path("M214 31H810L846 113V143L810 225H214L178 143V113Z","",GOLD,4.5)
	for s in [1.,-1.]:
		_origin(512,128,s,1.)
		for k in 11:
			var x:=rng.randf_range(27.,281.)
			var y:=rng.randf_range(29.,76.)*(1 if k%2 else -1)
			_origin(x,y,.63,.63)
			_path("M-32 6C-54 3 -47 -21 -25 -13C-36 -35 9 -43 16 -17C45 -34 59 -4 37 2Q67 19 80 10Q58 32 29 14Q-5 26 -32 6Z","437875","74a393",2.8)
			_path("M-24 1Q-16 -22 4 -11C25 -3 7 12 2 2","","c7d0a7",2.1)
			_close()
		var spine:="M67 -4C109 -30 87 -65 130 -67C194 -68 223 57 167 62C107 69 120 -12 183 -12Q236 -11 268 16Q316 54 288 75"
		_path(spine,"","713923",28.)
		_path(spine,"",GOLD,23.)
		_path(spine,"","754626",12.)
		_path(spine,"",LIME,6.)
		for j in 10:
			_origin(74+j*7.,-4.-62.*sin(1.595*j/9.),1.,1.,-26.)
			_path("M-4 -8L-11 -22L2 -15L9 -26L7 -8Z",GOLD,"64381d",1.4)
			_close()
		_path("M287 68Q319 51 307 31Q328 37 329 63Q335 61 339 55Q342 84 285 76Q249 66 255 43Q272 70 287 68Z",GOLD,"743d1e",2.)
		_path("M237 5L252 -42L224 -55M135 59L99 39L105 21M123 -70L65 -70L57 -55","","e1aa4c",10.)
		for xy in [[224,-55],[105,21],[55,-55]]:
			_origin(xy[0],xy[1])
			_path("M6 8L-12 12L-25 7M6 3H-17L-25 -6M7 -3L-4 -17L-16 -19","",LIME,3.4)
			_close()
		_path("M61 -13Q84 -52 115 -48Q98 -43 85 -20L126 -32L99 -4L128 -5Q101 23 73 18L90 41Q70 43 51 19Z","ae5730",LIME,2.)
		_path("M77 -23Q106 -44 106 -75Q83 -58 59 -38M65 -31Q62 -52 72 -76M73 -70L82 -67","",GOLD,4.)
		_path("M47 -11Q55 -35 74 -26L91 -9L83 8L72 17Q39 39 27 17L61 9L23 4L33 -12Z",GOLD,"7d482a",2.)
		_path("M26 0Q35 11 52 6L40 16L60 12L30 21","963927",LIME,1.5)
		_path("M42 -6C17 -16 15 -30 34 -40C54 -52 27 -78 15 -54M68 18C47 57 6 44 10 72C17 95 44 83 35 65","",LIME,2.6)
		_dot(64,-11,10.,LIME)
		_dot(61,-11,5.,INK)
		_dot(59,-12,1.6,"ffffff")
		_close()
	_dot(512.,128.,20.,LIME)
	_dot(512.,128.,16.5,"ba5837")
	_dot(507.,123.,5.,GOLD)
	_tails(23.,1.,"c66035")
	_tails(1001.,-1.,"c66035")

func _vine(i:int)->void:
	_ground("153859" if i==0 else "286355",GOLD,"96bc98")
	for k in 8:
		_origin(92.+k*120.,128.,1.,1. if k%2 else -1.)
		_path("M-61 0C-42 -124 70 -114 41 -39Q20 -21 15 -58Q3 -20 49 -20C80 -128 -59 -125 -61 0Z","578f75",GOLD,2.)
		_path("M-73 -56Q-18 -41 -60 0Q-27 -12 -36 -53Q-51 -48 -73 -56Z","378171",LIME,2.)
		_path("M-64 12C-111 73 -11 103 15 43C64 76 74 38 55 -6Q30 21 15 19Q-39 17 -40 43Q-57 54 -64 12Z","29675d" if i==0 else "36567c","82baa0",2.7)
		_flower(0.,0.,1.157,"c36749" if k%2 else "357b91",GOLD,LIME)
		_close()

func _marble()->void:
	_ground("a69d8c","dbcdb3","7f7364")
	_path("M95 123Q97 59 166 62H855Q926 62 929 128Q926 189 855 194H166Q97 194 95 123Z","a1998a","706959",5.)
	for k in 11:
		_origin(132.+76.*k,128.,1.,1. if k%2 else -1.)
		for offset in [4.,-1.]:
			_origin(offset,offset)
			_path("M-44 12C-24 -44 37 -61 29 -16C24 11 -6 -5 8 -14M-30 3Q-20 -34 -51 -38Q-43 -19 -30 3M-31 -15Q-28 -37 -4 -45","", "776e63" if offset>0. else "d2c9af",6.)
			_close()
		_close()
	for x in [80.,512.,944.]:_flower(x,128.,1.397,"c0b7a4","70695f","e3d8c3")

func _carved()->void:
	_ground("852b20","d48547","441c15")
	for x in [1.,-1.]:
		_origin(512,128,x,1.)
		_path("M50 2C62 -89 342 -103 367 2M113 12Q121 56 226 49C350 38 349 163 414 20","", "51231b",8.)
		_path("M52 2C69 -78 342 -99 372 -1M113 4Q122 51 230 45C350 35 349 160 411 19","",GOLD,4.)
		for i in 5:_flower(84.+i*83.,19.*sin(i*1.4),.795+i*.074,"b55e33",GOLD,"66231e")
		_close()
	_flower(512,128,1.84,"73412a",GOLD,LIME)

func _roundels(wood:bool)->void:
	for k in 4:
		_origin(k*256,0)
		if wood:
			_rect(0,0,256,256,"312324" if k%2 else "4b2c24")
			for j in 8:
				_rect(j*32,0,7,256,"873225")
				_rect(0,j*32,256,7,"873225")
				_rect(j*32+1,0,1,256,"c37741")
				_rect(0,j*32+2,256,1,"c37741")
			if k>=2:
				for j in 4:
					for n in 4:
						_origin(j*64+3,n*64+3)
						_path("M32 2L62 32L32 62L2 32Z","",GOLD,3.)
						_close()
		else:
			_rect(0,0,256,256,"163551" if k%2 else "235247")
			_path("M8 8H248V248H8Z","",GOLD,5.)
			_path("M17 17H239V239H17Z","",LIME,1.)
			for row in [[116.,GOLD],[111.,INK],[104.,"479185"],[97.,GOLD],[93.,"295271"]]:
				_dot(128.,128.,row[0],row[1])
			_flower(128,128,2.32,"527b76" if k%2 else "a55736",GOLD,LIME)
			for x in [44.,212.]:
				for y in [44.,212.]:_flower(x,y,.47,"a35942",GOLD,LIME)
		_close()
