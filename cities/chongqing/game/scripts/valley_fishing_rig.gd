extends Node3D
signal water_contact(landing:bool)
const Fish=preload("res://scripts/valley_fishing_model.gd")
const SEGMENTS:=18
const SECTION:=2.52/SEGMENTS
const PALETTE:=["aeb099","949765","e49750","8ab2b8","aeb39c","736857","afc2c9","bc8e52","92804a"]
var level:=0.
var lateral:=0.
var species:=0
var float_pos:=Vector3.ZERO
var hand=preload("res://scripts/oarsman.gd").new()
var rack_nodes:Array=[]
var rods:Array[MeshInstance3D]=[]
var reel:MeshInstance3D
var spool_angle:=0.
var spray=preload("res://scripts/valley_fishing_spray.gd").new()
var handle:MeshInstance3D
var bob:MeshInstance3D
var wire:=ImmediateMesh.new()
var wire_node:=MeshInstance3D.new()
var _guides:=PackedVector3Array()
var _bend:=.128
var _speed:=0.
var _air:=false
var _bank:Dictionary={}
var lib:Dictionary
var catch_node:MeshInstance3D
var net:MeshInstance3D
var net_axis:=Vector3.ZERO
var net_grip:=Vector3.ZERO
var wave:=0.

func prepare(h)->void:
	var worn:=StandardMaterial3D.new()
	worn.albedo_color=Color("86552d")
	worn.albedo_texture=preload("res://assets/surface/life_japanese_cedar_planks_Diffuse.jpg")
	lib={"worn":worn}
	var colors={"brass":"ba8c4f","ebony":"191c1e","graphite":"273a3a","signal":"ff4719","ivory":"ffedce","mono":"d8dbcb"}
	for key in colors:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(colors[key])
		m.metallic=.63 if key in ["brass","graphite"] else .02
		m.roughness=.35
		if key in ["signal","ivory"]:
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=.61
		if key=="mono":
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a=.58
		lib[key]=m
	hand.init(self,0)
	_make_net()
	var g:=Geo.new(lib)
	g.cyl_between("worn",Vector3(-.19,0,0),Vector3(.205,0,0),.017,28)
	for x in [-.19,-.178,-.086,.077,.104,.18,.195]:
		g.torus("brass",.017,.0025,Vector3(x,0,0),Basis(Vector3.BACK,PI*.5))
	g.cyl_between("graphite",Vector3(.111,0,0),Vector3(.063,-.086,0),.008)
	g.cyl_between("ebony",Vector3(.05,-.079,0),Vector3(.14,-.079,0),.037,24)
	for x in [.066,.098,.138]:g.torus("brass",.037,.003,Vector3(x,-.079,0),Basis(Vector3.BACK,PI*.5))
	handle=g.commit(self,"Cork",false)
	g=Geo.new(lib)
	g.cyl_between("brass",Vector3.ZERO,Vector3(.002,0,-.058),.006)
	g.cyl_between("brass",Vector3(.002,0,-.058),Vector3(.049,.022,-.077),.005)
	g.blob("ebony",Vector3(.049,.022,-.079),Vector3(.013,.011,.028))
	reel=g.commit(self,"Crank",false)
	spray.prepare(self)
	for j in SEGMENTS:
		g=Geo.new(lib)
		var r:=lerpf(.01055,.00206,j/(SEGMENTS-1.))
		g.cyl_between("graphite",Vector3.ZERO,Vector3.FORWARD*(SECTION+.0006),r,12)
		var eye:=Vector3.ZERO
		if j in [2,5,8,10,12,14,16,17]:
			eye=Vector3(0,-2.12*r-.0046,-SECTION+.005)
			g.cyl_between("brass",Vector3(0,0,-SECTION+.012),Vector3.FORWARD*SECTION,r+.00093,12)
			g.cyl_between("brass",eye+Vector3.UP*(r+.003),Vector3(0,0,-SECTION+.01),.00145,6)
			g.torus("brass",r+.004,.00121,eye,Basis(Vector3.RIGHT,PI*.5),16,5)
		_guides.append(eye)
		rods.append(g.commit(self,"Carbon",false))
	g=Geo.new(lib)
	g.blob("signal",Vector3(0,.051,0),Vector3(.047,.084,.047),22,12)
	for j in 6:g.cyl(["ebony","ivory","signal","ivory","ebony","signal"][j],.012,.012,.041,Vector3(0,.118+j*.041,0))
	g.blob("signal",Vector3(0,.364,0),Vector3(.022,.028,.022))
	bob=g.commit(self,"Float",false)
	wire_node.mesh=wire
	wire_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire_node)

func rack(parent:Node3D,h,pt:Vector3,i:int)->void:
	var board:=Node3D.new()
	parent.add_child(board)
	board.global_position=pt
	board.rotation.y=[0.,PI,0.][i]
	var g:=Geo.new(lib)
	g.box("worn",Vector3(.079,1.09,.072),Vector3(0,-.32,0))
	g.box("worn",Vector3(.58,.237,.055),Vector3(0,0,.047))
	for s in [-1.,1.]:
		g.blob("brass",Vector3(s*.244,0,.075),Vector3(.012,.012,.007))
		g.cyl_between("graphite",Vector3(.39*s,-.78,.12),Vector3(.49*s,.51,.12),.012)
		for j in 5:
			var p:=Vector3((.455+j*.007)*s,.076+.089*j,.12)
			g.cyl_between("brass",p,p+Vector3.UP*.017,.014)
	g.commit(board,"RodStand").visibility_range_end=65.
	var label:=preload("res://scripts/craft.gd").new(board,true).signboard("垂  钓",Vector3(0.,0.,.082),0.,.122,Color("ffebad"),true,38.)
	label.outline_size=0
	rack_nodes.append(board)

func burst(strength:=1.)->void:
	if not _air:spray.burst(float_pos,strength)

func reset_fish()->void:
	_air=false
	if catch_node:
		catch_node.queue_free()
		catch_node=null

func reset()->void:
	for n in rack_nodes:n.show()
	spray.reset()
	reset_fish()
	_bend=.128
	_speed=0.
	wave=0.

func catch_fish(cm:float,depth:float)->void:
	# Reuse the fighting fish as it enters the landing net.
	if not catch_node:
		if not _bank.has(species):
			_bank[species]=Fish.new().build(species,depth)
		var skin:=ShaderMaterial.new()
		skin.shader=preload("res://scripts/valley_fishing_skin.gdshader")
		skin.set_shader_parameter("pigment",Color(PALETTE[species]))
		skin.set_shader_parameter("markings",fmod(cm*.6731,TAU))
		skin.set_shader_parameter("depth",depth)
		skin.set_shader_parameter("family",species)
		lib.skin=skin
		catch_node=MeshInstance3D.new()
		catch_node.name="Catch"
		catch_node.mesh=_bank[species]
		catch_node.material_override=skin
		catch_node.extra_cull_margin=.21
		catch_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(catch_node)
	catch_node.scale=Vector3.ONE*minf(.728,.494+cm*.00458)
	catch_node.visible=true

func _swim(dt:float,a:float,effort:float)->void:
	wave+=dt*(6.32+19.73*effort)
	lib.skin.set_shader_parameter("wiggle",wave)
	lib.skin.set_shader_parameter("beat",a)
	lib.skin.set_shader_parameter("effort",effort)

func _fight(f,tip:Vector3,dt:float)->Vector3:
	if not catch_node:catch_fish(f.length_cm,f.fish[3])
	var t:float=f.timer
	var angle:=2.42*t+.85
	var vx:=cos(angle)*2.42-.43*sin(t*5.9)
	float_pos.x+=sin(angle)*minf(1.09,f.distance_left*.277)*smoothstep(0.,.278,t)+.09*cos(t*5.9)
	var phase:=fmod(maxf(0.,t-.308),1.846+.067*float(species%3))
	var duration:=.712 if t<1.1 else .581
	var jump:bool=t>=.308 and phase<duration and f.distance_left>1.91
	var arc:=phase/duration
	var high:=4.905*phase*(duration-phase) if jump else -.123+.058*sin(t*15.2)
	var drift:=Vector3(vx,0.,1.14 if f.held else -.34)
	if jump!=_air:
		_air=jump
		water_contact.emit(not jump)
		spray.burst(float_pos,1.61 if jump else 1.88,drift)
	var effort:=.819+.27*sin(t*9.1)+(.36 if jump else .0)
	_swim(dt,f.clock,effort)
	var size:float=clampf(.258+f.length_cm*.0086,.359,.656)
	var heading:=atan2(.41,-vx)
	var bank:=.49*sin(wave*.7)+.264*cos(t*7.)
	var pitch:=.146*sin(wave*.49)
	if jump:pitch+=(arc-.5)*1.84
	var basis0:=Basis(Vector3.UP,heading)*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,bank)
	catch_node.transform=Transform3D(basis0.scaled(Vector3.ONE*size),float_pos+Vector3.UP*high)
	# The leader runs to the fish's jaw. The float rolls onto its side
	# along the line when the fish clears the water.
	var mouth:=catch_node.transform*Vector3(-.497,-.009,0.)
	var line:=mouth.direction_to(tip)
	bob.position=mouth+line*.476
	bob.quaternion=Quaternion(Vector3.UP,line)
	bob.scale=Vector3.ONE*.718
	return mouth

func _float(f,tip:Vector3,cast:float,dt:float)->Vector3:
	var s:int=f.state
	var t:float=f.timer
	var a:float=f.clock
	var end:=tip-Vector3.UP*(.649+.04*sin(a*3.))+Vector3.RIGHT*.092*sin(3.*a)
	var swivel:=.052*sin(5.*a)
	if s==1:
		end=end.lerp(Vector3(lateral,level,-f.cast_range),t/.855)+Vector3.UP*.73*cast
		swivel+=cast*.746
	elif s>=2 and s<=4:
		float_pos=Vector3(lateral,level,-f.distance_left)
		if s==4:return _fight(f,tip,dt)
		var lift:=.015*sin(5.*a)+.008*sin(8.8*a)
		if s==2:
			var left:float=f.delay-t
			var nibble:=smoothstep(.0,.42,.84-left)*pow(maxf(.0,cos(18.5*left)),3.)
			lift-=.106*nibble
			swivel+=.327*nibble
		else:
			var dart:=smoothstep(.0,.128,t)
			float_pos.x+=.211*dart+.079*sin(t*17.4)
			lift-=dart*(.371+.042*sin(t*18.2))-.115*exp(-5.*t)*sin(34.*t)
			swivel+=dart*(.514+.278*sin(22.1*t))
		end=float_pos+Vector3.UP*lift
	bob.position=end
	bob.rotation=Vector3(0.,0.,swivel)
	bob.scale=Vector3.ONE
	return bob.transform*Vector3(0.,.126,0.)

func _line(p:Vector3,r:float)->void:
	var width:=Vector3.RIGHT*r
	wire.surface_add_vertex(p-width)
	wire.surface_add_vertex(p+width)

func animate(f,dt:float)->void:
	rack_nodes[f.site].hide()
	spray.step(dt,level)
	var t:float=f.timer
	var s:int=f.state
	var a:float=f.clock
	var seen:=s!=5 and s!=7
	handle.visible=seen
	reel.visible=seen
	for rod in rods:rod.visible=seen
	bob.visible=seen
	wire.clear_surfaces()
	if not seen:
		_release(s,t,a,dt)
		return
	net.hide()
	var cast:=sin(PI*t/.855) if s==1 else .0
	var load:float=f.tension if s==4 else .0
	var surge:=smoothstep(.21,.88,sin(3.77*t+.4*sin(t*1.23))) if s==4 else 0.
	var kick:=sin(15.52*t)*exp(-5.8*t) if s==4 else .0
	var bite:=.144+.109*sin(t*18.7) if s==3 else .0
	var draw:=.128+.935*load+.138*surge+.113*load*sin(t*29.4)+bite+.341*kick
	# Damped second-order rod response. Substeps keep the tip stable on
	# slow frames, and release the stored bend after a line break.
	var steps:=maxi(1,ceili(dt*120.))
	var h:=dt/steps
	for j in steps:
		_speed+=h*(356.*(draw-_bend)-18.7*_speed)
		_bend+=_speed*h
	var power:=.107+cast*.37+.419*load+.018*sin(a*2.)+.14*kick+.039*surge-.148*bite
	var yaw:=PI*.5+.127+.086*sin(a*3.)*load+.046*load*sin(t*11.2)
	var grip:=Vector3(.191,.992+.023*cast+.004*cos(2.24*a)+.043*kick,.065)
	handle.transform=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,power),grip)
	if s==4:
		spool_angle+=dt*((12.62-4.13*load) if f.held else -1.15-1.82*surge)
	reel.transform=handle.transform*Transform3D(Basis(Vector3.BACK,spool_angle),Vector3(.09,-.079,0.))
	hand.pose(handle.basis,grip,a,.02)
	var base:=grip+handle.basis.x*.19
	wire.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,lib.mono)
	_line(handle.transform*Vector3(.145,-.071,0.),.00058)
	var tip:=base
	for j in SEGMENTS:
		var u:=(j+.5)/SEGMENTS
		var turn:=yaw-PI*.5-.064*u*u*load*sin(t*12.)
		var arc:=power-_bend*pow(u,1.72)
		var b:=Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,arc)
		var rod:=rods[j]
		rod.transform=Transform3D(b,base)
		if _guides[j]!=Vector3.ZERO:
			tip=rod.transform*_guides[j]
			_line(tip,.00062+.00079*u)
		base-=b.z*SECTION
	var end:=_float(f,tip,cast,dt)
	for j in range(1,25):
		var u:=j/24.
		var pt:=tip.lerp(end,u)-Vector3.UP*sin(PI*u)*(.034*(1.-load) if s==4 else .097)
		_line(pt,.00141+.00243*u)
	wire.surface_end()

func _netpoint(phi:float,u:float)->Vector3:
	return Vector3(.417*u*cos(phi),.221*u*sin(phi),-.211*(1.-u*u)-.08*u*sin(phi))

func _make_net()->void:
	# Alternating diagonal knots around a cupped beech hoop.
	var g:=Geo.new(lib)
	for j in 48:
		var angle:=j*TAU/48.
		var delta:=TAU/48.
		g.cyl_between("worn",_netpoint(angle,1.),_netpoint(angle+delta,1.),.011,9)
		g.cyl_between("brass",_netpoint(angle,1.),_netpoint(angle+.019,1.),.0127)
		for k in 8:
			var q:=angle+float(k%2)*delta*.5
			var a:=_netpoint(q,k/8.)
			for d in [-.5,.5]:
				g.cyl_between("graphite",a,_netpoint(q+delta*d,(k+1)/8.),.00143,4)
	var mount:=_netpoint(-.67,1.)
	var start:=Vector3(.192,-.123,.577)
	net_axis=mount-start
	net_grip=start
	g.cyl_between("worn",start-net_axis*.18,mount,.0175,18)
	for u in [.172,.189,.855,.892,.952]:
		g.cyl_between("brass",start.lerp(mount,u),start.lerp(mount,u+.014),.019,16)
	g.cyl_between("brass",mount,_netpoint(-.91,1.),.009,10)
	g.cyl_between("brass",mount,_netpoint(-.43,1.),.009,10)
	net=g.commit(self,"BeechLandingNet",false)
	net.hide()

func _release(s:int,t:float,a:float,dt:float)->void:
	var u:=clampf(t/.72,0.,1.) if s==7 else 0.
	var raised:=smoothstep(0.,.46,t) if s==5 else 1.
	var lower:=(1.-raised)*.37+u*.48
	var origin:=Vector3(-.018,1.026+.009*sin(2.62*a)-lower,-.518)
	net.position=origin
	net.visible=true
	var x:=net_axis.normalized()
	var z:=x.cross(Vector3.UP).normalized()
	hand.pose(Basis(x,z.cross(x),z),origin+net_grip,a,.0)
	if not catch_node:return
	var flutter:=pow(maxf(.0,cos(3.91*a+.61*sin(5.7*a))),3.)
	var agitation:=.227+.77*flutter+.61*exp(-3.2*t)+u*.39
	_swim(dt,a,agitation)
	catch_node.visible=u<1.
	var q:=origin+Vector3(.004*cos(wave*.47),.005*sin(wave*.47),-.033)
	q.y+=.452*sin(PI*u)
	catch_node.position=q.lerp(Vector3(0.,level-.127,-2.7),u*u)
	var turn:=-.036+.062*sin(wave*.7)-1.31*u
	var roll:=.079+.083*sin(a*3.)+.097*agitation*sin(wave*.81)
	var pitch:=.034*sin(wave*.47)+u*.52
	catch_node.rotation=Vector3(roll,turn,pitch)
