extends Node
## Install before the street scene enters the tree. Both the baked plaques
## and signs constructed later use Label3D. Canvas/UI fonts stay untouched.
const FILTER := BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
const PRINT := preload("res://scripts/scene_print.gdshader")
const LETTER_PX := 120
const PLATE_PX := 80
var _fonts: Dictionary = {}


static func install(host: Node) -> Node:
	var current := host.get_node_or_null("SceneLettering")
	if current:
		return current
	var lettering := new()
	lettering.name = "SceneLettering"
	host.add_child(lettering)
	return lettering


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_added)


func _on_added(node: Node) -> void:
	if not node is Label3D:
		return
	var sign := node as Label3D
	var source := sign.font
	if not source:
		return
	var face := _scene_font(source)
	if face != source:
		sign.font = face
		_resample(sign, source)
	sign.texture_filter = FILTER


func _resample(sign: Label3D, source: Font) -> void:
	# The medium-weight timetable and park descriptions may get their
	# wrap widths after entering the tree. Keep their exact line breaks.
	if sign.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return
	if source is FontVariation and is_equal_approx((source as FontVariation).variation_embolden, 0.22):
		return
	var before := sign.font_size
	if before < 56 or before >= LETTER_PX:
		return
	# Label3D reads glyph textures directly. Consolidate the 80/84/92/96
	# pixel sign caches and keep the same physical em, offsets and leading.
	var target := LETTER_PX if before >= 80 else PLATE_PX
	var ratio := float(target) / float(before)
	sign.font_size = target
	sign.pixel_size /= ratio
	sign.offset *= ratio
	sign.width *= ratio
	sign.line_spacing *= ratio
	sign.outline_size = roundi(float(sign.outline_size) * ratio)


func _scene_font(source: Font) -> Font:
	if _fonts.has(source):
		return _fonts[source] as Font
	var result := source
	if source is FontFile:
		var base := source as FontFile
		# Share the packed font bytes, not the UI glyph atlas. Only the
		# characters used on actual signs are rasterized. Keep desktop
		# resizing from changing the scene's raster scale or label sizes.
		if not base.multichannel_signed_distance_field and not base.data.is_empty():
			var file := FontFile.new()
			file.data = base.data
			file.antialiasing = base.antialiasing
			file.hinting = base.hinting
			file.subpixel_positioning = base.subpixel_positioning
			file.disable_embedded_bitmaps = base.disable_embedded_bitmaps
			file.allow_system_fallback = base.allow_system_fallback
			file.fallbacks = base.fallbacks
			file.generate_mipmaps = true
			result = file
	elif source is FontVariation:
		var variation := source as FontVariation
		if variation.base_font:
			var base_face := _scene_font(variation.base_font)
			if base_face != variation.base_font:
				# Preserve original weight and spacing, including on plaques
				# whose source FontVariation is embedded in streets.scn.
				var copy := variation.duplicate(false) as FontVariation
				copy.base_font = base_face
				result = copy
	_fonts[source] = result
	_fonts[result] = result
	return result


static func printed_material(texture: Texture2D) -> ShaderMaterial:
	# The book flip, blackboard and library card switch these materials
	# in place. Keep their existing mip chains and single texture copies.
	var mat := ShaderMaterial.new()
	mat.shader = PRINT
	mat.set_shader_parameter("page", texture)
	return mat
