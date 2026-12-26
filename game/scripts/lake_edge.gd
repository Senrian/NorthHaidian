extends Node3D
## Yu Lake has a flat rendered waterline and a 198-sided shore. All plant
## coordinates are in metres in a local frame, +Z into the water and +X
## parallel to the bank. The original collision boundary stays untouched.
const BANK=preload("res://shaders/lake_edge_bank.gdshader")
const BLOOM=preload("res://shaders/lake_edge_bloom.gdshader")
const CONTACT=preload("res://shaders/lake_edge_contact.gdshader")
const WASH=preload("res://shaders/lake_edge_wash.gdshader")
const FLOCK=preload("res://assets/wild_flock.res")
const LAKE:=Vector2(-978.,-1980.)
const RADIUS:=Vector2(219.,137.)
const WATER:=.102
const UP:=Vector3.UP
const NORTH:=-934.4
const SOUTH:=-1012.9
const SECTORS:=16
const COLUMNS:=264
const FLY_RANGE:=13.5
# The two future landings and both existing causeways stay clear.
const PASSAGES:=[Vector2(-926.,-1.),Vector2(-1023.,1.)]
const PATCHES:=[
    Vector2(NORTH,-1.),Vector2(SOUTH,1.),
    Vector2(-946.2,-1.),Vector2(-966.4,-1.),Vector2(-991.7,-1.),
    Vector2(-1048.3,-1.),Vector2(-1061.4,-1.),Vector2(-1116.4,-1.),
    Vector2(-878.9,-1.),Vector2(-814.1,-1.),Vector2(-789.2,-1.),
    Vector2(-818.3,1.),Vector2(-855.8,1.),Vector2(-928.2,1.),
    Vector2(-951.1,1.),Vector2(-965.2,1.),Vector2(-1001.7,1.),
    Vector2(-1033.3,1.),Vector2(-1069.2,1.),Vector2(-1156.3,1.)
]
const PERCHES:=[
    [Vector3(.106,.774,-.198),Vector3(-.145,.185,1.382),38.],
    [Vector3(-.291,.822,-.267),Vector3(.302,.219,1.543),42.]
]
var h
var rng:=RandomNumberGenerator.new()
var bank:=ShaderMaterial.new()
var plant:=ShaderMaterial.new()
var contact:=ShaderMaterial.new()
var wash:=ShaderMaterial.new()
var frames:Array[Transform3D]=[]
var insect:=Node3D.new()
var body:MeshInstance3D
var left:MeshInstance3D
var right:MeshInstance3D
var circles:Array[MeshInstance3D]=[]
var ages:=PackedFloat32Array()
var clock:=0.
var last_weather:=-1
var openness:=-1.
var scan:=0.
var site:=-1
var wave_index:=0
var touch:=false

# Direct indexed strips keep petals, veins, stalks, and pollen in one surface.
# Vertex alpha selects the tissue in the shader. UV2 carries age or the
# position from which each petal can uncurl at daybreak.
class Batch:
    var points:=PackedVector3Array()
    var normal:=PackedVector3Array()
    var tint:=PackedColorArray()
    var uv:=PackedVector2Array()
    var extra:=PackedVector2Array()
    var indices:=PackedInt32Array()
    # A second index buffer reuses the same vertices at distance. The fan
    # outline survives while duckweed, pollen and folded midribs drop out.
    var outline:=PackedInt32Array()
    func silhouette(a:int,b:int,c:int)->void:
        outline.append(a)
        outline.append(b)
        outline.append(c)
    func broad(k:int)->void:
        for j:int in [0,2,4]:
            var a:=k+j*3
            var d:=k+mini(j+2,5)*3
            silhouette(a,d,d+2)
            silhouette(a,d+2,a+2)
    func v(p:Vector3,n:Vector3,c:Color,u:Vector2=Vector2.ZERO,e:Vector2=Vector2.ZERO)->void:
        points.append(p)
        normal.append(n)
        tint.append(c)
        uv.append(u)
        extra.append(e)
    func tri(a:int,b:int,c:int)->void:
        indices.append(a)
        indices.append(b)
        indices.append(c)
    func quad(a:int,b:int,c:int,d:int)->void:
        tri(a,b,c)
        tri(c,d,a)
    func mesh(mat:Material)->ArrayMesh:
        var data:=[]
        data.resize(Mesh.ARRAY_MAX)
        data[Mesh.ARRAY_VERTEX]=points
        data[Mesh.ARRAY_NORMAL]=normal
        data[Mesh.ARRAY_COLOR]=tint
        data[Mesh.ARRAY_TEX_UV]=uv
        data[Mesh.ARRAY_TEX_UV2]=extra
        data[Mesh.ARRAY_INDEX]=indices
        var m:=ArrayMesh.new()
        var lods:={}
        if not outline.is_empty():lods[.012]=outline
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
        m.surface_set_material(0,mat)
        return m

static func install(hub)->Node3D:
    var edge:=new()
    edge.name="YuLakeEdge"
    edge.h=hub
    hub.add_child(edge)
    edge._build()
    return edge

func _build()->void:
    var start:=Time.get_ticks_msec()
    bank.shader=BANK
    plant.shader=BLOOM
    contact.shader=CONTACT
    wash.shader=WASH
    for pair in [["gravel","gravel_floor_02"],["litter","brown_mud_leaves_01"]]:
        var stem:String="res://assets/yard/"+pair[1]
        bank.set_shader_parameter(pair[0],load(stem+"_Diffuse.jpg"))
        bank.set_shader_parameter(pair[0]+"_n",load(stem+"_nor_gl.jpg"))
    for key in ["gravel","gravel_n"]:
        wash.set_shader_parameter(key,bank.get_shader_parameter(key))
    rng.seed=270608
    for piece in SECTORS:_strip(piece)
    _gardens()
    _orchard_verge()
    _darter()
    _surface_insect()
    for i in 2:
        h.action("bank_watch"+str(i),frames[i]*Vector3(.0,.526,.309),2.97,"蹲下看睡莲",_watch.bind(i))
    _weather()
    print("[Yu Lake] ",frames.size()," inlets and two observation points · ",Time.get_ticks_msec()-start," ms")

func _instance(parent:Node3D,label:String,mesh:Mesh,at:Vector3,reach:float,shade:=true)->MeshInstance3D:
    var part:=MeshInstance3D.new()
    part.name=label
    part.mesh=mesh
    part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    part.position=at
    part.visibility_range_end=reach
    part.visibility_range_end_margin=reach*.094
    part.extra_cull_margin=.093
    if not shade:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)
    return part

func _direction(angle:float)->Vector3:
    return Vector3(cos(angle),0.,sin(angle))

func _frame(t:float)->Transform3D:
    var v:=Vector2.from_angle(t)
    var point:=LAKE+RADIUS*v
    var along:=Vector2(-v.y,v.x)*RADIUS
    return Transform3D(Basis(UP,-along.angle()),Vector3(point.x,0.,point.y))

func _strip(piece:int)->void:
    var bank_geo:=Batch.new()
    var stones:=Batch.new()
    var margin:=Batch.new()
    var first_growth:=Batch.new()
    var fringe:=Batch.new()
    var fringe_rng:=RandomNumberGenerator.new()
    fringe_rng.seed=84291+piece
    var scatter:=RandomNumberGenerator.new()
    scatter.seed=702713+piece
    var origin:=_frame(TAU*(piece+.5)/SECTORS).origin
    var last_clear:=false
    var near_spot:=false
    var until_next:=rng.randi_range(3,12)
    for j in COLUMNS+1:
        var index:=(piece*COLUMNS+j)%(SECTORS*COLUMNS)
        var t:=TAU*index/(SECTORS*COLUMNS)
        var xf:=_frame(t)
        var p:=xf.origin-origin
        var inward:=xf.basis.z
        var x:=xf.origin.x
        var clear:=absf(x+1090.)>3.23 and absf(x+901.)>2.54
        if xf.origin.z<LAKE.y:near_spot=absf(x-NORTH)<5.5
        else:near_spot=absf(x-SOUTH)<5.5
        # Match the bridge deck under its outer plank. Shorter silt tongues
        # around the ramps leave the whole deck above the beach.
        var gap:=minf(absf(x+1090.)-3.28,absf(x+901.)-2.61)
        for passage in PASSAGES:
            if signf(xf.origin.z-LAKE.y)==passage.y:gap=minf(gap,absf(x-passage.x)-1.54)
        var pier:=smoothstep(-.2,2.15,gap)
        var macro:=sin(67.*t+1.86*sin(23.*t))
        var finger:=cos(153.*t-.68*sin(81.*t))
        var bite:=sin(t*457.+2.81)+.61*cos(t*797.+1.26)+.39*sin(1231.*t)
        var width:=1.449+.378*macro+.251*finger+.154*bite
        var shore:=.379+(.169*macro+.115*finger+.063*bite)*pier
        shore=clampf(shore,.159,.798)
        if near_spot:shore*=.823
        var rise:=.132+.012*macro+.008*bite
        rise=lerpf(.118,maxf(.122,rise),pier)
        var k:=bank_geo.points.size()
        var n:=(UP-.128*inward).normalized()
        var sand:=Color(1.,1.,1.,0.)
        bank_geo.v(p-inward*width-UP*.029,n,sand,Vector2(.0,0.))
        bank_geo.v(p-inward*width*.511+UP*(.037+.01*finger+.011*bite),n,sand,Vector2(.13,0.))
        bank_geo.v(p-inward*width*.165+UP*(rise-.024),n,sand,Vector2(.319,0.))
        bank_geo.v(p+inward*.034+UP*rise,UP,sand,Vector2(.519,0.))
        var lip:=p+inward*shore+UP*(.109+.003*bite+.003*macro)
        bank_geo.v(lip,(UP+.134*inward).normalized(),sand,Vector2(.97,0.))
        bank_geo.v(lip+inward*(.261+.076*finger)-UP*.071,(UP+.219*inward).normalized(),sand,Vector2(1.,0.))
        var run:=.261+.076*finger
        var edge:=shore+clampf((lip.y-WATER)/.071,.0,1.)*run
        var wetline:=p+inward*edge+UP*(WATER+.00073)
        var distance:=.167*macro+.143*finger+.039*bite
        var k2:=margin.points.size()
        margin.v(wetline-inward*.057,UP,sand,Vector2(-.057,distance))
        margin.v(wetline+inward*(.811+distance),UP,sand,Vector2(.811+distance,distance))
        if clear and last_clear:
            margin.quad(k2-2,k2,k2+1,k2-1)
            for i in 5:
                bank_geo.quad(k+i-6,k+i,k+i+1,k+i-5)
        last_clear=clear
        until_next-=1
        if clear and pier>.82 and j<COLUMNS and (near_spot or until_next<0):
            # Put each pebble on the interpolated profile. Grit accumulates
            # in the hollows and larger broken stones enclose the spits.
            until_next=rng.randi_range(3,16)
            var tangent:=xf.basis.x
            var count:=rng.randi_range(3,7) if near_spot else rng.randi_range(2,4)
            var band:=rng.randi_range(1,3)
            for l in count:
                var at:=band if l>0 and rng.randf()<.59 else rng.randi_range(1,3)
                var u:=rng.randf()
                var a:=bank_geo.points[k+at].lerp(bank_geo.points[k+at+1],u)
                var wet:=lerpf(bank_geo.uv[k+at].x,bank_geo.uv[k+at+1].x,u)
                var r:=rng.randf_range(.022,.073)
                if l==0 and (not near_spot or absf(x-(NORTH if xf.origin.z<LAKE.y else SOUTH))>1.04 and j%4==0):
                    r=rng.randf_range(.093,.274)
                var pos:=a+tangent*rng.randf_range(-.128,.125)-UP*minf(.028,r*.288)
                _pebble(stones,pos,r,wet)
        if clear and j<COLUMNS and absf(x-(NORTH if xf.origin.z<LAKE.y else SOUTH))<18.12:
            _margin_patch(fringe,bank_geo,k,fringe_rng,xf,index)
        if not clear or pier<.82 or j>=COLUMNS:continue
        var safe:=not near_spot or absf(x-(NORTH if xf.origin.z<LAKE.y else SOUTH))>.707
        if safe and scatter.randf()<(1. if near_spot else .077):
            var elevation:=.748+.259*finger+.181*macro
            var pos:=wetline
            if scatter.randf()<.55:
                pos=bank_geo.points[k+1].lerp(bank_geo.points[k+2],scatter.randf())
            if near_spot:_sedge(fringe,pos,scatter,elevation,true)
            else:_sedge(first_growth,pos,scatter,elevation)
        if near_spot and scatter.randf()<.52:
            _wrack(first_growth,wetline+inward*scatter.randf_range(.126,.453),scatter)
    _instance(self,"Alluvium",bank_geo.mesh(bank),origin,285.,false)
    if not stones.points.is_empty():_instance(self,"Shingle",stones.mesh(bank),origin,62.)
    if not first_growth.points.is_empty():_instance(self,"YoungSedges",first_growth.mesh(plant),origin,58.,false)
    _instance(self,"Silts",margin.mesh(wash),origin,71.,false)
    if not fringe.points.is_empty():_instance(self,"MeadowEdge",fringe.mesh(plant),origin,34.,false)

func _pebble(b:Batch,p:Vector3,r:float,wet:float)->void:
    var axis:=_direction(rng.randf()*TAU)
    var cross:=axis.cross(UP)
    var tint:=Color("695a48").lerp(Color("bbb8aa"),rng.randf())
    if rng.randf()<.284:tint=tint.lerp(Color("655e52"),.626)
    var width:=rng.randf_range(.575,.928)
    var height:=rng.randf_range(.404,.842)
    var lean:=rng.randf_range(-.24,.24)
    var k:=b.points.size()
    var steps:=10 if r>.088 else 6
    var u:=Vector2(wet,.0)
    var mid:=p+axis*r*lean*.27
    b.v(mid+UP*r*height,UP,tint,u)
    for j in steps:
        var a:=TAU*(j+rng.randf_range(-.17,.17))/steps
        var dx:=cos(a)
        var dz:=sin(a)
        var out:=axis*dx+cross*dz*width
        var normal:=(axis*dx+cross*dz/width).normalized()
        var stone:=out*r*rng.randf_range(.839,1.12)
        var upper:=mid+stone*rng.randf_range(.514,.828)+UP*r*height*(.688+lean*dx)
        b.v(upper,(normal*.73+UP).normalized(),tint,u)
        b.v(p+stone+UP*r*height*(.082+lean*dx),normal,tint.darkened(.091),u)
        b.v(p+stone*.712-UP*r*height*.836,(normal-UP*.74).normalized(),tint.darkened(.214),u)
        var a0:=k+1+3*j
        var a1:=k+1+3*((j+1)%steps)
        b.tri(k,a0,a1)
        b.quad(a0,a0+1,a1+1,a1)
        b.quad(a0+1,a0+2,a1+2,a1+1)


func _water_lilies(style:int)->Array:
    var b:=Batch.new()
    var shadow:=Batch.new()
    var pink:=style!=1
    var petals:=Color("e4779a") if pink else Color("e4b79e")
    var size:=rng.randf_range(.092,.116)
    _lily(b,shadow,Vector3.ZERO,size,petals,false)
    var bud:=Vector3(-.379,.0,.19) if pink else Vector3(-.386,.0,-.249)
    _lily(b,shadow,bud,size*.717,Color("d77890") if pink else Color("eabfb0"),true)
    var taken:=[Vector3(0.,0.,size),Vector3(bud.x,bud.z,.054)]
    if style==2:
        _lily(b,shadow,Vector3(-.723,.0,-.209),.084,Color("e8a7ad"),false)
        taken.append(Vector3(-.723,-.209,.087))
    # Larger rosettes crowd in on the outside; a channel stays clear on
    # local +X for a dragonfly's dipping run. No coplanar overlapping pads.
    for i in 134:
        var x:=rng.randf_range(-1.037,.227)
        var z:=rng.randf_range(-.547,.528)
        var r:=rng.randf_range(.103,.214) if i<37 else rng.randf_range(.061,.129)
        if x+r>.379 or Vector2((x+.27)/.877,z/.59).length()>.988:continue
        var good:=true
        for q:Vector3 in taken:
            if Vector2(q.x-x,q.y-z).length()<(q.z+r)*.986:
                good=false
                break
        if not good:continue
        taken.append(Vector3(x,z,r))
        _lily_pad(b,shadow,Vector3(x,0.,z),r)
    # Rafts of duckweed gather in little eddies, with pairs of daughter fronds.
    for i in 9:
        var anchor:=Vector3(rng.randf_range(-1.13,.16),0.,rng.randf_range(-.566,.595))
        for j in rng.randi_range(11,26):
            var p:=anchor+_direction(rng.randf()*TAU)*rng.randf_range(.047,.239)
            var radius:=rng.randf_range(.0041,.0093)
            var col:=Color("697b2e").lerp(Color("b3c850"),rng.randf())
            var a:=rng.randf()*TAU
            _duckweed(b,p,a,radius,col)
            if rng.randf()<.484:
                _duckweed(b,p+_direction(a)*radius*1.33,a+.77,radius*.656,col.lightened(.087))
    return [b.mesh(plant),shadow.mesh(contact)]

func _contact(b:Batch,center:Vector3,d:Vector3,side:Vector3,r:float)->void:
    var k:=b.points.size()
    var p:=Vector3(center.x,.00177,center.z)
    for q in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
        b.v(p+(d*q.x+side*q.y)*r*1.142,UP,Color.WHITE,q*1.091)
    b.quad(k,k+1,k+2,k+3)

func _lily_pad(b:Batch,shadow:Batch,p:Vector3,r:float)->void:
    var aged:=rng.randf()
    var seed:=rng.randf()*TAU
    var d:=_direction(seed)
    var side:=d.cross(UP)*rng.randf_range(.889,.993)
    var color:=Color("375535").lerp(Color("75883d"),rng.randf())
    color=color.lerp(Color("98823c"),smoothstep(.781,1.,aged)*.56)
    color.a=.1
    var traits:=Vector2(aged,seed)
    var center:=p+UP*rng.randf_range(.0064,.0113)
    var steps:=32 if r>.122 else 24
    var slit:=rng.randf_range(.092,.227)
    var cup:=rng.randf_range(.026,.089)
    var k:=b.points.size()
    _contact(shadow,center,d,side,r)
    b.v(center,UP,color,Vector2.ZERO,traits)
    for j in steps+1:
        var a:=lerpf(slit,TAU-slit,float(j)/steps)
        var q:=Vector2.from_angle(a)
        var axis:=d*q.x+side*q.y
        # The basal lobes tuck in on either side of the petiole.
        var lobe:=1.-.183*pow(maxf(.0,q.x),9.)
        var rim:=lobe*(.985+.032*sin(3.*a+seed)+.018*sin(9.*a+seed)+.009*cos(15.*a))
        var bend:=cup*(.92+.506*cos(3.*a+seed)+.215*cos(7.*a))+.024*cos(a-.6)
        var m:=Vector3(-axis.x*bend,.528,-axis.z*bend)
        b.v(center+axis*r*.59+UP*r*bend*.242,(UP-axis*.054).normalized(),color,q*.59,traits)
        b.v(center+axis*r*rim+UP*r*bend,m.normalized(),color,q,traits)
        if j>0:
            var a0:=k+1+2*(j-1)
            if j%2==0:b.silhouette(k,a0-1,a0+3)
            b.tri(k,a0,a0+2)
            b.quad(a0,a0+1,a0+3,a0+2)

func _duckweed(b:Batch,p:Vector3,a:float,r:float,col:Color)->void:
    var d:=_direction(a)
    var side:=d.cross(UP)
    var k:=b.points.size()
    col.a=.411
    var base:=p+UP*rng.randf_range(.0024,.0042)
    b.v(base,UP,col.darkened(.22))
    for j in 6:
        var q:=Vector2.from_angle(TAU*j/6.)
        b.v(base+(d*q.x+side*q.y*.712)*r+UP*.00069,UP,col,q)
        b.tri(k,k+1+j,k+1+(j+1)%6)

func _lily(b:Batch,shadow:Batch,root:Vector3,size:float,petals:Color,bud:bool)->void:
    var height:=size*(.523 if bud else .149)
    var heart:=root+UP*height
    _contact(shadow,root,Vector3.RIGHT,Vector3.BACK,size*.684)
    _stem(b,root-UP*.028,heart+UP*.005,size*.069,Color("5d7134"),.54)
    for layer in 4:
        var count:int=[5,9,8,6][layer] if not bud else [4,5,5,0][layer]
        for i in count:
            var t:=TAU*(i+.094*layer)/count+rng.randf_range(-.097,.097)
            var axis:=_direction(t)
            var side:=axis.cross(UP)
            var reach:float=[.854,1.,.827,.542][layer]
            var rise:float=[.151,.344,.543,.641][layer]
            var width:float=[.198,.238,.196,.149][layer]
            if bud:
                reach=[.239,.156,.084,.043][layer]
                rise=[.655,.771,.877,.916][layer]
                width*=.771
            reach*=size*rng.randf_range(.887,1.105)
            rise*=size*rng.randf_range(.854,1.116)
            width*=size*rng.randf_range(.851,1.062)
            var twist:=rng.randf_range(-.37,.32)
            var tip:=petals.lerp(Color("fff2dd"),.123*layer+rng.randf_range(-.109,.18))
            var throat:=Color("faeed4")
            if layer==0:
                throat=Color("76823a")
                tip=Color("926e55") if bud else Color("c48776")
            var start:=heart+UP*(layer-1)*.019*size
            var k:=b.points.size()
            b.broad(k)
            for j in 6:
                var u:=j/5.
                var w:=width*(.048+.952*pow(maxf(0.,sin(PI*pow(u,.837))),.77))
                var horizontal:=reach*(.102+.899*u)+(.21*size*sin(u*PI) if bud else .0)
                var vertical:=rise*(.927*u*u+.073*u) if not bud else rise*u
                var slope:=atan2(rise*(.073+1.854*u),reach) if not bud else atan2(rise,reach+.21*PI*size*cos(PI*u))
                var n:=UP*cos(slope)-axis*sin(slope)
                var center:=start+axis*horizontal+UP*vertical+side*(twist*size*u*u*.285)
                var color:=throat.lerp(tip,smoothstep(.083,.991,u))
                color.a=.257
                for l in 3:
                    var x:=float(l-1)
                    var p:=center+side*w*x+n*w*(.217*x*x+twist*x)
                    var normal:=(n-side*(.318*x+twist)).normalized()
                    b.v(p,normal,color,Vector2(x,u),Vector2(p.x-root.x,p.z-root.z))
                if j>0:
                    var m:=k+3*(j-1)
                    b.quad(m,m+3,m+4,m+1)
                    b.quad(m+1,m+4,m+5,m+2)
    if bud:return
    var bowl:=heart+UP*.123*size
    _pollen(b,bowl,size*.153,Color("deb240"),.561)
    for j in 27:
        var axis:=_direction(j*2.4)
        var d:=float(j)/27.
        var base:=heart+axis*size*(.109+.105*d)
        var fil:=bowl+axis*size*(.079+.221*d)+UP*size*rng.randf_range(.077,.171)
        var gold:=Color("ffcf40").lerp(Color("d38b17"),d)
        _stem(b,base,fil,.011*size,gold,.561,3)
        _pollen(b,fil,.021*size,gold,.561)

func _pollen(b:Batch,p:Vector3,r:float,color:Color,kind:float)->void:
    var k:=b.points.size()
    color.a=kind
    b.v(p+UP*r*.757,UP,color)
    b.v(p-UP*r*.691,-UP,color.darkened(.169))
    for j in 6:
        var d:=_direction(TAU*j/6.)
        b.v(p+d*r,d,color)
        var a:=k+2+j
        var c:=k+2+(j+1)%6
        b.tri(k,a,c)
        b.tri(k+1,c,a)
        if r>.004:b.silhouette(k,a,c)

func _stem(b:Batch,p:Vector3,top:Vector3,r:float,color:Color,kind:=1.,sides:=5)->void:
    var dir:=(top-p).normalized()
    var right_axis:=dir.cross(Vector3.BACK)
    if right_axis.length_squared()<.03:right_axis=dir.cross(Vector3.RIGHT)
    right_axis=right_axis.normalized()
    var front:=right_axis.cross(dir)
    color.a=kind
    var k:=b.points.size()
    for j in sides:
        var q:=Vector2.from_angle(TAU*j/sides)
        var d:=right_axis*q.x+front*q.y
        b.v(p+d*r,d,color.darkened(.101))
        b.v(top+d*r*.818,d,color)
        var a:=k+2*j
        var c:=k+2*((j+1)%sides)
        b.quad(a,c,c+1,a+1)
        if r>.0021 and j%2==0:
            b.silhouette(a,c,c+1)
            b.silhouette(a,c+1,a+1)


# Edge vegetation has a different growth habit from the tall reed beds.
# A fan of sword leaves, sagittate leaves on stalks, or a spire of small
# flowers all use curved strips with a folded midrib and tapered ends.
func _bank_herb(style:int)->ArrayMesh:
    var b:=Batch.new()
    var green:=Color("6e8238")
    var amber:=Color("937847")
    for j in 36:
        var angle:=j*2.4+rng.randf_range(-.29,.28)
        var d:=_direction(angle)
        var span:=rng.randf_range(.013,.16)
        var height:=rng.randf_range(.234,.519)
        var reach:=rng.randf_range(.081,.367)
        var color:=Color("4f682f").lerp(Color("a6aa4b"),rng.randf())
        var p:=d*span-UP*.093
        if style==0:
            height+=.118
            reach*=.733
            d=_direction((PI if j%2==1 else 0.)+rng.randf_range(-.86,.854))
        if style==1:height*=.543
        if j%8==2:
            color=amber.lerp(Color("b6a16b"),rng.randf())
            reach*=1.122
            height*=.583
        var tip:=p+UP*height+d*reach
        var control:=p+UP*(height*.744+reach*.64)+d*reach*.119
        var width:=rng.randf_range(.007,.018)
        _ribbon(b,p,control,tip,d.cross(UP),width,color,.748,true)
    match style:
        0:
            for j in 3:
                var d:=_direction(2.4*j)
                var p:=d*.069-UP*.061
                var top:=d*(.13+j*.058)+UP*(.591-.064*j)
                _stem(b,p,top,.0063,green)
                var node:=p.lerp(top,.67)
                _ribbon(b,node,node+UP*.147+d*.052,node+UP*.192+d*.077,d.cross(UP),.017,green,.748,false)
                var head:=top+UP*.046
                _ribbon(b,top-UP*.032,top+d*.041,head,d.cross(UP),.021,Color("909b3e"),.748,false)
                _stem(b,top,head,.0053,green)
                if j<2:_iris(b,head,.066,j*1.26)
                else:
                    var tip:=head+UP*.067
                    _ribbon(b,head-UP*.026,head+d*.016,tip,d.cross(UP),.016,Color("e2b235"),.878,false)
                    _ribbon(b,head-UP*.026,head-d*.016,tip,d.cross(UP),.016,Color("f0cd57"),.878,false)
        1:
            for j in 12:
                var d:=_direction(j*2.4)
                var a:=d*.072-UP*.088
                var r:=rng.randf_range(.052,.098)
                var p:=a+d*rng.randf_range(.032,.214)+UP*rng.randf_range(.241,.447)
                var q:=p+d*r*.87+UP*r*1.43
                var col:=Color("467233").lerp(Color("99a84d"),rng.randf())
                _stem(b,a,p,r*.047,green)
                _ribbon(b,p,p.lerp(q,.434)+UP*r*.45,q,d.cross(UP),r*.404,col,.748,false)
                for flip:float in [-1.,1.]:
                    var end:=p+d.cross(UP)*r*.592*flip-UP*r*.674-d*r*.209
                    _ribbon(b,p+UP*r*.267,p.lerp(end,.461)+d*r*.211,end,d,r*.278,col,.748,false)
            for j in 2:
                var d:=_direction(j*PI)
                var a:=d*.038-UP*.046
                var p:=a+UP*(.504-.09*j)+d*.105
                _stem(b,a,p,.0044,green)
                for level in 3:
                    for k in 3:
                        var node:=a.lerp(p,.78+.106*level)
                        var axis:=_direction(TAU*k/3.+j+.91*level)
                        var head:=node+axis*(.044-.008*level)+UP*.022
                        _stem(b,node,head,.00167,green,1.,3)
                        _floret(b,head,axis,.0195-.002*level,3,Color("f6f1de"))
        2:
            for j in 5:
                var d:=_direction(j*2.387)
                var a:=d*.084-UP*.081
                var p:=a+d*rng.randf_range(.037,.158)+UP*rng.randf_range(.551,.826)
                _stem(b,a,p,.0046,Color("817040"))
                for k in 13:
                    var axis:=_direction(2.38*k+j)
                    var n:=a.lerp(p,.196+.041*k)
                    _ribbon(b,n,n+axis*.045+UP*.051,n+axis*(.121-.004*k)+UP*.039,axis.cross(UP),.015,green,.748,false)
                for k in 18:
                    var axis:=_direction(2.414*k+j)
                    var n:=a.lerp(p,.694+.0178*k)
                    var head:=n+axis*(.0131-.00042*k)+UP*.013
                    var shade:=Color("a8487d").lerp(Color("e496bb"),rng.randf())
                    _stem(b,n,head,.0028,Color("923651"),1.,3)
                    _floret(b,head,axis,rng.randf_range(.009,.015)*(1.-.023*k),5,shade)
    return b.mesh(plant)

func _ribbon(b:Batch,a:Vector3,control:Vector3,c:Vector3,side:Vector3,width:float,color:Color,kind:float,blade:bool)->void:
    var k:=b.points.size()
    var curl:=rng.randf_range(-.401,.358)
    b.broad(k)
    for j in 6:
        var t:=j/5.
        var center:=a.lerp(control,t).lerp(control.lerp(c,t),t)
        var tangent:=(control-a).lerp(c-control,t).normalized()
        var axis:=side.rotated(tangent,curl*t)
        var normal:=axis.cross(tangent).normalized()
        if normal.y<0. and kind<.84:normal=-normal
        var breadth:=1.-pow(t,1.73) if blade else pow(maxf(.0,sin(PI*t)),.624)
        var w:=width*(.014+.986*breadth)
        var col:=color.darkened(.147*(1.-t)) if blade else color
        if not blade and kind>.84:
            col=col.lerp(Color("f0c836"),.571*(1.-smoothstep(.0,.378,t)))
        col.a=kind
        for i in 3:
            var x:=float(i-1)
            var p:=center+axis*w*x+normal*absf(x)*w*.244
            b.v(p,(normal-axis*x*.253).normalized(),col,Vector2(x,t))
        if j>0:
            var m:=k+3*(j-1)
            b.quad(m,m+3,m+4,m+1)
            b.quad(m+1,m+4,m+5,m+2)

func _iris(b:Batch,p:Vector3,r:float,turn:float)->void:
    for j in 3:
        var axis:=_direction(turn+TAU*j/3.)
        var side:=axis.cross(UP)
        var knee:=p+axis*.537*r+UP*.28*r
        var tip:=p+axis*r*.992-UP*.373*r
        _ribbon(b,p,knee+UP*r*.159,tip,side,r*.398,Color("ecc034"),.879,false)
        _ribbon(b,p+UP*.002,knee+UP*r*.115,p+axis*r*.831-UP*r*.072,side,r*.161,Color("d58a1a"),.879,false)
        _ribbon(b,p,p+UP*r*.487+axis*r*.096,p+UP*r*.567+axis*r*.538,side,r*.196,Color("fce29a"),.879,false)
        var next:=_direction(turn+TAU*(j+.5)/3.)
        _ribbon(b,p,p+UP*r*.421+next*r*.048,p+UP*r*.724+next*r*.278,next.cross(UP),r*.168,Color("f6d44d"),.879,false)
    _pollen(b,p+UP*r*.228,r*.141,Color("e4a422"),.898)

func _floret(b:Batch,p:Vector3,d:Vector3,r:float,count:int,color:Color)->void:
    var normal:=(d+UP*.74).normalized()
    var side:=d.cross(UP)
    var cross:=side.cross(normal)
    color.a=.893
    for j in count:
        var axis:=side*cos(j*TAU/count)+cross*sin(j*TAU/count)
        var w:=axis.cross(normal)*r*(.599 if count==3 else .406)
        var center:=p+axis*r*.611+normal*r*.231
        var end:=p+axis*r+normal*r*.344
        var m:=b.points.size()
        b.v(p,normal,color.darkened(.163))
        b.v(center-w,normal,color,Vector2(-1.,.612))
        b.v(center+w,normal,color,Vector2(1.,.612))
        b.v(end-w*.561,normal,color,Vector2(-.5,1.))
        b.v(end+w*.561,normal,color,Vector2(.5,1.))
        b.tri(m,m+1,m+2)
        b.quad(m+1,m+3,m+4,m+2)
        b.silhouette(m,m+3,m+4)
    _pollen(b,p+normal*r*.193,r*.249,Color("e8bb37") if count==3 else Color("eb9eaf"),.88)


func _gardens()->void:
    var plants:Array[ArrayMesh]=[]
    var beds:Array=[]
    for i in 3:
        rng.seed=612078+i*105
        beds.append(_water_lilies(i))
        plants.append(_bank_herb(i))
    for i in PATCHES.size():
        rng.seed=801287+i*233
        var anchor:Vector2=PATCHES[i]
        var t:=acos((anchor.x-LAKE.x)/RADIUS.x)*anchor.y
        var frame:=_frame(t)
        frames.append(frame)
        var group:=Node3D.new()
        group.name="Inlet"+str(i)
        group.transform=frame
        add_child(group)
        if i<2:
            # The near flowers turn their centres towards daylight. Keep an
            # open wedge between the two beds in front of each camera.
            var side:=1. if i==0 else -1.
            var turn:=0. if i==0 else PI
            var heart:=Vector3(-.456,.0,1.431) if i==0 else Vector3(.588,.0,1.466)
            _raft(group,beds[i],heart,turn,1.)
            _raft(group,beds[2],Vector3(1.018*side,0.,2.031),turn+PI+.187,.873)
            _raft(group,beds[1-i],Vector3(-1.826*side,0.,2.567),turn-.32,1.066)
            _raft(group,beds[0],Vector3(.227*side,0.,3.557),turn+.59,.912)
            _raft(group,beds[2],Vector3(2.834*side,0.,4.17),turn-.917,1.037)
            _raft(group,beds[1],Vector3(-3.641*side,0.,1.846),turn+PI+.173,.901)
            _raft(group,beds[1-i],Vector3(3.701*side,0.,1.35),turn+PI,.799)
            _herb(group,plants[1],.819*side,.476,.748)
            _herb(group,plants[0],-.938*side,.248,.831)
            for j in 15:
                var d:=(1. if j%2==0 else -1.)*rng.randf_range(1.251,4.811)
                _herb(group,plants[rng.randi_range(0,2)],d,rng.randf_range(-.38,.78),rng.randf_range(.641,1.141))
        else:
            # Satellite stands vary in length, heading and spacing. The lake
            # stays open towards both causeways and the two ferry approaches.
            var n:=rng.randi_range(2,5)
            var drift:=rng.randf_range(-.48,.53)
            for j in n:
                var d:=j-(n-1)*.5
                var x:=d*rng.randf_range(1.731,1.964)
                var z:=maxf(1.711,rng.randf_range(2.028,3.517)+drift*d)
                _raft(group,beds[rng.randi_range(0,2)],Vector3(x,0.,z),rng.randf()*TAU,rng.randf_range(.678,1.138))
            for j in rng.randi_range(4,9):
                var x:=rng.randf_range(-3.066,3.142)
                _herb(group,plants[rng.randi_range(0,2)],x,rng.randf_range(-.35,.77),rng.randf_range(.692,1.074))

func _raft(group:Node3D,bed:Array,p:Vector3,yaw:float,size:float)->void:
    for i in 2:
        var instance:=_instance(group,"LilyPads" if i==0 else "Underleaf",bed[i],p+UP*WATER,38. if i==0 else 14.,i==0)
        instance.rotation.y=yaw
        instance.scale=Vector3(size,1.,size)

func _herb(group:Node3D,mesh:Mesh,x:float,z:float,size:float)->void:
    var instance:=_instance(group,"Marsh",mesh,Vector3(x,.092,z),33.)
    instance.rotation.y=rng.randf()*TAU
    instance.scale=Vector3.ONE*size

# One common insect for twenty inlets. Its local +X is the direction of
# flight, with the tip of the abdomen 38 mm behind the wing joint.
const TRAIL:=[
    Vector3(-.541,.286,.071),Vector3(.0,.176,.0),
    Vector3(.454,.314,.291),Vector3(1.11,.436,.411),
    Vector3(.576,.322,1.23),Vector3(-.822,.406,.977),
    Vector3(-.677,.211,.392),Vector3(-.203,.184,.129),
    Vector3(.431,.229,.28),Vector3(.632,.488,.117),
    Vector3(-.813,.387,.345)
]
const TAIL:=Vector3(-.0383,.0,.0)

func _darter()->void:
    var parts:Dictionary=FLOCK.get_meta("parts")
    insect.name="Darter"
    insect.visible=false
    add_child(insect)
    body=_instance(insect,"DarterBody",parts.darter,Vector3.ZERO,16.,false)
    right=_instance(body,"Forewings",parts.wing,Vector3.ZERO,16.,false)
    left=_instance(body,"Hindwings",parts.wing_left,Vector3.ZERO,16.,false)
    ages.resize(4)
    for i in 4:
        var ring:=_instance(insect,"Ripples",parts.ripple,Vector3.ZERO,16.,false)
        ring.visible=false
        circles.append(ring)
        ages[i]=5.

func _watch(i:int)->String:
    var frame:=frames[i]
    var row:Array=PERCHES[i]
    h.sit(frame*row[0],frame*row[1])
    h.player.camera.fov=row[2]
    if _flying():
        if site!=i:_move_to(i)
        elif clock>2.3:_move_to(i)
    if h.world.weather==1:return "叶缘泛黄，花已经谢了。"
    if h.world.weather==3:return "雨点落在浮叶间。"
    if h.world.time_index==2:return "天黑了，睡莲也合起了花瓣。"
    return ""

func _weather()->void:
    var mode:int=h.world.weather
    if mode!=last_weather:
        last_weather=mode
        var damp:=1. if mode==3 else (.731 if mode==2 else 0.)
        bank.set_shader_parameter("rain",damp)
        wash.set_shader_parameter("rain",damp)
        plant.set_shader_parameter("rain",damp)
        plant.set_shader_parameter("autumn",1. if mode==1 else .0)
    var hour:float=h.main.daylight.hour
    var light:=smoothstep(5.55,8.75,hour)*(1.-smoothstep(16.54,19.02,hour))
    if mode==3:light*=.419
    if mode==1 or h.world.time_index==2:light=0.
    if absf(openness-light)>.003:
        openness=light
        plant.set_shader_parameter("open_flower",light)

func _flying()->bool:
    return h.world.weather!=1 and h.world.weather!=3 and h.world.time_index!=2

func _move_to(active:int)->void:
    _surface_life.visible=false
    site=active
    insect.visible=site>=0
    if site<0:return
    var offset:=Vector3(.176,WATER,1.306)
    if site==1:offset=Vector3(-.053,WATER,1.617)
    insect.transform=frames[site]*Transform3D(Basis.IDENTITY,offset)
    for i in circles.size():
        circles[i].visible=false
        ages[i]=5.
    touch=false
    clock=.758
    body.rotation=Vector3(.0,.071,.0)
    _flight(.0)
    insect.reset_physics_interpolation()

func _nearest()->void:
    var camera:=get_viewport().get_camera_3d()
    var eye:Vector3=camera.global_position if camera else h.player.global_position
    var active:=-1
    if _flying():
        var best:=FLY_RANGE*FLY_RANGE
        for i in frames.size():
            var d:=frames[i].origin.distance_squared_to(eye)
            if site==i:d*=.68
            if d<best:
                active=i
                best=d
    if active!=site:_move_to(active)

func _process(delta:float)->void:
    scan-=delta
    if scan<=0.:
        _weather()
        _nearest()
        scan=.157
    if site>=0:
        var dt:=minf(delta,.094)
        var steps:=maxi(1,ceili(dt/.031))
        for k in steps:_flight(dt/steps)
        if site<2:_pond_motion(dt)

func _circle(tip:Vector3)->void:
    var j:=wave_index
    wave_index=(j+1)%circles.size()
    var ring:=circles[j]
    ring.position=Vector3(tip.x,.00131,tip.z)
    ring.transparency=.094
    ages[j]=0.

func _flight(dt:float)->void:
    clock=fposmod(clock+dt,TRAIL.size()*1.113)
    var t:=clock/1.113
    var j:=floori(t)
    var f:=t-j
    var a:Vector3=TRAIL[j]
    var b:Vector3=TRAIL[(j+1)%TRAIL.size()]
    var advance:=smoothstep(.079,.807,f)
    var p:=a.cubic_interpolate(b,TRAIL[posmod(j-1,TRAIL.size())],TRAIL[(j+2)%TRAIL.size()],advance)
    var speed:=.011*sin(8.611*clock)
    p+=Vector3(.012*cos(11.6*clock),speed,.008*sin(13.32*clock))
    var dip:=0.
    if j==1 or j==7:
        # A short series of abdominal touches. The thorax stays above the
        # plane and each ring starts at the transformed tip, never its pivot.
        for hit:float in [.109,.455,.821]:
            if j==7 and hit>.6:continue
            dip=maxf(dip,1.-smoothstep(.021,.143,absf(f-hit)))
    var yaw:=atan2(a.z-b.z,b.x-a.x)
    var turn:=lerp_angle(body.rotation.y,yaw,1.-exp(-12.92*dt))
    var pitch:=.089+.045*sin(clock*9.44)+.479*dip
    var bank_angle:=.067*cos(clock*17.)+.174*sin(yaw-turn)
    body.rotation=Vector3(bank_angle,turn,pitch)
    var tail:=body.basis*TAIL
    p.y=lerpf(p.y,-tail.y-.00013,dip)
    body.position=p
    var tip:=p+tail
    if tip.y<.00085 and not touch:
        touch=true
        _circle(tip)
    elif tip.y>.029:touch=false
    right.rotation.x=.397*sin(126.68*clock)
    left.rotation.x=-right.rotation.x
    for i in circles.size():
        if ages[i]>1.243:continue
        ages[i]+=dt
        var u:=ages[i]
        var ring:=circles[i]
        ring.visible=u<1.243
        ring.scale=Vector3.ONE*(.018+.264*sqrt(u))
        ring.transparency=.119+.881*smoothstep(.083,1.213,u)

# First growth between the larger tussocks. Each blade is a bent strip,
# including a sprinkling of overwintered straw in the green rosettes.
func _sedge(b:Batch,p:Vector3,s:RandomNumberGenerator,vigor:float,fine:=false)->void:
    var rush:=s.randf()<.27
    var angle:=s.randf()*TAU
    var lean:=_direction(angle)*s.randf_range(.04,.121)
    var count:=s.randi_range(9,23)
    var green:=Color("65752f").lerp(Color("9d9f46"),s.randf())
    for j in count:
        var dir:=_direction(angle+2.4*j)
        var width:=s.randf_range(.0033,.0087)*vigor
        var origin:=p+dir*s.randf_range(.009,.082)-UP*.044
        var height:=s.randf_range(.084,.28)*vigor
        var slant:=s.randf_range(.035,.296)
        if rush:
            slant*=.461
            height*=1.27
        var col:=green.lerp(Color("485824"),s.randf()*.63)
        if s.randf()<.238:
            col=Color("a48855").lerp(Color("debe83"),s.randf())
            height*=.629
        col.a=.735
        if fine:
            var grass_len:=sqrt(height*height+slant*slant)*1.131
            var bend:=clampf(atan2(slant,height)*1.91+.217,.549,2.866)
            _bent_sedge(b,origin,dir,grass_len,width*.717,bend,sin(angle+1.257*j)*.943,col.darkened(.17))
            continue
        var normal:=(dir+UP*.514).normalized()
        var k:=b.points.size()
        var side:=dir.cross(UP)*width
        var reach:=dir*slant+lean*.41
        var joint:=origin+UP*(.748*height+.288*slant)+reach*.346
        var end:=origin+UP*height+reach
        b.v(origin-side,normal,col.darkened(.224),Vector2(-1.,.0))
        b.v(origin+side,normal,col.darkened(.224),Vector2(1.,.0))
        b.v(joint-side*.71,normal,col,Vector2(-1.,.52))
        b.v(joint+side*.71,normal,col,Vector2(1.,.52))
        b.v(end,(normal+UP).normalized(),col.lightened(.081),Vector2(0.,1.))
        b.quad(k,k+2,k+3,k+1)
        b.tri(k+2,k+4,k+3)

func _wrack(b:Batch,p:Vector3,s:RandomNumberGenerator)->void:
    # Flat willow leaves and small drifts of duckweed catch beside the sedges.
    var d:=_direction(s.randf()*TAU)
    var side:=d.cross(UP)
    var count:=s.randi_range(18,42)
    p.y=WATER
    for i in count:
        var pos:=p+d*s.randf_range(-.219,.264)+side*s.randf_range(-.084,.117)
        var tint:=Color("727a2f").lerp(Color("aec458"),s.randf())
        _duckweed(b,pos,s.randf()*TAU,s.randf_range(.0036,.0088),tint)
    var shade:=Color("ad733a").lerp(Color("c9b163"),s.randf())
    shade.a=.433
    var k:=b.points.size()
    var span:=s.randf_range(.05,.118)
    var w:=s.randf_range(.007,.011)
    for i in 5:
        var t:=i*.25
        var point:=p+d*t*span+side*w*sin(t*PI)+UP*(.004+.008*t*t)
        var a:=w*(.064+.933*sin(t*PI))
        b.v(point-side*a,UP,shade,Vector2(-1.,t))
        b.v(point-UP*.0014,UP,shade.lightened(.112),Vector2(0.,t))
        b.v(point+side*a,UP,shade,Vector2(1.,t))
        if i<4:
            var j:=k+i*3
            b.quad(j,j+3,j+4,j+1)
            b.quad(j+1,j+4,j+5,j+2)

# The bank cross section above remains authoritative. Root individual
# leaves on its interpolated faces instead of guessing an elevation from
# the lake ellipse. The second index buffer keeps only folded silhouettes.
func _bent_sedge(b:Batch,p:Vector3,dir:Vector3,length0:float,width:float,arch:float,roll:float,col:Color)->void:
    var side:=dir.cross(UP)
    var tilt:=.104+.173*absf(roll)
    var k:=b.points.size()
    for i in 6:
        var u:=i*.2
        var angle:=tilt+u*arch
        var out:=(cos(tilt)-cos(angle))*length0/arch
        var lift:=(sin(angle)-sin(tilt))*length0/arch
        var point:=p+dir*out+UP*lift+side*(.121*roll*length0*u*u)
        var tangent:=dir*sin(angle)+UP*cos(angle)
        var lateral:=side.rotated(tangent,roll*(u-.153))
        var normal:=lateral.cross(tangent).normalized()
        var w:=width*(1.-.985*pow(u,1.679))
        var leaf:=col.darkened(.213*(1.-u)).lerp(Color("a49a59"),.216*pow(u,4.))
        leaf.a=.751
        b.v(point-lateral*w,normal,leaf,Vector2(-1.,u))
        b.v(point+lateral*w,normal,leaf.lightened(.036),Vector2(1.,u))
        if i==0:continue
        var head:=k+2*i
        b.quad(head-2,head,head+1,head-1)
        if i==3 or i==5:
            var tail:=head-(6 if i==3 else 4)
            b.silhouette(tail,head,head+1)
            b.silhouette(tail,head+1,tail+1)

func _panicle(b:Batch,p:Vector3,dir:Vector3,vigor:float,s:RandomNumberGenerator)->void:
    # Reed grass bears uneven lateral sprays. Each husk is a small folded
    # lozenge and each bearing stem is rooted in the preceding node.
    var side:=dir.cross(UP)
    var scale0:=s.randf_range(.766,1.109)*vigor
    var bend:=dir*s.randf_range(.031,.179)*scale0
    var height:=s.randf_range(.326,.481)*scale0
    var node:=p+UP*(height*.661)+bend*.29
    var crown:=p+UP*height+bend
    _stem(b,p,node,.00155,Color("637238"),.977,3)
    var bract:=Color("967947").lerp(Color("c0a87c"),s.randf())
    var start:=node
    for j in 7:
        var u:=(j+1)/7.
        var tip:=node.lerp(crown,u)+UP*(sin(u*PI)*.021*scale0)
        _stem(b,start,tip,.00104,Color("93904e"),.977,3)
        var branch:=_direction(2.399*j+s.randf_range(-.188,.188))
        var reach:=branch*scale0*(.045-.026*u)+UP*scale0*(.043-.019*u)
        var end:=tip+reach
        var twig:=(tip-start).cross(side).normalized()*.00081
        var c:=bract
        c.a=.897
        var a:=b.points.size()
        b.v(tip-twig,UP,c)
        b.v(tip+twig,UP,c)
        b.v(end,UP,c)
        b.tri(a,a+1,a+2)
        for l in 4:
            var spread:=branch.rotated(UP,1.931*l)
            var v:=tip.lerp(end,.246+.245*l)
            var axis:=(spread*.493+UP*.913+dir*.296).normalized()
            var span:=scale0*s.randf_range(.012,.026)
            var wing:=axis.cross(spread).normalized()*span*.128
            var mid:=v+axis*span*.48
            var normal:=spread.lerp(UP,.396).normalized()
            var k:=b.points.size()
            b.v(v,normal,c.darkened(.147),Vector2(0.,.0))
            b.v(mid-wing,normal,c,Vector2(-1.,.48))
            b.v(mid+wing,normal,c,Vector2(1.,.48))
            b.v(v+axis*span,normal,c.lightened(.146),Vector2(0.,1.))
            b.tri(k,k+1,k+2)
            b.tri(k+1,k+3,k+2)
        start=tip

func _volunteers(b:Batch,p:Vector3,s:RandomNumberGenerator,vigor:float,dye:Color)->void:
    # A small patch of pale, five-petalled flowers among the dark foliage.
    # Keep the stem and petals in one draw and in the same wind field.
    var axis:=_direction(s.randf()*TAU)
    var base:=p-UP*.013
    var knee:=base+UP*.082*vigor+axis*.021*vigor
    var end:=base+UP*s.randf_range(.156,.234)*vigor+axis*.058*vigor
    _stem(b,base,knee,.0025,Color("475e32"),.961,4)
    _stem(b,knee,end,.00229,Color("78813b"),.961,4)
    for j in 4:
        var dir:=axis.rotated(UP,j*2.39)
        var foot:=base.lerp(knee,.237+.184*j)
        var tip:=foot+(dir*.068+UP*.037)*vigor
        # A quadratic leaf with a raised midrib. Avoid the shared flower
        # generator's RNG so existing pad, herb and dragonfly poses persist.
        var flank:=dir.cross(UP)
        var normal:=(UP-dir*.217).normalized()
        var col:=Color("4b6c36").lerp(Color("879343"),s.randf()*.537)
        col.a=.734
        var k:=b.points.size()
        for i in 5:
            var u:=.25*i
            var center:=foot.lerp(tip,u)+UP*(.024*vigor*sin(u*PI))
            var w:=.0136*vigor*pow(maxf(.0,sin(u*PI)),.672)
            b.v(center-flank*w,normal,col,Vector2(-1.,u))
            b.v(center+UP*w*.25,normal,col.lightened(.059),Vector2(0.,u))
            b.v(center+flank*w,normal,col,Vector2(1.,u))
            if i:
                var m:=k+i*3
                b.quad(m-3,m,m+1,m-2)
                b.quad(m-2,m+1,m+2,m-1)
        b.silhouette(k+1,k+6,k+8)
        b.silhouette(k+6,k+13,k+8)
    for j in 3:
        var face:=axis.rotated(UP,j*2.32)
        var point:=knee.lerp(end,.56+.206*j)
        var head:=point+(UP*.019+face*.031)*vigor
        _stem(b,point,head,.00129,Color("758147"),.967,3)
        _floret(b,head,face,s.randf_range(.009,.0147)*vigor,5,dye)

func _tussock(b:Batch,p:Vector3,s:RandomNumberGenerator,vigor:float,lean:float)->void:
    var shade:=Color("395737").lerp(Color("808e3f"),s.randf()*.813)
    var amount:=s.randi_range(9,15)
    for i in amount:
        var d:=_direction(lean+s.randf_range(-2.47,2.47))
        var root:=p+d*s.randf_range(.005,.051)*vigor-UP*.023
        var length0:=s.randf_range(.172,.426)*vigor
        var width:=s.randf_range(.0026,.0068)*vigor
        var arch:=s.randf_range(.938,2.717)
        var roll:=s.randf_range(-1.04,1.04)
        var col:=shade.lerp(Color("85944b"),s.randf()*.36)
        if i%9==3:
            col=col.lerp(Color("b39861"),.729)
            arch+=.397
            length0*=.761
        _bent_sedge(b,root,d,length0,width,arch,roll,col)

func _margin_patch(b:Batch,ground:Batch,k:int,s:RandomNumberGenerator,frame:Transform3D,index:int)->void:
    var north:=frame.origin.z<LAKE.y
    var x:=frame.origin.x
    var offset:=absf(x-(NORTH if north else SOUTH))
    if offset>(18.11 if north else 13.8):return
    # Leave both docks, the approach to their signs and the two low
    # lily cameras clear even at the full amplitude of the grass motion.
    if offset<.583 or absf(x-(-925.74 if north else -1023.))<2.122:return
    var drift:=.47+.236*sin(x*1.706)+.151*sin(x*4.26+1.5)+.103*cos(x*.647)
    if s.randf()>drift+.138:return
    var allowance:=smoothstep(.583,1.721,offset)
    var vigor:=s.randf_range(.731,1.18)*lerpf(.448,1.,allowance)
    var inward:=frame.basis.z
    var bearing:=atan2(inward.z,inward.x)
    var band:=s.randi_range(1,3)
    var root:=ground.points[k+band].lerp(ground.points[k+band+1],s.randf_range(.123,.843))
    _tussock(b,root,s,vigor,bearing)
    if allowance>.721 and s.randf()<.319:
        _panicle(b,root-UP*.011,_direction(bearing+s.randf_range(-.721,.948)),vigor,s)
    if allowance>.216 and drift>.464 and s.randf()<.447:
        var dye:=Color("bdc9d4") if sin(x*.86)>.067 else Color("e5dabe")
        var pos:=ground.points[k+1].lerp(ground.points[k+2],s.randf_range(.046,.936))
        _volunteers(b,pos,s,vigor,dye)
    if index%3==1 and drift>.343:
        var patch:=ground.points[k+2].lerp(ground.points[k+3],s.randf())
        _tussock(b,patch,s,vigor*.652,bearing+s.randf_range(-.867,.938))

func _orchard_verge()->void:
    # The road follows the 233 x 151 metre cycle loop, fourteen metres
    # behind the waterline. Plant on both shoulders, never across it.
    var s:=RandomNumberGenerator.new()
    s.seed=901477
    var base:=Vector3(-935.,0.,-2126.)
    var b:=Batch.new()
    var beds:=[
        Vector3(-944.32,-2133.07,1.81),Vector3(-939.42,-2132.62,1.11),
        Vector3(-930.31,-2132.24,1.32),Vector3(-923.13,-2132.17,2.21),
        Vector3(-943.62,-2124.25,2.37),Vector3(-939.2,-2122.28,1.12),
        Vector3(-939.03,-2117.91,1.27),Vector3(-930.76,-2118.92,.823),
        Vector3(-922.47,-2121.11,1.428),Vector3(-921.13,-2115.47,1.345)
    ]
    for j in beds.size():
        var bed:Vector3=beds[j]
        for i in s.randi_range(6,11):
            var x:=bed.x+s.randf_range(-bed.z,bed.z)
            var z:=bed.y+s.randf_range(-.523,.528)*(1. if j<4 else 1.57)
            if z< -2133.243:continue
            # The west market stall needs a dry, walkable area on every side.
            if absf(x+940.)<2.67 and z< -2125.33:continue
            var distance0:=absf(x+935.)
            if distance0<1.611 or (z< -2130. and distance0<2.94):continue
            var path_x:=lerpf(-935.,-925.74,clampf((z+2133.94)/20.91,.0,1.))
            if absf(x-path_x)<1.427 or absf(x+925.74)<1.89:continue
            var loop:=LAKE.y-151.*sqrt(1.-pow((x-LAKE.x)/233.,2.))
            if absf(z-loop)<3.279:continue
            var lake_z:=LAKE.y-RADIUS.y*sqrt(1.-pow((x-LAKE.x)/RADIUS.x,2.))
            if z>lake_z-1.775:continue
            var vigor:=s.randf_range(.619,1.147)
            var p:=Vector3(x,.0,z)-base
            _tussock(b,p,s,vigor,s.randf_range(-PI,PI))
            if s.randf()<.345:
                _panicle(b,p-UP*.008,_direction(s.randf()*TAU),vigor,s)
            if s.randf()<.456:
                var tint:Color=[Color("d6d8c0"),Color("b2bfda"),Color("dac180")][j%3]
                _volunteers(b,p,s,vigor,tint)
    if not b.points.is_empty():
        _instance(self,"OrchardEdge",b.mesh(plant),base,36.,false)


# One small water strider shares the two observation coves. A brief
# backwards stroke of its middle legs is followed by a longer glide.
# Only two faint dimples remain where the feet pushed against the water.
const STILL_POOL:=[
    Vector2(.096,.871),Vector2(.268,1.163),Vector2(.431,1.063),
    Vector2(.362,.819),Vector2(.045,.969),Vector2(.124,1.257),
    Vector2(.381,1.334),Vector2(.238,1.046),Vector2(.06,.928)
]
var _surface_life:=Node3D.new()
var _skater:MeshInstance3D
var _legs:Array[MeshInstance3D]=[]
var _dimples:Array[MeshInstance3D]=[]
var _skate_time:=.0
var _skate_phase:=-1

func _surface_insect()->void:
    _surface_life.name="StillPool"
    _surface_life.visible=false
    add_child(_surface_life)
    var b:=Batch.new()
    var dark:=Color("352c21")
    var ochre:=Color("ac8547")
    var joint:=Vector3(.002,.0053,.0)
    _stem(b,joint,Vector3(-.015,.0058,.0),.00217,dark,.981,7)
    _stem(b,joint+UP*.0021,Vector3(-.013,.0075,.0),.00058,ochre,.981,4)
    _stem(b,joint,Vector3(.009,.0051,.0),.0023,dark,.981,7)
    _pollen(b,Vector3(.0097,.005,.0),.00246,dark,.976)
    for side:float in [-1.,1.]:
        var shoulder:=Vector3(.006,.005,side*.0016)
        var knee:=Vector3(.012,.0068,side*.0039)
        _stem(b,shoulder,knee,.00062,dark,.981,4)
        _stem(b,knee,Vector3(.015,.00043,side*.0062),.00049,dark,.981,3)
        var hip:=Vector3(-.004,.0054,side*.0014)
        var heel:=Vector3(-.019,.0064,side*.0121)
        _stem(b,hip,heel,.00072,dark,.981,4)
        _stem(b,heel,Vector3(-.033,.00031,side*.0148),.00059,dark,.981,3)
    _skater=_instance(_surface_life,"WaterStrider",b.mesh(plant),Vector3.ZERO,8.7,false)
    var parts:Dictionary=FLOCK.get_meta("parts")
    for side:float in [-1.,1.]:
        var limb:=Batch.new()
        var joint0:=Vector3(.0028,.0071,side*.014)
        var tip:=Vector3(-.007,.00036,side*.032)
        _stem(limb,joint,joint0,.00078,dark,.98,4)
        _stem(limb,joint0,tip,.00056,dark,.98,3)
        _legs.append(_instance(_skater,"ScullingLeg",limb.mesh(plant),Vector3.ZERO,8.7,false))
        var ring:=_instance(_surface_life,"Dimple",parts.ripple,Vector3.ZERO,8.7,false)
        ring.visible=false
        _dimples.append(ring)

func _pond_motion(dt:float)->void:
    if site<0 or site>1:
        _surface_life.visible=false
        return
    var cam:=get_viewport().get_camera_3d()
    if not cam or frames[site].origin.distance_squared_to(cam.global_position)>61.:
        _surface_life.visible=false
        return
    if not _surface_life.visible:
        _surface_life.visible=true
        _surface_life.transform=frames[site]
        _surface_life.reset_physics_interpolation()
        _skate_time=.0
        _skate_phase=-1
    _skate_time=fposmod(_skate_time+dt,STILL_POOL.size()*1.413)
    var phase:=_skate_time/1.413
    var j:=floori(phase)
    var t:=(phase-j)*1.413
    var a:Vector2=STILL_POOL[j]
    var next:Vector2=STILL_POOL[(j+1)%STILL_POOL.size()]
    var direction:=1. if site==0 else -1.
    var amount:=.814*smoothstep(.122,.389,t)+.186*smoothstep(.175,.693,t)
    var p:=a.lerp(next,amount)
    _skater.position=Vector3(p.x*direction,WATER+.00037,p.y)
    var yaw:=atan2(a.y-next.y,direction*(next.x-a.x))
    _skater.rotation.y=lerp_angle(_skater.rotation.y,yaw,1.-exp(-dt*19.6))
    var stroke:=smoothstep(.104,.267,t)-smoothstep(.293,.546,t)
    for i in 2:
        var side:=2.*i-1.
        _legs[i].rotation.y=side*(.446-.938*stroke)
        var ring:=_dimples[i]
        if j!=_skate_phase and t>.174:
            var contact0:=_skater.transform*(_legs[i].transform*Vector3(-.007,.00036,side*.032))
            ring.position=Vector3(contact0.x,WATER+.00123,contact0.z)
            ring.reset_physics_interpolation()
        var age:=t-.174
        ring.visible=age>.0 and age<.671
        if ring.visible:
            ring.scale=Vector3.ONE*(.012+.098*sqrt(age))
            ring.transparency=.456+.544*smoothstep(.0,.653,age)
    if t>.174:_skate_phase=j
