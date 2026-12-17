extends SceneTree

# Generate one instanced scene. A phone should never tessellate the straw
# rings or calculate normals during the handoff from the opening scene.
const WOOD:=preload("res://mithila/space/promise/woodwork.gd")

func _initialize():
	var base:=Node3D.new()
	base.name="Ford"
	var d:={"root":base,"lever":Node3D.new(),"sluice":Node3D.new()}
	WOOD.crossing(d)
	d.lever.name="Release"
	d.sluice.name="Outlet"
	for i in WOOD.MARKS.size():
		var face:=WOOD.target(base,WOOD.MARKS[i])
		face.name="Face"
		face.get_parent().name="Stand"+str(i)
	for i in base.get_child_count():
		var part:=base.get_child(i)
		if part.name.begins_with("@"):part.name="Frame"+str(i)
		part.owner=base
		for child in part.get_children():
			if child.name.begins_with("@"):child.name="Panel"
			child.owner=base
	var works:=PackedScene.new()
	var error:=works.pack(base)
	base.free()
	if error!=OK:
		quit(error)
		return
	quit(ResourceSaver.save(works,"res://mithila/space/ford-works.res",ResourceSaver.FLAG_COMPRESS))
