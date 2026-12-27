extends Node3D
var level:=0.
var lateral:=0.
var species:=0
var float_pos:=Vector3.ZERO
var hand=preload("res://scripts/oarsman.gd").new()
var rack_nodes:Array=[]
var rods:Array=[]
var reel:MeshInstance3D
var spool_angle:=0.
var droplets:Array=[]
var handle:MeshInstance3D
var bob:MeshInstance3D
var wire:=ImmediateMesh.new()
var wire_node:=MeshInstance3D.new()
var rings:Array=[]
var ring_i:=0
var lib:Dictionary
var catch_node:MeshInstance3D
var net:MeshInstance3D
var net_axis:=Vector3.ZERO
var net_grip:=Vector3.ZERO
var wave:=0.

func prepare(h)->void:
	lib=h.yard.mats.duplicate()
	var colors={"brass":"ba8c4f","ebony":"191c1e","graphite":"273a3a","signal":"ff4719","ivory":"ffedce","mono":"d8dbcb","ripple":"d7e7db"}
	for key in colors:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(colors[key])
		m.metallic=.63 if key in ["brass","graphite"] else .02
		m.roughness=.35
		if key in ["signal","ivory"]:
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=.61
		if key in ["ripple","mono"]:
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
	g=Geo.new(lib)
	for j in 19:
		var p:=Vector3(cos(2.4*j),.0,sin(2.4*j))*(.048+.011*j)
		p.y=.075+.24*absf(sin(4.3*j))
		g.blob("ripple",p,Vector3(.011,.019,.011),6,3)
	for j in 3:
		var mist:=MeshInstance3D.new()
		mist.mesh=g.to_mesh() if j==0 else droplets[0].mesh
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mist)
		mist.hide()
		droplets.append(mist)
	for j in 10:
		g=Geo.new(lib)
		var r:=.0105-.00089*j
		g.cyl_between("graphite",Vector3.ZERO,Vector3.FORWARD,r,12)
		g.cyl_between("brass",Vector3(0,0,-.925),Vector3.FORWARD,r+.001)
		g.torus("brass",r+.004,.0016,Vector3(0,-2.*r-.003,-.932),Basis(Vector3.RIGHT,PI*.5),12,5)
		rods.append(g.commit(self,"Carbon",false))
	g=Geo.new(lib)
	g.blob("signal",Vector3(0,.051,0),Vector3(.047,.084,.047),22,12)
	for j in 6:g.cyl(["ebony","ivory","signal","ivory","ebony","signal"][j],.012,.012,.041,Vector3(0,.118+j*.041,0))
	g.blob("signal",Vector3(0,.364,0),Vector3(.022,.028,.022))
	bob=g.commit(self,"Float",false)
	wire_node.mesh=wire
	wire_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wire_node)
	for j in 7:
		g=Geo.new(lib)
		for k in 3:
			g.torus("ripple",1.-.226*k,.013-.003*k,Vector3.ZERO,Basis.IDENTITY,56,4)
		var ring:=g.commit(self,"Ring",false)
		ring.material_override=lib.ripple.duplicate()
		ring.hide()
		rings.append(ring)

func rack(parent:Node3D,h,pt:Vector3,i:int)->void:
	var board:=Node3D.new()
	parent.add_child(board)
	board.global_position=pt
	board.rotation.y=[0.,-PI*.5,PI*.5][i]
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
	h.world._label(board,"垂  钓",Vector3(0.,0.,.082),.117,Color("ffebad"),"serif_bold").visibility_range_end=38.
	rack_nodes.append(board)

func burst(strength:=1.)->void:
	var r=rings[ring_i]
	ring_i=(ring_i+1)%rings.size()
	r.position=float_pos+Vector3.UP*.029
	r.scale=Vector3(.12,.7,.12)
	r.set_meta("age",0.)
	r.set_meta("power",strength)
	r.show()
	if strength>.9:
		var drops=droplets[ring_i%3]
		drops.set_meta("age",0.)
		drops.position=float_pos
		drops.rotation.y=ring_i*2.726
		drops.scale=Vector3.ONE*.08
		drops.show()

func reset_fish()->void:
	if catch_node:
		catch_node.queue_free()
		catch_node=null

func reset()->void:
	for n in rack_nodes:n.show()
	for r in rings:r.hide()
	for drops in droplets:drops.hide()
	reset_fish()

func catch_fish(cm:float,depth:float)->void:
	reset_fish()
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://scripts/valley_fishing_skin.gdshader")
	var pigment:=Color(["88938b","88946c","e49750","7ea6a8","9b9e84","736857","a2b6bd","bb8a47","847d4a"][species])
	skin.set_shader_parameter("pigment",pigment)
	skin.set_shader_parameter("depth",depth)
	skin.set_shader_parameter("family",species)
	lib.skin=skin
	var g:=Geo.new(lib)
	g.blob("skin",Vector3(-.087,0,0),Vector3(.416,depth*.5,.102),56,30)
	g.blob("skin",Vector3(.254,0,0),Vector3(.128,.061,.048),28)
	for side in [-1.,1.]:
		var eye:=Vector3(-.386,.024,side*.071)
		g.blob("brass",eye,Vector3.ONE*.027,24)
		g.blob("ebony",eye+Vector3(0,0,.011*side),Vector3.ONE*.021,24)
		g.blob("ivory",eye+Vector3(-.006,.007,.029*side),Vector3.ONE*.004)
		g.blob("skin",Vector3(-.299,0,side*.051),Vector3(.079,depth*.343,.045),22)
		if side>0.:
			g.blob("graphite",Vector3(-.492,-.013,0),Vector3(.016,.006,.036))
		if species in [2,5,7]:
			var p:=Vector3(-.486,-.014,side*.021)
			var q:=Vector3(-.541,-.061,side*.063)
			g.cyl_between("skin",p,q,.003)
			g.cyl_between("skin",q,q+Vector3(.015,-.049,side*.014),.002)
		for j in 13:
			var t:=j/12.
			var c:="skin"
			g.cyl_between(c,Vector3(.309,side*.027,0),Vector3(.421+.084*t,side*(.006+.139*t),0),.009)
			g.cyl_between(c,Vector3(-.239,-.017,side*.104),Vector3(-.163+.107*t,-.094,side*.134),.007)
			g.cyl_between(c,Vector3(-.1+.164*t,depth*.426,0),Vector3(-.044+.144*t,depth*.49+.059*(1.-t),0),.007)
	catch_node=g.commit(self,"Catch",false)
	catch_node.scale=Vector3.ONE*(.48+cm*.005)

func animate(f,dt:float)->void:
	rack_nodes[f.site].hide()
	for r in rings:
		if not r.visible:continue
		var age:float=r.get_meta("age")+dt
		r.set_meta("age",age)
		r.material_override.albedo_color.a=.76*(1.-smoothstep(.15,1.31,age))
		r.scale.x=.072+age*r.get_meta("power")*.83
		r.scale.z=r.scale.x*.936
		if age>=1.31:r.hide()
	for drops in droplets:
		if not drops.visible:continue
		var age:float=drops.get_meta("age")+dt
		drops.set_meta("age",age)
		drops.scale=Vector3(1.+age*4.,.1+age*10.,1.+age*4.)
		drops.position.y=level-4.9*age*age
		if age>.678:drops.hide()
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
	var power:=.107+cast*.37+.337*load+.012*sin(a*2.)
	var yaw:=PI*.5+.127+.067*sin(a*3.)*load
	var grip:=Vector3(.191,.992+.023*cast+.004*cos(2.24*a),.065)
	handle.transform=Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,power),grip)
	if s==4:
		spool_angle+=dt*(10.6 if f.held else -1.15)
	reel.transform=handle.transform*Transform3D(Basis(Vector3.BACK,spool_angle),Vector3(.09,-.079,0.))
	hand.pose(handle.basis,grip,a,.02)
	var tip:=grip+handle.basis.x*.19
	for j in 10:
		rods[j].transform=Transform3D(Basis(Vector3.UP,yaw-PI*.5)*Basis(Vector3.RIGHT,power-(.14+.67*load)*pow(j*.108,1.88)),tip)
		rods[j].scale.z=.252
		tip-=rods[j].basis.z
	var end:=tip-Vector3.UP*(.649+.04*sin(a*3.))+Vector3.RIGHT*.092*sin(3.*a)
	if s==1:
		end=end.lerp(Vector3(lateral,level,-f.cast_range),t/.855)+Vector3.UP*.73*cast
	elif s>=2 and s<=4:
		float_pos=Vector3(lateral,level,-f.distance_left)
		if s==4:float_pos.x+=sin(t*2.7)*minf(1.34,f.distance_left*.251)
		end=float_pos+Vector3.UP*(.017*sin(5.*a)-(.334 if s in [3,4] else 0.))
	bob.position=end
	bob.rotation.z=.052*sin(5.*a)+.258*load
	wire.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,lib.mono)
	for j in 25:
		var u:=j/24.
		var pt:=tip.lerp(end+Vector3.UP*.126,u)-Vector3.UP*sin(PI*u)*(.014 if s==4 else .097)
		var wid:=Vector3.RIGHT*(.0013+.0025*u)
		wire.surface_add_vertex(pt-wid)
		wire.surface_add_vertex(pt+wid)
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
	var agitation:=.29+smoothstep(.36,.89,cos(2.9*a))
	wave+=dt*(8.3+18.4*agitation)
	lib.skin.set_shader_parameter("wiggle",wave)
	catch_node.visible=u<1.
	var q:=origin+Vector3(.0,.009*sin(wave*.47),-.064)
	q.y+=.45*sin(PI*u)
	catch_node.position=q.lerp(Vector3(0.,level,-2.7),u*u)
	catch_node.rotation=Vector3(.078*sin(a*3.),.071*sin(wave)-1.2*u,.027*sin(wave*.47)+u*.26)
