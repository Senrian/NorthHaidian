extends RefCounted
## Give the renderer usable bounds for the 11 km relief mesh and dense
## architectural batches. Keep navigation and collision independent of LOD.
const OFF:="--legacy-render"

static func relief(w,base:MeshInstance3D,material:Material)->void:
	# Keep the original 701 intervals and absolute vertex coordinates.
	# This preserves matching UVs, normals and seams at all tile corners.
	var stride:=Vector2(11220.,11020.)/701.
	var start:=Vector2(-6750.,-6570.)
	for j in 10:
		for i in 10:
			var cols:=71 if i==9 else 70
			var rows:=71 if j==9 else 70
			var origin:=start+Vector2(i,j)*70.*stride
			var size:=Vector2(cols,rows)*stride
			var midpoint:=origin+size*.5
			var mesh:=PlaneMesh.new()
			mesh.size=size
			mesh.subdivide_depth=rows-1
			mesh.subdivide_width=cols-1
			mesh.center_offset=Vector3(midpoint.x,0,midpoint.y)
			var part:=base if j==0 and i==0 else MeshInstance3D.new()
			part.mesh=mesh
			part.material_override=material
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.custom_aabb=AABB(Vector3(origin.x-.1,-16.,origin.y-.1),Vector3(size.x+.2,504.,size.y+.2))
			if part!=base:
				part.name="Relief%d_%d"%[i,j]
				base.add_child(part)

static func configure(h)->void:
	if OFF in OS.get_cmdline_user_args() or DisplayServer.get_name()=="headless":return
	var w=h.world
	# A tile's range is measured from the centre of its bounds. Add the
	# horizontal radius so that the closest edge can never be culled early.
	var n:=0
	for root:Node3D in [w.props_root,w.buildings_root]:
		for node in root.find_children("*","MeshInstance3D",true,false):
			if node.visibility_range_end>0. or not node.mesh:continue
			var box:AABB=node.global_transform*node.get_aabb()
			var size:=box.size
			var extent:=Vector2(size.x,size.z).length()*.5
			if extent>1560. or size.y>90. or extent<.038:continue
			var limit:=clampf(size.y*43.+extent*.68,283.,1450.)
			if size.y<3.8:limit=minf(limit,317.)
			if size.y>24.:limit=maxf(limit,1330.)
			if node.name in ["BaiwangPavilions","NorthernArterials","PalaceNorthWaterCourt","YuhuCauseways","ShaheStation","NanshaBanks","DaoxiangBoardwalk"]:limit=711.
			node.visibility_range_end=limit+extent
			node.visibility_range_end_margin=clampf(limit*.071,18.,65.)
			n+=1
	# Each blocker fits entirely within solid masonry. Stay away from
	# entrances, window openings, stairs and the interior of the halls.
	var parks=h.get_node_or_null("Heritage")
	if parks and "--no-blockers" not in OS.get_cmdline_user_args():
		var boxes:=[
			[Vector3(-792.,12.8,.0),Vector3(29.48,25.66,24.25)],
			[Vector3(-792.,1.,28.33),Vector3(25.43,1.94,13.)],
			[Vector3(-792.,15.18,-30.67),Vector3(22.6,20.62,13.26)],
			[Vector3(-792.,.68,127.),Vector3(22.08,.586,11.52)]]
		for a:float in [-1.,1.]:
			boxes.append([Vector3(-604.,2.76,40.+a*9.185),Vector3(.469,4.261,4.183)])
		for j in boxes.size():
			var cover:=BoxOccluder3D.new()
			cover.size=boxes[j][1]
			var occluder:=OccluderInstance3D.new()
			occluder.name="Masonry%d"%j
			occluder.position=boxes[j][0]
			occluder.occluder=cover
			parks.add_child(occluder)
	print("[Lod] bounded ",n," legacy groups")
