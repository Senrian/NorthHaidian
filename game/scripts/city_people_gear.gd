extends RefCounted
## Rims, brims and hand-held items share the actor's actual pose, so there
## are no separate per-frame skeletons or tracking nodes for each object.
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const PALETTE:=["4e6254","624139","2e3f51","b79369","95776d","284f53","626872","9b6446"]
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var ids:=PackedInt32Array()
var piece:=1

func build(face:int,gear:int,tint:int)->ArrayMesh:
    var dye:=Color(PALETTE[tint%PALETTE.size()])
    if gear==0:_frames(face,tint%3)
    if gear==1:_brim(dye,tint%3==0)
    if gear==2:_rucksack(dye,face)
    if gear==3:_purchase(dye,tint)
    if gear==4:_cup(dye)
    if gear==5:_canopy(dye)
    if gear==6:_phone(dye)
    if gear==7:_apron(face)
    if gear==8:_pole(dye)
    if gear==9:_trail_pack(face,dye)
    if gear==10:_flask(dye)
    var a:=[]
    a.resize(Mesh.ARRAY_MAX)
    a[Mesh.ARRAY_VERTEX]=vertices
    a[Mesh.ARRAY_NORMAL]=normals
    a[Mesh.ARRAY_COLOR]=colors
    a[Mesh.ARRAY_INDEX]=ids
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    return mesh

func _point(p:Vector3,n:Vector3,c:Color,gloss:=.81)->void:
    var shade:=c.srgb_to_linear()
    shade.a=(piece*32+roundi(gloss*31.))/255.
    vertices.append(p)
    normals.append(n)
    colors.append(shade)

func _tri(a:int,b:int,c:int)->void:
    ids.append(a)
    ids.append(b)
    ids.append(c)

func _quad(a:int,b:int,c:int,d:int)->void:
    _tri(a,b,c)
    _tri(a,c,d)

func _wire(a:Vector3,b:Vector3,r:float,c:Color,finish:=.43,sides:=6)->void:
    var direct:=(b-a).normalized()
    if direct.is_zero_approx():return
    var side:=direct.cross(X if absf(direct.x)<.86 else U).normalized()
    var start:=vertices.size()
    for j in sides:
        var v:=side.rotated(direct,TAU*j/sides)
        var i:=start+2*j
        var k:=start+2*((j+1)%sides)
        _point(a+r*v,v,c,finish)
        _point(b+r*v,v,c,finish)
        _quad(i,i+1,k+1,k)
    for j in range(1,sides-1):
        _tri(start,start+2*j,start+2*j+2)
        _tri(start+1,start+2*j+3,start+2*j+1)

func _line(pts:Array,r:float,c:Color,finish:=.51,sides:=6)->void:
    for i in range(1,pts.size()):_wire(pts[i-1],pts[i],r,c,finish,sides)

func _curve(a:Vector3,b:Vector3,c:Vector3,r:float,dye:Color,finish:=.758)->void:
    var last:=a
    for j in range(1,11):
        var t:=j*.1
        var p:=a.lerp(b,t).lerp(b.lerp(c,t),t)
        _wire(last,p,r,dye,finish,5)
        last=p

# A rounded rectangular cross section. A low exponent leaves a fold along
# each gusset, while exponent one makes leather seams or a cotton crown.
func _round(q:float,exponent:float)->float:
    return signf(q)*pow(absf(q),exponent)

func _loft(p:Vector3,shape:Array,dye:Color,exponent:=1.,finish:=.759,steps:=24)->void:
    var start:=vertices.size()
    for i in shape.size():
        var row:Vector4=shape[i]
        var a:Vector4=shape[maxi(0,i-1)]
        var b:Vector4=shape[mini(shape.size()-1,i+1)]
        for j in steps:
            var phase:=TAU*j/steps
            var x:=_round(cos(phase),exponent)
            var z:=_round(sin(phase),exponent)
            var up:=Vector3((b.x-a.x)*x,b.y-a.y,(b.z-a.z)*z)
            var s:=2.-exponent
            var right:=Vector3(-row.x*_round(sin(phase),s),.0,row.z*_round(cos(phase),s))
            var n:=up.cross(right).normalized()
            var v:=p+Vector3(row.x*x,row.y,row.z*z)
            _point(v,n,dye.darkened(row.w),finish)
            if i:
                var k:=start+i*steps+j
                var d:=start+i*steps+(j+1)%steps
                _quad(k-steps,d-steps,d,k)

func _frames(face:int,variant:int)->void:
    piece=1
    var eye:float=[1.758,1.756,1.755,1.765,1.753][face]
    var front:float=[.138,.125,.149,.119,.136][face]
    var color:=Color("42312a") if variant==0 else (Color("7b5331") if variant==1 else Color("292a30"))
    var thickness:=.00143 if variant==1 else .00217
    var power:=.967 if variant==1 else .638
    for s:float in [-1.,1.]:
        var rim:=[]
        for j in 29:
            var t:=TAU*j/28.
            var x:=_round(cos(t),power)
            var y:=_round(sin(t),power)
            rim.append(Vector3(s*(.039+.031*x),eye+.0223*y+.0017*x,front-.011*x))
        _line(rim,thickness,color,.21,5)
        _line([Vector3(s*.069,eye+.007,front-.011),Vector3(s*.077,eye+.008,front-.014),
            Vector3(s*.085,eye+.008,.047),Vector3(s*.088,eye+.002,-.004),Vector3(s*.085,eye-.023,-.019)],thickness*1.22,color,.254)
        _wire(Vector3(s*.071,eye+.007,front-.012),Vector3(s*.076,eye+.008,front-.013),.00273,Color("c39c61"),.217)
    _curve(Vector3(-.009,eye+.003,front+.011),Vector3(.0,eye+.012,front+.017),
        Vector3(.009,eye+.003,front+.011),.00176,color,.239)

func _brim(dye:Color,soft:bool)->void:
    piece=1
    var p:=Vector3(.0,1.814,.002)
    var cream:=dye.lightened(.29)
    _loft(p,[Vector4(.122,.0,.146,.21),Vector4(.123,.017,.144,.03),Vector4(.114,.061,.134,.0),
        Vector4(.086,.089,.096,.024),Vector4(.054,.107,.062,.0),Vector4(.001,.116,.001,.14)],dye)
    var start:=vertices.size()
    var limit:=PI if soft else 1.161
    for j in 34:
        var t:=lerpf(-limit,limit,j/33.)
        var depth:=.046 if soft else .0011+.087*pow(maxf(.0,1.-pow(t/limit,2.)),.56)
        var edge:=Vector3(sin(t)*.121,.0,cos(t)*.143)
        var end:=edge+Vector3(sin(t)*.47,-.413,cos(t))*depth
        var normal:=(U+Vector3(sin(t),.0,cos(t))*.317).normalized()
        _point(p+edge,normal,dye.darkened(.142))
        _point(p+end,normal,dye)
        if j:
            var k:=start+j*2
            _quad(k-2,k,k+1,k-1)
    for j in range(1,34):
        var k:=start+j*2
        _wire(vertices[k-1],vertices[k+1],.00244,cream,.846,4)
    for j in 6:
        var a:=j*TAU/6.
        var radial:=Vector3(sin(a)*.121,.0,cos(a)*.145)
        _curve(p+radial,p+radial+U*.122,p+U*.116,.00156,dye.lightened(.127))
    _wire(p+U*.113,p+U*.121,.008,dye,.68,9)

func _webbing(anchors:Array,dye:Color)->void:
    var root:=vertices.size()
    for j in anchors.size():
        var p:Vector3=anchors[j]
        var a:Vector3=anchors[maxi(0,j-1)]
        var b:Vector3=anchors[mini(anchors.size()-1,j+1)]
        var normal:=(b-a).cross(X).normalized()
        var half_span:=.0244-.012*smoothstep(1.175,1.31,2.5-p.y)
        for k in 7:
            var u:float=[-1.,-.843,-.72,.0,.72,.843,1.][k]
            var lift:=.0046*(1.-u*u)
            var shade:=dye
            if k==0 or k==6:shade=dye.darkened(.183)
            if k==1 or k==5:shade=dye.lightened(.146)
            _point(p+X*u*half_span+normal*lift,(normal+X*(u*.317)).normalized(),shade,.808)
            if k and j:
                var q:=root+j*7+k
                _quad(q-8,q-7,q,q-1)

func _rucksack(dye:Color,face:int)->void:
    piece=2
    var z:float=-.208 if face!=1 else -.214
    var p:=Z*z+U*1.252
    var belt:=dye.darkened(.223)
    _loft(p,[Vector4(.006,-.213,.004,.36),Vector4(.123,-.209,.072,.23),Vector4(.151,-.177,.088,.042),
        Vector4(.155,.102,.082,.0),Vector4(.136,.166,.071,.07),Vector4(.076,.205,.052,.142),
        Vector4(.003,.212,.001,.23)],dye,.58)
    _loft(p-Z*.086,[Vector4(.002,-.178,.001,.35),Vector4(.115,-.161,.039,.18),Vector4(.128,-.131,.041,.05),
        Vector4(.121,-.033,.036,.03),Vector4(.102,.009,.027,.0),Vector4(.002,.014,.001,.12)],dye.darkened(.106),.49)
    _wire(p+Vector3(-.111,-.018,-.121),p+Vector3(.111,-.018,-.121),.0042,belt)
    _wire(p+Vector3(.076,-.014,-.123),p+Vector3(.082,-.054,-.128),.0045,Color("b49062"),.257)
    for s:float in [-1.,1.]:
        var dy:float=[.0,.011,-.012][face]
        var reach:=.015 if face==1 else .0
        var dip:float=[.117,.121,.103][face]
        var pouch:float=[.107,.093,.067][face]
        if face==1 and s>.0:
            dip-=.017
            pouch-=.023
        _webbing([Vector3(s*.089,1.412,z),Vector3(s*.102,1.497,-.176),
            Vector3(s*.118,1.557+dy,-.145),Vector3(s*.127,1.596+dy,-.11),
            Vector3(s*.13,1.611+dy,-.071),Vector3(s*.134,1.609+dy,-.035),
            Vector3(s*.134,1.591+dy,.009),Vector3(s*.133,1.554,.04+reach),
            Vector3(s*.135,1.504,.076),Vector3(s*.138,1.442,.106+reach*.55),
            Vector3(s*.141,1.374,.118+reach),Vector3(s*.149,1.334,dip+.008),
            Vector3(s*.156,1.298,dip),Vector3(s*.172,1.23,pouch),
            Vector3(s*.181,1.182,pouch*.68),Vector3(s*.183,1.157,-.011),
            Vector3(s*.185,1.153,-.118),Vector3(s*.146,1.137,z)],belt)
        var buckle:=Vector3(s*.154,1.312,dip+.008)
        _line([buckle+Vector3(-.024,.015,.0),buckle+Vector3(.024,.015,.0),
            buckle+Vector3(.024,-.015,.0),buckle+Vector3(-.024,-.015,.0),
            buckle+Vector3(-.024,.015,.0)],.0038,Color("343236"),.309,5)
        _wire(buckle-X*.025,buckle+X*.025,.0049,Color("8b8074"),.211)
        _wire(p+Vector3(s*.136,-.11,-.065),p+Vector3(s*.139,.124,-.066),.0036,belt)
        _line([p+Vector3(s*.149,-.164,-.028),p+Vector3(s*.154,.109,-.023),
            p+Vector3(s*.136,.166,-.021),p+Vector3(s*.076,.205,-.018),
            p+Vector3(.0,.212,-.017)],.00364,belt,.54,5)
    _curve(p+Vector3(-.046,.194,.0),p+U*.313,p+Vector3(.046,.194,.0),.008,belt)

# Vertices wrap the fronts of the two counter poses, inside folded arms
# but over the scan's cardigan. Seam and thread relief are in the shader.
func _apron(face:int)->void:
    piece=4
    var rows:=[Vector4(.83,.182,.165,.166),Vector4(.849,.183,.165,.166),
        Vector4(.941,.184,.19,.16),Vector4(1.012,.18,.187,.163),
        Vector4(1.114,.177,.18,.168),Vector4(1.167,.173,.172,.173),
        Vector4(1.236,.145,.168,.179),Vector4(1.302,.118,.159,.18),
        Vector4(1.378,.108,.15,.179),Vector4(1.409,.107,.144,.177)]
    var start:=vertices.size()
    for j in rows.size():
        var row:Vector4=rows[j]
        var reach:=row.w if face==3 else row.z
        for k in 23:
            var u:=(k-11)/11.
            var flutes:=u*12.3+cos(row.x*8.16)*.312
            var folds:=.0024+.004*(1.-smoothstep(.96,1.221,row.x))
            var curve:=.019+.041*(1.-smoothstep(1.15,1.367,row.x))
            var depth:=reach-curve*pow(absf(u),2.91)+folds*sin(flutes)
            var sag:=.0024*(u*u-.71)*sin(13.*row.x)
            var p:=Vector3(u*row.y,row.x+sag,depth)
            var normal:=Vector3((u*absf(u)*curve*2.91-folds*cos(flutes)*12.3)/row.y,.103,Z.z)
            var dye:=Color("faf8f6").darkened(.057+.023*sin(flutes))
            _point(p,normal.normalized(),dye,.847)
            if k and j:
                var q:=start+j*23+k
                _quad(q-24,q-1,q,q-23)

func _phone(dye:Color)->void:
    piece=3
    var p:=Vector3(.027,.049,.029)
    var case_color:=dye.darkened(.269)
    _loft(p,[Vector4(.001,-.082,.001,.253),Vector4(.029,-.081,.004,.163),
        Vector4(.038,-.071,.006,.0),Vector4(.038,.071,.006,.0),
        Vector4(.029,.081,.005,.0),Vector4(.001,.082,.001,.225)],case_color,.288,.254,16)
    var glass:=Color("171b1a")
    _loft(p-Z*.006,[Vector4(.027,-.078,.001,.271),Vector4(.035,-.07,.001,.081),
        Vector4(.035,.069,.001,.046),Vector4(.028,.078,.001,.063)],Color("526267"),.241,.134,16)
    for j in 3:
        var lens:=p+Vector3(.016 if j else -.004,.067-.018*(j%2),.004)
        _wire(lens,lens+Z*.006,.0096,Color("9a948b"),.168,10)
        _wire(lens+Z*.005,lens+Z*.007,.0077,glass,.156,10)
    _wire(p+Vector3(-.003,.05,.005),p+Vector3(-.003,.05,.007),.0044,Color("efe3ba"),.31)
    _wire(p+Vector3(.039,.028,.0),p+Vector3(.039,.053,.0),.0023,case_color,.321)

# The cork grip is the attachment origin. Each mesh includes its wrist
# loop, painted collars, interlocking carbon tubes, basket and rubber tip.
func _pole(dye:Color)->void:
    piece=5
    var fibre:=Color("2a2e2b")
    var rubber:=Color("212222")
    var cork:=Color("ab825a")
    var latch:=dye.lightened(.18)
    _loft(Vector3.ZERO,[Vector4(.001,-.129,.001,.19),Vector4(.013,-.123,.014,.11),
        Vector4(.017,-.081,.018,.034),Vector4(.014,-.023,.015,.0),
        Vector4(.015,.013,.017,.06),Vector4(.017,.034,.02,.037),
        Vector4(.014,.049,.014,.029),Vector4(.001,.051,.001,.219)],cork,1.,.782,12)
    _wire(U*.034,U*.046,.0185,rubber,.618,12)
    _wire(U*(-.086),U*(-.417),.0095,fibre,.412,9)
    _wire(U*(-.417),U*(-.763),.008,dye,.318,8)
    _wire(U*(-.763),U*(-.982),.006,Color("aaa291"),.287,8)
    for level:float in [-.411,-.759]:
        _wire(U*(level-.017),U*(level+.019),.012,rubber,.573,8)
        _wire(U*(level-.004),U*(level+.011),.0137,latch,.412,8)
        _wire(U*level-X*.009,U*(level+.021)-X*.017,.0055,fibre,.634,5)
    for j in 3:_wire(U*(-.25-.019*j),U*(-.257-.019*j),.01,latch,.456,8)
    _wire(U*(-.931),U*(-.923),.027,rubber,.727,10)
    _wire(U*(-.923),U*(-.905),.011,rubber,.733,10)
    _wire(U*(-1.),U*(-.96),.012,rubber,.784,9)
    _curve(U*.021,Vector3(-.03,.064,-.152),Vector3(.01,-.068,-.064),.0048,rubber)
    _curve(Vector3(.01,-.068,-.064),Vector3(.05,-.071,-.031),U*.018,.0048,rubber)

func _trail_pack(face:int,dye:Color)->void:
    _rucksack(dye,face)
    var warm:=Color("a38b5f") if dye.r<.47 else Color("525e49")
    var strap:=dye.darkened(.429)
    var p:=Vector3(.0,1.464,-.256)
    _wire(p-X*.189,p+X*.189,.054,warm,.811,16)
    for s:float in [-1.,1.]:
        var tip:=p+X*.189*s
        _wire(tip,tip+X*.002*s,.042,warm.darkened(.24),.851,16)
        _wire(tip+X*.001*s,tip+X*.003*s,.036,warm,.838,14)
        _wire(tip+X*.002*s,tip+X*.005*s,.025,warm.darkened(.21),.849,12)
        _wire(tip+X*.003*s,tip+X*.006*s,.018,warm,.86,10)
        _wire(p+X*s*.096,p+X*s*.121,.057,strap,.712,16)
        for u:float in [.098,.119]:
            var anchor:=p+X*s*u-Z*.052
            _line([anchor,anchor-U*.041,anchor-U*.077+Z*.038],.0039,strap,.617)
    var bottle:=Vector3(-.135,1.139,-.229)
    _loft(bottle,[Vector4(.01,.003,.013,.24),Vector4(.042,.009,.042,.073),
        Vector4(.043,.166,.043,.0),Vector4(.023,.196,.022,.193),
        Vector4(.019,.208,.019,.157)],Color("a29e92"),1.,.28,12)
    _wire(bottle+U*.195,bottle+U*.216,.022,strap,.518,12)
    _wire(bottle+U*.011,bottle+U*.109,.0444,dye.darkened(.283),.833,12)
    _wire(bottle+U*.103,bottle+U*.117,.045,strap,.738,12)

func _flask(dye:Color)->void:
    piece=3
    var metal:=Color("aaa594")
    var grip:=dye.darkened(.232)
    var center:=Vector3(.028,.0,.022)
    _loft(center,[Vector4(.001,-.124,.001,.218),Vector4(.035,-.124,.035,.183),
        Vector4(.041,-.119,.041,.031),Vector4(.041,.067,.041,.0),
        Vector4(.038,.083,.038,.023),Vector4(.027,.096,.027,.042),
        Vector4(.027,.103,.027,.126)],dye,.947,.391,16)
    _wire(center-U*.124,center-U*.112,.041,metal,.258,16)
    _wire(center+U*.093,center+U*.104,.029,metal,.204,16)
    _wire(center+U*.104,center+U*.121,.032,grip,.726,16)
    _wire(center+U*.121,center+U*.127,.029,grip.lightened(.019),.812,16)
    _curve(center+U*.111-Z*.023,center+U*.21-Z*.051,center+U*.112+Z*.013,.0057,grip)

func _purchase(dye:Color,tint:int)->void:
    piece=3
    var canvas:=Color("cfad7a") if tint%2 else dye.lightened(.182)
    var p:=Vector3(-.043,-.171,.0)
    _loft(p,[Vector4(.001,-.266,.003,.136),Vector4(.065,-.263,.163,.061),
        Vector4(.066,-.24,.164,.022),Vector4(.058,-.067,.158,.0),Vector4(.051,.0,.166,.064),
        Vector4(.050,.001,.165,.081),Vector4(.049,.001,.164,.116),
        Vector4(.047,-.002,.162,.164),Vector4(.054,-.163,.155,.368)],canvas,.216,.786)
    var cord:=Color("614330")
    for s:float in [-1.,1.]:
        for t:float in [-1.,1.]:
            var start:=p+Vector3(s*.052,-.023,t*.093)
            _wire(start,start+X*s*.004,.0072,cord,.38)
            _curve(start,Vector3(s*.012,.0,t*.086),Vector3(.0,.0,t*.006),.0043,cord)
        for i in 5:
            var base:=p+Vector3(.062*s,-.143,.018*i-.036)
            _wire(base,base+U*(.034-.004*absf(2.-i)),.0031,dye.darkened(.26),.76,4)

func _cup(dye:Color)->void:
    piece=3
    var p:=Vector3(.029,.0,.021)
    _loft(p,[Vector4(.002,-.077,.002,.12),Vector4(.036,-.076,.036,.04),Vector4(.046,.076,.046,.0)],Color("efe6cb"),1.,.729,18)
    _wire(p+U*.068,p+U*.078,.049,Color("383330"),.444,18)
    _wire(p+U*.078,p+U*.089,.043,Color("423932"),.411,18)
    _wire(p-U*.034,p+U*.031,.044,dye,.759,18)
    _wire(p+U*.087+Z*.026,p+U*.165+Z*.038,.0031,Color("c99867"),.717,7)

func _canopy(dye:Color)->void:
    piece=3
    var pole:=Vector3(.015,.0,.0)
    var crown:=pole+Vector3(.201,1.003,-.234)
    _wire(pole-U*.104,pole+U*.063,.013,Color("453433"))
    _wire(pole,crown,.0042,Color("888886"),.291)
    var start:=vertices.size()
    for i in 7:
        var u:=i/6.
        for j in 48:
            var t:=TAU*j/48.
            var r:=.002+.647*u*(1.-.033*pow(sin(t*4.),2.))
            var radial:=X*sin(t)+Z*cos(t)
            var p:=crown+radial*r-U*(.232*u*u+.012*pow(sin(t*4.),2.)*u)
            var n:=(U+radial*.66*u).normalized()
            _point(p,n,dye.darkened(.029*(j%6)),.428)
            if i:
                var a:=start+i*48+j
                var b:=start+i*48+(j+1)%48
                _quad(a-48,b-48,b,a)
    for j in 8:
        var end:=vertices[start+6*48+6*j]
        _wire(crown-Vector3(.071,.356,-.081),end.lerp(crown,.368)-U*.071,.0039,Color("504b48"))
        for i in 6:
            var k:=start+i*48+j*6
            _wire(vertices[k]+U*.002,vertices[k+48]+U*.002,.0029,dye.darkened(.31),.62,4)
    _wire(crown,crown+U*.044,.0084,Color("27282c"))
