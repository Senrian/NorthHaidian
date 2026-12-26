extends Node3D
## 芦雪潭. Distances in local metres, origin at the southern trail marker.
const O:=Vector3(-5910.,169.,-1980.)
const CENTER:=Vector2(.0,-105.)
const WATER:=-.58
const UP:=Vector3.UP
const BANK=preload("res://scripts/islets.gd")
const FLOCK=preload("res://assets/wild_flock.res")
const PLANK:=.203
const ENTRY:=5.
const RAMP:=13
const SPAN:=123
const LANDING:=21
const TOP:=.157
const START:=ENTRY+PLANK*RAMP
const TAIL:=ENTRY+PLANK*SPAN
const END:=TAIL+PLANK*LANDING
const WOOD:=["PinePlanks","PineRails","PinePosts"]
const FIELDS:=["sky_reflect","sun_glint","sun_dir","breeze","shower"]
var hub
var region
var rng:=RandomNumberGenerator.new()
var water:=ShaderMaterial.new()
var timber:Array[ShaderMaterial]=[]
var solid:=StaticBody3D.new()
var forms:Array=[]
var swaying:Array[ShaderMaterial]=[]
var batches:Dictionary={}
var ducks:Array[Node3D]=[]
var heads:Array[MeshInstance3D]=[]
var time0:=.0
var update:=.0
var weather:=-1
var last:=Vector3.INF
var tree0:=0
var crown_lods:=[]

static func install(h,west)->void:
    var shore:=new()
    shore.hub=h
    shore.region=west
    shore.position=O
    shore.name="LuxueTan"
    west.add_child(shore)
    shore.set_process(false)
    if h.has_node("Creek"):shore._build()
    else:shore.call_deferred("_build")

func _build()->void:
    var stamp:=Time.get_ticks_msec()
    var creek=hub.get_node_or_null("Creek")
    var bank=hub.get_node_or_null("Islets")
    if not creek or not bank:return
    rng.seed=427735
    add_child(solid)
    water.shader=preload("res://shaders/west_tarn_water.gdshader")
    water.set_shader_parameter("terrain",region.material.get_shader_parameter("grid"))
    water.set_shader_parameter("current_map",creek.stream.get_shader_parameter("current_map"))
    _lake()
    _walkway()
    _plants(bank)
    _cove()
    hub.action("luxue_watch",O+Vector3(.0,1.028,-END-.12),3.46,"倚栏看野鸭",_watch)
    set_process(true)
    _process(.0)
    print("[Luxue Tan] ",Time.get_ticks_msec()-stamp," ms")

func _radius(a:float,l:float)->float:
    # Analytic inverse of the generator's angle-dependent basin function.
    var offset:=.042*cos(5.*a)-.06*sin(3.*a)+.028*cos(9.*a)
    return (l-offset)/(Vector2.from_angle(a)/Vector2(159.,87.)).length()

func _height(p:Vector2)->float:
    return region.height(O.x+p.x,O.z+p.y)-O.y

func _lake()->void:
    const SIDES:=384
    var v:=PackedVector3Array([Vector3.ZERO])
    var n:=PackedVector3Array([UP])
    var ids:=PackedInt32Array()
    var submerged:=PackedVector3Array()
    for i in SIDES:
        var a:=TAU*i/SIDES
        var d:=Vector2.from_angle(a)
        var shore:=d*_radius(a,1.095)
        v.append(Vector3(shore.x,.0,shore.y))
        n.append(UP)
        ids.append_array(PackedInt32Array([0,1+i,1+(i+1)%SIDES]))
        var p:=CENTER+d*_radius(a,.992)
        submerged.append(Vector3(p.x,WATER-.051,p.y))
    var arrays:=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=v
    arrays[Mesh.ARRAY_NORMAL]=n
    arrays[Mesh.ARRAY_INDEX]=ids
    var sheet:=ArrayMesh.new()
    sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    sheet.surface_set_material(0,water)
    var node:=MeshInstance3D.new()
    node.name="Lake"
    node.position=Vector3(CENTER.x,WATER,CENTER.y)
    node.mesh=sheet
    node.extra_cull_margin=.14
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    add_child(node)
    # The game has no swimming state. Continue the same underwater safety
    # boundary as the other lakes at approximately waist depth.
    var faces:=PackedVector3Array()
    for i in SIDES:
        var a:=submerged[i]
        var b:=submerged[(i+1)%SIDES]
        var c:=b-UP*2.8
        var d:=a-UP*2.8
        faces.append_array(PackedVector3Array([a,b,c,c,d,a]))
    var form:=ConcavePolygonShape3D.new()
    form.backface_collision=true
    form.set_faces(faces)
    var rim:=CollisionShape3D.new()
    rim.shape=form
    solid.add_child(rim)

func _collider(size0:Vector3,p:Vector3,pitch:=.0)->void:
    var c:=CollisionShape3D.new()
    var b:=BoxShape3D.new()
    b.size=size0
    c.shape=b
    c.position=p
    c.rotation.x=pitch
    solid.add_child(c)

func _walkway()->void:
    var catalog:Dictionary=hub.mats.d.duplicate()
    for i in 3:
        var part:=ShaderMaterial.new()
        part.shader=preload("res://shaders/west_tarn_wood.gdshader")
        part.set_shader_parameter("axis",i)
        part.set_shader_parameter("grain",preload("res://assets/surface/life_dark_wood_Diffuse.jpg"))
        part.set_shader_parameter("fibres",preload("res://assets/surface/life_dark_wood_nor_gl.jpg"))
        timber.append(part)
        catalog[WOOD[i]]=part
    var cable:=StandardMaterial3D.new()
    cable.albedo_color=Color("796445")
    cable.roughness=.938
    catalog["Hemp"]=cable
    var g:=Geo.new(catalog)
    var ramp_length:=START-ENTRY
    var slope:=atan2(TOP-.017,ramp_length)
    for i in SPAN+LANDING:
        var d:=ENTRY+(i+.5)*PLANK
        var top:=lerpf(.017,TOP,clampf((i+.5)/RAMP,.0,1.))
        var width:=2.782 if i<SPAN else 6.841
        var pitch:=slope if i<RAMP else .0
        g.box(WOOD[0],Vector3(width+rng.randf_range(-.013,.016),.073,PLANK-.007),
            Vector3(.0,top-.0365,-d),.0,pitch)
        # Recessed iron pins at the stringers. Their spacing follows the boards.
        for side:float in [-1.,1.]:
            var x:=side*(width*.5-.283)
            g.cyl("steel_gray",.011,.012,.003,Vector3(x,top,-d),6)
    _collider(Vector3(2.782,.144,ramp_length+.029),Vector3(.0,(TOP+.017)*.5-.072,-.5*(START+ENTRY)),slope)
    _collider(Vector3(2.782,.204,TAIL-START),Vector3(.0,TOP-.102,-(START+TAIL)*.5))
    _collider(Vector3(6.841,.211,END-TAIL),Vector3(.0,TOP-.1055,-(END+TAIL)*.5))
    for i in range(-3,4):
        var x:=float(i)*1.069
        var z:=START if abs(i)<=1 else TAIL
        g.box(WOOD[1],Vector3(.174,.214,END-z),Vector3(x,TOP-.177,-(z+END)*.5))
    for side:float in [-1.,1.]:
        var right:=side*1.296
        _rail(g,Vector3(right,.0,-START),Vector3(right,.0,-TAIL),11)
        _rail(g,Vector3(right,.0,-TAIL),Vector3(side*3.314,.0,-TAIL),1,false)
        # The ring walk joins the two sides of the landing.
    _rail(g,Vector3(-3.314,.0,-END),Vector3(3.314,.0,-END),4,false,true)
    # A short bench now sits against the front rail, clear of the ring walk.
    for i in 4:
        g.box(WOOD[1],Vector3(1.61,.058,.102),Vector3(2.35,TOP+.426,-34.61+.113*i))
    for s:float in [-1.,1.]:
        var x:=2.35+s*.651
        g.box(WOOD[0],Vector3(.107,.071,.508),Vector3(x,TOP+.363,-34.44))
        for j in 2:
            g.box(WOOD[2],Vector3(.073,.336,.084),Vector3(x,TOP+.164,-34.57+.261*j))
    _collider(Vector3(1.61,.452,.481),Vector3(2.35,TOP+.226,-34.44))
    var mesh:=g.commit(self,"PineBoardwalk",true)
    mesh.visibility_range_end=263.
    mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func _rail(g:Geo,a:Vector3,b:Vector3,segments:int,first:=true,last_post:=false)->void:
    var d:=b-a
    var axis:=d.normalized()
    var across:=absf(axis.x)>.5
    var length:=d.length()
    var high:=TOP+1.017
    var mid:=(a+b)*.5
    var side:=axis.cross(UP)
    var size0:=Vector3(length,.088,.129) if across else Vector3(.129,.088,length)
    g.box(WOOD[0] if across else WOOD[1],size0,mid+UP*high)
    var guard:=Vector3(length,1.063,.13) if across else Vector3(.13,1.063,length)
    _collider(guard,mid+UP*(TOP+.519))
    var previous:=a
    for i in segments+1:
        var point:=a+d*(float(i)/segments)
        if (first or i>0) and (not last_post or i<segments):
            var footing:=minf(.0,_height(Vector2(point.x,point.z)))-.191
            var post:=point+UP*footing
            g.box(WOOD[2],Vector3(.132,high-footing,.132),post+UP*((high-footing)*.5))
            if footing< -.63:
                g.cyl(WOOD[2],.132,.151,TOP-.096-footing,post,12)
                g.cyl("steel_gray",.139,.139,.061,point-UP*.083,12)
            for y:float in [.23,.532,.837]:
                g.cyl("steel_gray",.098,.098,.026,point+UP*(y+TOP-.013),10)
            for s:float in [-1.,1.]:
                g.cyl_between("steel_gray",point+UP*(high-.123)+s*side*.059,
                    point+UP*(high-.123)+s*side*.077,.023,6)
        if i==0:continue
        for j in 3:
            var rise:=TOP+.23+.303*j
            var prev:=previous+UP*rise
            for k in range(1,7):
                var u:=k/6.
                var next:=previous.lerp(point,u)+UP*(rise-.337*u*(1.-u))
                g.cyl_between("Hemp",prev,next,.0157,6)
                prev=next
        previous=point

func _plant(k:int,p:Vector2,width:float,stretch:=1.)->void:
    if p.y> -4.86:return
    if p.y> -36. and absf(p.x)<(4.69 if p.y< -28.622 else 2.41):return
    var y:=_height(p)
    if k in [BANK.REED,BANK.STRAW,BANK.SEDGE]:
        if y<WATER-.561 or y>WATER+.472:return
    elif k!=BANK.SHINGLE and y<WATER+.036:return
    var form:Array=forms[k]
    var pos:=Vector3(p.x,y-minf(.065,width*.037),p.y)
    var ratio:float=width/form[2]
    var basis0:=Basis(UP,rng.randf()*TAU).scaled_local(Vector3(ratio,ratio*stretch,ratio))
    var offset:Vector3=pos-basis0*form[3]
    var ripeness:=.52+.371*sin(p.x*.298+p.y*.117)+.157*sin(p.x*1.17)
    var c:=Color(rng.randf_range(.735,1.036),clampf(ripeness,.09,.991),rng.randf_range(.806,.976),1.)
    var sector:=floori(fposmod((p-CENTER).angle()+.131,TAU)*14./TAU) if k<tree0 else floori(fposmod((p-CENTER).angle()+.131,TAU)*8./TAU)
    if k==BANK.SHINGLE:c=Color(WATER+O.y-88.,.0,.0,rng.randf())
    var key:=k*16+sector
    if not batches.has(key):batches[key]=PackedFloat32Array()
    var batch:PackedFloat32Array=batches[key]
    batch.append_array(PackedFloat32Array([
        basis0.x.x,basis0.y.x,basis0.z.x,offset.x,basis0.x.y,basis0.y.y,basis0.z.y,offset.y,
        basis0.x.z,basis0.y.z,basis0.z.z,offset.z,c.r,c.g,c.b,c.a]))
    batches[key]=batch
    if k>=tree0:
        var trunk:=CapsuleShape3D.new()
        trunk.radius=clampf(width*.018,.094,.242)
        trunk.height=width*.441
        var hit:=CollisionShape3D.new()
        hit.shape=trunk
        hit.position=pos+UP*trunk.height*.5
        solid.add_child(hit)

func _plants(bank)->void:
    var creek=hub.get_node("Creek")
    for k in bank.forms.size():
        if not bank.forms[k]:
            forms.append(null)
            continue
        var form:Array=bank.forms[k].duplicate()
        if k==BANK.SHINGLE:form[1]=creek.shingle
        elif k in [BANK.REED,BANK.STRAW,BANK.SEDGE,BANK.BUSH,BANK.OVERHANG,BANK.FERN,BANK.FLOWER]:
            var mat:ShaderMaterial=form[1].duplicate()
            form[1]=mat
            swaying.append(mat)
            bank.grove.motion.bind(mat)
        forms.append(form)
    tree0=forms.size()
    for tree:String in ["willow","pine","autumn","round"]:
        var variants:Array=region.library.get_meta(tree)
        var mesh:Mesh=variants[0][0]
        crown_lods.append(variants[0][1])
        forms.append([mesh,null,mesh.get_aabb().size.y,Vector3.ZERO,247.])
    # Long, discontinuous colonies of Phragmites. The reflected sun has
    # room to show between the long spits and across the western shallows.
    for i in 353:
        var a:=i*TAU/353.
        var angle:=a+.004*sin(61.*a)
        var direction:=Vector2.from_angle(angle)
        var radius:=_radius(angle,1.027)
        var center:=CENTER+direction*radius
        var volume:=.398+.216*cos(16.*a)+.187*sin(31.*a)+.147*sin(8.*a)
        if i%14==3:
            var shore:=CENTER+direction*_radius(a,1.127)
            _plant(tree0+(i%4),shore,rng.randf_range(6.52,12.63))
        if volume<.241:continue
        for j in ceili(volume*6.):
            var p:=center+Vector2(rng.randfn(.0,1.732),rng.randfn(.0,1.314))
            var variant:=BANK.STRAW if sin(.327*p.x+.651*p.y)+rng.randf()>.974 else BANK.REED
            _plant(variant,p,rng.randf_range(.693,1.103),rng.randf_range(.674,1.124))
        if i%3==0:
            _plant(BANK.BUSH,center+direction*4.17,rng.randf_range(.94,2.717))
    for row in [[-5.218,-14.061,7.131,3],[-9.628,-17.741,9.132,0],
        [-16.647,-12.673,10.427,2],[6.312,-17.213,8.317,2],[11.612,-23.628,8.959,0],
        [14.832,-14.325,8.763,1],[-26.418,-10.823,7.232,1],[27.33,-11.311,7.763,3]]:
        _plant(tree0+row[3],Vector2(row[0],row[1]),row[2])
    for i in 77:
        var x:=rng.randf_range(-33.,32.)
        var angle:=atan2(84.,x)
        var p:=CENTER+Vector2.from_angle(angle)*_radius(angle,1.029)
        if sin(x*.517)+.4*sin(x*1.694)< -.661:continue
        for j in 6:
            var q:=p+Vector2(rng.randfn(.0,.862),rng.randfn(.0,1.168))
            var variant:=BANK.SEDGE if j%3==1 else (BANK.REED if j%2==0 else BANK.STRAW)
            _plant(variant,q,rng.randf_range(.526,1.104),rng.randf_range(.672,1.138))
        for j in 9:
            var q:=p+Vector2(rng.randfn(.0,1.196),rng.randfn(.61,1.817))
            _plant(BANK.SHINGLE,q,rng.randf_range(.048,.496),rng.randf_range(.582,1.121))
    # Dense low plants beside the near boards instead of a clipped lawn.
    for i in 64:
        var x:=rng.randf_range(2.522,16.31)*(1. if i%2==0 else -1.)
        var z:=rng.randf_range(-20.713,-5.57)
        for j in 8:
            var p:=Vector2(x+rng.randfn(.0,.622),z+rng.randfn(.0,.662))
            var k:=BANK.OVERHANG
            if j==0 and i%3==1:k=BANK.BUSH
            elif j%4==1:k=BANK.FERN
            elif i%7==1:k=BANK.FLOWER
            var width:=rng.randf_range(.614,1.247)
            _plant(k,p,width,rng.randf_range(.723,1.073))
    for key:int in batches:
        var k:=floori(key/16.)
        var model:Array=forms[k]
        var buffer:PackedFloat32Array=batches[key]
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_custom_data=true
        mm.mesh=model[0]
        mm.instance_count=buffer.size()/16
        mm.buffer=buffer
        var node:=MultiMeshInstance3D.new()
        node.name="Colony%d"%key
        node.multimesh=mm
        if model[1]:node.material_override=model[1]
        var rules:Dictionary=hub.lake.rules
        if k>=tree0:
            # Split the old lake-wide groups into sectors. Each one switches
            # between full branches and the matching silhouette independently.
            var far:=MultiMeshInstance3D.new()
            var low:=mm.duplicate() as MultiMesh
            low.mesh=crown_lods[k-tree0]
            far.multimesh=low
            far.visibility_range_begin=rules.crownDetailM
            far.visibility_range_end=rules.crownFarM
            far.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
            far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(far)
            node.visibility_range_end=rules.crownDetailM
        else:
            node.visibility_range_end=float(model[4])+rules.reedsExtraM
        node.visibility_range_end_margin=5. if k<tree0 else 0.
        node.extra_cull_margin=.36
        node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        node.lod_bias=.342
        if k<tree0 and k!=BANK.BUSH:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(node)
    batches.clear()

func _part(host:Node3D,key:String,at:=Vector3.ZERO)->MeshInstance3D:
    var library:Dictionary=FLOCK.get_meta("parts")
    var shape:=MeshInstance3D.new()
    shape.mesh=library[key]
    shape.position=at
    shape.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    shape.visibility_range_end=64.
    if key in ["wake","shadow"]:shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    host.add_child(shape)
    return shape

func _cove()->void:
    for tag:String in ["drake","hen"]:
        var duck:=Node3D.new()
        duck.name=tag
        duck.scale=Vector3.ONE*(1.132 if tag=="drake" else 1.057)
        add_child(duck)
        var bird:=_part(duck,tag)
        heads.append(_part(bird,tag+"_head",Vector3(.112,.096,.0)))
        _part(duck,"wake")
        _part(duck,"shadow")
        ducks.append(duck)
    _swim(.0)

func _watch()->String:
    hub.sit(O+Vector3(.0,1.472,-34.368),O+Vector3(.051,-.432,-38.241))
    hub.player.camera.fov=37.
    return ""

func _swim(dt:float)->void:
    time0+=minf(.081,dt)
    for j in 2:
        var phase:=.276*time0-j*.718
        var x:=1.543*sin(phase)
        var z:=-37.448-.617*cos(phase)-j*.964
        var duck:=ducks[j]
        duck.position=Vector3(x,WATER+.008+.004*sin(2.647*time0+j),z)
        duck.rotation.y=atan2(-.617*sin(phase),1.543*cos(phase))
        var dip:=smoothstep(.906,.991,sin(.687*time0+j*2.89))
        var preen:=smoothstep(.914,.98,cos(.441*time0+j*1.71))
        heads[j].rotation=Vector3(.118*sin(time0*2.1+j),.264*sin(time0*1.14)+preen*2.27,-.887*dip+.032*cos(time0*3.47))
    water.set_shader_parameter("ducks",Vector4(ducks[0].position.x,ducks[0].position.z-CENTER.y,
        ducks[1].position.x,ducks[1].position.z-CENTER.y))

func _process(dt:float)->void:
    var camera:=get_viewport().get_camera_3d()
    if not camera:return
    var eye:=camera.global_position
    var p:=eye-O
    var active:=p.distance_squared_to(Vector3(.0,WATER,CENTER.y))<1440.*1440.
    if visible!=active:visible=active
    if not active:return
    if weather!=hub.world.weather:
        weather=hub.world.weather
        var wet:=1. if weather>=2 else .0
        var autumn:=1. if weather==1 else .0
        water.set_shader_parameter("autumn",autumn)
        for mat in timber:mat.set_shader_parameter("wet",wet)
        for mat in swaying:
            mat.set_shader_parameter("wet",wet)
            mat.set_shader_parameter("season",autumn)
    if last.distance_squared_to(eye)>.021:
        for mat in swaying:mat.set_shader_parameter("eye",eye)
        last=eye
    update-=dt
    if update<=.0:
        update=.128
        for key:String in FIELDS:
            var value=hub.mats.water_material.get_shader_parameter(key)
            if value!=null:water.set_shader_parameter(key,value)
    if p.distance_squared_to(Vector3(.0,.0,-36.))<64.*64.:_swim(dt)
