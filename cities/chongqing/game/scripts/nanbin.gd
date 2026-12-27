extends Node3D
## 南滨路开埠风貌。把花园、洋行、仓房与江边茶座组合为可漫游的街景，
## 道路尺度、屋顶、仓号名称和老建筑位置均按游戏地形改编。
## 南岸区政府 · 南滨路的开埠遗址、洋房花园与龙门浩
## https://www.cqna.gov.cn/zjna/nbl/
## 重庆市地方志办公室 · 旧洋行的石基、人字坡、青瓦、挑廊和绿釉栏杆
## https://dfz.cq.gov.cn/zqlswh/rwby_417819/202604/t20260427_15638490.html
## 华建集团历史建筑保护设计院 · 开埠遗址公园改造
## https://www.archina.com/index.php?a=show&g=works&id=157180&m=index
## 实景照片 · 赭红外墙和白色波浪雕塑
## https://www.trip.com/moments/theme/poi-chongqing-kaibu-relics-park-139494378-attraction-993137/
## 图像仅供造型参考，模型与植被使用项目内资源构建。
var park:=Promenade.new()

func build(w)->void:
	park.construct(self,w)

func update_time(hour:float,dark:float)->void:
	park.set_time(hour,dark)

class Promenade:
	extends "res://scripts/skyline_geo.gd"

	const Craft=preload("res://scripts/craft.gd")
	const LEFT:=400.32
	const RIGHT:=519.24
	const STAIR:=459.
	const HALF:=5.16
	const LEVEL:=15.28
	const FRONT:=1082.62
	const LANDING:=1089.32
	const BACK:=1102.18
	const PORT:=Color("924137")
	const CREAM:=Color("dfccac")
	const CLAY:=Color("925f4b")
	const OCHRE:=Color("b28664")
	const MALT:=Color("986445")
	const WOOD:=Color("503124")
	const FIR:=Color("274d49")
	const JADE:=Color("346557")
	const ROOFTILE:=Color("465357")
	const GLOW:=Color("ffb967")
	const STONEWORK:=Color("9d9486")
	const MOSS:=Color("6e7362")
	const ROUGH:=Color("716456")
	const OIL:=Color("262b29")
	var bushes:Dictionary={}
	var labels:Array[Label3D]=[]

	func construct(root:Node3D,w:Node)->void:
		_begin(root,w)
		rng.seed=18410819
		_materials[SURFACE].shader=preload("res://shaders/skyline_steps.gdshader")
		_materials[SURFACE].resource_name="南滨路 · 旧仓石材"
		_materials[FACADE].shader=preload("res://shaders/skyline_lattice.gdshader")
		_materials[FACADE].resource_name="南滨路 · 临江木窗"
		_tex(SURFACE,"rock","assets/surface/concrete_wall_004_Diffuse.jpg")
		_tex(SURFACE,"wood","assets/surface/life_dark_wood_Diffuse.jpg")
		_tex(SURFACE,"brick","assets/farm_dark_brick_wall_Diffuse.jpg")
		_tex(SURFACE,"red_brick","assets/surface/red_brick_03_Diffuse.jpg")
		_tex(SURFACE,"lime","assets/surface/white_plaster_02_Diffuse.jpg")
		_tex(SURFACE,"paving","assets/farm_slate_floor_03_Diffuse.jpg")
		_tex(PRINT,"sheet","art/skyline/shibati_prints.jpg")
		_set_zone("南滨路旧仓")
		_quay()
		_open_garden()
		_walls(LEFT,RIGHT,LEVEL,BACK,4)
		_set_zone("东水门南岸")
		_walls(559.4,609.,7.,1096.61,5)
		_wharf(Vector3(574.,7.,1077.73),22.675,16.21,true)
		_wave(Vector3(596.93,7.,1081.25),11.3)
		_court(Vector3(596.61,7.,1091.86),N)
		_set_zone("米市街南岸")
		_walls(-373.41,-141.77,7.,1075.86,5)
		_set_zone("南滨石岸")
		_walls(891.6,902.4,7.,1081.32,4)
		_walls(948.16,1058.91,7.,1077.84,5)
		_set_zone("上新街墙绘")
		_lining(313.43,368.781,31.91,"上  新  街")
		_lining(392.226,400.177,31.34,"")
		_lining(519.38,559.257,24.235,"东  水  门")
		_leaves()
		_finish()

	func set_time(hour:float,dark:float)->void:
		super.set_time(hour,dark)
		for label in labels:
			label.modulate=(label.get_meta("day") as Color)*Color(1.+dark*.47,1.+dark*.31,1.+dark*.19)

	func _letter(p:Vector3,z:Vector3,title:String,size:float,col:Color=GOLD,range_m:float=207.,serif:bool=true)->void:
		var label:=Label3D.new()
		label.text=title
		label.font=Craft.font("serif" if serif else "sans",true)
		label.font_size=96
		label.pixel_size=size/96.
		label.modulate=col
		label.set_meta("day",col)
		label.outline_size=3
		label.outline_modulate=Color(.11,.06,.026,.47)
		label.rotation.y=atan2(z.x,z.z)
		label.position=p
		label.double_sided=false
		label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		label.visibility_range_end=range_m
		label.visibility_range_end_margin=8.
		label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(label)
		labels.append(label)

	func _title(p:Vector3,z:Vector3,text:String,w:float,h:float,size:float,back:Color=WOOD)->void:
		_box(p,Vector3(w+.157,h+.154,.176),BRASS,COPPER,z,BLOCK)
		_box(p+z*.067,Vector3(w,h,.113),back,TIMBER,z,BLOCK)
		_letter(p+z*.138,z,text,size,WHITE,260. if size<.85 else 479.)
		_box(p+z*.146+UP*(h*.5+.017),Vector3(w-.167,.026,.066),GOLD,SILL,z,STREET)

	func _view(p:Vector3,z:Vector3,w:float,id:int)->void:
		var x:=_r(z)*w*.5
		var y:=UP*w
		var area:=Rect2((id%4)*512,floorf(id/4.)*1024,512,1024).grow(-1.8)
		var u:=Vector2(area.position.x,area.end.y)/2048.
		var v:=Vector2(area.end.x,area.position.y)/2048.
		_sheet(PRINT,STREET).quad(p-x-y,p-x+y,p+x+y,p+x-y,_ink(Color.WHITE,1),u,v,Vector2.ZERO,true)
		_box(p-z*.079,Vector3(w+.158,2.*w+.164,.134),WOOD,TIMBER,z,STREET)
		for s:float in [-1.,1.]:
			_box(p+s*y+UP*s*.016,Vector3(w+.197,.055,.074),BRASS,COPPER,z,STREET)

	func _parapet(a:Vector3,b:Vector3,solid:bool=true,ornate:bool=false)->void:
		var axis:=b-a
		var horiz:=Vector3(axis.x,.0,axis.z)
		if horiz.length()<.06:return
		var t:=horiz.normalized()
		var z:=t.cross(UP)
		var n:=maxi(1,ceili(axis.length()/1.859))
		for i in n+1:
			var p:=a.lerp(b,float(i)/n)
			_box(p+UP*.54,Vector3(.123,1.128,.121),FIR,METAL,z,BLOCK)
			_box(p+UP*1.105,Vector3(.192,.148,.189),BRASS,COPPER,z,STREET)
			if i==n:continue
			var q:=a.lerp(b,(i+.5)/n)
			if ornate:
				var d:=axis*(.289/n)
				for side:float in [-1.,1.]:
					_beam(q+d*side+UP*.54,q+UP*.222,.061,JADE,TIMBER,STREET)
					_beam(q+d*side+UP*.54,q+UP*.888,.061,JADE,TIMBER,STREET)
					_box(q+d*side+UP*.54,Vector3(.049,.811,.091),FIR,TIMBER,z,STREET)
				_box(q+UP*.548,Vector3(.107,.111,.126),BRASS,COPPER,z,STREET)
		for k:float in [.122,.227,.9,1.058]:
			_beam(a+UP*k,b+UP*k,.096 if k>1. else .066,JADE,TIMBER,BLOCK)
		_beam(a+UP*1.126,b+UP*1.126,.048,BRASS,COPPER,BLOCK)
		if solid:
			_block(a.lerp(b,.5)+UP*.525,Vector3(horiz.length()+.031,1.178+absf(axis.y),.115),z)

	func _lantern(p:Vector3,z:Vector3)->void:
		var hook:=p+z*.349
		_beam(p-z*.042,hook+z*.063,.067,INK,METAL,STREET)
		_beam(p-UP*.23,hook-z*.084,.053,BRASS,METAL,STREET)
		_beam(hook,hook-UP*.301,.031,INK,METAL,STREET)
		_box(hook-UP*.556,Vector3(.263,.483,.261),GLOW,LENS,z,BLOCK)
		for dy:float in [.293,.81]:
			_box(hook-UP*dy,Vector3(.394,.058,.393),INK,METAL,z,STREET)
		for s:float in [-1.,1.]:
			for k:float in [-1.,1.]:
				_box(hook+_r(z)*s*.13+z*k*.131-UP*.56,Vector3(.034,.496,.032),BRASS,METAL,z,STREET)

	func _lamp_post(p:Vector3)->void:
		_drum(p,.226,.171,.485,8,STONEWORK,STONE,.0,STREET)
		_rod(p+UP*.448,p+UP*3.613,.062,FIR,METAL,STREET)
		_bollard(p,.172,3.723)
		_rod(p+UP*3.501,p+UP*3.657,.099,BRASS,COPPER,STREET)
		for s:float in [-1.,1.]:
			var tip:=p+UP*3.827+E*.464*s
			_beam(p+UP*3.143,tip,.063,FIR,METAL,STREET)
			_rod(tip,tip+UP*.111,.111,BRASS,COPPER,STREET)
			_ball(tip+UP*.251,Vector3(.352,.446,.352),WHITE,BULB,BLOCK)

	func _bench(p:Vector3,z:Vector3,len0:float=2.328)->void:
		var t:=_r(z)
		for k in 4:
			_box(p+UP*.474+z*(k-1.5)*.141,Vector3(len0,.076,.124),MALT,TIMBER,z,STREET)
		for k in 3:
			_box(p+UP*(.647+.119*k)-z*(.289+k*.023),Vector3(len0,.104,.066),MALT,TIMBER,z,STREET)
		for s:float in [-1.,1.]:
			var anchor:=p+t*len0*.352*s
			_box(anchor+UP*.215,Vector3(.18,.427,.522),STONEWORK,STONE,z,STREET)
			_beam(anchor+UP*.292-z*.212,anchor+UP*.922-z*.311,.078,INK,METAL,STREET)
		_block(p+UP*.438,Vector3(len0,.878,.623),z)

	func _arch(p:Vector3,z:Vector3,r:float,thick:float,depth:float,tone:Color,base:Color,lod:int=BLOCK)->void:
		# Individual projecting voussoirs and two stepped archivolts; the
		# intrados remains visible when walking through the arcade.
		var t:=_r(z)
		var count:=15 if r>1.761 else 11
		var radius:=r+thick
		var back:=z*depth
		for i in count:
			var a:=i*PI/count
			var b:=(i+1)*PI/count
			var d0:=UP*sin(a)-t*cos(a)
			var d1:=UP*sin(b)-t*cos(b)
			var keystone:=i==floori(count*.5)
			var tint:=tone.lightened(.09 if keystone else (.047 if i%2 else -.014))
			var delta:=.106 if keystone else .0
			var l:=p+d0*r
			var v:=p+d1*r
			var u:=p+d0*radius
			var w:=p+d1*radius
			var high_l:=u+UP*(radius+.211-radius*sin(a))
			var high_r:=w+UP*(radius+.211-radius*sin(b))
			_solid(l+z*delta,u+z*delta,w+z*delta,v+z*delta,tint,STONE,lod)
			_solid(l,v,v-back,l-back,tint,STONE,lod)
			_solid(l-back,v-back,w-back,u-back,tint,STONE,lod)
			_solid(u-z*.061,high_l-z*.061,high_r-z*.061,w-z*.061,base,GILT,lod)
			_solid(u-back,high_l-back,high_r-back,w-back,base,GILT,lod)
			if r>1.381:
				_beam(u+z*.021,w+z*.021,.057,tone,CAST,STREET)
				_beam(l+z*.013,v+z*.013,.043,GOLD,SILL,STREET)
		for s:float in [-1.,1.]:
			_box(p+t*s*(r+thick*.5)-back*.461,Vector3(thick+.183,.177,depth+.122),tone,STONE,z,lod)

	func _sash(p:Vector3,z:Vector3,w:float,h:float,id:int=0)->void:
		var a:=p+UP*(h*.5)
		_box(a+z*.058,Vector3(w+.129,h+.111,.139),WOOD,TIMBER,z,BLOCK)
		_wall(a+z*.142,z,w,h,FIR,2 if id%3 else 0,Vector2(w,h),BLOCK)
		_box(p+z*.114,Vector3(w+.314,.147,.434),CREAM,STONE,z,BLOCK)
		_box(p+UP*h+z*.112,Vector3(w+.212,.11,.29),CREAM,STONE,z,BLOCK)
		for i:float in [-1.,1.]:
			_box(a+z*.118+_r(z)*i*(w*.5+.104),Vector3(.113,h+.051,.151),CREAM,STONE,z,STREET)
		_box(a+z*.166,Vector3(.05,h,.076),FIR,TIMBER,z,STREET)
		_box(a+z*.173+UP*h*.17,Vector3(w,.043,.077),FIR,TIMBER,z,STREET)

	func _store(p:Vector3,z:Vector3,w:float,id:int)->void:
		var t:=_r(z)
		var h:=3.183
		var tint:=FIR if id%2 else WOOD
		var rooms:=[2,0,3,1,6,2,0,3,2,3,6,2]
		var names:=["江湾书社","下浩食堂","麦香铺子","老街杂货","南滨饮铺","渡口书摊","石岸小馆","朝江茶点","码头旧书","岸上咖啡","花果茶室","渝州邮局"]
		_box(p+UP*1.753+z*.049,Vector3(w,.341+3.117,.226),tint,TIMBER,z,BLOCK)
		_window(p+UP*1.667+z*.18,z,w-.33,2.936,rooms[id],WHITE,BLOCK)
		_box(p+UP*3.191+z*.183,Vector3(w,.084,.128),BRASS,METAL,z,STREET)
		for side:float in [-1.,1.]:
			_box(p+t*side*.71+z*.209+UP*h*.5,Vector3(.063,h,.077),WOOD,TIMBER,z,STREET)
			_box(p+t*side*.084+z*.241+UP*1.233,Vector3(.052,.657,.142),BRASS,COPPER,z,STREET)
		_box(p+UP*.114+z*.166,Vector3(w,.223,.411),STONEWORK,STONE,z,STREET)
		_title(p+UP*3.751+z*.157,z,names[id],minf(3.719,w*.84),.72,.417,tint)

	func _quay()->void:
		var west:=STAIR-HALF
		var east:=STAIR+HALF
		_arcade(LEFT,west,0)
		_arcade(east,RIGHT,4)
		var p:=Vector3(STAIR,LEVEL,(LANDING+BACK)*.5)
		var size:=Vector3(HALF*2.,LEVEL-7.,BACK-LANDING)
		_box(p-UP*size.y*.5,size,ROUGH,IVORY,S,FAR)
		_block(p-UP*size.y*.5,size,S,false)
		_box(p-UP*.072,Vector3(size.x,.168,size.z),STONEWORK,SLATE,S,BLOCK)
		var flight:=16
		var rise:=(LEVEL-7.)/48.
		var tread:=.2825
		var rest:=1.434
		var foot:=Vector3(STAIR,7.,LANDING-48*tread-2.*rest)
		var at:=foot
		for k in 3:
			var end:=at+S*flight*tread+UP*rise*flight
			_stair(at,N,HALF*2.,flight,tread,rise,Color("b1a493"))
			if k>0:
				var h:=at.y-7.
				_box(at-UP*h*.5+S*flight*tread*.5,Vector3(HALF*2.,h,flight*tread),ROUGH,IVORY,S,BLOCK)
			for side:float in [-1.,1.]:
				var move:=E*side*(HALF-.183)
				_parapet(at+move,end+move)
				_beam(at+move+UP*.113,end+move+UP*.113,.214,CREAM,STONE,BLOCK)
				var a:=at+move+E*side*.107
				var b:=end+move+E*side*.107
				var bot:=Vector3(a.x,6.97,a.z)
				var low:=Vector3(b.x,6.97,b.z)
				_solid(bot,a,b,low,STONEWORK,IVORY,BLOCK)
			if k<2:
				var h:=end.y-7.
				var flat:=end+S*rest*.5-UP*h*.5
				var fsize:=Vector3(HALF*2.,h,rest)
				_box(flat,fsize,STONEWORK,STONE,S,BLOCK)
				_block(flat,fsize,S,false)
				for side:float in [-1.,1.]:
					var edge:=end+E*side*(HALF-.183)
					_parapet(edge,edge+S*rest)
					_lamp_post(edge+S*rest*.533)
				at=end+S*rest
			else:at=end
		for side:float in [-1.,1.]:
			var anchor:=foot+E*side*(HALF+.718)
			_drum(anchor,.676,.537,.893,8,CREAM,STONE,PI*.125,STREET)
			_drum(anchor+UP*.863,.642,.642,.164,8,BRASS,METAL,PI*.125,STREET)
			_bollard(anchor,.603,1.037)
			_bush(anchor+UP*.887,1.087,1.069)
			var u:=Vector3(STAIR+side*(HALF+.061),LEVEL,FRONT+.102)
			_parapet(u,u+S*(LANDING-FRONT-.112))
			_lamp_post(u+E*side*.54+S*2.77)
		_fill(foot+UP*3.881+S*4.211,GLOW,9.674,1.802)
		_fill(at+UP*3.483+S*1.018,GLOW,9.214,1.779)

	func _arcade(x0:float,x1:float,start_id:int)->void:
		var width:=x1-x0
		var h:=LEVEL-7.
		var front:=Vector3((x0+x1)*.5,7.,FRONT)
		var span:=BACK-FRONT
		var n:=8
		var step:=width/n
		var piers:=1.114
		var r:=(step-piers)*.5
		var wall:=front+S*3.677
		var size:=Vector3(width,h-.531,span-3.677)
		var mid:=wall+S*size.z*.5+UP*size.y*.5
		_box(mid,size,STONEWORK,IVORY,S,FAR)
		_block(mid+N*.122,Vector3(size.x,size.y,size.z+.244),S)
		var top:=front+S*span*.5+UP*h
		_box(top-UP*.334,Vector3(width,.668,span),OCHRE,STONE,S,FAR)
		_block(top-UP*.34,Vector3(width,.68,span),S,false)
		_box(top-UP*.051,Vector3(width,.127,span),Color("a19e90"),SLATE,S,BLOCK)
		_box(front+UP*(h-.719)+N*.117,Vector3(width,.471,.721),CREAM,STONE,S,FAR)
		_box(front+UP*(h-.849)+N*.497,Vector3(width,.072,.076),GOLD,TRIM,S,FAR)
		_box(front+UP*(h-.229)+N*.123,Vector3(width,.217,.674),STONEWORK,STONE,S,FAR)
		_parapet(front+UP*h+W*(width*.5-.083)+S*.102,front+UP*h+E*(width*.5-.083)+S*.102,true,true)
		var end:=front+UP*h+E*signf((x0+x1)*.5-STAIR)*(width*.5-.079)+S*.103
		_parapet(end,end+S*(span-.144))
		for i in n+1:
			var at:=Vector3(x0+i*step,7.,FRONT)
			var shaft:=at+S*.421
			_box(shaft+UP*2.227,Vector3(piers,4.457,1.074),CLAY,GILT,S,FAR)
			_box(shaft+UP*5.969,Vector3(.491,3.163,1.074),CLAY,GILT,S,BLOCK)
			_block(shaft+UP*2.216,Vector3(piers,4.431,1.149))
			_box(shaft+UP*.379,Vector3(piers+.23,.764,1.436),CREAM,STONE,S,BLOCK)
			_box(shaft+UP*4.319,Vector3(piers+.179,.241,1.299),CREAM,STONE,S,BLOCK)
			_box(shaft+UP*2.35+N*.556,Vector3(.113,2.941,.114),CREAM,STONE,N,STREET)
			if i>0 and i<n:
				_lantern(shaft+N*.616+UP*3.174,N)
				if i%2==0:_view(shaft+S*.631+UP*1.935,S,.796,(i+start_id)%8)
			if i==n:break
			var bay:=at+E*step*.5
			_arch(bay+UP*4.366+N*.116,N,r,.361,1.047,CREAM,CLAY)
			_store(bay+S*3.655,N,step-.348,(start_id+i)%12)
			_box(bay+UP*6.939+S*2.481,Vector3(.974,.116,.286),GLOW,LENS,S,STREET)
			_box(bay+UP*7.291+S*2.481,Vector3(.073,.683,.098),BRASS,METAL,S,STREET)
			if i%2:
				_bush(bay+S*.123+UP*h,1.413,.706)
				_vine(bay+N*.533+UP*(h-.078),rng.randf_range(.72,1.831))
			if i%4==1:_fill(bay+S*2.003+UP*3.127,GLOW,7.914,1.441)

	func _roof(base:Vector3,z:Vector3,w:float,d:float,h:float,hip:bool=true)->void:
		var t:=_r(z)
		var ink:=_ink(ROOFTILE,LEAF)
		var skin:=_sheet(SURFACE,FAR)
		var peak:=base+UP*h
		var half:=w*.5
		var ridge:=half-minf(w*.18,d*.244) if hip else half
		var len0:=sqrt(h*h+d*d*.25)
		for side:float in [-1.,1.]:
			var face:=z*side
			var outer:=base+face*d*.5
			var a:=outer-t*half
			var b:=peak-t*ridge
			var c:=peak+t*ridge
			var f:=outer+t*half
			skin.quad(a,b,c,f,ink,Vector2.ZERO,Vector2(w,len0),Vector2.ZERO)
			_beam(a-UP*.155,f-UP*.155,.314,WOOD,TIMBER,FAR)
			_beam(a+face*.169-UP*.149,f+face*.169-UP*.149,.069,GLOW,SILL,BLOCK)
			for i in range(ceili(w/.689)):
				var q0:=a.lerp(f,(i+.5)/ceili(w/.689))
				_beam(q0+face*.132-UP*.272,q0-face*.766-UP*.209,.116,MALT,TIMBER,STREET)
			var end:=t*side
			var tip:=peak+end*ridge
			var near:=base+end*half+z*d*.5
			var far:=base+end*half-z*d*.5
			if hip:
				skin.tri(near,tip,far,ink)
			else:
				skin.tri(near,tip,far,_ink(CLAY,GILT))
			_beam(near,tip,.211,ROOFTILE,METAL,FAR)
			_beam(far,tip,.211,ROOFTILE,METAL,FAR)
			_beam(near+UP*.077,tip+UP*.077,.054,GLOW,SILL,BLOCK)
			_beam(far+UP*.077,tip+UP*.077,.054,GLOW,SILL,BLOCK)
		_beam(peak-t*(ridge+.238)+UP*.065,peak+t*(ridge+.238)+UP*.065,.276,ROOFTILE,METAL,FAR)
		_box(base-UP*.187,Vector3(w-.087,.229,d-.025),WOOD,TIMBER,z,FAR)

	func _villa()->void:
		var p:=Vector3(426.58,LEVEL,1091.333)
		var width:=27.644
		var depth:=10.714
		var n:=7
		var span:=width/n
		var h:=10.729
		var size:=Vector3(width,h,depth)
		_box(p+S*depth*.5+UP*h*.5,size,PORT,GILT,S,FAR)
		_block(p+S*depth*.5+UP*h*.5,size)
		for off:float in [.219,5.187,10.441]:
			_box(p+UP*off+S*depth*.5,Vector3(width+.371,.33,depth+.168),CREAM,STONE,S,FAR)
		_box(p+UP*5.176+N*1.206,Vector3(width+.066,.441,2.639),WOOD,TIMBER,S,BLOCK)
		_box(p+UP*5.023+N*2.55,Vector3(width,.082,.098),GLOW,TRIM,S,BLOCK)
		var left:=p+W*width*.5
		var right:=p+E*width*.5
		_parapet(left+N*2.423+UP*5.392,right+N*2.423+UP*5.392,false,true)
		for i in n+1:
			var a:=left+E*i*span+N*2.331
			_box(a+UP*2.532,Vector3(.593,5.068,.622),PORT,GILT,S,FAR)
			_block(a+UP*2.487,Vector3(.607,5.061,.667))
			_box(a+UP*.304,Vector3(.783,.631,.784),CREAM,STONE,S,BLOCK)
			_box(a+UP*7.893,Vector3(.242,5.004,.267),WOOD,TIMBER,S,BLOCK)
			for side:float in [-1.,1.]:
				_beam(a+UP*9.243,a+UP*10.316+E*side*.948,.116,MALT,TIMBER,BLOCK)
				_beam(a+UP*9.832,a+UP*10.411+E*side*.383,.158,MALT,TIMBER,BLOCK)
			if i>0 and i<n:
				_lantern(a+UP*3.172+N*.291,N)
			if i==n:break
			var arch:=a+E*span*.5
			_arch(arch+N*.331+UP*3.009,N,(span-.593)*.5,.251,.61,CREAM,PORT)
			var pane:=arch+S*2.331
			_sash(pane+UP*5.916,N,2.387,3.3,i)
			if i==3:
				_box(pane+N*.229+UP*1.946,Vector3(2.756,3.881,.369),WOOD,TIMBER,S,BLOCK)
				for side:float in [-1.,1.]:
					_box(pane+E*side*.599+N*.443+UP*1.86,Vector3(1.176,3.524,.111),FIR,TIMBER,S,STREET)
					_rod(pane+E*side*.137+N*.584+UP*1.205,pane+E*side*.137+N*.584+UP*1.867,.041,BRASS,COPPER,STREET)
			else:
				_window(pane+N*.142+UP*1.963,N,2.726,2.977,2 if i%2 else 3,WHITE,BLOCK)
				_box(pane+N*.148+UP*.388,Vector3(2.93,.164,.317),CREAM,STONE,S,STREET)
			if i in [0,2,4,6]:
				_box(arch+UP*5.449+S*.386,Vector3(2.374,.316,.682),FIR,TIMBER,S,STREET)
				_bush(arch+UP*5.558+S*.324,1.696,.836)
		for side:float in [-1.,1.]:
			var dir:=E*side
			for i in 3:
				for k in 2:
					_sash(p+dir*(width*.5)+S*(1.837+3.47*i)+UP*(1.071+5.074*k),dir,1.882,2.954,i+k)
			var at:=p+dir*(width*.5)
			for y:float in [1.245,2.246,3.247,6.436,7.437,8.438,9.439]:
				_box(at+UP*y,Vector3(.347,.544,.676),CREAM,STONE,S,STREET)
		_title(p+UP*8.068+N*2.51,N,"临 江 洋 行",7.414,1.457,1.043,FIR)
		_title(p+UP*4.886+N*2.773,N,"开 埠 印 记",4.831,.845,.547)
		_roof(p+S*(depth*.5-1.191)+UP*h,N,width+1.632,depth+4.195,3.328)
		_fill(p+N*3.38+UP*3.51,GLOW,10.884,1.693)

	func _wharf(p:Vector3,width:float,d:float,east:bool)->void:
		var span:=width*.5
		var h:=8.553 if east else 8.081
		var center:=p+S*d*.5+UP*h*.5
		var size:=Vector3(width,h,d)
		_box(center,size,CLAY,GILT,S,FAR)
		_block(center+N*.089,size+Vector3(.0,.0,.178))
		for y:float in [.367,4.383,h-.195]:
			_box(p+S*d*.5+UP*y,Vector3(width+.347,.268,d+.332),CREAM,STONE,S,FAR)
		for i in 2:
			var front:=p+E*(i-.5)*span
			var crown:=front+S*d*.5+UP*h
			_roof(crown,E,d+1.244,span+.061,3.367,false)
			var at:=front+N*.655+UP*(h+1.569)
			_rod(at,at+N*.112,.783,CREAM,STONE,BLOCK)
			_rod(at+N*.111,at+N*.167,.631,FIR,TIMBER,BLOCK)
			_rod(at+N*.162,at+N*.174,.531,GLOW,LENS,BLOCK)
			for k in 4:
				var side:=E*cos(k*PI/4.)+UP*sin(k*PI/4.)
				_beam(at+N*.192+side*.543,at+N*.192-side*.543,.071,FIR,TIMBER,STREET)
			var caption:String=(["东 水 门 旧 仓","山 城 仓 号"] if east else ["米 市 旧 仓","南 滨 茶 栈"])[i]
			_title(front+N*.888+UP*4.448,N,caption,5.784,1.012,.655,FIR if i==0 else WOOD)
			for k in 3:
				var corner:=front+E*(k-1)*span/3.
				var w:=span/3.-.392
				if east or k==1:
					_window(corner+N*.188+UP*1.943,N,w-.154,3.123,3 if i==0 else 0,WHITE,BLOCK)
					_box(corner+N*.208+UP*.334,Vector3(w+.046,.238,.406),STONEWORK,STONE,S,BLOCK)
				else:
					_view(corner+N*.171+UP*1.991,N,1.412,i*4+k)
				_sash(corner+UP*5.291,N,w-.46,2.286,i*4+k)
				var pillar:=corner+E*(span/6.)+N*.123
				_box(pillar+UP*h*.5,Vector3(.33,h,.414),OCHRE,IVORY,S,BLOCK)
				_lantern(pillar+N*.193+UP*3.252,N)
			for k in range(-3,4):
				var top:=front+E*k*span*.127+UP*3.953
				_beam(top+N*.072,top+N*1.531-UP*.317,.123,WOOD,TIMBER,BLOCK)
				_beam(top-UP*.847,top+N*1.167-UP*.306,.091,FIR,METAL,STREET)
			var left:=front+UP*4.026-E*(span*.496)
			var right:=front+UP*4.026+E*(span*.496)
			var out:=N*1.503-UP*.249
			_solid(left,left+out,right+out,right,FIR,METAL,BLOCK)
			_beam(left+out,right+out,.127,WOOD,TIMBER,BLOCK)
			_beam(left+out-UP*.076,right+out-UP*.076,.053,GLOW,TRIM,BLOCK)
			_fill(front+N*2.584+UP*3.162,GLOW,7.881,1.053)
		for s:float in [-1.,1.]:
			var dir:=E*s
			var m:=maxi(3,roundi(d/3.453))
			for j in m:
				var wall:=p+dir*width*.5+S*(j+.5)*d/m
				_sash(wall+UP*1.244,dir,1.86,2.242,j)
				_sash(wall+UP*5.418,dir,1.86,2.166,j+1)
		for j in 3:
			var corner:=p+E*(j-1)*span+N*.183
			_box(corner+UP*h*.5,Vector3(.634,h,.461),PORT,GILT,S,BLOCK)
			_box(corner+UP*.806,Vector3(.846,1.623,.691),CREAM,STONE,S,BLOCK)
			_box(corner+UP*(h-.124),Vector3(.887,.389,.738),CREAM,STONE,S,BLOCK)

	func _open_garden()->void:
		_villa()
		_wharf(Vector3(493.027,LEVEL,1090.266),29.776,11.729,false)
		var center:=Vector3(STAIR,LEVEL,1099.337)
		_box(center+UP*.354,Vector3(12.742,.706,2.349),STONEWORK,STONE,S,BLOCK)
		_block(center+UP*.462,Vector3(12.742,.924,2.349))
		_box(center+UP*.716,Vector3(12.929,.133,2.461),CREAM,STONE,S,BLOCK)
		for i in 9:
			_bush(center+UP*.803+E*(i-4)*1.384+S*.121,2.144,rng.randf_range(1.034,1.599))
		var panel:=center+N*1.284+UP*1.217
		_box(panel,Vector3(9.971,2.336,.52),Color("674939"),IVORY,S,BLOCK)
		_letter(panel+N*.274+UP*.177,N,"南 滨 路",1.163,WHITE,453.)
		_letter(panel+N*.281-UP*.699,N,"N A N B I N    ·    C H O N G Q I N G",.246,GOLD,199.,false)
		_block(panel,Vector3(10.,2.362,.544))
		_box(panel+N*.319+UP*1.116,Vector3(9.863,.039,.059),GOLD,SILL,S,STREET)
		_box(panel+N*.319-UP*1.087,Vector3(9.863,.039,.059),GOLD,TRIM,S,STREET)
		for x:float in [405.24,445.023,474.282,513.51]:
			var at:=Vector3(x,LEVEL,1094.414)
			_tree_bed(at,8.202+rng.randf_range(1.,3.115),5 if x<450. else 1)
			_bench(at+N*2.691,N)
			_lamp_post(at+E*2.043+N*2.826)
			_tree_bed(at+S*5.193,6.82,1)
		for x:float in [411.374,434.897,481.851,501.542]:
			var at:=Vector3(x,LEVEL,1084.263)
			_bench(at,N)
			_lamp_post(at+E*1.793)
			_planter(at+W*2.834,N,2.212)
		_court(Vector3(449.747,LEVEL,1092.872),N)
		_court(Vector3(469.377,LEVEL,1093.13),N)
		_wave(Vector3(434.71,7.,1074.561),13.706)
		_square(Vector3((LEFT+RIGHT)*.5,7.026,1073.817),RIGHT-LEFT,17.092,4)
		for x:float in [405.221,419.434,446.076,473.617,490.831,510.147]:
			var at:=Vector3(x,7.,1074.038)
			_tree_bed(at,8.43+rng.randf_range(.0,2.931),5)
			_bench(at+E*2.481,N)
			_lamp_post(at+W*2.186)
			_planter(at+W*3.213+S*2.344,N,2.942)
		_court(Vector3(484.268,7.,1075.709),N)
		_court(Vector3(504.131,7.,1075.88),N)

	func _tree_bed(p:Vector3,height:float,kind:int)->void:
		_drum(p,1.29,1.354,.444,14,STONEWORK,IVORY,.0,BLOCK)
		_drum(p+UP*.442,1.432,1.432,.141,14,CREAM,STONE,.0,BLOCK)
		_drum(p+UP*.58,1.188,1.188,.047,14,ROUGH,SOIL,.0,STREET)
		_bollard(p,1.377,.644)
		_bollard(p,.33,height*.467)
		_tree(p+UP*.483,height,kind)
		for j in 6:
			var dir:=_dir(TAU*j/6.)
			_bush(p+dir*.876+UP*.519,.829,rng.randf_range(.554,.891))

	func _planter(p:Vector3,z:Vector3,w:float)->void:
		_box(p+UP*.291,Vector3(w,.586,.95),PORT,GILT,z,STREET)
		_box(p+UP*.617,Vector3(w+.116,.073,1.044),CREAM,STONE,z,STREET)
		_block(p+UP*.344,Vector3(w,.684,.981),z)
		for j in 5:
			_bush(p+UP*.584+_r(z)*(j-2)*w*.17,.987,rng.randf_range(.633,.875))

	func _court(p:Vector3,z:Vector3)->void:
		var t:=_r(z)
		var palette:Color=Color("b35c3b") if p.x>475. else Color("2c6c62")
		var top:=p+UP*3.127
		_drum(p,.332,.334,.079,10,STONEWORK,STONE,.0,STREET)
		_rod(p,top,.051,MALT,TIMBER,STREET)
		for i in 12:
			var a:=_dir(i*TAU/12.)
			var b:=_dir((i+1)*TAU/12.)
			var c:=palette if i%3 else CREAM
			var p0:=top+a*2.106-UP*.696
			var p1:=top+b*2.106-UP*.696
			_sheet(SURFACE,BLOCK).tri(p0,p1,top,_ink(c,CAST))
			_solid(p0,p1,p1-UP*.129,p0-UP*.129,c,CAST,STREET)
			_beam(top-UP*.033,p0-UP*.022,.038,BRASS,METAL,STREET)
		_rod(top,top+UP*.153,.074,BRASS,METAL,STREET)
		_drum(p,.269,.153,.75,9,WOOD,TIMBER,.0,STREET)
		_drum(p+UP*.746,.841,.841,.093,12,MALT,TIMBER,.0,STREET)
		_bollard(p,.844,.914)
		for i in 4:
			var dir:=_dir(TAU*i*.25+PI*.25)
			var at:=p+dir*1.118
			_box(at+UP*.409,Vector3(.514,.092,.496),MALT,TIMBER,dir,STREET)
			_bollard(at,.296,.788)
			for side:float in [-1.,1.]:
				_box(at+UP*.183+_r(dir)*side*.191,Vector3(.061,.392,.376),FIR,METAL,dir,STREET)
				_beam(at+dir*.164+_r(dir)*side*.192+UP*.34,at+dir*.261+_r(dir)*side*.192+UP*.881,.055,FIR,METAL,STREET)
			_box(at+dir*.252+UP*.797,Vector3(.49,.189,.066),MALT,TIMBER,dir,STREET)
			var cup:=p+dir*.526+UP*.841
			_drum(cup,.122,.122,.025,8,WHITE,CAST,.0,CLOSE)
			_drum(cup+UP*.021,.047,.075,.097,8,WHITE,CAST,.0,CLOSE)
			_drum(cup+UP*.121,.066,.066,.009,8,WOOD,TIMBER,.0,CLOSE)
		var tray:=p+t*.203+UP*.916
		_ball(tray,Vector3(.302,.261,.277),Color("934835"),TIMBER,CLOSE)
		_beam(tray+t*.103,tray+t*.239+UP*.098,.054,WOOD,TIMBER,CLOSE)

	func _wave(p:Vector3,w:float)->void:
		_box(p+UP*.219,Vector3(w+1.348,.439,3.634),MOSS,STONE,S,BLOCK)
		_box(p+UP*.486,Vector3(w+1.415,.143,3.736),CREAM,STONE,S,BLOCK)
		_block(p+UP*.949,Vector3(w+1.357,1.898,3.657))
		for k in 12:
			var old:=p
			for i in 29:
				var t:=i/28.
				var shift:=sin(PI*t)
				var v:=(k-5.5)/11.
				var center:=.57+shift*(1.8+.72*cos(t*TAU*2.+v*.93)+sin(TAU*t)*.49+.86*v)
				var drift:=1.532*v+.461*sin(t*TAU*1.57+v*2.)
				var at:=p+E*(t-.5)*w+UP*center+S*drift
				if i>0:
					var tint:=Color("e8e6d6") if k%3 else Color("ede4c2")
					_beam(old,at,.103,tint,METAL,BLOCK,.139)
					if k%5==0:_beam(old+UP*.069,at+UP*.069,.031,GOLD,TRIM,STREET)
				old=at
		_letter(p+N*1.878+UP*.241,N,"江  潮",.319,WHITE,94.)

	func _walls(x0:float,x1:float,foot:float,front_z:float,tiers:int)->void:
		# Staggered bastions, with planting between successive retaining faces.
		# The upper face stays just in front of the continuous terrain wall.
		var rear:=1114.747
		var span:=x1-x0
		var depth:=(rear-front_z)/tiers
		var step:=(41.934-foot)/tiers
		var count:=maxi(1,roundi(span/16.219))
		var compact:=depth<4.
		var active:=x0>0. and x0<620.
		var left:=x0
		for i in count:
			var right:=x0+span*(i+1)/count+rng.randf_range(-1.891,1.891)
			if i==count-1:right=x1
			var w:=right-left
			var x:=(left+right)*.5
			var old_y:=foot
			var deep:=rng.randf_range(.009,.973) if compact else rng.randf_range(.0,2.835)
			for j in tiers:
				var y:=foot+step*(j+1)+rng.randf_range(-.677,.587)
				if j==tiers-1:y=41.839
				var dz:=deep+rng.randf_range(.0,.389)
				if j==tiers-1:dz*=.46
				if compact and j==0:dz*=.42
				var z:=front_z+j*depth+dz
				var anchor:=Vector3(x,old_y,z)
				var edge:=Vector3(x,y,z)
				var height:=y-old_y
				var size:=Vector3(w,height+.171,rear-z)
				var center:=Vector3(x,(y+old_y)*.5-.089,(rear+z)*.5)
				var tint:Color=[Color("877c69"),Color("776c60"),Color("978973"),Color("a0856e"),Color("827967")][(i*2+j*3)%5]
				_box(center,size,tint,GILT if (i+j)%3==2 else IVORY,S,FAR)
				if j==0:_block(anchor+S*size.z*.5+UP*(height*.5),size)
				_box(edge+N*.148-UP*.241,Vector3(w+.025,.499,.842),STONEWORK,STONE,S,FAR)
				_box(edge+S*depth*.45-UP*.083,Vector3(w-.035,.144,depth*.926),MOSS,SOIL,S,BLOCK)
				_box(edge+N*.583-UP*.471,Vector3(w-.179,.057,.058),GOLD,SILL,S,BLOCK)
				if j%2==0:_box(edge+N*.567-UP*.569,Vector3(w*.73,.063,.067),GLOW,TRIM,S,FAR)
				for k in 3:
					var root:=anchor+E*(k-1)*(w*.5-.219)
					_box(root+UP*(height*.48)+N*.144,Vector3(.436,height*.96,.588),STONEWORK,STONE,S,BLOCK)
					_box(root+UP*.541+N*.162,Vector3(.586,1.113,.682),ROUGH,STONE,S,BLOCK)
					if k==1 and (i+j)%2==0:_lantern(root+UP*3.83+N*.379,N)
				if (i+j)%3==0 or (compact and j==0):
					for side:float in [-1.,1.]:
						var q0:=anchor+E*w*.246*side+N*.177
						var radius:=minf(2.262,w*.17)
						_arch(q0+UP*2.774+N*.342,N,radius,.318,.389,STONEWORK,tint)
						for s:float in [-1.,1.]:
							_box(q0+E*s*(radius+.153)+N*.159+UP*1.363,Vector3(.318,2.743,.418),STONEWORK,STONE,S,BLOCK)
						_wall(q0+UP*1.546,N,radius*1.931,2.842,FIR,2,Vector2(radius*1.931,2.842),BLOCK)
						if j==0 and not compact:
							_view(q0+N*.157+UP*1.637,N,1.142,(i*2+int(1.+side))%8)
						for l in 5:
							var dir:=W*cos(l*PI*.25)+UP*sin(l*PI*.25)
							_beam(q0+UP*2.832,q0+UP*2.832+dir*radius,.059,BRASS,METAL,STREET)
				if j>0 and (i+j)%2==1:
					_parapet(edge+W*(w*.5-.329)+S*.087,edge+E*(w*.5-.329)+S*.087,false)
				var green:=maxi(3,roundi(w/2.579))
				for k in green:
					var offset:=(k+.5)/green-.5
					var p:=edge+E*offset*w
					var scale:=rng.randf_range(.842,1.423)
					_bush(p+S*.617+UP*.017,2.983*scale,1.732*scale)
					if not compact and j<tiers-1:
						_bush(p+S*(depth*.427)+UP*.111,4.184*scale,3.437*scale)
					if k%2==0 or (i+j)%2==1:
						_vine(p+N*.684+UP*.083,rng.randf_range(1.739,4.526))
				if (((i*3+j*2)%7==0 or (i+5*j)%11==2) and not compact) or (active and (i+j*2)%4==1):
					var planted:=edge+S*minf(depth*.623,1.846)+E*w*.24*cos(j*2.236+i*.981)
					_tree(planted-UP*.128,rng.randf_range(6.4,10.821),5 if i%2 else 1)
				if j==0 and not active:
					if i%2==0 and span>30.:
						var bed:=Vector3(x+minf(w*.281,4.151),7.,front_z-4.513)
						_tree_bed(bed,11.768+sin(x)*3.683,5 if i%4==0 else 1)
					_bench(anchor+N*1.272,N,2.778)
					_lamp_post(anchor+N*1.604+E*3.208)
					_planter(anchor+W*3.446+N*1.021,N,2.98)
				old_y=y
			left=right

	func _vine(p:Vector3,h:float)->void:
		var n:=maxi(2,ceili(h/.836))
		var q0:=p
		for i in n:
			var scale:=1.-float(i)*.566/n
			var q1:=p+E*sin(i*1.499+p.x)*.349-UP*h*(i+.611)/n
			_beam(q0,q1,.039,MOSS,TIMBER,STREET)
			_bush(q1,2.068*scale,1.437*scale,true)
			q0=q1

	func _bush(p:Vector3,w:float,h:float,ivy:bool=false)->void:
		var cell:=Vector3i(floori(p.x/129.),floori(p.z/167.),1 if ivy else 0)
		if not bushes.has(cell):bushes[cell]=Cluster.new()
		var bucket:Cluster=bushes[cell]
		var yaw:=rng.randf_range(.0,TAU)
		var rot:=Basis(UP,yaw)
		if ivy:rot=rot*Basis(E,PI)
		var c:=Color("94ab78").lerp(Color("d4d387"),rng.randf_range(.04,.76))
		if ivy:c=c.lerp(Color("577e4e"),.361)
		bucket.put(p,rot.scaled_local(Vector3(w,h,w)),c.srgb_to_linear())

	func _fronds(ivy:bool)->ArrayMesh:
		var m:=SurfaceTool.new()
		m.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count:=6 if ivy else 9
		for i in count:
			var axis:=_dir(i*2.399963)
			var f:=axis*.504+UP*rng.randf_range(.418,.839)
			if i%3==0:f=axis*.226+UP*.981
			var n0:=_r(axis).rotated(f.normalized(),rng.randf_range(-.723,.73))
			var u:=n0*.324
			var normal:=f.cross(n0).normalized()
			var corners:=[-u*.536,u*.536,f+u,f-u]
			var coords:=[Vector2.ZERO,Vector2(0,1),Vector2.ONE,Vector2(1,0)]
			for k in [0,1,2,0,2,3]:
				m.set_uv(coords[k])
				m.set_color(Color.WHITE)
				m.set_normal(normal)
				m.add_vertex(corners[k])
		return m.commit()

	func _leaves()->void:
		# Use the same original poplar and elm sprays as the mountain canopy.
		# Vertical vines stop at 375 m, broad terrace crowns at 630 m.
		var clumps:=[_fronds(false),_fronds(true)]
		var leaves:Array[ShaderMaterial]=[]
		for i in 2:
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/foliage_card.gdshader")
			if not _is_headless:
				mat.set_shader_parameter("branch_map",load("res://assets/crown/"+("elm" if i else "poplar")+".png"))
			mat.set_shader_parameter("detailed",true)
			mat.set_shader_parameter("evergreen",.92)
			mat.set_shader_parameter("tint",Color("659268") if i else Color("7a9b62"))
			mat.set_shader_parameter("grace",.698)
			mat.set_shader_parameter("wind_strength",.027)
			leaves.append(mat)
		for id:Vector3i in bushes:
			var cluster:Cluster=bushes[id]
			var mesh:=MultiMesh.new()
			mesh.transform_format=MultiMesh.TRANSFORM_3D
			mesh.use_colors=true
			mesh.mesh=clumps[id.z]
			mesh.instance_count=cluster.data.size()>>4
			mesh.buffer=cluster.data
			var area:=MultiMeshInstance3D.new()
			area.name="南滨路植被"+str(id.x)+"_"+str(id.z)
			area.multimesh=mesh
			area.material_override=leaves[id.z]
			area.visibility_range_end=375. if id.z else 630.
			area.visibility_range_end_margin=11.
			area.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			host.add_child(area)
		bushes.clear()


	# Wall-mounted masonry only. Nothing below the bridge or cable station
	# occupies the pavement, alters the retaining-wall collision or touches a
	# track. The lower bridge deck passes above y=32 m.
	func _lining(x0:float,x1:float,height:float,caption:String)->void:
		var w:=x1-x0
		var mid:=Vector3((x0+x1)*.5,7.,1114.518)
		var bays:=maxi(1,roundi(w/7.742))
		var pitch:=w/bays
		var main:=not caption.is_empty()
		var radius:=pitch*.373
		var base:=Color("b99a7c") if height>29. else Color("ad8463")
		_box(mid+UP*height*.5,Vector3(w,height,.071),base,GILT,S,FAR)
		for level:float in [1.031,6.963,11.946,17.831,height-.68]:
			var protrude:=.164 if level>2.4 else .059
			_box(mid+UP*level+N*protrude*.538,Vector3(w-.038,.334,protrude),CREAM,STONE,N,FAR)
			if level>2.4:
				_box(mid+UP*(level-.163)+N*(protrude+.041),Vector3(w-.178,.08,.081),GOLD,TRIM,N,FAR)
		for i in bays:
			var root:=mid+E*(i+.5-bays*.5)*pitch
			var arch:=root+UP*6.931+N*.424
			_arch(arch,N,radius,.519,.371,CREAM,CLAY)
			for s:float in [-1.,1.]:
				var pillar:=root+E*(radius+.246)*s
				_box(pillar+N*.068+UP*3.527,Vector3(.572,6.99,.071),CREAM,STONE,N,FAR)
				_box(pillar+N*.154+UP*4.866,Vector3(.327,4.113,.241),OCHRE,IVORY,N,BLOCK)
				_box(pillar+N*.134+UP*(height*.5+3.677),Vector3(.634,height-7.372,.235),CREAM,STONE,N,FAR)
				_box(pillar+N*.237+UP*12.153,Vector3(.839,.639,.299),CREAM,STONE,N,BLOCK)
				_box(pillar+N*.134+UP*.517,Vector3(.989,1.069,.074),STONEWORK,STONE,N,BLOCK)
				if s<0.:_lantern(pillar+N*.236+UP*4.627,N)
			var frame:=root+UP*4.16+N*.065
			var half:=radius-.061
			_wall(frame,N,half*2.,5.491,FIR,i%3,Vector2(half*2.,5.491),BLOCK)
			_view(frame-UP*.633+N*.056,N,1.743,(i+1)%8)
			for j in 11:
				var ang:=j*PI/10.
				var d:=W*cos(ang)+UP*sin(ang)
				if j<10:
					var next:=W*cos(ang+PI/10.)+UP*sin(ang+PI/10.)
					_sheet(SURFACE,BLOCK).tri(arch+S*.294,arch+d*half+S*.294,arch+next*half+S*.294,_ink(FIR,TIMBER))
				_beam(arch+S*.211,arch+S*.211+d*half,.085,BRASS,COPPER,BLOCK)
			_box(root+UP*13.394+N*.126,Vector3(pitch*.796,.343,.302),WOOD,TIMBER,N,BLOCK)
			if not main or absf(root.x-mid.x)>w*.303:
				var win:=root+UP*15.092+N*.173
				_wall(win,N,pitch*.694,2.868,WOOD,1,Vector2(pitch*.694,2.868),BLOCK)
			var h:=height-20.396
			if h>1.387:
				var face:=root+UP*(18.91+h*.5)+N*.108
				_box(face,Vector3(pitch*.793,h,.133),Color("906d54"),IVORY,N,BLOCK)
				for s:float in [-1.,1.]:
					var at:=face+E*pitch*.161*s+N*.083
					var size:=Vector2(pitch*.277,minf(h*.84,4.839))
					_wall(at,N,size.x,size.y,FIR,2,size,BLOCK)
					if h>7.44:
						_wall(at+UP*(h*.318),N,size.x,h*.209,FIR,1,Vector2(size.x,h*.209),BLOCK)
						_wall(at-UP*(h*.318),N,size.x,h*.209,FIR,1,Vector2(size.x,h*.209),BLOCK)
			for level:float in [11.89,17.863,height-.61]:
				for j in 3:
					var tip:=root+E*(j-1)*pitch*.273+UP*level+N*.403
					_bush(tip,2.397,1.016)
					if (i+j)%2==0:_vine(tip,rng.randf_range(1.478,4.253))
		if main:
			var sign_at:=mid+UP*15.342+N*.502
			var width:=minf(21.,w*.591)
			_box(sign_at,Vector3(width+.319,3.475,.297),BRASS,METAL,N,FAR)
			_box(sign_at+N*.141,Vector3(width,3.177,.232),FIR,TIMBER,N,FAR)
			_letter(sign_at+N*.276,N,caption,2.213,WHITE,655.)
			_box(sign_at+N*.317-UP*1.526,Vector3(width-.2,.081,.078),GLOW,TRIM,N,FAR)
			_fill(mid+N*2.054+UP*4.146,GOLD,8.619,1.088)
