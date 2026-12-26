extends Node3D
## Qingchuan Galleria. The front of the building faces the existing Houchangcun pavement.
const O:=Vector3(-984.,.122,-819.)
const UP:=Vector3.UP
const L:=6.20
const RUN:=14.58
const S:=9.45
const TWO:=24.03
const BRASS:=Color("ffdea1")
const IVORY:=Color("fff3db")
const DARK:=Color("312b29")
const COLOR:=["b15032","285149","96b6b1","234562","b89062","3a3933"]
var h
var y
var west
var m:Dictionary
var structure:Geo
var trim:Geo
var fittings:Geo
var glazing:Geo
var interior:Geo
var polished:Geo
var doors:Array=[]
var lights:Array[Light3D]=[]
var illumination:=[]
var models:={}
var series:=[]
var rng:=RandomNumberGenerator.new()
var time:=.0
var last_day:=-1.
var is_open:=false
var open_fraction:=.0
var footsteps:=.0
var order:=-1
var bag:Node3D
var pack:Node3D
var counter:Node3D
var mobile:Node3D
var pool:ShaderMaterial
var photo_materials:=[]
var roof:Node3D
var awake:=false
var hand_lift:=.0

static func install(hub)->Node3D:
 var n:=new()
 n.name="Qingchuan"
 n.h=hub
 n.y=hub.yard
 n.position=O
 n.west=hub.world.west
 hub.add_child(n)
 n._build()
 return n

func _build()->void:
 var start:=Time.get_ticks_msec()
 rng.seed=521024
 m=y.mats.duplicate()
 _materials()
 structure=Geo.new(m)
 trim=Geo.new(m)
 fittings=Geo.new(m)
 glazing=Geo.new(m)
 interior=Geo.new(m)
 polished=Geo.new(m)
 _outer_shell()
 _entry()
 _inside()
 _conveyors()
 _exhibition()
 _showrooms()
 _backdrop()
 _square()
 _retail()
 _commit(structure,"LimestoneAndCopper",869.)
 _commit(trim,"FinsAndJoints",212.)
 _commit(fittings,"Furniture",58.)
 _commit(glazing,"DoubleGlazing",301.,false)
 _commit(interior,"Concourse",177.)
 _commit(polished,"LightBoxes",177.,false)
 h.zone("qingchuan",AABB(O+Vector3(-76.,-.4,-54.),Vector3(152.,21.,54.)))
 var footprint:=Rect2(O.x-76.,O.z-54.,152.,54.)
 h.world.map_data.buildings.append({"rect":footprint,"color":Color("bc9564")})
 h.world.map_data.paths.append({"rect":Rect2(O.x-86.,O.z,188.,31.),"kind":"path_light"})
 _light_cycle()
 print("[Gallery] Qingchuan · ",Time.get_ticks_msec()-start," ms")

func _commit(g:Geo,title:String,dist:float,shadow:=true)->void:
 var batch:=g.commit(self,title,shadow)
 if batch:
  batch.visibility_range_end=dist
  batch.visibility_range_end_margin=dist*.11

func _paint(key:String,c:String,rough:=.72,metal:=0.,glow:=0.)->StandardMaterial3D:
 var a:=StandardMaterial3D.new()
 a.albedo_color=Color(c)
 a.roughness=rough
 a.metallic=metal
 a.cull_mode=BaseMaterial3D.CULL_DISABLED
 if glow>0.:
  a.emission_enabled=true
  a.emission=Color(c)
  a.emission_energy_multiplier=glow
  illumination.append([a,glow])
 m[key]=a
 return a

func _surface(key:String,src:String,size:float,tint:String,rough:=.77)->void:
 var a:=_paint(key,tint,rough)
 var stem:="res://assets/surface/"+src
 a.albedo_texture=load(stem+"_Diffuse.jpg")
 a.uv1_triplanar=true
 a.uv1_scale=Vector3.ONE*size
 a.normal_enabled=true
 a.normal_texture=load(stem+"_nor_gl.jpg")
 a.normal_scale=.47
 a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func _materials()->void:
 _surface("sandstone","concrete_wall_004",.145,"fff4e2")
 _surface("tile","pavement_04",.18,"e2d8c5")
 _surface("wetstone","concrete_pavement_02",.43,"aaa59b",.47)
 _surface("marble","white_plaster_02",.39,"eadcc7",.29)
 _surface("oiled","life_old_wooden_floor_02",.337,"dec288",.384)
 _surface("ash","life_kitchen_wood",.30,"83674a",.5)
 _surface("ebony","life_dark_wood",.61,"775341",.66)
 for a in [["alu","c0b39f",.307,.56],["brz","c47941",.344,.71],["gold","e3b66f",.247,.67],["steel","afb4b0",.25,.77],
   ["oxide","9a3923",.39,.43],["wine","723728",.37,.35],["soot","282625",.57,.54],["pitch","171e1f",.44,.37],
   ["lime","f2eada",.77,.12],["green","214c42",.52,.22],["basalt","504e49",.31,.37],["satin","9b907c",.62,.44],
   ["cream","e9d9ba",.72,.11],["enamel","f9f7f3",.21,.11],["jade","92beb1",.24,.18],["fern","577330",.76,0.],
   ["navy","293d47",.54,.04],["berry","c75541",.62,.11],["fig","573645",.64,.1]]:
  _paint(a[0],a[1],a[2],a[3])
 _paint("rim","ffd187",.4,.02,1.27)
 _paint("day","fff0c6",.4,.02,1.51)
 _paint("led","ffb14e",.4,.12,1.07)
 _paint("exit","76cfad",.43,.04,.62)
 for j in 6:_paint("color"+str(j),COLOR[j],.473,.11)
 for pair in [["window",.274],["inside",.128],["sunroof",.193]]:
  var a:=ShaderMaterial.new()
  a.shader=preload("res://shaders/arcade_glass.gdshader")
  a.set_shader_parameter("opacity",pair[1])
  m[pair[0]]=a
  series.append(a)
 for piece in [["brand","west_campaign.png"],["lifestyle","west_interiors.png"]]:
  var a:=ShaderMaterial.new()
  a.shader=preload("res://shaders/arcade_display.gdshader")
  a.set_shader_parameter("pictures",load("res://assets/"+piece[1]))
  a.set_shader_parameter("exhibit",piece[0]=="brand")
  m[piece[0]]=a
  series.append(a)
 for j in 2:
  var a:=ShaderMaterial.new()
  a.shader=preload("res://shaders/arcade_steps.gdshader")
  a.set_shader_parameter("direction",1. if not j else -1.)
  m["steps"+str(j)]=a

func _body(c:Vector3,d:Vector3,turn:=0.)->StaticBody3D:
 return y.body(self,c,d,turn)

func _tag(text:String,at:Vector3,size:float,col:=IVORY,turn:=.0,reach:=66.,font:="sans_medium")->Label3D:
 var v:Label3D=h.world._label(self,text,at,size,col,font,turn)
 v.visibility_range_end=reach
 v.visibility_range_end_margin=reach*.174
 v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return v

func _letters(text:String,at:Vector3,height:float,key:String,turn:=.0,serif:=false)->void:
 # Keep the original typeface outlines at intersections in CJK glyphs.
 var font:="serif_bold" if serif else "sans_bold"
 var normal:=Vector3.BACK.rotated(UP,turn)
 var right:=Vector3.RIGHT.rotated(UP,turn)
 for layer in 3:
  var dist:=clampf(128.*height,76.,328.) if layer==2 else 55.
  var tint:Color=m[key].albedo_color if layer==2 else Color("9a673b") if layer else Color("35271d")
  var anchor:=at+normal*(height*.034*layer)+(.0 if layer==2 else (2.-layer)*height*.009)*(right-UP)
  var face:=_tag(text,anchor,height*.804,tint,turn,dist,font)
  face.font_size=192 if height>1. else 144
  face.pixel_size=height/face.font_size
  face.render_priority=layer
  face.outline_size=1 if layer==2 else 3
  face.outline_modulate=tint.darkened(.19)
  face.outline_render_priority=layer-1

func _photo(g:Geo,id:int,at:Vector3,width:float,height:float,turn:=.0,back:=false)->void:
 var cols:=2 if back else 3
 id=posmod(id,cols*2)
 var half:=Vector2(1./cols,.5)
 var uv:=Rect2(Vector2(id%cols,id/cols)*half+Vector2(.003,.004),half-Vector2(.006,.008))
 g.card("lifestyle" if back else "brand",at,Vector3.RIGHT.rotated(UP,turn),UP,width*.5,height*.5,uv)

func _pane(at:Vector3,width:float,height:float,key:="window",turn:=.0)->void:
 glazing.card(key,at,Vector3.RIGHT.rotated(UP,turn),UP,width*.5,height*.5)

func _beam(g:Geo,key:String,a:Vector3,b:Vector3,width:float,thick:float)->void:
 var d:=b-a
 var along:=d.normalized()
 var side:=along.cross(UP)
 if side.length_squared()<.01:side=Vector3.BACK
 side=side.normalized()
 g.box_m(key,Vector3(d.length()+.009,thick,width),(a+b)*.5,Basis(along,side.cross(along).normalized(),side))

func _light(at:Vector3,reach:float,energy:float,shade:Color=Color("ffd5aa"))->void:
 var lamp:=OmniLight3D.new()
 lamp.position=at
 lamp.light_color=shade
 lamp.omni_range=reach
 lamp.shadow_enabled=false
 lamp.omni_attenuation=1.296
 lamp.light_energy=energy
 lamp.distance_fade_enabled=true
 lamp.distance_fade_begin=42.
 lamp.distance_fade_length=13.
 lamp.set_meta("gain",energy)
 lights.append(lamp)
 add_child(lamp)

func _oak(p:Vector3,kind:String,scale:float,turn:=.0,far:=199.)->void:
 var forms:Array=west.library.get_meta(kind)
 var model:=MeshInstance3D.new()
 model.mesh=forms[rng.randi_range(0,forms.size()-1)][0]
 model.transform=Transform3D(Basis(UP,turn).scaled(Vector3.ONE*scale),p)
 model.visibility_range_end=far
 add_child(model)

func _model(key:String,at:Vector3,tall:float,turn:=.0,far:=46.)->Node3D:
 return y.model(self,key,at,tall,turn,-1,far)

# A lifted cornice wraps the glazed spine and the stepped copper terraces.
func _cord(x:float)->Vector3:
 var a:=absf(x)
 var y0:=20.6+4.4*exp(-pow((a-19.)/14.,2.))+.047*a+.96*sin(x*.079)
 var z0:=.96+2.11*exp(-pow(a/30.,2.))+.86*sin(x*.083)
 return Vector3(x,y0,z0)

func _outer_shell()->void:
 structure.box("basalt",Vector3(152.,21.,.84),Vector3(0,10.5,-54.))
 for side:float in [-1.,1.]:
  structure.box("sandstone",Vector3(43.8,19.73,52.),Vector3(side*54.1,9.879,-27.))
  structure.box("alu",Vector3(41.,1.05,45.),Vector3(side*54.1,20.,-29.))
  structure.box("satin",Vector3(33.,2.12,27.),Vector3(side*47.6,21.6,-27.))
  structure.box("sandstone",Vector3(8.21,19.,52.5),Vector3(side*29.02,9.5,-27.2))
  _body(Vector3(side*50.6,9.56,-27.),Vector3(51.,19.1,53.9))
  # Floor to ceiling display windows, wooden soffit and recessed piers.
  for i in 6:
   var x:float=side*(20.875+10.*i)
   _photo(polished,(i+(0 if side>0. else 2))%4,Vector3(x,2.684,-.716),9.46,5.08,.0,true)
   _pane(Vector3(x,2.689,.11),9.55,5.12)
   structure.box("ebony",Vector3(9.82,.216,1.42),Vector3(x,.119,-.353))
   trim.box("gold",Vector3(9.86,.045,.068),Vector3(x,.244,.373))
   for j in 5:
    var dx:=x+(j-2)*2.391
    trim.box("soot",Vector3(.079,5.27,.165),Vector3(dx,2.637,.154))
    if j%4==0:trim.box("brz",Vector3(.238,6.12,.577),Vector3(dx,3.09,.073))
   trim.box("alu",Vector3(9.71,.062,.124),Vector3(x,4.455,.171))
   trim.box("day",Vector3(9.32,.038,.041),Vector3(x,5.01,.179))
   var sign_key:String="Q & C" if i==0 else ["松 间 茶 事","寻器造物","VISTA","千页书局","石榴花房"][i-1]
   if side<0.:sign_key=["望山户外","NORTHWARD","青 岩","MODE 26","岸上咖啡","林里童趣"][i]
   _letters(sign_key,Vector3(x,5.67,.307),.657,"day")
   structure.box("soot",Vector3(9.985,.963,.337),Vector3(x,5.672,.071))
   _body(Vector3(x,2.894,-.135),Vector3(10.,5.82,.51))
  # Ventilated façade. The bronze blades have depth and individually varying pitch.
  for i in 44:
   var x:float=side*(16.58+i*1.37)
   var hi:=_cord(x).y-.85
   var d:=hi-6.314
   var center:=(hi+6.314)*.5
   structure.box("wine" if i%5 else "oxide",Vector3(1.384,d,1.61),Vector3(x,center,-.52))
   var bow:=.5+.5*cos(i*.29)
   trim.box("brz" if i%7 else "gold",Vector3(.171,d,.55+.39*bow),Vector3(x-.023,center,.597),side*(.16+bow*.58))
   for j in [10.65,15.48,19.95]:
    trim.box("soot",Vector3(1.372,.039,.057),Vector3(x,j,.31))
  for row in 3:
   var xl:float=side*(52.+row*1.9)
   var xx:=xl-17.
   var yy:=8.54+row*4.17
   structure.box("pitch",Vector3(34.12,3.03,1.28),Vector3(xl,yy,.663))
   for j in 5:
    var w:=xx+(j+.5)*6.8
    _photo(polished,(j+row)%4,Vector3(w,yy,1.33),6.774,2.882,.0,true)
    _pane(Vector3(w,yy,1.52),6.762,2.913)
   for j in 16:trim.box("soot",Vector3(.098,3.097,.237),Vector3(xx+j*(34./15.),yy,1.55))
   for t:float in [-1.,1.]:
    structure.box("alu",Vector3(34.64,.22,1.32),Vector3(xl,yy+t*1.58,1.19))
    trim.box("rim",Vector3(34.06,.069,.12),Vector3(xl,yy+t*1.513,1.84))
  # Large LED banners flanked by projecting champagne aluminium.
  var banner:float=side*24.43
  structure.box("soot",Vector3(10.48,15.37,.85),Vector3(banner,14.61,1.06))
  _photo(polished,4 if side<0 else 0,Vector3(banner,14.61,1.496),10.02,15.03)
  for s:float in [-1.,1.]:
   structure.box("gold",Vector3(.128,15.59,.454),Vector3(banner+s*5.168,14.61,1.544))
   trim.box("rim",Vector3(.052,15.561,.057),Vector3(banner+s*5.161,14.61,1.787))
   structure.box("gold",Vector3(10.46,.116,.451),Vector3(banner,14.61+s*7.673,1.55))
  _body(Vector3(side*37.,3.16,-48.),Vector3(77.,6.3,12.))
 # Thin panel joints and warm strip lights read continuously from across the road.
 for i in 152:
  var a:=_cord(i-76.)
  var b:=_cord(i-75.)
  _beam(structure,"sandstone",a-Vector3(0,1.42,1.96),b-Vector3(0,1.42,1.96),4.6,2.74)
  _beam(structure,"alu",a-Vector3.UP*.13,b-Vector3.UP*.13,1.64,.314)
  for k in range(5):
   var drop:=Vector3(0,.377+k*.446,-.36)
   _beam(trim,"gold" if k%2==0 else "lime",a-drop,b-drop,1.91,.192)
  _beam(trim,"rim",a-Vector3(0,2.81,-.44),b-Vector3(0,2.81,-.44),.188,.121)

func _entry()->void:
 # Two groups of synchronised automatic glass doors with lateral pockets.
 for sign_:float in [-1.,1.]:
  var atx:=sign_*4.
  for side:float in [-1.,1.]:
   var v:=AnimatableBody3D.new()
   v.name="SlidingPane"
   add_child(v)
   v.sync_to_physics=false
   v.position=Vector3(atx+side*.826,0.,.186)
   var collider:=CollisionShape3D.new()
   var shape:=BoxShape3D.new()
   shape.size=Vector3(1.635,3.02,.08)
   collider.position.y=1.522
   collider.shape=shape
   v.add_child(collider)
   var g:=Geo.new(m)
   g.card("inside",Vector3(0,1.542,0),Vector3.RIGHT,UP,.817,1.521)
   for side2:float in [-1.,1.]:
    g.box("soot",Vector3(.051,3.086,.091),Vector3(side2*.809,1.558,.0))
   for y1 in [.091,3.031]:g.box("alu",Vector3(1.68,.11,.103),Vector3(0,y1,.0))
   for y1 in [1.278,1.335]:g.box("cream",Vector3(1.605,.019,.026),Vector3(0,y1,.011))
   for j in 5:g.box("gold",Vector3(.044,.141,.022),Vector3((j-2)*.093,1.298,.009),0.,0.,.38)
   var box:=g.commit(v,"GlassLeaf",false)
   box.visibility_range_end=103.
   doors.append([v,v.position,side])
  for side:float in [-1.,1.]:
   var x:=atx+side*2.776
   _pane(Vector3(x,1.613,0.),2.238,3.166,"inside")
   _body(Vector3(x,1.578,.0),Vector3(2.238,3.157,.104))
   trim.box("gold",Vector3(.106,3.246,.167),Vector3(x+side*1.111,1.616,0.))
  trim.box("soot",Vector3(7.906,.396,.409),Vector3(atx,3.282,.107))
  trim.box("pitch",Vector3(.253,.09,.09),Vector3(atx,3.116,.293))
  _tag("自 动 门     AUTOMATIC",Vector3(atx,3.257,.326),.143,IVORY)
  # Independent glazed walls on either flank.
  _body(Vector3(sign_*11.9,2.871,.0),Vector3(8.061,5.782,.16))
  for i in 4:
   _pane(Vector3(sign_*(8.891+i*2.01),3.1,.0),1.995,6.2)
  for x in [7.933,9.941,11.95,13.955,15.931]:
   trim.box("soot",Vector3(.113,6.25,.18),Vector3(sign_*x,3.122,.0))
  _pane(Vector3(atx,4.763,.0),7.91,2.614)
 for i in range(-8,9):
  var x:=i*1.988
  var top:=_cord(x).y-2.1
  var base:=3.45 if absi(i)<=3 else 6.16
  trim.box("soot",Vector3(.119,top-base,.219),Vector3(x,(base+top)*.5,.017))
  if i%4==0:structure.box("brz",Vector3(.286,top-base,.443),Vector3(x,(base+top)*.5,-.37))
  if i==8:continue
  _pane(Vector3(x+.994,(top+6.)*.5,-.031),2.,top-6.002)
 for j in 6:trim.box("soot",Vector3(31.925,.118,.201),Vector3(0,6.099+j*2.613,.047))
 # Suspended wing-shaped canopy with slotted timber soffit.
 for j in range(-30,30):
  var x:=j*.637
  var zz:=4.52+2.317*exp(-pow(x/10.,2.))
  var lift:=.0047*x*x
  var center:=Vector3(x+.319,5.12+lift,zz*.5-.338)
  structure.box("alu",Vector3(.639,.321,zz),center)
  trim.box("ash",Vector3(.633,.094,zz-.421),center+Vector3(0,-.182,.0))
  trim.box("gold",Vector3(.645,.524,.199),Vector3(x+.319,5.107+lift,zz-.334))
  trim.box("rim",Vector3(.651,.072,.059),Vector3(x+.319,4.961+lift,zz-.213))
  if j%3==0:
   trim.cyl("day",.083,.086,.031,center+Vector3(0,-.236,.76),12)
  if j%6==0:
   trim.cyl_between("steel",Vector3(x,5.28+lift,zz-1.),Vector3(x,8.46+lift,.018),.033,10)
 structure.box("wine",Vector3(18.02,3.168,.346),Vector3(0,7.712,.619))
 for k in range(-42,43):trim.box("brz",Vector3(.063,3.12,.164),Vector3(k*.21,7.713,.807))
 _letters("晴  川  汇",Vector3(0.,8.05,1.057),1.67,"day",.0,true)
 _letters("Q I N G C H U A N     G A L L E R I A",Vector3(.0,6.917,1.086),.308,"day")
 for side:float in [-1.,1.]:
  _light(Vector3(side*5.2,4.328,4.028),9.74,2.343)
  for x in [15.8,13.79]:
   structure.cyl("gold",.124,.221,6.19,Vector3(side*x,0,3.06),16)
   _body(Vector3(side*x,2.9,3.06),Vector3(.339,5.8,.339))
 structure.box("soot",Vector3(16.,.02,2.42),Vector3(0,.009,-1.36))
 for j in 29:fittings.box("basalt",Vector3(15.8,.007,.02),Vector3(0,.021,-.246-j*.077))

func _baluster(a:Vector3,b:Vector3)->void:
 var delta:=b-a
 var count:=ceili(delta.length()/1.613)
 var direction:=delta.normalized()
 var n:=Vector3(-delta.z,.0,delta.x).normalized()
 var along:=atan2(-direction.z,direction.x)
 for j in count+1:
  var pt:=a.lerp(b,j/float(count))
  trim.box("steel",Vector3(.054,1.012,.054),pt+UP*.5)
  if j<count:
   var p2:=a.lerp(b,(j+1.)/count)
   glazing.card("inside",(pt+p2)*.5+UP*.47,direction,UP,(pt.distance_to(p2)-.026)*.5,.426)
 _beam(trim,"ebony",a+UP,b+UP,.09,.083)
 _beam(trim,"gold",a+UP*.933,b+UP*.933,.064,.062)
 _beam(trim,"satin",a+UP*.065+n*.007,b+UP*.065+n*.007,.084,.095)
 var v:=_body((a+b)*.5+UP*.482,Vector3(delta.length(),1.,.104),along)
 v.rotation.z=atan2(delta.y,Vector2(delta.x,delta.z).length())

func _floor(a:float,b:float,c:float,d:float,level:float,key:="marble")->void:
 var dims:=Vector3(b-a,.278,d-c)
 var pt:=Vector3((a+b)*.5,level-.139,(c+d)*.5)
 interior.box(key,dims,pt)
 _body(pt,dims)

func _inside()->void:
 _floor(-25.2,25.2,-42.,.611,0.)
 # Quiet stone galleries frame the atrium, with a bridge on either end.
 _floor(-25.,-10.78,-36.5,-.22,L)
 _floor(10.78,25.,-36.5,-.22,L)
 _floor(-10.78,10.78,-36.5,-TWO+.02,L)
 _floor(-10.78,10.78,-6.21,-.22,L)
 _baluster(Vector3(-10.8,L,-6.21),Vector3(10.8,L,-6.21))
 _baluster(Vector3(-10.8,L,-TWO),Vector3(-4.83,L,-TWO))
 _baluster(Vector3(4.83,L,-TWO),Vector3(10.8,L,-TWO))
 _baluster(Vector3(-2.51,L,-TWO),Vector3(2.51,L,-TWO))
 _body(Vector3(0,9.38,.037),Vector3(31.99,6.4,.115))
 for side:float in [-1.,1.]:
  _baluster(Vector3(10.8*side,L,-6.2),Vector3(10.8*side,L,-TWO))
  interior.box("lime",Vector3(1.5,1.04,TWO-6.2),Vector3(11.5*side,L-.584,-15.1))
  trim.box("rim",Vector3(.127,.068,18.13),Vector3(side*10.714,L-.811,-15.1))
  interior.box("oiled",Vector3(10.95,.29,36.4),Vector3(19.6*side,11.36,-18.42))
  for j in 4:
   var p:=Vector3(side*12.,0,-3.84-j*9.413)
   interior.cyl("lime",.326,.371,11.423,p,20)
   _body(p+UP*5.711,Vector3(.685,11.39,.685))
   for level in [.0,L]:
    trim.cyl("gold",.397,.402,.183,p+UP*level,22)
    for k in 13:
     var a:=k*TAU/13.
     trim.cyl("ash",.022,.022,4.975,p+Vector3(.36*cos(a),level+.184,.36*sin(a)),6)
    trim.cyl("rim",.411,.408,.085,p+UP*(level+5.14),22)
    trim.cyl("cream",.753,.419,.713,p+UP*(level+5.212),24)
  for j in range(0,11):
   trim.box("day",Vector3(.146,.028,3.04),Vector3(13.72*side,5.74,-2.11-j*3.277))
  for z in [-7.8,-19.5,-30.]:
   _light(Vector3(side*10.,4.61,z),10.9,1.85)
   _light(Vector3(side*12.,10.56,z),9.8,1.92)
  # A deep horizontal concession window, with visible mullion shadows upstairs.
  for j in 4:
   for k in 4:
    var x:=side*14.766
    var z:=-4.35-8.6*j
    var yy:=12.89+3.*k
    if k>2:continue
    _photo(polished,(j+k)%4,Vector3(x,yy,z),8.46,2.95,-side*PI*.5,true)
    _pane(Vector3(x-side*.224,yy,z),8.53,3.,"inside",-side*PI*.5)
    trim.box("gold",Vector3(.166,3.,.093),Vector3(x-side*.291,yy,z+4.28))
    trim.box("brz",Vector3(.146,.174,8.55),Vector3(x-side*.318,yy+1.488,z))
  interior.box("lime",Vector3(12.8,5.9,.257),Vector3(side*18.96,L+3.,-1.04))
  _body(Vector3(side*19.8,L+3.,-.81),Vector3(11.,6.,1.))
 for level in [.0,L]:
  for j in range(-11,12):
   if level>0. and abs(j)<6:continue
   var x:=j*2.12
   trim.box("satin",Vector3(.008,.003,36.2),Vector3(x,level+.001,-18.38))
  for k in range(17):
   var z:=-1.1-k*2.14
   if level>0. and z< -6. and z> -24.:continue
   trim.box("satin",Vector3(48.3,.003,.009),Vector3(0,level+.001,z))
  for x in [-9.4,9.4]:
   if level==0.:
    for off in [-.052,.052]:
     fittings.box("brz",Vector3(.023,.004,33.4),Vector3(x+off,.002,-17.5))
 for j in range(-18,18):
  var x:=j*.804
  var rise:=18.45+3.89*cos(x*.108)
  var x1:=x+.804
  var y1:=18.45+3.89*cos(x1*.108)
  var along:=Vector3(.804,y1-rise,.0)
  glazing.card("sunroof",Vector3(x+.402,(rise+y1)*.5,-18.582),along.normalized(),Vector3.FORWARD,along.length()*.5,18.545)
  trim.box("alu",Vector3(.092,.198,37.1),Vector3(x,rise,-18.582))
  for k in 10:
   var z:=-.19-k*4. 
   _beam(trim,"lime",Vector3(x,rise-.18,z),Vector3(x1,y1-.18,z),.164,.336)
 interior.box("sandstone",Vector3(51.,21.,.56),Vector3(0.,10.5,-36.883))
 _body(Vector3(.0,10.5,-36.883),Vector3(51.,21.,.56))
 for j in 18:
  interior.box("ash",Vector3(49.82,.144,.033),Vector3(.0,12.035+j*.35,-36.54))
 _letters("西  山  四  季",Vector3(0.,15.354,-36.379),1.59,"day",.0,true)
 _letters("F O U R    S E A S O N S     O F    T H E    W E S T E R N    H I L L S",Vector3(.0,14.011,-36.326),.24,"day")

func _conveyors()->void:
 for j in 2:
  var x:float=-3.67 if j==0 else 3.67
  var start:=Vector3(x,.0,-S)
  var end:=Vector3(x,L,-TWO)
  var axis:=(end-start).normalized()
  var slope:=atan2(L,RUN)
  var basis:=Basis(Vector3.RIGHT,slope)
  var span:=(end-start).length()
  var mid:=(start+end)*.5
  var ramp:=_body(mid-basis.y*.104,Vector3(2.24,.199,span+.04))
  ramp.position+=UP*.026
  ramp.rotation.x=slope
  ramp.constant_linear_velocity=axis*(1.571 if j==0 else -1.571)
  interior.box_m("alu",Vector3(2.32,.363,span+.22),mid-basis.y*.285,basis)
  for i in 36:
   var front:=start+Vector3.FORWARD*.405*i+UP*(L*i/36.)
   var key:="steps"+str(j)
   polished.card(key,front+Vector3.FORWARD*.2025+UP*.061,Vector3.RIGHT,Vector3.FORWARD,.872,.203)
   polished.card(key,front-UP*.028,Vector3.RIGHT,UP,.872,.091)
  for s:float in [-1.,1.]:
   var off:=Vector3.RIGHT*s*1.013
   var loft:=_body(mid+off+basis.y*.46,Vector3(.161,1.244,span+.253))
   loft.rotation.x=slope
   interior.box_m("alu",Vector3(.229,.321,span+.01),mid+off,basis)
   trim.box_m("day",Vector3(.052,.033,span),mid+off+basis.y*.174,basis)
   glazing.card("inside",mid+off+basis.y*.525,axis,UP,span*.5,.513)
   trim.box_m("soot",Vector3(.127,.107,span+.195),mid+off+basis.y*.986,basis)
   for u in range(12):
    trim.box_m("steel",Vector3(.068,.943,.04),start.lerp(end,u/11.)+off+basis.y*.483,basis)
   for entry in [start,end]:
    trim.cyl("soot",.34,.34,.125,entry+off+Vector3(-.064,.743,.0),18,.0,.0,-PI*.5)
    trim.cyl("alu",.295,.295,.161,entry+off+Vector3(-.081,.743,.0),18,.0,.0,-PI*.5)
  for node in [start,end]:
   var flat:Vector3=node+Vector3(0.,.0,.41 if node==start else -.41)
   var landing:=_body(flat-UP*.043,Vector3(1.904,.137,.854))
   landing.constant_linear_velocity=Vector3.FORWARD*(1.44 if not j else -1.44)
   trim.box("steel",Vector3(1.909,.033,.83),flat+UP*.011)
  var dx:=x+signf(x)*1.716
  trim.cyl("steel",.044,.049,1.47,Vector3(dx,0.,-S+.389),9)
  _tag("上行   ↑   2F" if j==0 else "下行   ↓   1F",Vector3(dx,1.443,-S+.427),.163,DARK)
  fittings.box("cream",Vector3(1.534,.352,.061),Vector3(dx,1.443,-S+.389))

func _showrooms()->void:
 # Recessed shop interiors on both sides of the main hall. Leave entrances open.
 for j in 4:
  var s:float=-1. if j<2 else 1.
  var face:float=-s*PI*.5
  var z:float=-10.86-15.68*(j%2)
  interior.box("sandstone",Vector3(.26,12.64,15.68),Vector3(s*24.78,6.32,z))
  _body(Vector3(s*24.78,6.32,z),Vector3(.32,12.64,15.68))
  for t:float in [-1.,1.]:
   interior.box("lime",Vector3(9.6,11.26,.15),Vector3(20.*s,5.61,z+t*7.77))
   _body(Vector3(20.*s,5.6,z+t*7.77),Vector3(9.6,11.15,.16))
   interior.box("ash",Vector3(.251,5.44,.337),Vector3(s*15.13,2.73,z+t*7.59))
   _pane(Vector3(s*15.1,2.31,z+t*5.),5.15,4.46,"inside",face)
   _body(Vector3(s*15.1,2.12,z+t*5.),Vector3(.097,4.37,5.18))
   for dz in [2.39,5.,7.56]:
    trim.box("gold",Vector3(.121,4.7,.08),Vector3(15.086*s,2.347,z+t*dz))
   # The counters and pedestals in the windows are real, with a walkable shop behind.
   var spot:=Vector3(s*16.339,.0,z+t*5.06)
   interior.box("oiled",Vector3(1.67,.47,3.86),spot+UP*.235)
   _body(spot+UP*.22,Vector3(1.67,.46,3.86))
   _model("furniture/potted_plant_02",spot+Vector3(.0,.483,t*1.246),1.22,.58)
   _model(["wooden_lantern_01","furniture/Camera_01","furniture/ceramic_vase_04","furniture/book_encyclopedia_set_01"][j],spot+Vector3(0,.48,-.47*t),[.92,.51,.66,.48][j],face)
   for w in 2:
    var pos:=Vector3(24.364*s,2.21,z+t*4.66+(-1.44 if w==0 else 1.44))
    if j==1 or j==3:
     var frame_key:String=["show0","show1","show3","show4","show6","show7"][int(t+1)*2+w]
     if not m.has(frame_key):frame_key="show0"
     if m.has(frame_key):
      polished.card(frame_key,pos,Vector3.RIGHT.rotated(UP,face),UP,1.31,1.92,Rect2(.308,0,.384,1.))
     else:_photo(polished,4,pos,2.62,3.84,face)
    else:_photo(polished,([4,2] if not j else [5,3])[w],pos,2.62,3.84,face)
    trim.box("soot",Vector3(.112,3.983,2.692),pos+Vector3(s*.071,0.,0.))
  for y1 in [4.88,10.569]:
   interior.box("green" if j==0 else "ebony",Vector3(.433,1.03,15.419),Vector3(s*15.136,y1,z))
   trim.box("day",Vector3(.068,.045,15.346),Vector3(s*14.908,y1-.447,z))
  var shopname:String=["望 山  ·  户 外","光 阴  ·  摄 影","晴 瓷  ·  器 物","川 流  ·  书 店"][j]
  _letters(shopname,Vector3(s*14.819,4.919,z),.571,"day",face,true)
  _tag(["OUTDOOR","STUDIO","CERAMICS","BOOKS"][j],Vector3(s*14.873,10.594,z),.429,BRASS,face)
  _light(Vector3(s*18.63,4.42,z),10.36,2.04)
  _light(Vector3(s*21.94,9.96,z),10.62,1.84)
  var wall:=Vector3(s*24.316,2.3,z)
  interior.box("ash",Vector3(.19,4.368,5.72),wall)
  for k in range(-21,22):
   trim.box("oiled",Vector3(.095,4.37,.065),wall+Vector3(-s*.124,.0,k*.133))
  interior.box("pitch",Vector3(.103,1.227,5.513),wall+Vector3(-s*.192,.439,0.))
  _tag(shopname,wall+Vector3(-s*.255,.487,.0),.339,IVORY,face,39.,"serif_bold")
  for edge:float in [-1.,1.]:
   trim.box("rim",Vector3(.065,.032,5.514),wall+Vector3(-s*.25,.439+.621*edge,0.))
   _model("furniture/potted_plant_02",Vector3(s*23.34,.0,z+edge*1.873),1.428,.9,31.)
  var desk:=Vector3(s*21.,0.,z)
  _body(desk+UP*.493,Vector3(1.027,.978,5.442))
  interior.box("ash",Vector3(1.035,.973,5.415),desk+UP*.491)
  interior.box("marble",Vector3(1.109,.087,5.539),desk+UP*.989)
  trim.box("led",Vector3(.027,.039,5.262),desk+Vector3(-s*.527,.154,0.))
  for i in range(-16,17):
   fittings.box("oiled",Vector3(.037,.728,.066),desk+Vector3(-.529*s,.539,i*.155))
  _register(desk+Vector3(.0,1.035,.64),face)
  _model(["wooden_lantern_01","furniture/Camera_01","furniture/ceramic_vase_04","furniture/binder_notebook"][j],desk+Vector3(0,1.034,-.493),[.433,.212,.329,.074][j],face+.227)
  _model("furniture/desk_lamp_arm_01",desk+Vector3(.0,1.034,1.867),.584,face-.23,21.)
  var loc:=desk+Vector3(-.384*s,1.268,.0)
  h.action("qc_shop"+str(j),O+loc,2.434,["买大竹篓  ·  36 元","领取影展明信片","买一杯茶  ·  3 元","翻看山野手记"][j],_shop.bind(j,desk))
  # Real three-dimensional shelf stock and small suspended luminaires.
  for floor_y in [.0,L]:
   for direction:float in [-1.,1.]:
    var point:=Vector3(s*20.,floor_y,z+7.512*direction)
    var rot:=PI if direction>0 else .0
    _shelf(point,rot,j)
    _model("furniture/potted_plant_04",Vector3(s*23.289,floor_y,z+direction*6.27),1.48,.32,51.)
    for index in range(4):
     var pos:=Vector3(s*(16.71+index*1.983),floor_y,z+4.36*direction)
     fittings.cyl("soot",.018,.016,1.22,pos+UP*3.942,7)
     fittings.cyl("brz",.125,.337,.296,pos+UP*3.694,14)
     fittings.cyl("day",.287,.307,.026,pos+UP*3.689,14)
   if floor_y>0.:
    _model("outdoor_table_chair_set_01",Vector3(s*20.4,L,z-.31),.944,.166,48.)
    _body(Vector3(s*20.4,L+.454,z-.31),Vector3(1.74,.906,1.82))
    _model("furniture/desk_lamp_arm_01",Vector3(s*20.4,L+.793,z-.68),.418,face)
    h.action("qc_seat"+str(j),O+Vector3(s*19.49,L+.92,z-.31),2.431,"在窗边看天光",_sit.bind(Vector3(s*19.26,L+1.203,z-.366),Vector3(-s*2.7,L+2.628,z-2.36)))

func _register(pt:Vector3,face:float)->void:
 fittings.push_tr(pt,face)
 fittings.box("pitch",Vector3(.283,.039,.194),Vector3(0,.023,0))
 fittings.box("steel",Vector3(.062,.211,.045),Vector3(0,.126,-.022),.0,-.13)
 fittings.box("pitch",Vector3(.412,.257,.037),Vector3(.0,.265,-.03),.0,-.157)
 fittings.box("green",Vector3(.378,.228,.012),Vector3(.0,.269,-.006),.0,-.157)
 for i in 4:fittings.box("exit",Vector3(.25-i*.032,.009,.005),Vector3(-.032,.319-i*.03,.001+i*.005))
 fittings.pop()

func _shelf(p:Vector3,turn:float,j:int)->void:
 var length:=6.7
 interior.push_tr(p,turn)
 fittings.push_tr(p,turn)
 interior.box("ebony",Vector3(length,3.53,.167),Vector3(0,1.768,.07))
 for i in 6:
  var yy:=.167+i*.58
  interior.box("ash",Vector3(length,.073,.52),Vector3(0,yy,.278))
  fittings.box("rim",Vector3(length-.09,.021,.016),Vector3(0,yy-.038,.501))
  if i==5:continue
  var amount:=13 if j!=3 else 42
  for q in amount:
   var x:float=(q-(amount-1)*.5)*(length-.59)/amount
   var key:="color"+str((q*41+i*3+j)%6)
   var pos:=Vector3(x,yy+.039,.355)
   match j:
    0:
     if q%3==0:
      fittings.cyl(key,.08,.087,.273,pos,10)
      fittings.cyl("steel",.061,.064,.051,pos+UP*.272,9)
     else:
      for k in range(3):
       fittings.box("color"+str((i+q+k)%6),Vector3(.367,.078,.262),pos+UP*(k*.091+.041),rng.randf_range(-.046,.046))
    1:
     fittings.box("navy" if i%2 else "pitch",Vector3(.236,.186,.12),pos+UP*.095)
     fittings.cyl("soot",.077,.08,.106,pos+Vector3(0,.095,.033),11,0.,PI*.5)
     fittings.cyl("steel",.073,.073,.02,pos+Vector3(0,.095,.115),11,0.,PI*.5)
     fittings.cyl("green",.052,.052,.036,pos+Vector3(0,.095,.111),11,0.,PI*.5)
    2:
     var shade:="enamel" if q%2==0 else "jade"
     var ht:=rng.randf_range(.172,.31)
     fittings.cyl(shade,.138,.075,ht*.641,pos,14)
     fittings.cyl(shade,.057,.138,ht*.264,pos+UP*ht*.64,14)
     fittings.cyl(shade,.06,.055,ht*.356,pos+UP*ht*.9,14)
     fittings.cyl("gold",.062,.064,.009,pos+UP*ht*1.25,14)
    3:
     var height:=rng.randf_range(.24,.416)
     fittings.box(key,Vector3(.128,height,.248),pos+UP*height*.5)
     fittings.box("cream",Vector3(.09,.032,.012),pos+Vector3(0,height*.756,.125))
 for k in 5:interior.box("oiled",Vector3(.052,3.48,.531),Vector3(-3.31+k*1.655,1.747,.274))
 fittings.pop()
 interior.pop()
 _body(p+Vector3(0,1.769,.27).rotated(UP,turn),Vector3(length,3.582,.533),turn)

func _shop(j:int,pt:Vector3)->void:
 var account=h.market.account
 var answer:=""
 match j:
  0:answer=account.buy(1,1,"晴川汇 · 望山户外")
  1:
   if order==1:
    order=2
    bag.hide()
    h.label("qc_shop1",LAB)
    h.label("qc_desk","交付照片  ·  16 元")
    h.hud.show_toast("已取件，沿中庭走到正门前的服务台交件",4.)
    h.sound("click",O+pt)
    return
   answer="明信片  ·  青石涧   这张山景可在地图上找到"
   h.sit(O+pt+Vector3(.0,1.49,-1.264),O+pt+Vector3(.0,1.124,.0))
  2:answer=account.buy(2,2,"晴川汇 · 晴瓷")
  3:
   answer="晴川书店  ·  西山道全长约 9.9 公里，北岭步道约 1.2 公里"
   h.sit(O+pt+Vector3(-1.04,1.649,-.662),O+pt+Vector3(0.,1.108,-.496))
 h.hud.show_toast(answer,3.46)

func _sit(eye:Vector3,target:Vector3)->void:
 h.sit(O+eye,O+target)

func _exhibition()->void:
 # Keep the same photographs in the map and in the gallery.
 for j in 6:
  var id:int=[0,1,3,4,6,7][j]
  var key:="show%d"%id
  var path:="res://assets/scenery/%02d.bin"%(101+id)
  var x:=(j-2.5)*6.622
  var at:=Vector3(x,L+2.063,-36.425)
  if FileAccess.file_exists(path):
   var image:=Image.new()
   if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
    image.generate_mipmaps()
    var frame:=_paint(key,"ffffff",.97)
    frame.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    frame.albedo_color=Color("dad9d6")
    frame.albedo_texture=ImageTexture.create_from_image(image)
    frame.emission_enabled=false
    frame.emission=Color.WHITE
    frame.emission_texture=frame.albedo_texture
    frame.emission_energy_multiplier=.414
    frame.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    photo_materials.append(frame)
    polished.card(key,at,Vector3.RIGHT,UP,2.539,1.428)
    if id==1:
     polished.card(key,Vector3(-21.,1.052,-26.54),Vector3.FORWARD,Vector3.RIGHT,.161,.104)
  else:
   _photo(polished,id%4,at,5.078,2.852,0.,true)
  interior.box("ebony",Vector3(5.452,3.221,.138),at-Vector3.BACK*.109)
  trim.box("cream",Vector3(5.391,3.161,.019),at-Vector3.BACK*.021)
  trim.box("day",Vector3(1.53,.058,.182),at+UP*1.911+Vector3.BACK*.512)
  fittings.box("soot",Vector3(2.327,.316,.042),at+Vector3(0.,-1.848,-.042))
  fittings.box("gold",Vector3(.12,.026,.592),at+Vector3(.0,1.937,.219))
  fittings.box("gold",Vector3(.099,.385,.099),at+Vector3(.0,1.782,-.072))
  _tag("%02d    /    "%(j+1)+str(west.Sites.STOPS[id][0]),at+Vector3(.0,-1.848,.05),.151,IVORY)
  h.action("qc_picture"+str(j),O+at-UP*.36,3.25,"看照片 · "+str(west.Sites.STOPS[id][0]),_sit.bind(at+Vector3(.0,-.08,3.513),at))
 # Airy, suspended brass and enamel leaves in a rising spiral.
 mobile=Node3D.new()
 mobile.name="SpiralLeaves"
 mobile.position=Vector3(.0,12.376,-14.62)
 add_child(mobile)
 var metal:=Geo.new(m)
 for j in 91:
  var a:=j*.234
  var r:=3.514+1.74*pow(cos(a*.47),2.)
  var v:=Vector3(cos(a)*r,-5.73+j*.098,sin(a)*r)
  var dir:=Vector3(-sin(a),.36+.23*cos(a*2.1),cos(a)).normalized()
  var wing:=Vector3(cos(a),.63,sin(a)).normalized()
  var c:="gold" if j%3 else "enamel"
  metal.tri(c,v-dir*.931,v+wing*.408,v+dir*.971)
  metal.tri("brz" if j%2 else "cream",v-dir*.931,v+dir*.971,v-wing*.418-UP*.394)
  metal.cyl_between("rim",v-dir*.497,v+dir*.85,.021,6)
  metal.cyl_between("steel",v,Vector3(v.x,8.427,v.z),.006,4)
 metal.commit(mobile,"LeafSwarm",false).visibility_range_end=103.
 for side:float in [-1.,1.]:
  _light(Vector3(side*5.,11.68,-17.),14.,2.84)
  _light(Vector3(side*10.33,L+3.9,-33.778),12.,2.94)

var plumes:Array[Node3D]=[]
func _square()->void:
 _floor(-88.,96.,.611,31.75,.0,"tile")
 for i in range(-11,12):
  trim.box("wetstone",Vector3(.195,.024,31.13),Vector3(8.*i,-.007,16.18))
 for i in range(1,4):
  trim.box("wetstone",Vector3(184.,.023,.215),Vector3(4.,-.005,8.*i))
 for i in range(-39,40):
  var x:float=i*2.24
  if absf(x)<7.:continue
  trim.cyl("steel",.09,.092,.638,Vector3(x,0.,31.27),12)
  trim.cyl("cream",.093,.094,.041,Vector3(x,.524,31.27),12)
  trim.cyl("soot",.112,.147,.073,Vector3(x,.0,31.27),12)
 for side:float in [-1.,1.]:
  for i in 4:
   var center:=Vector3(side*(15.0+i*18.),0.,23.6 if i%2==0 else 12.)
   var width:=8.771 if i>0 else 6.61
   _body(center+UP*.238,Vector3(width+.16,.476,2.788))
   interior.box("basalt",Vector3(width,.419,2.729),center+UP*.217)
   interior.box("ebony",Vector3(width-.42,.046,2.42),center+UP*.419)
   for j in [-1.,1.]:
    trim.box("wetstone",Vector3(.24,.111,2.783),center+Vector3(j*(width*.5-.117),.419,0.))
    interior.box("wetstone",Vector3(width,.118,.537),center+Vector3(0.,.411,j*1.148))
    for k in 4:
     trim.box("ash",Vector3(width-.4,.049,.122),center+Vector3(0.,.489,j*(.961+k*.139)))
    var base:=center+Vector3(j*width*.29,.386,.0)
    _oak(base,"round" if i%2 else "poplar",rng.randf_range(.78,1.055),rng.randf()*TAU,212.)
    _body(base+UP*1.61,Vector3(.35,3.22,.362))
   for j in 5:
    var pos:=center+Vector3((j-2)*width*.174,.424,rng.randf_range(-.318,.318))
    _model("shrub_03" if j%2 else "shrub_01",pos,rng.randf_range(.576,1.07),j*2.49,32.)
   if i==0:
    h.action("qc_bench"+str(side),O+center+Vector3(.0,.66,1.198),1.968,"坐下看街景",_sit.bind(center+Vector3(0.,1.278,1.439),Vector3(side*2.,2.31,40.)))
   var v:=Vector3(side*(12.38+i*18.),0.,5.43)
   trim.box("soot",Vector3(1.93,3.237,.26),v+UP*1.637)
   _body(v+UP*1.637,Vector3(1.93,3.237,.26))
   _photo(polished,(i if side<0. else 5-i),v+Vector3(0.,1.872,.138),1.765,2.599)
   _tag(["山野系列    /    01","以物为诗    /    02","晴川影展    /    03","生活图鉴    /    04"][i],v+Vector3(.0,.335,.143),.131)
   trim.box("day",Vector3(1.771,.021,.034),v+Vector3(.0,.511,.157))
   trim.box("gold",Vector3(1.954,.043,.278),v+UP*3.262)
  # A pair of reflecting pools. Only eight low fountain spouts are animated.
  var pt:=Vector3(side*13.5,0.,16.)
  interior.box("basalt",Vector3(7.95,.214,3.65),pt+UP*.107)
  _body(pt+UP*.13,Vector3(7.95,.26,3.65))
  if not pool:
   pool=ShaderMaterial.new()
   pool.shader=preload("res://shaders/arcade_pool.gdshader")
   series.append(pool)
   m["waterlens"]=pool
   _paint("aerated","bcdedf",.124,.23,.227)
  polished.card("waterlens",pt+UP*.266,Vector3.RIGHT,Vector3.FORWARD,3.775,1.625)
  for j in [-1.,1.]:
   trim.box("wetstone",Vector3(7.986,.111,.238),pt+Vector3(0.,.271,j*1.736))
   trim.box("wetstone",Vector3(.276,.107,3.256),pt+Vector3(j*3.856,.27,0.))
   trim.box("day",Vector3(7.44,.015,.056),pt+Vector3(0.,.287,j*1.632))
  for j in 4:
   var jet:=Node3D.new()
   jet.position=pt+Vector3((j-1.5)*1.8,.264,0.)
   add_child(jet)
   var g:=Geo.new(m)
   for k in 7:
    var dy:=rng.randf_range(.63,1.39)
    var axis:=Vector3.RIGHT.rotated(UP,k*TAU/7.)
    var u:=Vector3.ZERO
    for n in range(1,10):
     var a:=n/9.
     var to:=axis*a*(.145+.066*dy)+UP*4.*a*(1.-a)*dy
     if n<6 or n%2:g.cyl_between("aerated",u,to,.004+(10-n)*.0017,4)
     u=to
   g.commit(jet,"Jet",false).visibility_range_end=47.
   plumes.append(jet)
  _light(pt+UP*.83,5.3,.93,Color("9bbdda"))

const DESK:=Vector3(.0,.0,-5.43)
const LAB:="领取影展明信片"
const TASK:="接送件单  ·  16 元"
func _retail()->void:
 # The collection point is on the axis of the court. Neither side blocks the moving stairs.
 var pt:=DESK
 _body(pt+UP*.523,Vector3(3.86,1.045,1.264))
 interior.box("ash",Vector3(3.83,.949,1.203),pt+UP*.519)
 interior.box("lime",Vector3(3.911,.099,1.273),pt+UP*1.036)
 for i in 44:
  fittings.box("oiled",Vector3(.04,.965,.037),pt+Vector3((i-21.5)*.084,.527,.612))
 trim.box("rim",Vector3(3.816,.056,.034),pt+Vector3(0.,.16,.644))
 _tag("服 务 台    /    INFORMATION",pt+Vector3(.0,.602,.66),.171)
 _register(pt+Vector3(-.836,1.092,.04),0.)
 _model("furniture/binder_notebook",pt+Vector3(.48,1.092,.09),.076,.296)
 _model("furniture/ceramic_vase_04",pt+Vector3(1.418,1.089,.0),.413)
 for s:float in [-1.,1.]:
  trim.cyl("gold",.014,.015,2.39,pt+Vector3(s*1.44,3.462,.0),8)
 interior.box("green",Vector3(4.138,.913,.203),pt+UP*3.449)
 _tag("1F     服务台   ·   寄 存",pt+Vector3(0.,3.452,.108),.252,IVORY)
 _tag("2F     西 山 影 展     ↑",pt+Vector3(0.,3.452,-.109),.246,IVORY,PI)
 _light(pt+UP*3.02,5.47,1.43)
 h.action("qc_desk",O+pt+Vector3(.0,1.28,.49),2.71,TASK,_mission)
 bag=_parcel(Vector3(-20.92,1.042,-27.93))
 bag.hide()
 pack=_parcel(pt+Vector3(.169,1.113,.16))
 pack.hide()

func _parcel(at:Vector3)->Node3D:
 var g:=Geo.new(m)
 g.box("cream",Vector3(.388,.146,.263),Vector3(.0,.074,.0))
 g.box("green",Vector3(.041,.15,.268),Vector3(-.04,.077,.0))
 g.box("green",Vector3(.39,.151,.031),Vector3(.0,.077,.03))
 g.box("enamel",Vector3(.092,.007,.093),Vector3(.096,.152,-.06))
 var v:=g.commit(self,"PrintOrder",false)
 v.position=at
 v.visibility_range_end=32.
 return v

func _mission()->void:
 if order==1:
  h.hud.show_toast("从服务台面向扶梯，左手尽头「光阴摄影」取件",4.)
 elif order==2:
  var reply:String=h.market.account._commit("影展照片已交到服务台    +16 元",16,"晴川汇 · 送件")
  h.hud.show_toast(reply,4.)
  order=-1
  pack.show()
  h.label("qc_desk",TASK)
  h.sound("click",O+DESK)
 else:
  order=1
  bag.show()
  pack.hide()
  h.label("qc_shop1","拿走包好的影展照片")
  h.label("qc_desk","查看送件单")
  h.hud.show_toast("去一楼左侧第二间「光阴摄影」取件，送回这里得 16 元",5.3)
  h.sound("click",O+DESK)

var wet:=-1.
func _light_cycle()->void:
 var hour:float=h.main.daylight.hour
 var dusk:=1.-smoothstep(5.56,7.38,hour)+smoothstep(17.43,19.4,hour)
 var drizzle:=1. if h.world.weather==3 else (.21 if h.world.weather==2 else 0.)
 if absf(dusk-last_day)<.018 and drizzle==wet:return
 last_day=dusk
 wet=drizzle
 for a in series:
  a.set_shader_parameter("evening",dusk)
  if a.shader==preload("res://shaders/arcade_glass.gdshader"):a.set_shader_parameter("rain",wet)
 for pair in illumination:pair[0].emission_energy_multiplier=pair[1]*lerpf(.76,1.273,dusk)
 for v in lights:v.light_energy=float(v.get_meta("gain"))*lerpf(.91,1.346,dusk)
 for a in photo_materials:a.emission_energy_multiplier=lerpf(.32,.493,dusk)

var _cool:=0.
var _contacts:=0.
var _nearby:=false
var people
func _process(dt:float)->void:
 _cool-=dt
 if _cool>0.:return
 var p:Vector3=h.player.global_position-O
 _light_cycle()
 if p.length_squared()>125.*125.:
  _cool=1.57
  awake=false
  return
 awake=true
 time+=minf(dt,.077)
 mobile.rotation.y=time*.041+.084*sin(time*.125)
 if absf(p.x)<52. and p.z> -7.:
  for i in plumes.size():
   plumes[i].scale.y=.576+.274*sin(time*2.87+i*1.1)+.203*sin(time*4.09+i*.49)
 _contacts-=dt
 if _contacts<=.0:
  if not people:people=h.get_node_or_null("CityPeople")
  _nearby=false
  if people and people.has_method("near_door"):
   _nearby=people.near_door(O+Vector3(-4.,.0,.15),3.,3.44) or people.near_door(O+Vector3(4.,.0,.15),3.,3.44)
  _contacts=.143

func _physics_process(dt:float)->void:
 var player:PlayerController=h.player
 var p:=player.global_position-O
 if absf(p.x)>36. or absf(p.z)>43.:
  if open_fraction<=.0:return
 var passing:bool=p.y<3.35 and absf(p.x)<7.04 and absf(p.z)<(6.3 if is_open else 5.436)
 var want:=passing or (_nearby and awake)
 if want!=is_open:
  is_open=want
  if absf(p.z)<7.99 and absf(p.x)<8.3:h.sound("click",O+Vector3(4.*signf(p.x),2.87,.12))
 var value:=move_toward(open_fraction,1. if want else .0,dt*(2.65 if want else 1.267))
 if open_fraction!=value:
  open_fraction=value
  var gap:=smoothstep(0.,1.,value)*1.688
  for arr in doors:
   arr[0].collision_layer=0 if want or value>.28 else 1
   arr[0].position=arr[1]+Vector3.RIGHT*gap*arr[2]

func _backdrop()->void:
 # A relief of the profile of the actual western ridge, each layer offset in depth.
 var wood:=Vector3(0.,2.639,-36.221)
 interior.box("green",Vector3(43.,5.298,.4),wood)
 for i in range(-77,78):
  trim.box("ash",Vector3(.193,5.18,.058),wood+Vector3(.273*i,0.,.231))
 var sun:=Vector3(.0,3.5,-35.917)
 trim.cyl("rim",1.022,1.022,.088,sun,64,.0,PI*.5)
 for j in 4:
  var prev:Vector3
  for i in range(171):
   var x:float=(i-85)*.1232
   var height:float=west.height(-5100.+x*139.,-1214.-j*106.)
   var at:=Vector3(x,clampf(.33+height*.0173-.741*j,.124,4.293),-35.702+j*.227)
   var foot:=Vector3(x,.04,at.z)
   if i:
    var key:String=["gold","green","brz","basalt"][j]
    trim.quad(key,prev,at,foot,Vector3(prev.x,.04,at.z))
    trim.cyl_between("led",at,prev,.011,4)
   prev=at
 for side:float in [-1.,1.]:
  var shelf:=Vector3(15.599*side,.0,-35.334)
  interior.box("pitch",Vector3(8.154,4.71,.37),shelf+UP*2.48)
  _photo(polished,(3 if side>0 else 0),shelf+Vector3(0.,2.48,.192),7.989,4.576,.0,true)
  _body(shelf+UP*1.3,Vector3(8.4,2.6,.64))
  for dx in [-3.845,.0,3.84]:
   _model("furniture/potted_plant_04",shelf+Vector3(dx,.0,.947),1.71,.32,39.)
  var base:=Vector3(8.41*side,0.,-22.09)
  for i in 4:
   var p:=base+Vector3(0.,.0,i*3.783)
   var r:=.624 if i%2==0 else .42
   interior.cyl("marble",r,r*.773,.447,p,24)
   trim.cyl("gold",r+.002,r+.003,.035,p+UP*.36,24)
   _body(p+UP*.286,Vector3(r*1.455,.61,r*1.48))
   _model("shrub_03" if i%2==0 else "shrub_01",p+UP*.378,1.143 if i%2==0 else .684,i,36.)
  _light(Vector3(side*5.74,3.985,-32.495),9.75,1.864)
