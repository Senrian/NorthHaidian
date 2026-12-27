extends RefCounted
## Shared surfaces for the stilt district. Dimensions are metres. Keep the axis of
## each timber in object space so a post and its lintel have different grain.
enum Paint {WOOD, CEDAR, SLATE, MASON, WHITE, METAL, LED, GLASS, SILK, STONE, CLOTH, ENAMEL, WATER, CARVE, JADE}
enum Shape {BLOCK, ROUND, OVAL, SILK_BALL, STONE, SPRITE, CUP, VAT, CONTACT}
const FAR := 0
const MIDDLE := 1
const NEAR := 2
const FINE := 3
const LETTER_SHADER = preload("res://shaders/hongya_letters.gdshader")
const TEXT_SIZE:=96
const MESH_SHADER = preload("res://shaders/hongya.gdshader")
const GLOW_SHADER = preload("res://shaders/hongya_glow.gdshader")
const ROOF_SHADER = preload("res://shaders/hongya_tile.gdshader")
const FALL_SHADER = preload("res://shaders/hongya_fall.gdshader")
const CONTACT_SHADER = preload("res://shaders/hongya_ao.gdshader")
const LEAF_SHADER = preload("res://shaders/hongya_leaf.gdshader")
const EXTENT := [0.0,122.0,59.0,40.0,337.]
const CHUNK := 48.0
const GOLD := Color("ffb645")
const INK := Color("382322")
const PALE := Color("f8d59a")
const MORTAR := Color("787069")
const VER := Color("9b331e")
const DARK := Color("42261b")
const WINE := Color("673225")
const BRASS := Color("c89655")
const IRON := Color("352c29")

# Parametric surfaces are indexed and share the same mesh per sector.
class Sheet:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	func add(p:Vector3, uv:Vector2, n:Vector3, c:Color) -> void:
		points.append(p)
		normals.append(n)
		coords.append(uv)
		colors.append(c)
	func cell(a:int,b:int,c:int,d:int,flip:bool=false) -> void:
		if flip:
			indices.append_array(PackedInt32Array([a,c,b,a,d,c]))
		else:
			indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_TEX_UV] = coords
		a[Mesh.ARRAY_COLOR] = colors
		a[Mesh.ARRAY_INDEX] = indices
		var geo := ArrayMesh.new()
		geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return geo

class Sign:
	var text:String
	var position:Vector3
	var rotation:Vector3
	var tint:Color
	var em:float
	var reach:float
	var serif:bool

class TypePage:
	var sheet:=Sheet.new()
	var distance:=PackedVector2Array()
	var end:float
	var rid:RID
	var index:int

class Group:
	var xforms:Array[Transform3D]=[]
	var tints: Array[Color]=[]
	var extras: Array[Color]=[]
	var kind:int
	var detail:int
	func _init(shape:int, lod:int):
		kind=shape
		detail=lod

var holder:Node3D
var surfaces:Array[ShaderMaterial]=[]
var shapes:Array[Mesh]=[]
var pin:=CylinderMesh.new()
var button:=SphereMesh.new()
var banks:Dictionary={}
var sheets:Dictionary={}
var text_fonts:Dictionary={}
var collision:Dictionary={}
var text_list:Array[Sign]=[]
var lettering:Array[ShaderMaterial]=[]
var lights:Array[OmniLight3D]=[]
var total := 0
var bodies := 0
var sheet_tri := 0
var last := -1.0
var wet := 0.0
var rng := RandomNumberGenerator.new()

func _init(node:Node3D):
	holder=node
	rng.seed=330977
	for shader in [MESH_SHADER,GLOW_SHADER,ROOF_SHADER,FALL_SHADER,LEAF_SHADER,CONTACT_SHADER]:
		var m:=ShaderMaterial.new()
		m.shader=shader
		surfaces.append(m)
	var maps := {
		"wood":"assets/surface/life_rough_wood",
		"board":"assets/surface/life_japanese_cedar_planks",
		"slate":"assets/farm_slate_floor_03",
		"wall":"assets/farm_dark_brick_wall",
		"stucco":"assets/surface/white_plaster_02"
	}
	for key:String in maps:
		var url:String = "res://"+maps[key]
		surfaces[0].set_shader_parameter(key,load(url+"_Diffuse.jpg"))
		surfaces[0].set_shader_parameter(key+"_n",load(url+"_nor_gl.jpg"))
	for i:int in [0,2]:
		surfaces[i].set_shader_parameter("rock",load("res://art/hongya_rock.jpg"))
		surfaces[i].set_shader_parameter("rock_n",load("res://art/hongya_rock_n.jpg"))
	surfaces[4].set_shader_parameter("leaf",load("res://assets/surface/jacaranda_tree_leaves_diff_1k.jpg"))
	surfaces[4].set_shader_parameter("cut",load("res://assets/surface/jacaranda_tree_leaves_alpha_1k.jpg"))
	# Most of the nearest parts are tiny nail heads, spice berries or brass
	# collars. Reserve the full profile for the human-scale pillars and shades.
	pin.radial_segments=5
	pin.height=1.
	pin.top_radius=.5
	pin.bottom_radius=.5
	pin.rings=0
	button.height=1.
	button.radius=.5
	button.radial_segments=6
	button.rings=2
	var ob := BoxMesh.new()
	shapes.append(ob)
	var cy:=CylinderMesh.new()
	cy.height=1.0
	cy.top_radius=.5
	cy.bottom_radius=.5
	cy.radial_segments=8
	cy.rings=0
	shapes.append(cy)
	var ov:=SphereMesh.new()
	ov.height=1.0
	ov.radius=.5
	ov.radial_segments=7
	ov.rings=3
	shapes.append(ov)
	# Lathed paper shades with a flat shoulder and narrow metal collars.
	shapes.append(lathe([.17,.345,.464,.5,.464,.345,.17],[-.5,-.415,-.24,0,.24,.415,.5],12))
	var rock:=SphereMesh.new()
	rock.radial_segments=8
	rock.rings=4
	rock.height=1.0
	rock.radius=.5
	shapes.append(rock)
	shapes.append(QuadMesh.new())
	shapes.append(lathe([0,.24,.26,.33,.445,.50,.46,.41,.30,.19,0],[-.5,-.5,-.39,-.31,-.01,.47,.5,.02,-.24,-.30,-.30],10))
	shapes.append(lathe([0,.32,.44,.50,.48,.29,.24,.3,.3,.24,.23,0],[-.5,-.5,-.33,.05,.24,.38,.41,.43,.5,.5,.39,.39],9))
	shapes.append(QuadMesh.new())

func lathe(radii:Array, levels:Array, segments:int)->ArrayMesh:
	var sheet:=Sheet.new()
	for i:int in radii.size():
		var a:int=maxi(0,i-1)
		var b:int=mini(radii.size()-1,i+1)
		for j:int in segments+1:
			var angle:=TAU*float(j)/float(segments)
			var dir:=Vector3(cos(angle),0,sin(angle))
			var n:Vector3=(dir*float(levels[b]-levels[a])-Vector3.UP*float(radii[b]-radii[a])).normalized()
			sheet.add(dir*float(radii[i])+Vector3.UP*float(levels[i]),Vector2(float(j)/segments,.5-float(levels[i])),n,Color.WHITE)
			if j>0 and i>0:
				var k:=sheet.points.size()-1
				sheet.cell(k-segments-2,k-segments-1,k,k-1)
	return sheet.mesh()

func sample(sheet_type:int, x:float, lod:int=0)->Sheet:
	var key:=Vector3i(sheet_type,floori(x/CHUNK),lod)
	if not sheets.has(key):
		sheets[key]=Sheet.new()
	return sheets[key]

func put(shape:int,p:Vector3,size:Vector3,paint:int,color:Color,rot:Basis=Basis.IDENTITY,lod:int=0,extra:float=1.)->void:
	var extent:=maxf(size.z,maxf(size.x,size.y))
	# Reserve the river reflection pass for silhouettes, roofs and luminous trim.
	if lod==0:
		if shape==Shape.SILK_BALL or (extent<1.42 and shape!=Shape.SPRITE and paint!=Paint.LED and shape!=Shape.STONE):
			lod=4
	elif lod==1 and extent<.71:
		lod=2
	elif lod==2 and extent<.34 and paint!=Paint.SLATE:
		lod=3
	var key:=Vector3i(shape,floori(p.x/CHUNK),lod)
	if not banks.has(key):
		banks[key]=Group.new(shape,lod)
	var g:Group=banks[key]
	g.xforms.append(Transform3D(rot.scaled_local(size),p))
	g.tints.append(color.srgb_to_linear())
	g.extras.append(Color(float(paint),rng.randf(),float(shape),extra))
	total+=1

func box(p:Vector3,size:Vector3,paint:int,color:Color,lod:int=0,rot:Basis=Basis.IDENTITY,extra:float=1.)->void:
	put(Shape.BLOCK,p,size,paint,color,rot,lod,extra)

func body(p:Vector3,size:Vector3,rot:Basis=Basis.IDENTITY)->void:
	var chunk:=floori(p.x/CHUNK)
	if not collision.has(chunk):
		var section:=StaticBody3D.new()
		section.name="HongyaWalk"+str(chunk)
		holder.add_child(section)
		collision[chunk]=section
	var target:StaticBody3D=collision[chunk]
	var key:=target.create_shape_owner(target)
	var slab:=BoxShape3D.new()
	slab.size=size
	target.shape_owner_set_transform(key,Transform3D(rot,p))
	target.shape_owner_add_shape(key,slab)
	bodies+=1

func solid(p:Vector3,size:Vector3,paint:int,color:Color,rot:Basis=Basis.IDENTITY)->void:
	box(p,size,paint,color,0,rot)
	body(p,size,rot)

func beam(a:Vector3,b:Vector3,w:float,h:float,paint:int,color:Color,lod:int=0,extra:float=1.)->void:
	var axis:Vector3=(b-a).normalized()
	var side:=axis.cross(Vector3.UP)
	if side.length_squared()<.0001:
		side=Vector3.FORWARD
	else:
		side=side.normalized()
	var basis:=Basis(axis,side.cross(axis),side)
	box((a+b)*.5,Vector3(a.distance_to(b)+.003,h,w),paint,color,lod,basis,extra)

func post(p:Vector3,radius:float,h:float,paint:int,color:Color,lod:int=0,rot:Basis=Basis.IDENTITY)->void:
	put(Shape.ROUND,p,Vector3(radius*2,h,radius*2),paint,color,rot,lod)

func orb(p:Vector3,size:Vector3,paint:int,color:Color,lod:int=2,rot:Basis=Basis.IDENTITY)->void:
	put(Shape.OVAL,p,size,paint,color,rot,lod)

func stone(p:Vector3,size:Vector3,c:Color,lod:int=0)->void:
	var rot:=Basis.from_euler(Vector3(rng.randf_range(-.3,.3),rng.randf_range(-.7,.7),rng.randf_range(-.3,.3)))
	put(Shape.STONE,p,size,Paint.STONE,c,rot,lod,rng.randf_range(.88,1.13))

func led(p:Vector3,size:Vector3,color:Color=GOLD,power:float=2.4,lod:int=0)->void:
	box(p,size,Paint.LED,color,lod,Basis.IDENTITY,power)

func glow(p:Vector3,width:float,h:float,color:Color,power:float=.24,mode:int=0,lod:int=0)->void:
	put(Shape.SPRITE,p,Vector3(width,h,1.),mode,color,Basis.IDENTITY,lod,power)

func contact(p:Vector3,w:float,d:float,power:float=.54)->void:
	put(Shape.CONTACT,p+Vector3.UP*.009,Vector3(w,d,1.),0,Color.BLACK,Basis(Vector3.RIGHT,-PI*.5),2,power)

func point(p:Vector3,color:Color,energy:float,radius:float)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=p
	lamp.light_color=color
	lamp.omni_range=radius
	lamp.omni_attenuation=1.32
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=34.
	lamp.distance_fade_length=15.
	lamp.shadow_enabled=false
	lamp.set_meta("base_energy",energy)
	lights.append(lamp)
	holder.add_child(lamp)

func face(serif:bool)->Font:
	if not text_fonts.has(serif):
		var f:=FontVariation.new()
		f.base_font=load("res://assets/serif.ttf" if serif else "res://assets/sans.ttf")
		f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):735 if serif else 685}
		text_fonts[serif]=f
	return text_fonts[serif]

func print_sign(message:String,p:Vector3,em:float,col:Color,yaw:float=PI,max_range:float=72.,serif:bool=true,shine:float=.9)->Sign:
	var sign:=Sign.new()
	sign.text=message
	sign.position=p
	sign.rotation=Vector3(0.,yaw,0.)
	sign.em=em
	sign.tint=col.srgb_to_linear()
	sign.tint.a=shine*.5
	sign.reach=max_range
	sign.serif=serif
	text_list.append(sign)
	return sign

func _signs()->void:
	# Typeset each sign once. Geometry shares the engine's glyph page so the
	# number of render calls depends on atlas pages, not the number of stores.
	var ts:=TextServerManager.get_primary_interface()
	var dim:=Vector2i(TEXT_SIZE,0)
	var pages:Dictionary={}
	for sign:Sign in text_list:
		var rid:RID=face(sign.serif).get_rids()[0]
		var rows:=sign.text.split("\n")
		var basis:=Basis.from_euler(sign.rotation)
		var scale:=sign.em/TEXT_SIZE
		var normal:=basis.z
		for j:int in rows.size():
			var glyphs:=PackedInt32Array()
			var span:=0.
			for ch:String in rows[j]:
				var glyph:=ts.font_get_glyph_index(rid,TEXT_SIZE,ch.unicode_at(0),0)
				ts.font_render_glyph(rid,dim,glyph)
				glyphs.append(glyph)
				span+=ts.font_get_glyph_advance(rid,TEXT_SIZE,glyph).x
			var x:float=-span*.5
			var y:=((rows.size()-1)*.552-j*1.104-.383)*TEXT_SIZE
			for glyph:int in glyphs:
				var atlas:=ts.font_get_glyph_texture_idx(rid,dim,glyph)
				var shift:=ts.font_get_glyph_offset(rid,dim,glyph)
				var rect:=ts.font_get_glyph_uv_rect(rid,dim,glyph)
				var size:=ts.font_get_glyph_size(rid,dim,glyph)
				var top:=Vector3(x+shift.x,y-shift.y,0.)
				x+=ts.font_get_glyph_advance(rid,TEXT_SIZE,glyph).x
				if atlas<0 or size.x<.01 or size.y<.01:continue
				var key:=Vector3i(int(sign.serif),atlas,int(sign.reach>201.))
				if not pages.has(key):
					var entry:=TypePage.new()
					entry.rid=rid
					entry.index=atlas
					pages[key]=entry
				var page:TypePage=pages[key]
				page.end=maxf(page.end,sign.reach)
				var s:=page.sheet
				var k:=s.points.size()
				for a:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
					var v:=top+Vector3(a.x*size.x,-a.y*size.y,0.)
					s.add(sign.position+basis*(v*scale),rect.position+rect.size*a,normal,sign.tint)
					page.distance.append(Vector2(sign.reach,0.))
				s.cell(k,k+1,k+2,k+3)
	var cache:Dictionary={}
	for key:Vector3i in pages:
		var page:TypePage=pages[key]
		var index:=Vector2i(key.x,key.y)
		if not cache.has(index):
			var atlas:=ts.font_get_texture_image(page.rid,dim,page.index)
			var baked:=atlas.duplicate() as Image
			baked.generate_mipmaps()
			var mat:=ShaderMaterial.new()
			mat.shader=LETTER_SHADER
			mat.set_shader_parameter("type_page",ImageTexture.create_from_image(baked))
			cache[index]=mat
			lettering.append(mat)
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=page.sheet.points
		arrays[Mesh.ARRAY_NORMAL]=page.sheet.normals
		arrays[Mesh.ARRAY_COLOR]=page.sheet.colors
		arrays[Mesh.ARRAY_TEX_UV]=page.sheet.coords
		arrays[Mesh.ARRAY_TEX_UV2]=page.distance
		arrays[Mesh.ARRAY_INDEX]=page.sheet.indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var instance:=MeshInstance3D.new()
		instance.mesh=mesh
		instance.material_override=cache[index]
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not key.z:instance.layers=2
		instance.visibility_range_end=page.end+123.
		holder.add_child(instance)

func set_time(dark:float,rain:float=0.)->void:
	if absf(dark-last)<.001 and absf(rain-wet)<.002:
		return
	wet=rain
	last=dark
	for mat in surfaces:
		mat.set_shader_parameter("night",dark)
	surfaces[0].set_shader_parameter("wet",rain)
	surfaces[2].set_shader_parameter("wet",rain)
	for mat in lettering:
		mat.set_shader_parameter("night",dark)
	for lamp in lights:
		lamp.light_energy=(.08+dark*.92)*float(lamp.get_meta("base_energy"))

func flush()->void:
	_signs()
	for key:Vector3i in banks:
		var g:Group=banks[key]
		var data:=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.use_colors=true
		data.use_custom_data=true
		data.mesh=shapes[g.kind]
		if g.kind==Shape.ROUND and g.detail==3:data.mesh=pin
		if g.kind==Shape.OVAL and g.detail==3:data.mesh=button
		data.instance_count=g.xforms.size()
		for j:int in g.xforms.size():
			data.set_instance_transform(j,g.xforms[j])
			data.set_instance_color(j,g.tints[j])
			data.set_instance_custom_data(j,g.extras[j])
		var part:=MultiMeshInstance3D.new()
		part.multimesh=data
		part.material_override=surfaces[1 if g.kind==Shape.SPRITE else (5 if g.kind==Shape.CONTACT else 0)]
		part.visibility_range_end=EXTENT[g.detail]
		if g.detail>0:part.layers=2
		if g.detail>0 or g.kind==Shape.SPRITE:
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.kind==Shape.SPRITE:part.extra_cull_margin=2.5
		holder.add_child(part)
	banks.clear()
	for key:Vector3i in sheets:
		var source:Sheet=sheets[key]
		if source.indices.is_empty():continue
		var part:=MeshInstance3D.new()
		part.mesh=source.mesh()
		sheet_tri+=source.indices.size()/3
		part.material_override=surfaces[key.x]
		part.visibility_range_end=EXTENT[key.z]
		if key.z>0:part.layers=2
		if key.x!=2 or key.z>0:
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(part)
	sheets.clear()
	set_time(0.)
