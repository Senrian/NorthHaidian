extends RefCounted
## Low growing forage and wrapped mail. One shared opaque mesh and one
## soft contact mesh per type, plus existing orchard scans on the apples.
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const APPLE:=preload("res://assets/wok_props/food_apple_01.glb")
const WIND_FALL:=[
    Vector3(-.084,.126,-.066),Vector3(.073,.118,-.076),
    Vector3(-.047,.133,.092),Vector3(.118,.106,.059)
]
static var cache:Dictionary={}
var v:=PackedVector3Array()
var n:=PackedVector3Array()
var tint:=PackedColorArray()
var ids:=PackedInt32Array()
var distant:=PackedInt32Array()
var coarse:=true
var shade_discs:Array[Vector4]=[]
var rng:=RandomNumberGenerator.new()

static func build(h,parent:Node3D,kind:int)->void:
    if kind<0 or kind>4:return
    if not cache.has(kind):
        var maker:=new()
        cache[kind]=maker._make(kind)
    var parts:Array=cache[kind]
    for i in 2:
        var model:=MeshInstance3D.new()
        model.name="GroundShade" if i==1 else "Gathering"
        model.mesh=parts[i]
        model.visibility_range_end=19. if i==1 else 49.
        model.visibility_range_end_margin=1.4
        model.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        if i==1:model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(model)
    if kind==2:
        for j in WIND_FALL.size():
            var p:Vector3=WIND_FALL[j]
            # The yard asset is centered on the sole. Preserve the scan's
            # material and texture while turning each fruit to a new face.
            if h!=null and h.yard!=null:
                h.yard.model(parent,"wok_props/food_apple_01",Vector3(p.x,0.,p.z),p.y,j*2.39,-1,39.)
            else:
                var fruit:Node3D=APPLE.instantiate()
                fruit.scale=Vector3.ONE*(p.y/.08539)
                fruit.rotation.y=j*2.39
                fruit.position=Vector3(p.x,0.,p.z)
                parent.add_child(fruit)

func _make(kind:int)->Array:
    rng.seed=88573+kind
    match kind:
        0:_cones()
        1:_flowers()
        2:_orchard()
        3:_parcel()
        4:_mushrooms()
    var visible_part:=_mesh(false)
    v=PackedVector3Array()
    n=PackedVector3Array()
    tint=PackedColorArray()
    ids=PackedInt32Array()
    coarse=false
    for pad in shade_discs:_shadow(pad)
    return [visible_part,_mesh(true)]

func _mesh(shadow:bool)->ArrayMesh:
    var mat:=StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    mat.roughness=.837
    if shadow:
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    var data:=[]
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX]=v
    data[Mesh.ARRAY_NORMAL]=n
    data[Mesh.ARRAY_COLOR]=tint
    data[Mesh.ARRAY_INDEX]=ids
    var geo:=ArrayMesh.new()
    var lods:={}
    if not shadow and not distant.is_empty() and distant.size()<ids.size()*.81:
        lods[.0068]=distant
    geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
    geo.surface_set_material(0,mat)
    return geo

func _v(p:Vector3,normal:Vector3,c:Color)->void:
    v.append(p)
    n.append(normal)
    tint.append(c)

func _tri(a:int,b:int,c:int)->void:
    ids.append(a)
    ids.append(b)
    ids.append(c)
    if coarse:_lod(a,b,c)

func _lod(a:int,b:int,c:int)->void:
    distant.append(a)
    distant.append(b)
    distant.append(c)

func _quad(a:int,b:int,c:int,d:int)->void:
    _tri(a,b,c)
    _tri(a,c,d)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
    var normal:=(d-a).cross(b-a).normalized()
    var k:=v.size()
    for pt:Vector3 in [a,b,c,d]:_v(pt,normal,col)
    _quad(k,k+1,k+2,k+3)

func _rad(angle:float)->Vector3:
    return X*cos(angle)+Z*sin(angle)

func _shadow(pad:Vector4)->void:
    var p:=Vector3(pad.x,.0031,pad.y)
    var a:=v.size()
    _v(p,U,Color(.067,.035,.013,.62))
    for i in 2:
        for j in 22:
            var d:=_rad(j*TAU/22.)*Vector3(pad.z,1.,pad.w)
            _v(p+d*(.49 if i==0 else 1.),U,Color(.065,.044,.018,.396 if i==0 else 0.))
    for j in 22:
        var b:=a+1+j
        var c:=a+1+(j+1)%22
        _tri(a,b,c)
        _quad(b,b+22,c+22,c)

func _rod(p:Vector3,q:Vector3,r:float,c:Color,end:=.82,steps:=5)->void:
    var axis:=(q-p).normalized()
    var side:=axis.cross(X if absf(axis.x)<.92 else Z).normalized()
    var previous:=coarse
    coarse=coarse and r>=.00241
    var k:=v.size()
    for j in steps:
        var d:=side.rotated(axis,TAU*j/steps)
        _v(p+d*r,d,c.darkened(.09))
        _v(q+d*r*end,d,c)
        var a:=k+2*j
        var b:=k+2*((j+1)%steps)
        _quad(a,a+1,b+1,b)
    for j in range(1,steps-1):_tri(k+1,k+3+j*2,k+1+j*2)
    coarse=previous

# Pairs of rows along a turned surface. The tangent of the profile
# controls the normal, including the rolled underside of a fungus cap.
func _lathe(p:Vector3,axis:Vector3,profile:Array,c:Color,segments:=14,wobble:=.04)->void:
    var basis:=Basis(Quaternion(U,axis.normalized()))
    var start:=v.size()
    for i in profile.size():
        var ring:Vector3=profile[i]
        var lower:Vector3=profile[maxi(0,i-1)]
        var upper:Vector3=profile[mini(i+1,profile.size()-1)]
        for j in segments:
            var a:=TAU*j/segments
            var d:=_rad(a)
            var asym:=sin(3.*a+.91)+.493*cos(5.*a+.15*i)
            var radius:=ring.x*(1.+wobble*asym)
            var normal:=(basis*(d*(upper.y-lower.y)-U*(upper.x-lower.x))).normalized()
            var col:=c.darkened(ring.z+.032*asym+.024*sin(a*7.))
            _v(p+basis*(d*radius+U*(ring.y+ring.x*wobble*.717*cos(2.*a))),normal,col)
            if i:
                var b:=start+i*segments+j
                var e:=start+i*segments+(j+1)%segments
                _tri(b-segments,e-segments,e)
                if ring.x>.00001:_tri(b-segments,e,b)

# Five cross sections with a raised rib and cupped edges. Used for
# broad leaves, golden rays and the overlapping wooden scales of cones.
func _fold(p:Vector3,reach:Vector3,facing:Vector3,width:float,lift:float,c:Color,petal:=false)->void:
    var lateral:=reach.cross(facing).normalized()
    coarse=false
    var k:=v.size()
    for i in 5:
        var u:=i*.25
        var middle:=p+reach*u+facing*lift*sin(u*PI)
        var normal:=lateral.cross(reach+facing*lift*PI*cos(u*PI)).normalized()
        var w:=width*(.074+.926*sin(PI*u*(.736 if petal else .977)))
        var base:=c.darkened(.28*(1.-u))
        _v(middle-lateral*w,(normal-lateral*.24).normalized(),base)
        _v(middle+facing*w*.24,normal,base.lightened(.076))
        _v(middle+lateral*w,(normal+lateral*.24).normalized(),base)
        if i:
            var m:=k+3*i
            _quad(m-3,m,m+1,m-2)
            _quad(m-2,m+1,m+2,m-1)
    coarse=true
    if width>.0024:
        _lod(k+1,k+6,k+8)
        _lod(k+6,k+12,k+14)
        _lod(k+6,k+14,k+8)

func _cones()->void:
    # Ovoid seed cones, slightly splayed. The leading spiral advances by
    # the golden angle. Each scale grows from the darker central spindle.
    for j in 3:
        var foot:Vector3=[Vector3(-.056,0.,-.053),Vector3(.087,0.,.033),Vector3(-.078,0.,.096)][j]
        var size0:=1.-.146*j
        var axis:=(U+_rad(1.13+j*2.12)*(.162+.271*j)).normalized()
        var basis:=Basis(Quaternion(U,axis))
        var p:=foot+U*((.037*sqrt(1.-axis.y*axis.y)-.00171)*size0)
        _lathe(p,axis,[Vector3(.036,0.,.34)*size0,Vector3(.058,.061,.12)*size0,
            Vector3(.034,.136,.08)*size0,Vector3(.0,.19,.0)*size0],Color("69432b"))
        for i in 76:
            var t:=i/75.
            var d:=basis*_rad(i*2.39996)
            var r:=.041+.031*sin((.117+t)*PI)-.013*t
            var at:=p+(axis*(.001+.145*t)+d*r*.49)*size0
            var reach:=(axis*(.022+.022*t)+d*r*.614)*size0
            var c:=Color("996039").lerp(Color("d49a5d"),rng.randf())
            _fold(at,reach,d,(.014+.009*sin((.16+t)*PI))*size0,-.005*size0,c,true)
        var ground:=foot+axis*.056*size0
        shade_discs.append(Vector4(ground.x,ground.z,.106*size0,.104*size0))
    for i in 7:
        var d:=_rad(i*2.39)
        var origin:=d*.113+U*.006
        for j in 3:
            var tip:=origin+d.rotated(U,.07*j-.41)*rng.randf_range(.068,.123)
            _fold(origin,tip-origin,U,.0019,.006,Color("9c713b"))

func _flowers()->void:
    shade_discs.append(Vector4(.0,.0,.194,.177))
    var green:=Color("60823c")
    for i in 9:
        var d:=_rad(2.39*i)
        var p:=d*.009*i
        var height:=rng.randf_range(.35,.495)-.013*i
        var knee:=p+d*.026+U*height*.491
        var tip:=p+U*height+d*(.015+.013*i)
        _rod(p,knee,.0047,green,.72)
        _rod(knee,tip,.0036,Color("8c9a44"),.716)
        for j in 7:
            var at:=p.lerp(knee,.182+.167*j) if j<5 else knee.lerp(tip,.214+.289*(j-5))
            var side:=d.rotated(U,j*2.39996)
            var span:=side*(.124-j*.01)+U*rng.randf_range(.024,.078)
            var leaf:=green.lerp(Color("9ba831"),rng.randf()*.553)
            _fold(at,span,U,.022,.028,leaf)
            if j<4:
                for s:float in [-1.,1.]:
                    _fold(at+span*.31+U*.022,side.rotated(U,s*.712)*.052+U*.011,U,.011,.008,leaf)
        var face:=(U+d*rng.randf_range(.491,1.19)).normalized()
        var basis:=Basis(Quaternion(U,face))
        var white:=Color("f6eccc") if i%3 else Color("ffcc48")
        for j in 19:
            var out:=basis*_rad(TAU*j/19.)
            var span:=out*rng.randf_range(.034,.047)+face*rng.randf_range(-.006,.009)
            _fold(tip,span,face,.0062,.006,white,true)
        _lathe(tip,face,[Vector3(.012,0.,.26),Vector3(.013,.007,.12),
            Vector3(.008,.012,.0),Vector3(.0,.013,.02)],Color("eaa128"),12,.075)
        for j in 9:
            var at:=tip+basis*_rad(TAU*j/9.)*.009
            _rod(at+face*.008,at+face*rng.randf_range(.012,.014),.0017,Color("fbd74b"),.67,4)

func _orchard()->void:
    for fruit:Vector3 in WIND_FALL:
        shade_discs.append(Vector4(fruit.x,fruit.z,.105,.108))
    for i in 5:
        var d:=_rad(i*2.39)
        var p:=U*.005+d*.098
        var leaf:=d.rotated(U,.677)*.112+U*.012
        var hue:=Color("7a8d38").lerp(Color("be963c"),rng.randf())
        _fold(p,leaf,U,.028,.017,hue)
        _rod(p,p+leaf*.55+U*.018,.0018,Color("937530"))

func _mushrooms()->void:
    for i in 5:
        var bearing:float=[-.578,.066,1.327,2.202,4.136][i]
        var distance0:float=[.0,.164,.189,.147,.175][i]
        var d:=_rad(bearing)
        var p:=d*distance0
        var axis:=(U+d*(.067+i*.064)).normalized()
        var scale0:=1. if i==0 else rng.randf_range(.443,.678)
        var gill:=Color("e6c488")
        _lathe(p,axis,[Vector3(.038,-.007,.44)*scale0,Vector3(.045,.043,.13)*scale0,
            Vector3(.027,.123,.044)*scale0,Vector3(.032,.154,.17)*scale0],Color("ede0be"),16)
        var cap:=p+axis*.147*scale0
        var color:=Color("bb6730").lerp(Color("ea9b3c"),rng.randf()*.77)
        _lathe(cap,axis,[Vector3(.017,-.014,.18)*scale0,Vector3(.098,.0,.03)*scale0],gill,28)
        _lathe(cap,axis,[Vector3(.098,.0,.22)*scale0,Vector3(.103,.009,.04)*scale0,
            Vector3(.089,.043,.0)*scale0,Vector3(.057,.066,.096)*scale0,
            Vector3(.023,.074,.124)*scale0,Vector3(.0,.075,.11)*scale0],color,28,.04)
        var basis:=Basis(Quaternion(U,axis))
        for j in 37:
            var out:=basis*_rad(j*TAU/37.)
            _rod(cap+(out*.031-axis*.014)*scale0,cap+(out*.094-axis*.003)*scale0,
                .0026*scale0,gill.darkened(.094),.44,3)
        shade_discs.append(Vector4(p.x,p.z,.126*scale0,.121*scale0))
        for j in 4:
            var side:=d.rotated(U,j*1.52)
            _fold(p+U*.004,side*.081+U*.058,U,.006,.051,Color("878232"))

func _parcel()->void:
    # Folded kraft with slightly rounded corners, a narrow seam over the lid
    # and two creased triangles on each short side.
    var kraft:=Color("bc874e")
    var crease:=Color("845429")
    var corners:=[Vector3(-.201,0.,-.136),Vector3(-.194,0.,-.143),
        Vector3(.194,0.,-.143),Vector3(.201,0.,-.136),Vector3(.201,0.,.136),
        Vector3(.194,0.,.143),Vector3(-.194,0.,.143),Vector3(-.201,0.,.136)]
    var top:=U*.153
    for i in 8:
        var a:Vector3=corners[i]
        var b:Vector3=corners[(i+1)%8]
        var body:=kraft.darkened(.05 if i%2==0 else .0)
        _face(a*.974,b*.974,b+U*.005,a+U*.005,body.darkened(.15))
        _face(a+U*.005,b+U*.005,b+U*.147,a+U*.147,body)
        _face(a+U*.147,b+U*.147,b*.974+top,a*.974+top,body.lightened(.072))
        var k:=v.size()
        _v(a*.974+top,U,kraft)
        _v(b*.974+top,U,kraft)
        _v(top,U,kraft.lightened(.037))
        _tri(k,k+1,k+2)
    var lip:=top+U*.00029
    _face(lip-X*.191-Z*.0018,lip+X*.191-Z*.0018,lip+X*.191+Z*.0018,
        lip-X*.191+Z*.0018,crease)
    for s:float in [-1.,1.]:
        var side:=X*.20148*s
        for u:float in [-1.,1.]:
            var start:=side+Z*.136*u
            var m:=side+U*.072+Z*.064*u
            _rod(start+U*.004,m,.00112,crease)
            _rod(start+U*.147,m,.00114,kraft.darkened(.224))
            _rod(m,side+U*.072,.00103,crease)
        for edge:Vector3 in [X,Z]:
            var w:float=.201 if edge==X else .143
            var knot:=top+U*(.011 if edge==X else .0047)
            var rim:=knot+edge*w*s
            var toe:Vector3=U*.0027+edge*(w+.003)*s
            _twine(knot,rim,.0043)
            _twine(rim,toe,.0042)
    var center:=top+U*.018
    var direction:=_rad(-.61)
    var cross:=direction.cross(U)
    for s:float in [-1.,1.]:
        var prev:=center
        for j in range(1,16):
            var angle:=j*TAU/15.
            var t:=.5-.5*cos(angle)
            var point:=center+s*(direction*t*.073+cross*sin(angle)*.021)
            point+=U*(.009*sin(angle)+.012*sin(PI*t)-.005*t)
            _twine(prev,point,.00325)
            prev=point
        prev=center+cross*.003*s
        for j in range(1,10):
            var t:=j/9.
            var point:=center+direction*s*t*(.092+.019*s)+cross*(.037*t+.007*sin(8.*t))
            point+=U*(.011*sin(t*TAU)-.013*t)
            point.y=maxf(.157,point.y)
            _twine(prev,point,.00291)
            prev=point
        var loop:=center+direction*s*.0043
        _rod(loop-U*.009,loop+U*.008,.0081,Color("eecd91"),.897,9)
    _waybill()
    # Contact occlusion extends along the footprint and tapers beyond it.
    for j in 3:shade_discs.append(Vector4(.119*(j-1),.0,.147,.189))

func _twine(a:Vector3,b:Vector3,r:float)->void:
    var axis:=(b-a).normalized()
    var left:=axis.cross(X if absf(axis.x)<.76 else U).normalized()
    var count:=maxi(1,ceili(a.distance_to(b)/.0045))
    var k:=v.size()
    var width:=axis.cross(U if absf(axis.y)<.7 else Z).normalized()*r
    var normal:=width.cross(axis).normalized()
    for pt:Vector3 in [a-width,b-width,b+width,a+width]:_v(pt,normal,Color("efd6a1"))
    _lod(k,k+1,k+2)
    _lod(k,k+2,k+3)
    coarse=false
    # Continuous strands keep the textile twist but avoid hidden end caps
    # and duplicate vertices at every turn of the cord.
    for s:float in [-1.,1.]:
        var c:=Color("efdaa3") if s<.0 else Color("dbb478")
        for i in range(count+1):
            var t:=float(i)/count
            var center:=a.lerp(b,t)+left.rotated(axis,i*1.57)*r*.39*s
            var start:=v.size()
            for j in 4:
                var side:=left.rotated(axis,TAU*j*.25)
                _v(center+side*r*.657,side,c)
                if i>0:
                    var u:=start+j
                    var w:=start+(j+1)%4
                    _quad(u-4,u,w,w-4)
            if i==count:_quad(start,start+3,start+2,start+1)
    coarse=true

func _ink(p:Vector3,q:Vector3,width:float,c:Color)->void:
    var w:=(q-p).cross(U).normalized()*width*.5
    coarse=false
    _face(p-w,q-w,q+w,p+w,c)
    coarse=true

func _waybill()->void:
    # A fictional landscape postage stamp and a Beijing cancellation.
    # No personal details or identifying number on the shipping label.
    var p:=Vector3(-.176,.15353,-.126)
    var right:=_rad(.038)
    var down:=right.cross(U)
    var paper:=Color("eee1bf")
    var ink:=Color("52473b")
    _face(p,p+right*.146,p+right*.146+down*.101,p+down*.101,paper)
    var stamp:=p+right*.099+down*.009+U*.00028
    var green:=Color("467968")
    _face(stamp,stamp+right*.04,stamp+right*.04+down*.036,stamp+down*.036,green)
    for i in 17:
        var a:=stamp+right*(.003+i*.00203)+down*.033+U*.00013
        var peak:=.012+.004*sin(i*.471)+.003*cos(i*.982)
        _ink(a,a-down*peak,.00214,Color("b4cca2"))
    _ink(stamp+right*.027+down*.008+U*.00014,stamp+right*.033+down*.008+U*.00014,.005,Color("efbe63"))
    var red:=Color("a53c2a")
    var seal:=stamp+right*.035+down*.035+U*.00057
    for j in 37:
        _ink(seal+_rad(j*TAU/37.)*.018,seal+_rad((j+1)*TAU/37.)*.018,.0016,red)
    for j in 3:
        var prev:=seal-right*.017+down*(j-1)*.005
        for i in range(1,11):
            var next:=seal-right*(.017+i*.004)+down*(.005*(j-1)+.00184*sin(i*.927))
            _ink(prev,next,.00116,red)
            prev=next
    # Hand-carved 京 in the postmark.
    for stroke:Vector4 in [Vector4(.0,-10.,2.,-8.),Vector4(-9.,-7.,9.,-7.),
        Vector4(-6.,-4.,-6.,2.),Vector4(-6.,-4.,6.,-4.),Vector4(6.,-4.,6.,2.),
        Vector4(-6.,1.,6.,1.),Vector4(.0,1.,.0,10.),Vector4(.0,10.,-3.,9.),
        Vector4(-5.,4.,-9.,8.),Vector4(5.,4.,9.,8.)]:
        _ink(seal+Vector3(stroke.x,0.,stroke.y)*.001,seal+Vector3(stroke.z,0.,stroke.w)*.001,.00181,red)
    p+=U*.00023
    for i in 29:
        var a:=p+right*(.008+i*.0026)+down*.011
        _ink(a,a+down*.023,rng.randf_range(.00081,.00242),ink)
    for j in 3:
        var a:=p+right*.01+down*(.056+.013*j)
        for i in 5-j:
            _ink(a,a+right*rng.randf_range(.008,.016),.0023,ink)
            a+=right*.021
