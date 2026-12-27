extends RefCounted
## Call after VAL2, before building the northern height map and tree shaders.
## ALP1 stores only the additional height, in the original 1/128 metre units.
## The two road-distance channels stay byte-identical. See tools/alpine_ridges.py.
const FILE:="res://field/alpine_ridges.bin"

static func apply_heights(north)->void:
	if not FileAccess.file_exists(FILE):
		push_warning("Missing adjoining alpine ridges. Using the valley heights alone.")
		return
	var fp:=FileAccess.open(FILE,FileAccess.READ)
	if not fp or fp.get_buffer(4).get_string_from_ascii()!="ALP1":
		push_error("Invalid alpine height data")
		return
	var sx:=fp.get_32()
	var sz:=fp.get_32()
	var width:=fp.get_32()
	var depth:=fp.get_32()
	var dims:=Vector2i(2049,2177)
	var grid:PackedByteArray=north.grid
	if width<1 or depth<1 or width+sx>dims.x or depth+sz>dims.y or grid.size()!=dims.x*dims.y*4:
		push_error("Invalid alpine height bounds")
		return
	var data:=fp.get_buffer(fp.get_length()-fp.get_position()).decompress(width*depth*2,FileAccess.COMPRESSION_DEFLATE)
	fp.close()
	if data.size()!=width*depth*2:
		push_error("Truncated alpine height data")
		return
	for row in depth:
		var base:=((row+sz)*dims.x+sx)*4
		var offset:=row*width*2
		for col in width:
			var delta:=data.decode_u16(offset+2*col)
			if delta==0:continue
			var at:=base+4*col
			grid.encode_u16(at,mini(65535,grid.decode_u16(at)+delta))
