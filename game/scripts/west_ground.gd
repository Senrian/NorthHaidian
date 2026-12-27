extends Node3D
## A continuous traversable pass between the west side of the city and the northern terrain.
const Sites=preload("res://scripts/west_sites.gd")
const ORIGIN=Vector2(-7952.,-2620.)
const W=3073
const H=2049
const AREA=Rect2(-7680.,-2620.,5872.,3098.)
const TYPES=["round","pine","maple","poplar","ginkgo","juniper","plane"]
var hub
var road:=PackedVector2Array()
var grid:=PackedByteArray()
var topo:Texture2D
var material:=ShaderMaterial.new()
var leaves:=ShaderMaterial.new()
var library:Resource
var woods:=QuadMesh.new()
var grove:FileAccess
var chunks:={}
var close:={}
var distant:={}
var pending:Array[Vector2i]=[]
var last:=Vector2(INF,INF)
var current:=Vector2i(1234,1234)
var season:=-1
var near_shapes:={}
var collision_chunks:={}
var land_file:FileAccess
var _next:=.0

func height(x:float,z:float)->float:
 var p:=(Vector2(x,z)-ORIGIN)*.5
 if p.x<0. or p.x>W-1 or p.y<0. or p.y>H-1:return .0
 var col:=mini(floori(p.x),W-2)
 var row:=mini(floori(p.y),H-2)
 var key:=(row*W+col)*4
 var a:=float(grid.decode_u16(key))
 var b:=float(grid.decode_u16(key+4))
 var c:=float(grid.decode_u16(key+W*4))
 var d:=float(grid.decode_u16(key+W*4+4))
 var u:=p.x-col
 var v:=p.y-row
 return (a+(b-a)*u+(c-a)*v+(d-c-b+a)*maxf(.0,u+v-1.))/128.

func trail(p:Vector2)->float:
 var q:=Vector2i(((p-ORIGIN)*.5).round())
 if q.x<0 or q.x>=W or q.y<0 or q.y>=H:return 256.
 return grid[(q.y*W+q.x)*4+2]*.1

func tree_cover(p:Vector2)->float:
 if not AREA.has_point(p):return 0.
 var q:=Vector2i(((p-ORIGIN)*.5).round())
 return grid[(q.y*W+q.x)*4+3]/255.

func nearest_index(p:Vector2)->int:
 var closest:=INF
 var index:=0
 for i in range(0,road.size(),10):
  var d:=p.distance_squared_to(road[i])
  if d<closest:
   closest=d
   index=i
 for i in range(maxi(0,index-12),mini(index+13,road.size())):
  var d:=p.distance_squared_to(road[i])
  if d<closest:
   closest=d
   index=i
 return index

func plantable(p:Vector2,r:float)->bool:
 if not AREA.has_point(p) or trail(p)<3.28+r:return false
 var k:=Vector2i(((p-ORIGIN)*.5).round())
 if not grid[(k.y*W+k.x)*4+3] and (absf(p.x+6490.)>48. or absf(p.y+860.)>48.):return false
 return true

func arrive(i:int)->void:
 if i<0 or i>=Sites.STOPS.size():return
 hub.reset()
 hub.main.daylight.detach_route()
 hub.main._mouse_free=false
 hub.main._update_mouse()
 var pos:=Sites.landing(i)
 sync(Vector2(pos.x,pos.z))
 hub.player.set_view(pos,Sites.look(i))
 hub.hud.skip_intro()
 var tip:="Enter 沿路前行    Shift + Enter 反向    Ctrl + E 骑车    E 互动"
 if i>=9:tip="Enter 沿小径上山    Shift + Enter 下山    E 互动" if i<11 else "E 观山    从北侧木梯下到北岭步道"
 hub.hud.arrival(("西山  ·  " if i<9 else "北岭  ·  ")+Sites.STOPS[i][0],tip)
 hub._next=.0
 hub._last_cue=""

func _read(f:FileAccess,size:int)->PackedByteArray:
 var count:=f.get_32()
 return f.get_buffer(count).decompress(size,FileAccess.COMPRESSION_DEFLATE)

func install(h)->void:
 name="West"
 hub=h
 h.world.west=self
 h.player.west=self
 h.world.add_child(self)
 land_file=FileAccess.open("res://assets/west_land.bin",FileAccess.READ)
 var f:=land_file
 road=f.get_buffer(f.get_32()*8).to_vector2_array()
 grid=_read(f,W*H*4)
 var img:=Image.new()
 img.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/west_map.bin"))
 img.generate_mipmaps()
 topo=ImageTexture.create_from_image(img)
 var data:=Image.create_from_data(W,H,false,Image.FORMAT_RGBA8,grid)
 material.shader=preload("res://shaders/west_land.gdshader")
 material.set_shader_parameter("grid",ImageTexture.create_from_image(data))
 var n=h.world.north
 for key in ["grass","rock","litter","soil","scuff","veins"]:
  var source:Texture2D
  if n and n.material:
   source=(n.meadow if key=="veins" else n.material).get_shader_parameter(key)
  elif key=="grass" or key=="veins":
   source=load("res://assets/surface/"+("grass_ground_Diffuse.jpg" if key=="grass" else "leafy_grass_nor_gl.jpg"))
  else:
   var tile:=Image.new()
   tile.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/baiwang_"+str({"rock":"rock_Diffuse","litter":"leaf_Diffuse","soil":"dirt_Diffuse","scuff":"dirt_nor_gl"}[key])+".bin"))
   tile.generate_mipmaps()
   source=ImageTexture.create_from_image(tile)
  material.set_shader_parameter(key,source)
 var tiles:=[PlaneMesh.new(),PlaneMesh.new()]
 for j in 2:
  tiles[j].size=Vector2(256.,256.)
  tiles[j].subdivide_width=127 if j==0 else 31
  tiles[j].subdivide_depth=tiles[j].subdivide_width
 for z in 16:
  for x in 24:
   var b:=f.get_32()
   var t:=f.get_32()
   collision_chunks[Vector2i(x,z)]=f.get_position()
   var length:=f.get_32()
   f.seek(f.get_position()+length)
   for j in 2:
    var patch:=MeshInstance3D.new()
    patch.mesh=tiles[j]
    patch.material_override=material
    patch.position=Vector3(ORIGIN.x+128.+256.*x,0.,ORIGIN.y+128.+256.*z)
    patch.custom_aabb=AABB(Vector3(-128,b-2,-128),Vector3(256,t-b+4,256))
    patch.visibility_range_end=610. if not j else 4750.
    if j:
     patch.visibility_range_begin=610.
     patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(patch)
 library=preload("res://scripts/crown.gd").library(h.mats.d)
 leaves.shader=preload("res://shaders/west_woods.gdshader")
 if n and n.leaves:
  leaves.set_shader_parameter("pages",n.leaves.get_shader_parameter("pages"))
 else:
  var atlas:=Image.new()
  atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/grove.bin"))
  atlas.generate_mipmaps()
  leaves.set_shader_parameter("pages",ImageTexture.create_from_image(atlas))
 woods.material=leaves
 woods.size=Vector2(15.,15.)
 grove=FileAccess.open("res://assets/west_woods.bin",FileAccess.READ)
 while grove.get_position()<grove.get_length():
  var id:=Vector2i(grove.get_32(),grove.get_32())
  var count:=grove.get_32()
  chunks[id]=Vector2i(grove.get_position(),count)
  grove.seek(grove.get_position()+count*96)
 _load_copses()
 var here:Vector3=h.player.position
 sync(Vector2(here.x,here.z))
 preload("res://scripts/west_falls.gd").install(h,self)
 await h.main.load_stage(79,"山村院落与松风古寺")
 preload("res://scripts/west_hamlet.gd").install(h,self)
 preload("res://scripts/west_temple.gd").install(h,self)
 await h.main.load_stage(81,"芦雪潭与林下植被")
 preload("res://scripts/west_tarn.gd").install(h,self)
 preload("res://scripts/west_beacon.gd").install(h,self)
 preload("res://scripts/west_path.gd").install(h,self)
 preload("res://scripts/west_sward.gd").new().install(self)
 if n:preload("res://scripts/west_watch.gd").install(h,self)
 print("[West] terrain ",grid.size()," samples in bytes, ",chunks.size()," groves · ",road.size()," road markers")

func _collision(k:Vector2i)->void:
 if near_shapes.has(k) or not collision_chunks.has(k):return
 land_file.seek(collision_chunks[k])
 var shape:=HeightMapShape3D.new()
 shape.map_width=129
 shape.map_depth=129
 shape.map_data=_read(land_file,129*129*4).to_float32_array()
 var hit:=CollisionShape3D.new()
 hit.shape=shape
 hit.scale=Vector3.ONE*2.
 var body:=StaticBody3D.new()
 body.position=Vector3(ORIGIN.x+(k.x+.5)*256.,0.,ORIGIN.y+(k.y+.5)*256.)
 body.add_child(hit)
 add_child(body)
 near_shapes[k]=body

# Keep slope plantings in the same streaming cells as the original forest.
# A single set of positions drives the close meshes, silhouettes and ground cover.
var copses:={}
func _load_copses()->void:
 var f:=FileAccess.open("res://field/lake_copses.bin",FileAccess.READ)
 if not f or f.get_buffer(4).get_string_from_ascii()!="PINE":return
 var bytes:=f.get_32()
 var cells:=f.get_32()
 var cover:=f.get_buffer(bytes).decompress(1024*1024,FileAccess.COMPRESSION_DEFLATE)
 if cover.size()!=1024*1024:return
 var image:=Image.create_from_data(1024,1024,false,Image.FORMAT_R8,cover)
 image.generate_mipmaps()
 material.set_shader_parameter("canopy",ImageTexture.create_from_image(image))
 var total:=0
 for i in cells:
  var k:=Vector2i(f.get_32(),f.get_32())
  var count:=f.get_32()
  var group:=f.get_buffer(count*32).to_float32_array()
  var cards:=PackedFloat32Array()
  cards.resize(count*16)
  for j in count:
   var t:=j*16
   var a:=j*8
   cards[t]=1.
   cards[t+5]=1.
   cards[t+10]=1.
   cards[t+3]=group[a]
   cards[t+7]=group[a+1]
   cards[t+11]=group[a+2]
   cards[t+12]=group[a+3]
   cards[t+13]=group[a+7]/10.5
   cards[t+14]=group[a+7]/11.45
   cards[t+15]=group[a+6]
  if not chunks.has(k):chunks[k]=Vector2i.ZERO
  copses[k]=[group,cards]
  total+=count
 f.close()
 print("[West] ",total," slope trees in ",cells," tiles")

func _cards(k:Vector2i)->void:
 if distant.has(k):return
 var pair:Vector2i=chunks[k]
 grove.seek(pair.x+pair.y*32)
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=woods
 var cards:=grove.get_buffer(pair.y*64).to_float32_array() if pair.y else PackedFloat32Array()
 if copses.has(k):cards.append_array(copses[k][1])
 mm.instance_count=cards.size()/16
 mm.buffer=cards
 var inst:=MultiMeshInstance3D.new()
 inst.multimesh=mm
 inst.extra_cull_margin=15.
 inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(inst)
 distant[k]=inst

func _trees(k:Vector2i)->void:
 if close.has(k) or not chunks.has(k):return
 var pair:Vector2i=chunks[k]
 grove.seek(pair.x)
 var trees:=grove.get_buffer(pair.y*32).to_float32_array() if pair.y else PackedFloat32Array()
 if copses.has(k):trees.append_array(copses[k][0])
 var batches:={}
 for i in range(0,trees.size(),8):
  var pos:=Vector3(trees[i],trees[i+1],trees[i+2])
  var cell:=Vector2i(floori(pos.x/32.),floori(pos.z/32.))
  var id:=Vector3i(cell.x,cell.y,roundi(trees[i+3]))
  if not batches.has(id):batches[id]=[]
  var t:=Transform3D(Basis(Vector3.UP,trees[i+5]).scaled(Vector3.ONE*trees[i+4]),pos)
  batches[id].append(t)
 var root:=Node3D.new()
 for id:Vector3i in batches:
  var list:Array=batches[id]
  var kind:String=TYPES[id.z]
  var variants:Array=library.get_meta(kind)
  var models:Array=variants[posmod(id.x*13+id.y*7,variants.size())]
  for lod in 2:
   var mm:=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=models[lod]
   mm.instance_count=list.size()
   for j in list.size():mm.set_instance_transform(j,list[j])
   var inst:=MultiMeshInstance3D.new()
   inst.multimesh=mm
   inst.visibility_range_end=43. if lod==0 else 86.
   if lod:
    inst.visibility_range_begin=43.
    inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   root.add_child(inst)
 add_child(root)
 close[k]=root

func _sweep(dict:Dictionary,k:Vector2i,dist:int)->void:
 for v:Vector2i in dict.keys():
  if (v-k).length_squared()>dist:
   dict[v].queue_free()
   dict.erase(v)

func sync(p:Vector2)->void:
 var key:=Vector2i(((p-ORIGIN)/256.).floor())
 if key!=current:
  current=key
  _sweep(near_shapes,key,5)
  for i in range(-1,2):
   for j in range(-1,2):_collision(key+Vector2i(i,j))
 var tile:=Vector2i((p/128.).floor())
 if (p-last).length_squared()<24.*24.:return
 last=p
 _sweep(close,tile,5)
 _sweep(distant,tile,182)
 pending.clear()
 if p.x> -100. or p.y< -4400.:return
 for i in range(-13,14):
  for j in range(-13,14):
   var k:=tile+Vector2i(i,j)
   if not chunks.has(k) or i*i+j*j>158:continue
   if absi(i)<=1 and absi(j)<=1:_trees(k)
   if distant.has(k):continue
   if i*i+j*j<=8:_cards(k)
   else:pending.append(k)
 pending.sort_custom(func(a:Vector2i,b:Vector2i):return (a-tile).length_squared()>(b-tile).length_squared())

func _physics_process(_dt:float)->void:
 var p:Vector3=hub.player.position
 var key:=Vector2i(((Vector2(p.x,p.z)-ORIGIN)/256.).floor())
 if key!=current and p.x< -1480. and p.z> -2900.:sync(Vector2(p.x,p.z))

func _process(dt:float)->void:
 _next-=dt
 if _next<=0.:
  _next=.18
  # While rowing the controller remains at the pier for a safe return.
  # Stream near branches at the moving eye instead of the original mooring.
  var p:Vector3=hub.player.camera.global_position if hub.lake.skiff.passage else hub.player.position
  sync(Vector2(p.x,p.z))
  if season!=hub.world.weather:
   season=hub.world.weather
   material.set_shader_parameter("season",1. if season==1 else .0)
   material.set_shader_parameter("wet",1. if season>=2 else .0)
   leaves.set_shader_parameter("season",1. if season==1 else .0)
 for j in mini(16,pending.size()):_cards(pending.pop_back())


func _exit_tree()->void:
 if grove:grove.close()
 if land_file:land_file.close()
 grove=null
 land_file=null
