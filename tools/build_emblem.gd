extends SceneTree
## From game/, run Godot --headless --script ../tools/build_emblem.gd
func _initialize()->void:
	var symbol:=Image.new()
	var data:=FileAccess.get_file_as_string("res://field/mountain.svg")
	if symbol.load_svg_from_string(data,1.5)!=OK:
		quit(1)
		return
	symbol.resize(512,512,Image.INTERPOLATE_LANCZOS)
	if symbol.save_png("res://field/emblem.png")!=OK:
		quit(1)
		return
	quit()
