extends Node3D
## 青石涧. A break in the strata feeds a short upper run, a free-fall,
## a shelf of churning water and two smaller separate chutes.
const ORIGIN:=Vector3(-3100.,86.,-1296.)
const LEVEL:=-.19
const POND:=Vector2(.0,-19.)
const RADII:=Vector2(12.,10.)
const UP:=Vector3.UP
const H=preload("res://scripts/habitat.gd")
const Creek=preload("res://scripts/creek.gd")
const WALL=preload("res://shaders/west_falls_cliff.gdshader")
const SHEET=preload("res://shaders/west_falls_veil.gdshader")
const SURFACE=preload("res://shaders/west_falls_pool.gdshader")
const VAPOR=preload("res://shaders/west_falls_spray.gdshader")
const STRATA:=[
    Vector2(-24.06,-1.24),Vector2(-25.11,-.27),Vector2(-25.51,.19),
    Vector2(-25.79,.62),Vector2(-25.93,1.347),Vector2(-26.38,1.837),
    Vector2(-26.341,2.177),Vector2(-26.39,2.311),Vector2(-27.161,2.313),
    Vector2(-28.18,2.323),Vector2(-29.441,2.312),Vector2(-29.82,2.68),
    Vector2(-29.99,3.58),Vector2(-29.921,4.277),Vector2(-30.332,4.605),
    Vector2(-30.423,5.917),Vector2(-30.729,6.66),Vector2(-30.522,7.35),
    Vector2(-30.683,8.247),Vector2(-30.754,8.383),Vector2(-31.977,8.448),
    Vector2(-32.815,8.573),Vector2(-34.341,9.062),Vector2(-35.93,10.341),
    Vector2(-36.881,11.923),Vector2(-38.51,12.22),Vector2(-41.61,11.753),
    Vector2(-44.25,9.255),Vector2(-47.12,6.819),Vector2(-49.84,2.82),
    Vector2(-52.14,-1.041)
]
const COLS:=169
const SIDES:=145
const ROWS:=38

class Surface:
    var points:=PackedVector3Array()
    var normals:=PackedVector3Array()
    var ids:=PackedInt32Array()
    var uv:=PackedVector2Array()
    var aux:=PackedVector2Array()
    var color:=PackedColorArray()
    func add(p:Vector3,q:=Vector2.ZERO,other:=Vector2.ZERO,c:=Color.WHITE,normal:=Vector3.ZERO)->void:
        points.append(p)
        normals.append(normal)
        uv.append(q)
        aux.append(other)
        color.append(c)
    func tri(a:int,b:int,c:int)->void:
        ids.append(a)
        ids.append(b)
        ids.append(c)
    func strip(start:int,row:int,cols:int,flip:=false)->void:
        if row==0:return
        for j in cols-1:
            var a:=start+(row-1)*cols+j
            var c:=a+cols+1
            if flip:
                tri(a,a+1,c)
                tri(c,a+cols,a)
            else:
                tri(a,a+cols,c)
                tri(c,a+1,a)
    func smooth()->void:
        for j in range(0,ids.size(),3):
            var i:=ids[j]
            var a:=ids[j+1]
            var b:=ids[j+2]
            var normal:=(points[b]-points[i]).cross(points[a]-points[i])
            normals[i]+=normal
            normals[a]+=normal
            normals[b]+=normal
        for i in normals.size():
            normals[i]=normals[i].normalized() if normals[i].length_squared()>1e-17 else Vector3.UP
    func mesh(material:Material)->ArrayMesh:
        var arrays:=[]
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX]=points
        arrays[Mesh.ARRAY_NORMAL]=normals
        arrays[Mesh.ARRAY_TEX_UV]=uv
        arrays[Mesh.ARRAY_TEX_UV2]=aux
        arrays[Mesh.ARRAY_COLOR]=color
        arrays[Mesh.ARRAY_INDEX]=ids
        var result:=ArrayMesh.new()
        result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        result.surface_set_material(0,material)
        return result

var hub
var region
var source
var cliff:=ShaderMaterial.new()
var flow:=ShaderMaterial.new()
var pool:=ShaderMaterial.new()
var mist:=ShaderMaterial.new()
var sand:ShaderMaterial
var scan:ShaderMaterial
var pebbles:ShaderMaterial
var rng:=RandomNumberGenerator.new()
var noise:=FastNoiseLite.new()
var models:Array=[]
var groups:Dictionary={}
var rocky:=PackedVector3Array()
var wall:=Surface.new()
var wetland:=Surface.new()
var curtains:=Surface.new()
var droplets:=Surface.new()
var solid:=StaticBody3D.new()
var greens:Array[ShaderMaterial]=[]
var loops:Array[AudioStreamPlayer3D]=[]
var splash:AudioStreamPlayer3D
var sounding:=false
var weather:=-1
var last_eye:=Vector3.INF
var last_foot:=Vector3.INF
var pace:=.0
var rings:=PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
var cycle:=0
var rippling:=false
var stone:MeshInstance3D
var toss:=.0
var turn:=-1
var aim:=Vector3.ZERO

static func install(h,west)->void:
    var spot:=new()
    spot.hub=h
    spot.region=west
    spot.name="QingshiJian"
    spot.position=ORIGIN
    spot.set_process(false)
    west.add_child(spot)
    if h.has_node("Creek"):spot._build()
    else:spot.call_deferred("_build")

func _build()->void:
    source=hub.get_node_or_null("Creek")
    if not source or source.forms.size()<Creek.ROCK+6:
        push_warning("Qingshi Jian requires the spring rock and plant library")
        return
    var stamp:=Time.get_ticks_msec()
    rng.seed=720519
    noise.seed=77492
    noise.fractal_octaves=3
    noise.frequency=.232
    _materials()
    solid.name="Outcrop"
    add_child(solid)
    _escarpment()
    _basin()
    _cascades()
    _stones()
    _forest()
    _banks()
    _instances()
    _audio()
    _skipper()
    hub.action("qingshi_falls",ORIGIN+Vector3(.0,.86,-3.83),4.47,"倚石听瀑",_watch)
    hub.action("qingshi_throw",ORIGIN+Vector3(-2.56,.42,-9.38),3.26,"捡块扁石打水漂",_cast)
    wall=null
    wetland=null
    droplets=null
    curtains=null
    groups.clear()
    rocky.clear()
    set_process(true)
    _process(.0)
    print("[Qingshi Jian] ",Time.get_ticks_msec()-stamp," ms")

func _materials()->void:
    cliff.shader=WALL
    flow.shader=SHEET
    pool.shader=SURFACE
    mist.shader=VAPOR
    for m:ShaderMaterial in [cliff,flow,pool,mist]:
        m.set_shader_parameter("current_map",source.stream.get_shader_parameter("current_map"))
    # Surface maps must tile on every projection. The boulder scans have
    # a packed UV atlas and are kept on their original meshes only.
    var slate:Texture2D=region.material.get_shader_parameter("rock")
    cliff.set_shader_parameter("slate",slate)
    pool.set_shader_parameter("slate",slate)
    cliff.set_shader_parameter("slate_norm",source.gravel.get_shader_parameter("shingles_n"))
    cliff.set_shader_parameter("forest",source.gravel.get_shader_parameter("clover"))
    pool.set_shader_parameter("rings",rings)
    sand=source.gravel.duplicate()
    scan=source.rock.duplicate()
    pebbles=source.shingle.duplicate()
    flow.render_priority=1
    mist.render_priority=2
    # Share every scan and texture, but not the short sight distance of
    # creek-side herbs. The upper terraces should be visible from the road.
    for j in source.forms.size():
        var entry:Array=source.forms[j].duplicate()
        if j>=Creek.ROCK:entry[1]=scan
        elif j==Creek.CHIPS:entry[1]=pebbles
        elif j in [H.BRUSH,H.FERN,Creek.BENT,H.ROOT]:
            var leaves:ShaderMaterial=entry[1].duplicate()
            leaves.set_shader_parameter("reach",68. if j==H.BRUSH else 44.)
            source.grove.motion.bind(leaves)
            greens.append(leaves)
            entry[1]=leaves
        models.append(entry)

func _show(label:String,s:Surface,mat:ShaderMaterial,reach:float,shadow:bool,collision:=false)->MeshInstance3D:
    var instance:=MeshInstance3D.new()
    var mesh0:=s.mesh(mat)
    instance.mesh=mesh0
    instance.name=label
    instance.visibility_range_end=reach
    instance.visibility_range_end_margin=4.
    instance.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    if not shadow:instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(instance)
    if collision:
        var hit:=CollisionShape3D.new()
        var form:=mesh0.create_trimesh_shape()
        form.backface_collision=true
        hit.shape=form
        solid.add_child(hit)
    return instance

func _escarpment()->void:
    # Keep the two wet lips fixed while adjacent strata buckle upwards
    # at the sides. The wall runs down to below the soil at both ends.
    for i in STRATA.size():
        var station:Vector2=STRATA[i]
        for j in COLS:
            var x:=(j-84)*.456
            var y:=station.y
            var z:=station.x
            var slot:=smoothstep(2.61,8.86,absf(x+.379))
            var foot:=smoothstep(-.78,1.31,y)
            var taper:=1.-smoothstep(21.7,38.,absf(x))
            var broad:=noise.get_noise_2d(x*.422,z*.262)
            var fold:=noise.get_noise_2d(x*1.17,y*.813)
            var crack:=noise.get_noise_2d(x*4.09,y*2.412+z*.703)
            var crown:=smoothstep(8.79,11.916,y)
            var d:=minf(1.,slot+crown)
            var relief:=slot*(5.2+3.96*broad+1.497*sin(x*.664))*(1.-.821*crown)
            var shift:=(1.977*fold+.527*crack+2.144*broad)*(.051+.949*d)
            var xx:=x+(.093*crack+.314*fold)*d
            var zz:=z+shift+relief*smoothstep(-50.,-34.,z)
            var rise:=foot*(d*(.81*sin(x*.582)+.77*fold+.266*crack)+.039*crack)
            rise+=crown*(2.27*broad+1.39*sin(x*.281)+.671*fold)
            var height:=lerpf(-1.391,y+rise+slot*foot*(.529*y+.658*sin(x*.349)),taper)
            wall.add(Vector3(xx,height,zz))
        wall.strip(0,i,COLS)
    wall.smooth()
    _show("FoldedShale",wall,cliff,236.,true,true)

func _shelf(j:int,row:int)->Vector3:
    return wall.points[row*COLS+j]

func _foot(p:Vector2)->float:
    return region.height(ORIGIN.x+p.x,ORIGIN.z+p.y)-ORIGIN.y

func _r(p:Vector2)->float:
    return ((p-POND)/RADII).length()

func _deposit(p:Vector2)->float:
    var r:=_r(p)
    var bottom:=-.85*(1.-smoothstep(.62,1.,r))
    var bed:=maxf(_foot(p),bottom)
    var rolls:=noise.get_noise_2d(p.x*1.8,p.y*1.8)
    var grit:=noise.get_noise_2d(p.x*7.31,p.y*7.31)
    var fan:=smoothstep(.574,.838,r)*(1.-smoothstep(.927,1.02,r))
    var amount:=.069+.038*grit+.043*rolls
    amount+=fan*(.159+.119*sin(p.x*1.284+p.y*.676)+.212*rolls)
    return bed+lerpf(maxf(.032,amount),-.113,smoothstep(1.025,1.26,r))

func _bed(p:Vector2)->float:
    # Walk the exact same triangles as the shore, including the small
    # fans of sediment extending into the water near the roots.
    var r:=_r(p)
    if r>=1.26:return _foot(p)
    var phase:=fposmod(((p-POND)/RADII).angle(),TAU)*(SIDES-1)/TAU
    var i:=mini(SIDES-2,floori(phase))
    var step0:=maxf(.0,(r-.002)*(ROWS-1)/1.258)
    var j:=mini(ROWS-2,floori(step0))
    var u:=phase-i
    var v:=step0-j
    var k:=j*SIDES+i
    var a:=wetland.points[k].y
    var b:=wetland.points[k+SIDES].y
    var c:=wetland.points[k+SIDES+1].y
    var d:=wetland.points[k+1].y
    var y:=a+(b-a)*v+(c-b)*u if v>u else a+(d-a)*u+(c-d)*v
    return maxf(y,_foot(p))

func _basin()->void:
    var water:=Surface.new()
    for row in ROWS:
        var r:=.002+1.258*row/(ROWS-1)
        for j in SIDES:
            var p:=POND+RADII*Vector2.from_angle(TAU*j/(SIDES-1))*r
            var bed:=_deposit(p)
            wetland.add(Vector3(p.x,bed,p.y),Vector2(r,bed-LEVEL),p*.213)
            if r<1.036:
                water.add(Vector3(p.x,LEVEL,p.y),Vector2(LEVEL-bed,r),Vector2.ZERO,Color.WHITE,UP)
        wetland.strip(0,row,SIDES)
        if r<1.036:water.strip(0,row,SIDES)
    for s:Surface in [water,wetland]:
        for i in range(1,SIDES-2):s.tri(0,i,i+1)
    wetland.smooth()
    _show("PolishedGravel",wetland,sand,86.,false,true)
    _show("JadeBasin",water,pool,157.,false)

# UV.x follows the same streamline from the lip to the pool, UV.y
# measures travel time. In free fall the samples are spaced by gravity.
func _chute(lip:Vector3,half:float,speed:Vector2,drop:float,opacity:float,offset:float)->void:
    const N:=26
    var first:=curtains.points.size()
    var cols:=21 if half>.54 else 8
    var duration:=sqrt(2.*drop/9.81)
    for i in N+1:
        var u:=float(i)/N
        var t:=u*duration
        var center:=lip+Vector3(speed.x*t,-4.905*t*t,speed.y*t)
        for j in cols:
            var f:=(2.*j/(cols-1)-1.)
            var w:=f*half
            var fork:=sin(w*11.63+2.91*lip.x)+.51*sin(w*23.718+lip.y)
            var dx:=w*(1.-.278*sqrt(u)+.244*pow(u,3.))+.036*fork*u
            var dz:=.053*sin(5.74*w+lip.x)+.062*fork*u+.086*u*w
            var p:=center+Vector3(dx,.016*fork,dz)
            var froth:=.03+.817*pow(u,3.)
            curtains.add(p,Vector2(w+lip.x,t+offset),Vector2(f,u),Color(1.,froth,.0,opacity))
        curtains.strip(first,i,cols,true)

func _run(a:Vector3,b:Vector3,width0:float,width1:float,sag:float,duration:float,offset:float,rough:float)->void:
    var start:=curtains.points.size()
    for i in 19:
        var t:=i/18.
        var p:=a.lerp(b,t)-UP*(sag*sin(PI*t))
        for j in 29:
            var f:=j/14.-1.
            var w:=f*lerpf(width0,width1,t)
            var side:=smoothstep(.72,1.,absf(f))
            var dy:=.028*sin(14.*w+2.*t)+.032*cos(6.93*w-5.41*t)-.29*side
            var aeration:=rough*(.458+.621*sin(PI*t))
            var point:=p+Vector3(w,dy,.046*cos(w*7.39))
            curtains.add(point,Vector2(w+p.x,t*duration+offset),Vector2(f,.148),Color(1.,aeration,.0,1.))
        curtains.strip(start,i,29,true)

func _spray(p:Vector3,spread:float,count:int,fog:int)->void:
    for i in count+fog:
        var haze:=i< fog
        var foot:=p+Vector3(rng.randfn(.0,spread*.486),.017,rng.randfn(.0,.112))
        var emission:=Vector3(rng.randf_range(-1.716,1.716),rng.randf_range(1.11,4.61),rng.randf_range(-.472,2.191))
        var life:=emission.y/4.905
        var size0:=rng.randf_range(.071,.224)
        var density:=rng.randf_range(.326,.806)
        if haze:
            emission=Vector3(rng.randf_range(-.438,.558),rng.randf_range(.232,.577),rng.randf_range(.124,.462))
            life=rng.randf_range(1.85,3.746)
            size0=rng.randf_range(.43,.976)
            density=rng.randf_range(.116,.294)
        var c:=Color(1. if haze else .0,size0,emission.length()/7.2,density)
        var age:=Vector2(life,rng.randf())
        var k:=droplets.points.size()
        for side:Vector2 in [Vector2(-1.,-1.),Vector2(-1.,1.),Vector2(1.,1.),Vector2(1.,-1.)]:
            droplets.add(foot,side,age,c,emission.normalized())
        droplets.tri(k,k+1,k+2)
        droplets.tri(k,k+2,k+3)

func _cascades()->void:
    var high:=Vector3(-1.38,8.561,-30.28)
    _run(Vector3(-1.69,9.342,-34.95),high,1.33,1.546,.234,2.317,-2.317,.061)
    _chute(high,1.444,Vector2(.72,2.044),6.314,.986,.0)
    _chute(high+Vector3(.147,-.063,-.076),1.291,Vector2(.62,1.71),6.29,.938,.42)
    _chute(high+Vector3(-.733,.024,.032),.431,Vector2(.281,2.31),6.39,.835,.23)
    _chute(high+Vector3(.926,-.008,.03),.269,Vector2(1.246,2.41),6.38,.818,.14)
    _chute(high+Vector3(-1.197,-.107,-.02),.159,Vector2(-.476,1.513),6.33,.984,.63)
    _run(Vector3(-.537,2.523,-29.853),Vector3(-.138,2.457,-26.171),
        1.59,2.436,-.029,1.85,1.02,.794)
    _run(Vector3(-.184,2.513,-29.848),Vector3(.254,2.388,-26.141),
        2.47,2.27,-.009,1.956,1.326,.463)
    var low:=Vector3(-.78,2.453,-26.171)
    _chute(low,1.342,Vector2(-.579,2.16),2.771,.98,2.87)
    _chute(low+Vector3(-.164,-.06,-.042),1.09,Vector2(-.707,1.71),2.69,.86,3.141)
    _chute(Vector3(1.03,2.458,-26.136),.927,Vector2(.334,2.16),2.775,.976,2.84)
    _chute(Vector3(1.44,2.373,-26.22),.461,Vector2(.169,1.548),2.611,.868,3.415)
    _chute(Vector3(1.977,2.325,-26.279),.204,Vector2(.718,1.491),2.734,.934,2.116)
    curtains.smooth()
    _show("ThreadedCascade",curtains,flow,171.,false)
    _spray(Vector3(-.572,2.52,-28.036),1.13,183,23)
    _spray(Vector3(-1.192,LEVEL,-24.68),.826,132,17)
    _spray(Vector3(1.274,LEVEL,-24.561),.76,107,14)
    var foam:=_show("Spindrift",droplets,mist,87.,false)
    foam.extra_cull_margin=4.1

# Instance buffers share the rock scans and current plant materials. A
# separate wet line in each instance distinguishes the shelf from the pool.
var hull_samples:Dictionary={}
var first_tree:=0

func _place(kind:int,p:Vector3,up:Vector3,size0:float,stretch:float,yaw:float,c:Color)->Transform3D:
    var model:Array=models[kind]
    var ratio:float=size0/model[2]
    var turn0:=Basis(Quaternion(UP,up))*Basis(UP,yaw)
    var b:=turn0.scaled_local(Vector3(ratio,ratio*stretch,ratio))
    var center:Vector3=p-b*model[3]
    if not groups.has(kind):groups[kind]=PackedFloat32Array()
    var batch:PackedFloat32Array=groups[kind]
    batch.append_array(PackedFloat32Array([
        b.x.x,b.y.x,b.z.x,center.x,b.x.y,b.y.y,b.z.y,center.y,
        b.x.z,b.y.z,b.z.z,center.z,c.r,c.g,c.b,c.a]))
    groups[kind]=batch
    return Transform3D(b,center)

func _instances()->void:
    for k:int in groups:
        var model:Array=models[k]
        var batch:PackedFloat32Array=groups[k]
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_custom_data=true
        mm.mesh=model[0]
        mm.instance_count=batch.size()/16
        mm.buffer=batch
        var item:=MultiMeshInstance3D.new()
        item.name="Gorge%d"%k
        item.multimesh=mm
        item.material_override=model[1]
        var reach:=78. if k==H.BRUSH else 48.
        if k>=Creek.ROCK:reach=144.
        if k>=first_tree:reach=216.
        item.visibility_range_end=reach
        item.visibility_range_end_margin=5.
        item.extra_cull_margin=.36
        item.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        item.lod_bias=.318 if k>=Creek.ROCK or k==H.FERN else .449
        if k<Creek.ROCK and k!=H.BRUSH:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(item)
    hull_samples.clear()

func _shell(kind:int,pose:Transform3D)->void:
    # Sampling the scans avoids fragile triangle collisions at the
    # protruding lips, while retaining their individual tilted silhouettes.
    if not hull_samples.has(kind):
        var stone_mesh:Mesh=models[kind][0]
        var pts:PackedVector3Array=stone_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var shell:=PackedVector3Array()
        for j in range(0,pts.size(),maxi(1,roundi(pts.size()/108.))):
            shell.append(pts[j])
        hull_samples[kind]=shell
    var hull:=ConvexPolygonShape3D.new()
    var corners:PackedVector3Array=hull_samples[kind]
    hull.points=pose*corners
    var hit:=CollisionShape3D.new()
    hit.shape=hull
    solid.add_child(hit)

func _rock(p:Vector3,size0:float,stretch:float,variant:int,yaw:float,level:=LEVEL,walkable:=true)->void:
    var dir:=Vector3(rng.randf_range(-.207,.207),1.,rng.randf_range(-.217,.217)).normalized()
    var kind:=Creek.ROCK+variant
    var pose:=_place(kind,p,dir,size0,stretch,yaw,Color(level+ORIGIN.y-88.,.0,.0,rng.randf()))
    if walkable and size0>.94:_shell(kind,pose)
    if p.y<1.611:rocky.append(Vector3(p.x,p.z,size0*.326))

func _clutter(p:Vector2,margin:float)->bool:
    for stone0 in rocky:
        var gap:=margin+stone0.z
        var dx:=p.x-stone0.x
        if absf(dx)>gap:continue
        var dz:=p.y-stone0.y
        if dx*dx+dz*dz<gap*gap:return true
    return false

func _stones()->void:
    # Lip stones split the flow, darker faces turn towards the spray.
    for row in [
        [-3.114,8.54,-30.806,1.514,1.32,3],[-2.498,8.415,-30.604,.694,1.26,4],
        [-.212,8.317,-30.63,.697,.987,2],[.676,8.614,-30.94,1.729,1.106,1],
        [-3.382,2.298,-27.63,2.243,.926,5],[-2.424,2.293,-26.314,1.271,1.23,3],
        [.088,2.26,-26.476,.899,1.344,3],[1.989,2.315,-26.57,.711,1.037,4],
        [2.73,2.519,-27.232,1.894,1.677,0],[2.416,2.347,-28.682,1.882,1.176,3],
        [-3.316,.126,-24.628,2.961,1.364,0],[3.517,.062,-24.71,2.361,1.258,3],
        [.168,-.38,-24.457,.94,1.018,1],[-2.838,-.28,-23.645,1.711,1.275,0],
    ]:
        var p:=Vector3(row[0],row[1],row[2])
        _rock(p,row[3],row[4],row[5],rng.randf()*TAU,8.51 if p.y>6. else (2.49 if p.y>2. else LEVEL))
    for j in range(7,COLS-7):
        var edge:=_shelf(j,1)
        if absf(edge.x)<4.2 or rng.randf()>.435:continue
        var p:=Vector2(edge.x,edge.z+rng.randf_range(.065,1.041))
        var width:=rng.randf_range(1.51,4.318)
        _rock(Vector3(p.x,_bed(p)+.046*width,p.y),width,rng.randf_range(.828,1.539),rng.randi_range(0,5),rng.randf()*TAU)
    for cluster in [
        [-4.211,-9.45,1.713],[-6.116,-9.912,2.362],[-8.716,-12.338,1.468],
        [-9.94,-16.675,2.384],[-10.271,-20.12,3.813],[-7.426,-22.439,2.8],
        [2.036,-7.083,1.398],[5.013,-9.425,.967],[6.237,-12.991,1.528],
        [8.61,-13.45,2.62],[10.388,-17.43,1.607],[9.613,-21.346,3.236],
        [5.184,-22.81,1.826],[-.714,-11.286,.422],[2.718,-11.124,.832]
    ]:
        var origin:=Vector2(cluster[0],cluster[1])
        var w:float=cluster[2]
        for j in 7:
            var p:=origin if j==0 else origin+Vector2.from_angle(j*2.39)*rng.randf_range(.412,.876)*w
            var width:=w if j==0 else rng.randf_range(.143,.476)*w
            var y:=_bed(p)+rng.randf_range(.015,.097)*width
            if j>0 and _clutter(p,width*.186):continue
            _rock(Vector3(p.x,y,p.y),width,rng.randf_range(.631,1.173),rng.randi_range(0,5),rng.randf()*TAU)
    # Shingle bars and submerged cobbles. Leave broad gaps to expose
    # dappled light on the fine gravel and the occasional fallen leaf.
    for j in 107:
        var angle:=rng.randf()*TAU
        var r:=rng.randf_range(.566,1.148)
        if j%4==0:angle=rng.randf_range(.966,2.373)
        var q:=POND+RADII*Vector2.from_angle(angle)*r
        if q.y< -24.6:continue
        var scale0:=rng.randf_range(.167,.524)
        for i in rng.randi_range(5,13):
            var p:=q+Vector2(rng.randfn(.0,.611),rng.randfn(.0,.412))
            if _clutter(p,.013) or p.y> -5.:continue
            var size0:=maxf(.024,scale0*pow(rng.randf(),2.))
            var normal:=Vector3(rng.randfn(.0,.231),1.,rng.randfn(.0,.211)).normalized()
            var y:=_bed(p)+.027*size0
            _place(Creek.CHIPS,Vector3(p.x,y,p.y),normal,size0,rng.randf_range(.517,1.203),
                rng.randf()*TAU,Color(LEVEL+ORIGIN.y-88.,.0,.0,rng.randf()))

func _tree(kind:int,p:Vector3,height:float,hit:=true)->void:
    var axis:=Vector3(rng.randf_range(-.121,.121),1.,rng.randf_range(-.081,.073)).normalized()
    _place(kind,p-UP*.123,axis,height,rng.randf_range(.927,1.08),rng.randf()*TAU,Color.WHITE)
    if hit:
        var shape:=CapsuleShape3D.new()
        shape.radius=clampf(height*.017,.104,.22)
        shape.height=height*.41
        var stem:=CollisionShape3D.new()
        stem.shape=shape
        stem.position=p+axis*(shape.height*.5-.091)
        stem.basis=Basis(Quaternion(UP,axis))
        solid.add_child(stem)

func _forest()->void:
    first_tree=models.size()
    if OS.get_cmdline_user_args().has("--old-canopy"):return
    var trees:=preload("res://assets/crown/boughs.res")
    for label:String in ["pine","juniper","round","maple","autumn"]:
        if not trees.has_meta(label):return
        var shapes:Array=trees.get_meta(label)
        var model:Mesh=shapes[0][0]
        models.append([model,null,model.get_aabb().size.y,Vector3.ZERO])
    var last:=-10
    for j in range(12,COLS-13):
        if j-last<7 or rng.randf()>.538:continue
        var root:=_shelf(j,rng.randi_range(24,26))
        if root.y<1.2:continue
        last=j
        var pine:=0 if j%3 else 1
        _tree(first_tree+pine,root-UP*.158,rng.randf_range(4.26,9.43),false)
    for row in [
        [-13.61,-10.36,10.216,2],[-11.752,-14.891,7.63,3],[-15.17,-17.341,9.834,0],
        [-18.51,-9.24,8.23,1],[-21.671,-12.41,11.897,0],[-24.283,-10.61,9.27,4],
        [12.637,-16.51,8.111,4],[11.64,-11.711,8.672,0],[15.064,-9.314,10.13,2],
        [16.513,-15.35,6.861,1],[21.412,-12.947,8.975,0],[26.161,-9.127,9.701,3]
    ]:
        var p:=Vector2(row[0],row[1])
        _tree(first_tree+row[3],Vector3(p.x,_bed(p),p.y),row[2])
    for j in [36,53,63,102,117,138]:
        var root:=_shelf(j,9 if j%2==0 else 21)
        _tree(first_tree+1,root-UP*.123,rng.randf_range(2.89,5.54),false)

func _herb(kind:int,point:Vector3,w:float,ratio:=.91)->void:
    var normal:=Vector3(rng.randfn(.0,.139),1.,rng.randfn(.0,.093)).normalized()
    var light:=rng.randf_range(.788,1.071)
    if kind in [H.GOLD,H.VIOLET,H.BLOSSOM]:light*=.722
    var pigment:=Color(light,rng.randf_range(.071,.782),rng.randf_range(.793,.977),1.)
    _place(kind,point-UP*(w*.036),normal,w,ratio,rng.randf()*TAU,pigment)

func _banks()->void:
    for j in [28,39,47,57,63,69,73,76,94,98,104,113,124,132]:
        for row:int in [8,20]:
            var front:=_shelf(j,row)
            if front.y<.19:continue
            var base:=front.lerp(_shelf(j,row+1),.223)
            _herb(H.BRUSH,base+UP*.068,rng.randf_range(1.832,3.359),rng.randf_range(.84,1.128))
            for k in 3:
                var sprig:=front.lerp(_shelf(j+1,row),rng.randf())
                _herb(H.FERN,sprig+UP*.075,rng.randf_range(1.389,1.927),.794)
    for j in 137:
        var index:=rng.randi_range(11,COLS-12)
        var row:int=[8,9,20,21,25,26][j%6]
        var p:=_shelf(index,row).lerp(_shelf(index+1,row),rng.randf())
        if absf(p.x)<3.327:continue
        if p.y<_foot(Vector2(p.x,p.z))-.05:continue
        if j%4==0:_herb(H.BRUSH,p,rng.randf_range(1.376,3.151),rng.randf_range(.736,1.218))
        else:_herb(H.FERN,p,rng.randf_range(.694,1.687))
    # Larger, discontinuous colonies where roots find a moist seam.
    for i in 73:
        var side:=1. if i%2==0 else -1.
        var origin:=Vector2(rng.randf_range(9.29,32.37)*side,rng.randf_range(-21.458,-6.727))
        for j in rng.randi_range(4,8):
            var p:=origin+Vector2(rng.randfn(.0,1.177),rng.randfn(.0,.828))
            if p.y> -5.56 or p.y< -23.8 or _r(p)<.938 or _clutter(p,.071):continue
            var y:=_bed(p)
            if y<LEVEL+.032:continue
            var spot:=Vector3(p.x,y,p.y)
            if j==0:_herb(H.BRUSH,spot,rng.randf_range(1.273,2.546))
            elif j%4==1:_herb(H.FERN,spot,rng.randf_range(.671,1.189))
            else:_herb(H.TALL,spot,rng.randf_range(.599,1.169),rng.randf_range(.531,1.272))
    for j in 326:
        var angle:=rng.randf()*TAU
        if j%3==0:angle=rng.randf_range(.552,2.62)
        var radius:=rng.randf_range(.869,1.236)
        var p:=POND+RADII*Vector2.from_angle(angle)*radius
        if p.y< -23.31 or p.y> -5.634 or _clutter(p,.036):continue
        if p.y> -10.63 and p.x> -3.42 and p.x<1.328:continue
        if noise.get_noise_2d(p.x*.722,p.y*.912)< -.26:continue
        var y:=_bed(p)
        if y<LEVEL-.024:continue
        var spot:=Vector3(p.x,y,p.y)
        if y<LEVEL+.093 or j%3==0:_herb(Creek.BENT,spot,rng.randf_range(.434,.971),.811)
        elif j%5==0:_herb(H.FERN,spot,rng.randf_range(.432,1.234))
        else:_herb(H.TALL,spot,rng.randf_range(.419,.968),rng.randf_range(.684,.917))
    for row in [
        [-3.831,-7.91,H.VIOLET],[-5.743,-8.45,H.BLOSSOM],[2.881,-6.437,H.GOLD],
        [3.741,-8.903,H.FERN],[6.628,-10.04,H.VIOLET],[8.32,-11.84,H.NETTLE],
        [-8.37,-10.68,H.GOLD],[-9.744,-14.016,H.FERN],[10.337,-13.441,H.BLOSSOM],
        [1.839,-9.012,H.VIOLET],[-6.242,-9.149,H.GOLD]
    ]:
        for j in 9:
            var p:=Vector2(row[0]+rng.randfn(.0,.387),row[1]+rng.randfn(.0,.261))
            if _clutter(p,.026):continue
            var y:=_bed(p)
            if y<LEVEL+.075:continue
            var w:=rng.randf_range(.281,.544)
            if row[2] in [H.FERN,H.BLOSSOM]:w*=1.713
            _herb(row[2],Vector3(p.x,y,p.y),w,rng.randf_range(.703,1.071))
    for cluster in [[-10.963,-13.979,1.187],[11.315,-11.052,1.616],[-6.771,-8.473,1.243],[4.364,-7.846,.94]]:
        var p:=Vector2(cluster[0],cluster[1])
        var y:=_bed(p)
        _herb(H.FALLEN,Vector3(p.x,y,p.y),cluster[2],.657)
    for i in 62:
        var x:=rng.randf_range(2.269,11.47)*(1. if i%2 else -1.)
        var p:=Vector2(x,rng.randf_range(-9.12,-5.14))
        if _clutter(p,.046):continue
        for j in 4:
            var q:=p+Vector2(rng.randfn(.0,.29),rng.randfn(.0,.263))
            if q.y> -4.76 or absf(q.x)<2.123:continue
            var sprout:=Vector3(q.x,_bed(q),q.y)
            _herb(Creek.BENT,sprout,rng.randf_range(.521,.915),.711)

func _audio()->void:
    if source.sound.is_empty():return
    # One darker body of water up on the shelf, one brighter spray near
    # the plunge pool. Use the existing exterior bus, pause and mute rules.
    for row in [
        [-.53,2.716,-28.09,.716,-5.63,12.65],
        [-1.18,.196,-24.07,.951,-7.35,10.23],
        [1.319,.231,-24.23,1.179,-10.789,7.41]
    ]:
        var player:=AudioStreamPlayer3D.new()
        player.bus=&"Exterior"
        player.stream=source.sound[0].stream
        player.pitch_scale=row[3]
        player.volume_db=row[4]
        player.unit_size=row[5]
        player.max_distance=77.
        player.position=Vector3(row[0],row[1],row[2])
        add_child(player)
        loops.append(player)
    if source.sprays.is_empty():return
    splash=AudioStreamPlayer3D.new()
    splash.stream=source.sprays[0].stream
    splash.bus=&"Exterior"
    splash.unit_size=4.68
    splash.max_distance=18.
    splash.max_polyphony=4
    add_child(splash)

func _listen(inside:bool)->void:
    if loops.is_empty():return
    var live:bool=inside and not hub.ambience.muted and not hub.ambience.aerial
    if sounding==live:return
    sounding=live
    for audio0 in loops:
        if live:audio0.play(rng.randf_range(.0,13.38))
        else:audio0.stop()
    if not live and splash:splash.stop()

func _watch()->String:
    hub.sit(ORIGIN+Vector3(.411,1.197,-6.836),ORIGIN+Vector3(-.369,3.645,-27.72))
    hub.player.camera.fov=48.
    return ""

const THROW:=Vector3(-2.127,.639,-9.621)
const TIMES:=[.532,.38,.261,.156]
const SPEEDS:=[7.986,6.747,5.44,4.16]
var launch:=THROW

func _skipper()->void:
    var model:Array=models[Creek.CHIPS]
    stone=MeshInstance3D.new()
    stone.name="SkippingStone"
    stone.mesh=model[0]
    stone.material_override=pebbles
    stone.visible=false
    stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(stone)

func _cast()->String:
    hub.sit(ORIGIN+Vector3(-2.558,.949,-8.91),ORIGIN+Vector3(-1.22,-.106,-17.643))
    hub.player.camera.fov=47.5
    turn=0
    toss=-.243
    launch=THROW
    aim=Vector3(rng.randf_range(.031,.19),.0,-1.).normalized()
    stone.visible=false
    return ""

func _strike(p:Vector3,strength:float)->void:
    rings[cycle]=Vector4(p.x,p.z,.0,strength)
    cycle=(cycle+1)%4
    rippling=true
    if not splash or not sounding:return
    splash.position=p
    splash.pitch_scale=rng.randf_range(1.061,1.294)
    splash.volume_db=lerpf(-18.,-4.7,strength)
    splash.play()

func _hop(dt:float)->void:
    toss+=dt
    if toss<.0:return
    var span:float=TIMES[turn]
    var speed:float=SPEEDS[turn]
    if toss>=span:
        launch+=aim*(span*speed)
        launch.y=LEVEL
        _strike(launch,1.-turn*.156)
        turn+=1
        if turn>=TIMES.size():
            turn=-1
            stone.visible=false
            return
        toss-=span
        span=TIMES[turn]
        speed=SPEEDS[turn]
    var velocity:=(LEVEL-launch.y)/span+4.905*span
    var pos:=launch+aim*(speed*toss)+UP*((velocity-4.905*toss)*toss)
    var model:Array=models[Creek.CHIPS]
    var size0:float=.121/model[2]
    var b:=Basis(Vector3.RIGHT,.19+.047*turn)*Basis(UP,toss*46.)
    b=b.scaled_local(Vector3(size0,size0*.471,size0))
    stone.transform=Transform3D(b,pos-b*model[3])
    if not stone.visible:
        stone.visible=true
        stone.reset_physics_interpolation()

func _steps()->void:
    var p:Vector3=hub.player.global_position-ORIGIN
    if _r(Vector2(p.x,p.z))>.888 or p.y>LEVEL+.093 or hub.player.flying or hub.seated:
        last_foot=Vector3.INF
        pace=.0
        return
    var dist:=last_foot.distance_to(p)
    if dist>2.72:pace=.0
    elif dist>.0001:pace+=dist
    if pace>.886:
        _strike(p,.649)
        pace=.0
    last_foot=p

func _process(dt:float)->void:
    var cam:=get_viewport().get_camera_3d()
    if not cam:
        _listen(false)
        return
    var eye:=cam.global_position
    var dist:=eye.distance_squared_to(ORIGIN+Vector3(.0,3.,-23.6))
    var inside:=dist<269.*269.
    if inside!=visible:visible=inside
    _listen(dist<82.*82.)
    if dist>=39.*39.:
        turn=-1
        last_foot=Vector3.INF
        stone.visible=false
        if rippling:
            rings.fill(Vector4.ZERO)
            pool.set_shader_parameter("rings",rings)
            rippling=false
    if not inside:return
    if weather!=hub.world.weather:
        weather=hub.world.weather
        var wet:=1. if weather>=2 else .0
        var autumn:=1. if weather==1 else .0
        for mat:ShaderMaterial in [cliff,pool,flow]:mat.set_shader_parameter("rain",wet)
        cliff.set_shader_parameter("autumn",autumn)
        for mat:ShaderMaterial in [sand,pebbles,scan]:
            mat.set_shader_parameter("wet",wet)
            mat.set_shader_parameter("season",autumn)
        for mat in greens:
            mat.set_shader_parameter("wet",wet)
            mat.set_shader_parameter("season",autumn)
    if last_eye.distance_squared_to(eye)>.0144:
        for mat in greens:mat.set_shader_parameter("eye",eye)
        last_eye=eye
    if dist>=39.*39.:return
    _steps()
    if turn>=0:_hop(minf(dt,.082))
    if rippling:
        rippling=false
        for i in 4:
            var a:=rings[i]
            if a.w<=.0:continue
            a.z+=dt
            if a.z>1.5:a.w=.0
            else:rippling=true
            rings[i]=a
        pool.set_shader_parameter("rings",rings)
