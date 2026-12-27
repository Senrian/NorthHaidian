extends RefCounted
# Optional contact prints are generated from the game camera, with the HUD off.
static func address(sites:Array,i:int)->String:
	var key:String=sites[i].area
	var serial:=0
	for j in i:
		if sites[j].area==key:serial+=1
	return "res://art/visits/%s_%02d.bin"%[key,serial]
static func fetch(path:String)->Texture2D:
	if not FileAccess.file_exists(path):return null
	var image:=Image.new()
	if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
static func print_view(host,i:int):
	if not host.testing or not OS.has_feature("editor") or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var frame:Image=host.get_viewport().get_texture().get_image()
	var p:=address(host.sites,i)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p.get_base_dir()))
	var jpg:=FileAccess.open(p,FileAccess.WRITE)
	frame.resize(940,529,Image.INTERPOLATE_LANCZOS)
	jpg.store_buffer(frame.save_jpg_to_buffer(.921))
	jpg.close()
	print("[Gallery] ",i," ",p)
