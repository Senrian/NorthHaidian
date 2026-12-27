extends SceneTree
## Run from game with Godot 4.8 --script ../tools/batch_check.gd.
## Compare the emitted arrays before GPU compression, on the chosen renderer.

const Builder = preload("res://scripts/geo.gd")
var failures := 0

func compare(a: Array, b: Array, label: String) -> void:
	if a.size() != b.size():
		failures += 1
		push_error("Array length " + label)
		return
	for slot in a.size():
		if a[slot] != b[slot]:
			failures += 1
			push_error("%s slot %d differs" % [label, slot])

func _init() -> void:
	for index in range(1, 113):
		var block := BoxMesh.new()
		block.size = Vector3(.00014 * index, .015 + index * index * .301, 12.3 / (index + 1))
		compare(Builder.BatchSource.new(block).data, block.get_mesh_arrays(), "box " + str(index))

	for shape: PrimitiveMesh in [BoxMesh.new(), SphereMesh.new(), CylinderMesh.new(), PrismMesh.new(), TorusMesh.new()]:
		var reference := SurfaceTool.new()
		reference.begin(Mesh.PRIMITIVE_TRIANGLES)
		var builder := Builder.new({"test": null})
		var frames: Array[Transform3D] = []
		for i in 120:
			var xf := Basis.from_euler(Vector3(.1*i, i*.25, -.7)) * Basis.from_scale(Vector3(-.2 if i % 2 else .2, 4., 9.))
			frames.append(Transform3D(xf, Vector3(i,0,-i)))
		var start := Time.get_ticks_usec()
		for frame in frames:
			reference.append_from(shape, 0, frame)
		var middle := Time.get_ticks_usec()
		for frame in frames:
			builder._append("test", "primitive", shape, frame)
		var end := Time.get_ticks_usec()
		compare(builder._tool("test").commit_to_arrays(), reference.commit_to_arrays(), shape.get_class())
		print("[Geo] ", shape.get_class(), " ms before ", (middle-start)/1000., " cached ", (end-middle)/1000.)

	# Custom meshes can be resized between placements. They must stay live.
	var boxes := Builder.new({"test": null})
	var evolving := BoxMesh.new()
	var check := SurfaceTool.new()
	check.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 2:
		evolving.size = Vector3(1+j, 2, 3)
		boxes.append_mesh("test", evolving)
		check.append_from(evolving, 0, Transform3D.IDENTITY)
	compare(boxes._tool("test").commit_to_arrays(), check.commit_to_arrays(), "custom")
	print("[Geo] failures ", failures)
	quit(0 if failures == 0 else 1)
