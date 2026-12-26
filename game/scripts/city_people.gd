extends Node
## Additional foot traffic uses the original CampusWorld walker records.
## Names, positions, talk targets and bike actors remain under their
## existing owners. Garments and close details share the Mint CC0 scans.
const People=preload("res://scripts/pedestrians.gd")
const Gear=preload("res://scripts/city_people_gear.gd")
const FABRIC=preload("res://shaders/city_people.gdshader")
const TRIM=preload("res://shaders/city_people_gear.gdshader")
const TOPS:=["e2decf","374440","714136","485d6e","bd9471","475948","a49684",
    "293649","3c2e38","a0574c","856875","607888","be9b61","7e8671","d6caca",
    "353439","996f52","263840","c8b58b","889d9b","344333","d9c6ab","535365"]
const JEANS:=["303442","475461","363632","212529","76684b","2c3b4e","536480","494745","46372d","717679"]
const TONES:=["252627","3c2e29","252528","49332c","191e26","382822","2e2724","6b4432","262422","1d1b1a"]
const SHOES:=["e2ded6","34343a","362d29","394558","686158","d4c6a9","675347","3b423e","24242c","e8e7de"]
const NONE:=Color(0.,0.,0.,0.)
const WARDROBE:=["Frames","Cap","Rucksack","Purchase","Coffee","Umbrella",
    "Phone","Apron","TrekkingPole","OvernightPack","Flask"]
const SPAN:=31.

class Look:
    var outfit:=0
    var style:=Vector4.ZERO
    var apron:=Vector3.ZERO
    var timing:=.0
    var gaze:=Vector4.ZERO
    var objects:Array[MeshInstance3D]=[]
    var extra:Array[int]=[]
    var seed0:=0
    var hold:=0
    var staff:=false
    var rain:=false
    var active:=false
    var blinking:=3.7
    var interested:=.0
    var carry:=-1
    var moving:=false
    var partner:MeshInstance3D
    var speaking_first:=false
    var exchange:=.0
    var visitor:=false
    var attendance:=.0
    var priority:=.0
    var hiker:=false
    var kinematics:=Vector4.ZERO

# One arc-length table shared by everyone following a particular shopping
# street. Duplicate waypoints are ignored. Height is linearly interpolated
# between the actual floor levels rather than sampled from a mountain DEM.
class Footway:
    var knots:=PackedVector3Array()
    var lengths:=PackedFloat32Array()
    var total:=.0
    func _init(points:PackedVector3Array)->void:
        for waypoint in points:
            if not knots.is_empty():
                var d:=waypoint-knots[-1]
                var distance:=Vector2(d.x,d.z).length()
                if distance<.032:continue
                total+=distance
            knots.append(waypoint)
            lengths.append(total)
    func sample(at:float)->Vector3:
        var n:=clampi(lengths.bsearch(at),1,lengths.size()-1)
        var u:=clampf((at-lengths[n-1])/(lengths[n]-lengths[n-1]),0.,1.)
        return knots[n-1].lerp(knots[n],u)
    func advance(track:Dictionary,dt:float)->void:
        if track.get("waiting",false):track.waiting=false
        var distance:float=track.dist
        var remaining:=minf(distance,total-distance)
        var held:float=track.resting
        if held>.0:
            track.resting=maxf(.0,held-dt)
            track.city_stop=true
            return
        track.city_stop=false
        var t:float=track.trip_time
        var ease:=.449+.551*smoothstep(.0,.827,remaining)
        if absf(float(track.get("city_grade",.0)))>.202:ease*=.733
        var delta:float=track.speed*dt*ease*track.get("city_pace",1.)*(1.+.034*sin(t*.927)+.019*cos(t*.437))
        track.trip_time=t+dt
        var next:float=distance+track.dir*delta
        if next<.0 or next>total:
            next=clampf(next,.0,total)
            track.dir=-track.dir
            track.drift=-track.drift
            track.resting=track.wait_at_end
        track.dist=next
        track.phase=fposmod(track.phase+absf(next-distance)/track.stride,1.)
        var pos:=sample(next)
        var tangent:=sample(minf(total,next+.49))-sample(maxf(.0,next-.49))
        var forward:=Vector2(tangent.x,tangent.z).normalized()
        if forward.is_zero_approx():forward=track.heading
        track.heading=forward
        track.city_grade=tangent.y/maxf(.01,Vector2(tangent.x,tangent.z).length())
        var side:float=track.offset_lane+.029*sin(t*.79+track.offset_lane)
        track.base=Vector2(pos.x,pos.z)+forward.orthogonal()*side
        track.ground_y=pos.y

var hub
var crowd
var library:People
var clothes:Array[ShaderMaterial]=[]
var attachments:Array[ShaderMaterial]=[]
var styles:Dictionary={}
var catalog:Array[Dictionary]=[]
var active:Array[Dictionary]=[]
var rng:=RandomNumberGenerator.new()
var elapsed:=.0
var scan:=.0
var old_weather:=-1
var last_position:=Vector3.INF
var shade:MultiMesh
var shade_count:=0
var office_slot:=-1
var retime_wait:=.0
var pending:Array[Dictionary]=[]

static func install(h):
    var current=h.get_node_or_null("CityPeople")
    if current:return current
    var district:=new()
    district.name="CityPeople"
    district.hub=h
    district.crowd=h.world
    district.process_priority=12
    h.add_child(district)
    district._populate()
    return district

static func lane(h,points:PackedVector3Array,count:int,half_width:=.69)->void:
    var district=install(h)
    district.add_route(points,count,half_width)

# Keep dynamic pedestrians together, away from the already crowded baked prop root.
var residents:=Node3D.new()
var sequence:=0
func _populate()->void:
    residents.name="Residents"
    add_child(residents)
    var begin:=Time.get_ticks_msec()
    rng.seed=640615
    _contact_shadows()
    # Retain the two bicycle schedules even in scenes where the market
    # counters have not yet requested the original street dressing pass.
    People.street_life(crowd)
    library=People.new()
    for i in library.catalog.size():
        var cloth:=ShaderMaterial.new()
        cloth.shader=FABRIC
        cloth.set_shader_parameter("outfit",i)
        cloth.set_shader_parameter("fabric",library.wardrobe[i].get_shader_parameter("fabric"))
        cloth.set_shader_parameter("detail",library.wardrobe[i].get_shader_parameter("detail"))
        clothes.append(cloth)
        var gear:=ShaderMaterial.new()
        gear.shader=TRIM
        gear.set_shader_parameter("outfit",i)
        attachments.append(gear)
    for entry:Dictionary in crowd.walkers:
        if entry.get("cycling",false) or entry.has("city_look"):continue
        var actor:MeshInstance3D=entry.node
        if not is_instance_valid(actor) or not actor.material_override is ShaderMaterial:continue
        var material:=actor.material_override as ShaderMaterial
        var index=material.get_shader_parameter("outfit")
        if index==null or int(index)<0 or int(index)>=clothes.size():continue
        _pavement(entry)
        _clear_plaza(entry)
        _tailor(entry,int(index),false,NONE)
    var initial:=catalog.size()
    _streets()
    _places()
    if crowd.west:_mountains(crowd.west)
    _process(.0)
    print("[City people] ",initial," existing, ",catalog.size()-initial," arrivals, ",Time.get_ticks_msec()-begin," ms")

func _linear(c:Color)->Vector3:
    var rgb:=c.srgb_to_linear()
    return Vector3(rgb.r,rgb.g,rgb.b)

# Small under-foot occlusion from a single batched draw. The darker heel
# follows the same contact and lift phase used by the two-link leg solver.
func _contact_shadows()->void:
    var receiver:=MultiMeshInstance3D.new()
    receiver.name="FootContact"
    receiver.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    receiver.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    var sheet:=PlaneMesh.new()
    sheet.size=Vector2(1.33,1.48)
    var material:=ShaderMaterial.new()
    material.shader=preload("res://shaders/city_people_ground.gdshader")
    sheet.material=material
    shade=MultiMesh.new()
    shade.transform_format=MultiMesh.TRANSFORM_3D
    shade.use_custom_data=true
    shade.mesh=sheet
    shade.instance_count=96
    shade.visible_instance_count=0
    receiver.multimesh=shade
    crowd.props_root.add_child(receiver)

func _contact(actor:MeshInstance3D,track:Dictionary,walking:bool)->void:
    if shade_count>=shade.instance_count or track.has("path"):return
    var tr:=actor.transform
    tr.origin.y+=.012
    var grade:float=track.get("city_grade",.0)
    if grade!=.0:
        tr.basis.z.y=tr.basis.z.length()*grade*float(track.dir)
    if track.has("west_hike"):
        var slope:Vector2=track.slope
        tr.basis.x.y=tr.basis.x.length()*slope.x
        tr.basis.z.y=tr.basis.z.length()*slope.y
    var phase:float=track.phase if walking else .0
    shade.set_instance_transform(shade_count,tr)
    shade.set_instance_custom_data(shade_count,Color(phase,1. if walking else .0,.0,.0))
    shade_count+=1

func near_door(center:Vector3,radius_x:float,radius_z:float)->bool:
    for track in active:
        if not track.mobile:continue
        var actor:MeshInstance3D=track.node
        if not is_instance_valid(actor) or not actor.visible:continue
        var gap:=actor.global_position-center
        if absf(gap.y)<1.7 and absf(gap.x)<radius_x and absf(gap.z)<radius_z:return true
    return false

func _tailor(track:Dictionary,face:int,staff:bool,uniform_color:Color)->void:
    var actor:MeshInstance3D=track.node
    var look:=Look.new()
    track.city_look=look
    look.staff=staff
    look.outfit=face
    look.moving=track.mobile
    look.visitor=track.has("city_trip")
    look.seed0=rng.randi_range(0,97537)
    look.priority=float(look.seed0%883)/883.
    look.timing=rng.randf_range(-15.,16.)
    look.interested=rng.randf_range(.0,1.)
    look.blinking=rng.randf_range(2.46,5.39)
    var roll:=rng.randf()
    var cap:=false
    var bag:=false
    if track.has("accessory"):
        var obsolete:MeshInstance3D=track.accessory
        cap=track.get("cap",false)
        bag=not cap
        track.erase("accessory")
        if is_instance_valid(obsolete):
            obsolete.visible=false
            obsolete.queue_free()
    if not staff:
        if cap or roll<.116:look.extra.append(1)
        elif roll<.361:look.extra.append(0)
        if (bag or rng.randf()<.189) and face<3:look.extra.append(2)
        if face in [0,1]:
            var choice:=rng.randf()
            look.hold=1 if choice<.247 else (2 if choice<.414 else 0)
            look.rain=rng.randf()<.571
    elif face==0 or face==3:
        look.extra.append(0)
        look.extra.append(7)
    var upper:=Color(TOPS[rng.randi()%TOPS.size()])
    var lower:=Color(JEANS[rng.randi()%JEANS.size()])
    if face==0 and upper.v>.717:upper=upper.darkened(.263)
    if face==1 and upper.v<.404:upper=upper.lightened(.147)
    if staff:
        upper=Color("beb4a9") if face!=0 else Color("425055")
        lower=Color("343533")
        look.apron=_linear(uniform_color)
    var sample0:=rng.randi_range(0,9) if not staff else 7
    var age:=rng.randf_range(.131,.817) if face in [0,3,4] else rng.randf_range(.031,.486)
    look.style=Vector4(float(sample0),age,rng.randf(),.0)
    actor.material_override=clothes[face]
    actor.set_instance_shader_parameter("coat",_linear(upper))
    actor.set_instance_shader_parameter("pants",_linear(lower))
    var hair:=Color(TONES[(look.seed0/101)%TONES.size()])
    var shoe:=Color(SHOES[(look.seed0/7)%SHOES.size()])
    actor.set_instance_shader_parameter("dye_hair",_linear(hair))
    actor.set_instance_shader_parameter("sneaker",_linear(shoe))
    actor.set_instance_shader_parameter("offset",look.timing)
    actor.set_instance_shader_parameter("persona",look.style)
    actor.set_instance_shader_parameter("apron",look.apron)
    actor.set_instance_shader_parameter("attention",look.gaze)
    if track.mobile:People.pose(actor,track.phase)
    else:actor.set_instance_shader_parameter("body",Vector4.ZERO)
    actor.lod_bias=2.39 if staff else .816
    actor.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    catalog.append(track)
    office_slot=-1

func _make(pos:Vector3,yaw:float,face:int,shop:bool)->MeshInstance3D:
    var actor:=MeshInstance3D.new()
    actor.name="CounterAttendant" if shop else "Visitor"
    actor.mesh=library.catalog[face]
    var tall:=rng.randf_range(1.69,1.853) if face in [0,2] else rng.randf_range(1.569,1.728)
    if shop:tall=1.758 if face in [0,2] else 1.663
    var height:=tall/actor.mesh.get_aabb().size.y
    actor.scale=Vector3(rng.randf_range(.944,1.066),1.,rng.randf_range(.957,1.064))*height
    actor.position=pos
    actor.rotation.y=yaw
    actor.extra_cull_margin=.666
    actor.visibility_range_end=76. if shop else 68.
    actor.visibility_range_end_margin=4.
    sequence+=1
    actor.name="Resident"+str(sequence)
    residents.add_child(actor)
    return actor

func stationary(pos:Vector3,rotation_y:float,model_index:int,shop_staff:=true,
        uniform_color:=Color("ad8767"))->MeshInstance3D:
    var face:=clampi(model_index,0,clothes.size()-1)
    var actor:=_make(pos,rotation_y,face,shop_staff)
    var track:={"node":actor,"base":Vector2(pos.x,pos.z),"mobile":false,"ground_y":pos.y}
    _tailor(track,face,shop_staff,uniform_color)
    if not shop_staff:crowd.walkers.append(track)
    scan=.0
    return actor

func add_route(points:PackedVector3Array,count:int,half_width:=.69)->void:
    _walk(points,count,half_width,-1)

func _walk(points:PackedVector3Array,count:int,half_width:float,forced_face:int)->void:
    if points.size()<2 or count<1:return
    var line:=Footway.new(points)
    if line.total<.91:return
    var room:=maxf(.0,half_width-.251)
    var i:=0
    var last_style:=-1
    while i<count:
        var paired:=i<count-1 and room>.469 and rng.randf()<.321
        var group:=2 if paired else 1
        var rate:=rng.randf_range(1.008,1.477) if not paired else rng.randf_range(.971,1.146)
        var phase:=rng.randf_range(.0,11.6)
        var direction:float=-1. if rng.randf()<.48 else 1.
        var start:=(i+(.99 if paired else rng.randf_range(.181,.813)))*line.total/count
        var wait0:=rng.randf_range(.316,1.513) if line.total<31. else rng.randf_range(.081,.49)
        for j in group:
            var face:int=[0,1,2,1,0][rng.randi()%5]
            if face==last_style:face=(face+1+(i%2))%3
            if j==1:face=1 if int(catalog[-1].city_look.outfit)!=1 else 0
            if forced_face>=0:face=forced_face
            last_style=face
            var lane0:=rng.randf_range(-room*.514,room*.514)
            if paired:lane0=(-1. if j==0 else 1.)*minf(.493,room*.837)
            var at:=clampf(start+j*.131,.01,line.total-.01)
            var pos:=line.sample(at)
            var actor:=_make(pos,.0,face,false)
            var track:={"node":actor,"mobile":true,"city_trip":line,"heading":Vector2.RIGHT,
                "a":Vector2(points[0].x,points[0].z),"length":line.total,"dist":at,
                "dir":direction,"speed":rate,"phase":rng.randf(),"stride":People.STRIDE*actor.scale.y,
                "drift":.0,"trip_time":phase,"offset_lane":lane0,"city_space":maxf(.294,room),
                "wait_at_end":wait0,"resting":.0,"city_stop":false,"ground_y":pos.y}
            line.advance(track,.0)
            var heading:Vector2=track.heading*direction
            actor.rotation.y=atan2(heading.x,heading.y)
            actor.position=Vector3(track.base.x,track.ground_y,track.base.y)
            _tailor(track,face,false,NONE)
            crowd.walkers.append(track)
            if j:_pair(catalog[-2],track)
        i+=group
    scan=.0

func _pavement(track:Dictionary)->void:
    if not track.mobile or track.has("path") or not track.has("a"):return
    var a:Vector2=track.a
    var b:Vector2=a+track.heading*track.length
    if a==Vector2(288.,180.):
        # This legacy diagonal cut through New Zhongguancun and its plinth.
        a=Vector2(286.4,198.42)
        b=Vector2(325.,202.41)
    elif a==Vector2(322.,260.):
        a=Vector2(324.49,259.)
        b=Vector2(324.49,241.2)
    elif a==Vector2(360.,100.):
        # A residential block starts at X 368. Stay on the public side.
        a=Vector2(364.96,102.91)
        b=Vector2(364.96,73.26)
    elif a==Vector2(366.,126.):
        b=Vector2(366.,138.02)
    elif is_equal_approx(a.x,b.x):
        if is_equal_approx(a.x,333.2):
            a.x=330.91
            if a.y<0.:b.y=97.24
        elif is_equal_approx(a.x,362.8):
            a.x=365.07
            if a.y>169.:a.y=205.86
        elif is_equal_approx(a.x,241.) and a.y>=180.:a.x=239.13
        elif is_equal_approx(a.x,271.5) and a.y>=180.:a.x=272.82
        elif is_equal_approx(a.x,288.) and a.y==10.:a.x=286.494
        elif is_equal_approx(a.x,-427.) and a.y==-640.:a.x=-425.36
        elif is_equal_approx(a.x,-397.2) and a.y==-310.:a.x=-398.75
        elif a==Vector2(-590.,70.):a.x=-596.35
        else:return
        b.x=a.x
    elif (absf(a.y-139.5)<2.57 and absf(b.y-139.5)<2.57) or (absf(a.y-164.5)<1.07 and absf(b.y-164.5)<1.07):
        a.y=138.04 if a.y<152. else 165.979
        b.y=a.y
        if a.x<336. and b.x>360.:
            if a.x>290.:b.x=333.59
            else:a.x=364.84
    elif is_equal_approx(a.y,b.y):
        if a.y in [-385.,-450.,-516.,-590.]:
            a.y-=7.41 if a.y!=-385. else 6.47
            if a.x< -430.:b.x=-433.
            else:a.x=-392.
        elif a==Vector2(-410.,-289.):a.y=-287.31
        elif a==Vector2(-300.,-259.5):a.y=-261.172
        elif a==Vector2(-430.,223.5):a.y=222.926
        else:return
        b.y=a.y
    else:return
    var progress:float=track.dist/track.length
    track.a=a
    track.heading=(b-a).normalized()
    track.length=a.distance_to(b)
    track.dist=track.length*progress
    track.base=a.lerp(b,progress)
    track.city_space=.49
    track.node.position=Vector3(track.base.x,.064,track.base.y)

func _clear_plaza(track:Dictionary)->void:
    # The baked plaza has a raised spiral plinth with a 14.2 m base,
    # flower boxes at 17.2 m and two rows of seats at Z 216 and 250.
    var center:Vector2=track.base
    if track.mobile and track.has("a") and not track.has("path"):
        var start:Vector2=track.a
        if start==Vector2(333.,100.) or start==Vector2(363.,202.):
            # The old baked routes followed the station stairs in XZ only.
            # Draw those walkers along the corresponding raised route too.
            var climb:=_station_steps(start.x==333.)
            var trail:=Footway.new(climb)
            track.dist=trail.total*float(track.dist)/float(track.length)
            track.length=trail.total
            track.a=Vector2(climb[0].x,climb[0].z)
            track.merge({"city_trip":trail,"trip_time":.0,"offset_lane":-.273,
                "city_space":.711,"wait_at_end":1.47,"resting":.0,"city_stop":false})
            trail.advance(track,.0)
            track.node.position=Vector3(track.base.x,track.ground_y,track.base.y)
            return
    if center.x<221. or center.x>329. or center.y<175. or center.y>431.:return
    if not track.mobile:
        for seat:Vector2 in [Vector2(292.,222.),Vector2(318.,222.),Vector2(300.,244.),
                Vector2(312.,244.),Vector2(286.,240.),Vector2(324.,238.)]:
            if center.distance_squared_to(seat)>.481:continue
            var d:=(seat-Vector2(305.,232.)).normalized()
            track.base=Vector2(305.,232.)+d*19.83+d.orthogonal()*1.74
            track.node.position=Vector3(track.base.x,.064,track.base.y)
        return
    if track.has("path") or not track.has("a"):return
    var a:Vector2=track.a
    var b:Vector2=a+track.heading*track.length
    if is_equal_approx(a.x,222.) and is_equal_approx(b.x,222.):
        a.x=239.04
        b.x=239.04
    elif is_equal_approx(a.x,305.) and is_equal_approx(b.x,305.):
        var side:=282.873 if a.y<b.y else 327.214
        a=Vector2(side,206.34 if side<305. else 259.)
        b=Vector2(side,259. if side<305. else 206.34)
    elif a.x>=283. and b.x>=283. and a.y>=224. and a.y<=246. and b.y>=224. and b.y<=251.:
        var z:=212.67 if a.y<230. else 253.76
        a.y=z
        b.y=z
    else:return
    var portion:float=track.dist/track.length
    track.a=a
    track.heading=(b-a).normalized()
    track.length=a.distance_to(b)
    track.dist=track.length*portion
    track.base=a.lerp(b,portion)
    track.node.position=Vector3(track.base.x,.064,track.base.y)

func _station_steps(west:bool)->PackedVector3Array:
    # A 24-tread flight, landing and elevated side platform. For the
    # east stair, mirror the landing about (348,151) over the same track.
    var lane0:=PackedVector3Array([Vector3(333.,.064,94.5),Vector3(333.,.064,100.72),
        Vector3(333.,8.119,122.66),Vector3(333.07,8.119,124.61),
        Vector3(333.64,8.119,125.39),Vector3(334.54,8.119,125.56),
        Vector3(340.57,8.144,125.57),Vector3(341.66,8.144,126.19),
        Vector3(342.16,8.144,127.61),Vector3(342.16,8.144,165.69)])
    if not west:
        for k in lane0.size():
            var point:=lane0[k]
            lane0[k]=Vector3(696.-point.x,point.y,302.-point.z)
    return lane0

func _streets()->void:
    # The lanes mirror the existing pedestrian-only paving in hd_east,
    # hd_north, hd_pku and north_arc. Do not flood road junctions, park
    # trails, the house courtyard or slopes with randomly placed extras.
    for row in [
        # Wudaokou metro, shops and the broad paved approach on either side.
        [281.,138.01,328.,138.01,6,.75],[300.,165.991,331.,165.991,5,.737],
        [330.982,28.,330.982,98.,7,.762],[364.96,25.,364.96,107.,6,.784],
        [364.92,98.31,364.92,121.35,3,.741],[380.,88.,409.,88.,4,.726],
        [375.,138.,452.,138.,6,.742],[372.,165.99,448.,165.99,4,.741],
        [330.961,181.,330.961,279.,6,.784],[365.13,205.,365.13,291.,7,.817],
        # Zhongguancun plaza, two quieter sides of the square.
        [282.831,205.,282.831,259.,4,.792],[327.311,204.,327.311,261.,4,.769],
        [285.,213.114,325.,213.114,6,.998],[318.,254.,290.,257.,4,.946],[290.,207.,320.,209.,4,.936],
        [238.,189.,238.,358.,7,.728],[239.119,181.,239.119,257.,5,.691],
        [248.,-58.,318.,-58.,6,.971],[316.,-52.,251.,-52.,5,.901],
        [282.,-39.,282.,87.,6,.863],[285.,84.,285.,-35.,6,.858],
        # Campus paths and Shangdi transit plazas.
        [-151.,13.8,-41.,13.8,6,.688],[-53.,10.3,-150.,10.3,6,.646],
        [-158.,230.,-102.,230.,5,.752],[-87.,219.,-44.,219.,4,.721],
        [-34.,175.,-34.,209.,3,.717],[-391.,-439.,-391.,-505.,5,.768],
        [-364.,-296.,-314.,-296.,5,.871],[-316.,-311.,-362.,-311.,4,.747],
        [-356.,-320.,-318.,-320.,4,.834],[-425.37,-590.,-425.37,-391.,7,.712],
        [-398.774,-363.,-398.774,-436.,4,.782],[-359.18,-946.,-359.18,-897.,4,.682],
        [-344.11,-2475.,-344.11,-2416.,4,.793]
    ]:
        var a:=Vector3(row[0],.064,row[1])
        var b:=Vector3(row[2],.064,row[3])
        add_route(PackedVector3Array([a,b]),row[4],row[5])
    for anchor:Vector2 in [Vector2(-993.,-780.),Vector2(-942.,-1223.),
            Vector2(-731.,-1014.),Vector2(-282.,-1014.)]:
        var c:=Vector3(anchor.x,.064,anchor.y-4.31)
        add_route(PackedVector3Array([c-Vector3.RIGHT*38.,c+Vector3.RIGHT*38.]),6,.719)

func _pair(first:Dictionary,second:Dictionary)->void:
    var a:Look=first.city_look
    var b:Look=second.city_look
    a.partner=second.node
    b.partner=first.node
    a.speaking_first=true
    a.exchange=a.timing
    b.exchange=a.exchange
    b.priority=a.priority
    b.rain=false

func _pause_at(a:Vector3,b:Vector3,face_a:int,face_b:int)->void:
    var yaw:=atan2(b.x-a.x,b.z-a.z)
    stationary(a,yaw+.236,face_a,false)
    stationary(b,yaw+PI-.176,face_b,false)
    _pair(catalog[-2],catalog[-1])

func _snapshot(at:Vector3,yaw:float,face:int)->void:
    stationary(at,yaw,face,false)
    var visitor:Look=catalog[-1].city_look
    visitor.hold=4
    visitor.rain=false

func _places()->void:
    # Keep a clear path between the gallery planters and the sliding
    # doors. These visitors stay off both the benches and photo stops.
    _snapshot(Vector3(369.57,.064,226.9),1.243,0)
    _pause_at(Vector3(373.91,.064,236.55),Vector3(374.29,.064,237.68),1,2)
    _snapshot(Vector3(-2065.86,22.072,-1028.18),2.631,1)
    _pause_at(Vector3(-2053.2,22.072,-1029.35),Vector3(-2052.2,22.072,-1028.96),4,0)
    _snapshot(Vector3(-975.84,.123,-797.766),-2.78,0)
    _pause_at(Vector3(-995.45,.123,-800.05),Vector3(-994.27,.123,-799.65),2,3)
    _pause_at(Vector3(-125.17,.064,229.21),Vector3(-124.51,.064,228.28),4,1)
    _pause_at(Vector3(-73.43,.064,215.63),Vector3(-72.36,.064,215.26),0,3)
    _snapshot(Vector3(-18.36,.064,245.71),-2.513,0)
    for west:bool in [false,true]:
        add_route(_station_steps(west),6,.953)
    # Keep a ground-level route past each flight as well. The tree pits
    # run down the staircase centre line, with a clear strip by the shops.
    add_route(PackedVector3Array([Vector3(330.67,.064,71.31),Vector3(330.67,.064,122.16),
        Vector3(331.894,.064,124.56),Vector3(331.894,.064,126.82),
        Vector3(330.49,.064,137.11),Vector3(328.44,.064,138.03),
        Vector3(314.16,.064,138.03)]),7,.686)
    add_route(PackedVector3Array([Vector3(365.33,.064,165.42),Vector3(364.13,.064,175.2),
        Vector3(364.13,.064,177.83),Vector3(365.33,.064,180.43),
        Vector3(365.33,.064,207.86)]),5,.686)
    for row in [[-91.,306.,-91.,339.,4],[-89.,342.,-37.,342.,4],
            [-36.,303.,-36.,338.,3],[-91.,301.,-39.,301.,5],
            [-153.,231.56,-102.,231.56,4],[-86.,222.71,-42.,222.71,4]]:
        var a:=Vector3(row[0],.064,row[1])
        var b:=Vector3(row[2],.064,row[3])
        add_route(PackedVector3Array([a,b]),row[4],.889)

func _mountains(west)->void:
    # One side of the road at each stop, with a second hiker on the far
    # approach at Birch Hill. All four stay outside the cyclist's lane.
    var birch:int=west.nearest_index(Vector2(-4650.,-1370.))
    var pasture:int=west.nearest_index(Vector2(-6490.,-860.))
    var saddle:int=west.nearest_index(Vector2(-4920.,-2190.))
    _hiker(west,birch+8,birch+62,2.31,0)
    _hiker(west,birch-54,birch-10,-2.27,1)
    _hiker(west,pasture+7,pasture+44,2.37,2)
    _hiker(west,saddle+7,saddle+41,2.31,3)

func _hiker(west,first:int,last:int,offset:float,index:int)->void:
    var road:PackedVector2Array=west.road
    if first<2 or last+2>=road.size() or last-first<3:return
    var points:=PackedVector3Array()
    for j in range(first,last+1):
        var direction:Vector2=(road[j+2]-road[j-2]).normalized()
        var p:Vector2=road[j]+direction.orthogonal()*offset
        points.append(Vector3(p.x,west.height(p.x,p.y),p.y))
    var face:int=[0,1,1,0][index]
    _walk(points,1,.49,face)
    var track:Dictionary=catalog[-1]
    var look:Look=track.city_look
    var body:MeshInstance3D=track.node
    track.west_hike=west
    track.slope=Vector2.ZERO
    track.offset_lane=.0
    track.city_space=.181
    track.wait_at_end=[3.87,2.93,5.68,4.17][index]
    track.speed=[.941,1.169,.913,1.047][index]
    track.dir=-1. if index in [1,3] else 1.
    track.dist=float(track.length)*float([.19,.73,.142,.227][index])
    track.city_trip.advance(track,.0)
    var forward:Vector2=track.heading*track.dir
    body.rotation.y=atan2(forward.x,forward.y)
    body.position=Vector3(track.base.x,track.ground_y,track.base.y)
    body.name="HillWalker"
    look.hiker=true
    look.priority=.038+float(index)*.057
    look.style=Vector4(3. if index!=1 else 4.,.27+index*.12,.172+index*.207,.0)
    look.rain=false
    look.seed0=[31,62,53,13][index]
    look.extra.clear()
    if index!=1:look.extra.append(1)
    else:look.extra.append(0)
    look.extra.append(9 if index in [0,3] else 2)
    look.hold=5 if index in [0,3] else 6
    body.set_instance_shader_parameter("persona",look.style)
    body.set_instance_shader_parameter("coat",_linear(Color(["a95731","527080","d2b36b","32584b"][index])))
    body.set_instance_shader_parameter("pants",_linear(Color(["3a3f41","2e3a43","424644","6a5d47"][index])))
    body.set_instance_shader_parameter("sneaker",_linear(Color(["43342c","594434","474b49","473937"][index])))

func _attachment(face:int,kind:int,tint:int)->ArrayMesh:
    var model:=face if kind in [0,2,7,9] else 0
    var color:=0 if kind==7 else (tint%3 if kind==0 else tint%8)
    var key:=model*1000+kind*10+color
    if not styles.has(key):
        styles[key]=Gear.new().build(model,kind,color)
    return styles[key]

func _equip(actor:MeshInstance3D,look:Look,k:int)->MeshInstance3D:
    var mesh:=MeshInstance3D.new()
    mesh.name=WARDROBE[k]
    mesh.mesh=_attachment(look.outfit,k,look.seed0+k*31)
    mesh.material_override=attachments[look.outfit]
    mesh.visibility_range_end=SPAN+1.
    mesh.visibility_range_end_margin=1.61
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    mesh.extra_cull_margin=2.19
    actor.add_child(mesh)
    mesh.set_instance_shader_parameter("offset",look.timing)
    mesh.set_instance_shader_parameter("apron",look.apron)
    return mesh

func _dress(actor:MeshInstance3D,look:Look,rainy:bool)->void:
    if not look.active:
        look.active=true
        actor.lod_bias=2.063
        for k in look.extra:
            look.objects.append(_equip(actor,look,k))
    var hold:=3 if rainy and look.rain else look.hold
    if hold==3 and hub.zone_at(actor.global_position+Vector3.UP)!="":hold=look.hold
    if hold==look.carry:return
    if look.carry>0:
        var obsolete:MeshInstance3D=look.objects.pop_back()
        obsolete.visible=false
        obsolete.queue_free()
    look.carry=hold
    if hold>0:
        var item:=8 if hold==5 else (10 if hold==6 else hold+2)
        look.objects.append(_equip(actor,look,item))
    look.style.w=float(hold)
    actor.set_instance_shader_parameter("persona",look.style)
    for obj in look.objects:obj.set_instance_shader_parameter("persona",look.style)

func _sleep(actor:MeshInstance3D,look:Look)->void:
    look.active=false
    look.carry=-1
    look.style.w=.0
    look.gaze=Vector4.ZERO
    actor.set_instance_shader_parameter("persona",look.style)
    actor.set_instance_shader_parameter("attention",look.gaze)
    actor.lod_bias=.816
    for obj in look.objects:
        obj.visible=false
        obj.queue_free()
    look.objects.clear()

func _schedule(eye:Vector3,forward:Vector3)->void:
    var hour:float=hub.main.daylight.hour
    var slot:=floori(hour*3.)
    if slot!=office_slot:
        office_slot=slot
        pending.clear()
        var flow:=.227
        if hour>5.47 and hour<23.4:
            var day:=smoothstep(5.47,8.16,hour)*(1.-smoothstep(18.41,22.81,hour))
            var rush:=maxf(1.-smoothstep(.61,1.68,absf(hour-17.85)),1.-smoothstep(.44,1.36,absf(hour-8.23)))
            flow+=.632*day+.141*rush
        for track in catalog:
            var look:Look=track.city_look
            if not look.moving or look.staff or track.has("path"):continue
            var base:Vector2=track.a
            var retail:bool=look.visitor and (absf(base.x+2060.)<70. or
                (absf(base.x-391.)<26. and absf(base.y-231.)<25.) or
                (absf(base.x+984.)<89. and absf(base.y+827.)<42.))
            if look.hiker:
                look.attendance=smoothstep(5.32,7.03,hour)*(1.-smoothstep(17.19,19.43,hour))
            elif retail:
                look.attendance=.126+.812*smoothstep(6.1,10.,hour)*(1.-smoothstep(18.62,22.38,hour))
            else:
                look.attendance=flow if look.visitor else minf(1.,flow*.776+.287)
            if (look.priority>look.attendance)!=bool(track.get("city_off",false)):pending.append(track)
    # No abrupt disappearance near the camera or during a conversation.
    # Off-screen schedules may sleep, reducing both routing and draw cost.
    for i in range(pending.size()-1,-1,-1):
        var track:=pending[i]
        var look:Look=track.city_look
        if track.get("speaking",false):continue
        var actor:MeshInstance3D=track.node
        if not is_instance_valid(actor):
            pending.remove_at(i)
            continue
        var d:=actor.global_position-eye
        if d.length_squared()<48.*48. and (d.dot(forward)>-1.2 or d.length_squared()<16.):continue
        var off:=look.priority>look.attendance
        track.city_off=off
        if off:actor.visible=false
        pending.remove_at(i)

func _nearby(eye:Vector3,rainy:bool)->void:
    active.clear()
    var loc:=Vector2(eye.x,eye.z)
    for track in catalog:
        var look:Look=track.city_look
        if not look.active and loc.distance_squared_to(track.base)>SPAN*SPAN:continue
        var actor:MeshInstance3D=track.node
        if not is_instance_valid(actor):continue
        var radius:=SPAN+2. if look.active else SPAN
        if actor.visible and eye.distance_squared_to(actor.global_position)<radius*radius:
            _dress(actor,look,rainy)
            active.append(track)
        elif look.active:
            _sleep(actor,look)

# Two-link arm solve for a fixed-length walking pole. The pole sticks
# through the opposite foot's stance, lifts and plants on the next step.
# Compute once per active hiker, not separately for every mesh vertex.
func _pole_pose(track:Dictionary,walking:bool)->Vector4:
    var t:float=track.phase
    var slope:Vector2=track.slope
    var tick:=fposmod(t+.5,1.)
    var flight:=smoothstep(.56,1.,tick)
    var tip_z:=.192
    var tip_y:=.004
    var hand_z:=.286
    var hip_x:=-.272
    var drop:=.0
    var turn:=.0
    if walking:
        tip_z+=People.STRIDE*(.28-tick+flight)
        tip_y+=.093*sin(PI*flight)
        hand_z-=.131*cos(TAU*(t-.045))
        hip_x-=.029*sin(TAU*t)*smoothstep(.12,.9,.85)
        drop=-.041-.033*cos(2.*TAU*(t-.028))
        turn=.067*cos(TAU*(t-.04))
    tip_y+=slope.dot(Vector2(-.361,tip_z))
    var local_z:=(hand_z-hip_x*sin(turn))/cos(turn)
    var hand_x:=hip_x*cos(turn)-local_z*sin(turn)
    var gap:=Vector2(hand_x+.361,hand_z-tip_z)
    var hand_y:=tip_y+sqrt(maxf(.45,1.017*1.017-gap.length_squared()))
    var reach:=Vector2(1.493+drop-hand_y,local_z+.018)
    var upper:=.303279
    var lower:=.350954
    var flex:=acos(clampf((reach.length_squared()-upper*upper-lower*lower)/(2.*upper*lower),-.994,.994))
    var shoulder:=-.042876-reach.angle()+atan2(lower*sin(flex),upper+lower*cos(flex))
    return Vector4(shoulder,.29337-flex,tip_y,tip_z)

func _gesture(track:Dictionary,eye:Vector3,dt:float)->void:
    var look:Look=track.city_look
    var actor:MeshInstance3D=track.node
    if not is_instance_valid(actor) or not actor.visible:return
    var p:=actor.to_local(eye)
    var near:=p.length_squared()
    var conversation:bool=track.get("speaking",false)
    var phase:=elapsed+look.timing
    var close:=look.staff or conversation
    var nose:=.132
    var turn0:=.0
    var nod:=.0
    var glance:=cos(phase*.731)+sin(phase*.422)
    var wants:=glance>-.112+look.interested*.596
    if p.z>nose and (close or wants):
        var yaw:=atan2(-p.x,p.z)
        var strength:=1.-smoothstep(1.63,6.37 if close else 3.85,sqrt(near))
        if absf(yaw)<1.18:
            turn0=clampf(yaw,-.816,.816)*strength
            var pitch:=atan2(1.753-p.y,maxf(.661,Vector2(p.x,p.z).length()))
            nod=clampf(pitch,-.331,.319)*strength
    elif not close and not track.mobile:
        turn0=.213*sin(phase*.686)+.154*sin(phase*.328)
        nod=.047*cos(phase*.748)
    if conversation:nod+=.037*sin(phase*5.633)
    var blink_phase:=fposmod(phase+.097*sin(phase*1.061),look.blinking)
    var blink:=smoothstep(.0,.068,blink_phase)*(1.-smoothstep(.092,.209,blink_phase))
    var mouth:=.53+.461*sin(phase*13.92) if conversation else .0
    if not conversation and is_instance_valid(look.partner) and look.partner.visible:
        var companion:=actor.to_local(look.partner.global_position)
        var distance:=companion.length()
        if distance<1.99 and absf(companion.y)<.351 and companion.z>-.512:
            var beat:=elapsed+look.exchange
            var reply:=sin(beat*.827+.76*sin(beat*.316))
            var talking:=reply>.152 if look.speaking_first else reply<-.152
            var engage:=1.-smoothstep(1.5,2.02,distance)
            if track.mobile:engage*=smoothstep(-.218,.423,sin(phase*.891))
            turn0=lerpf(turn0,clampf(atan2(-companion.x,companion.z),-.681,.682),engage)
            nod+=engage*(.013 if talking else .058)*sin(phase*4.302)
            if talking:mouth=engage*(.49+.411*sin(phase*15.738))
    if look.hold==4 and not conversation:
        turn0=.0
        nod=.0
    var target:=Vector4(turn0,nod,blink,mouth)
    var initial:=look.gaze
    look.gaze=look.gaze.lerp(target,1.-exp(-dt*5.431))
    look.gaze.z=blink
    look.gaze.w=mouth
    var changed:=initial.distance_squared_to(look.gaze)>.0000004
    if changed:actor.set_instance_shader_parameter("attention",look.gaze)
    var walking:bool=look.moving and not conversation and not track.get("city_stop",false)
    walking=walking and not track.get("city_halt",false)
    if look.hiker:
        var slope:Vector2=track.slope
        var trek:=Vector3(slope.x,slope.y,float(track.phase))
        actor.set_instance_shader_parameter("trek",trek)
        for obj in look.objects:obj.set_instance_shader_parameter("trek",trek)
        if look.hold==5:
            var solution:=_pole_pose(track,walking)
            actor.set_instance_shader_parameter("hiking_pose",solution)
            for obj in look.objects:obj.set_instance_shader_parameter("hiking_pose",solution)
    _contact(actor,track,walking)
    if look.objects.is_empty():return
    var gait:=Vector4.ZERO
    var shoulder:=Vector4.ZERO
    if walking:
        var t:float=track.phase
        var drop:=-.041-.033*cos(2.*TAU*(t-.028))
        gait=Vector4(drop,-.029*sin(TAU*t),.067*cos(TAU*(t-.04)),1.)
        if look.carry>0:shoulder=People.leg_pose(t,drop)
    var step:=gait!=look.kinematics
    look.kinematics=gait
    for obj in look.objects:
        if changed:obj.set_instance_shader_parameter("attention",look.gaze)
        if step:
            obj.set_instance_shader_parameter("body",gait)
            if look.carry>0:obj.set_instance_shader_parameter("left_pose",shoulder)

func _process(dt:float)->void:
    var camera:=get_viewport().get_camera_3d()
    if not camera:return
    var eye:=camera.global_position
    var weather:int=crowd.weather
    var rainy:=weather>=2
    if old_weather!=weather:
        old_weather=weather
        for mat in clothes:mat.set_shader_parameter("wet",1. if rainy else .0)
        for mat in attachments:mat.set_shader_parameter("wet",1. if rainy else .0)
        scan=.0
    elapsed+=dt
    retime_wait-=dt
    if retime_wait<=.0 or office_slot<0:
        _schedule(eye,-camera.global_basis.z)
        retime_wait=.74
    scan-=dt
    if scan<=.0 or last_position.distance_squared_to(eye)>16.:
        _nearby(eye,rainy)
        scan=.168
        last_position=eye
    shade_count=0
    for track in active:_gesture(track,eye,minf(.092,dt))
    if shade_count!=shade.visible_instance_count:shade.visible_instance_count=shade_count


func _exit_tree()->void:
    # Walkers also belong to the city scheduler. Drop look and route records
    # before releasing the mesh and garment resources they refer to.
    set_process(false)
    for track:Dictionary in catalog:
        track.erase("city_look")
        track.erase("city_trip")
        track.erase("west_hike")
    active.clear()
    pending.clear()
    catalog.clear()
    styles.clear()
    library=null
    shade=null
