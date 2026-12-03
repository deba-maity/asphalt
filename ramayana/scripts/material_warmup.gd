extends RefCounted

# The preparation camera sees finished materials one group at a time on their actual meshes.
# This preserves instancing, skinning, render layers and the lights used in the first shot.
static var completed: Dictionary={}
var groups: Array=[]
var index:=0
var last_group:=""
var key:=""
var omitted:=ShaderMaterial.new()

func collect(stage: Node3D,id: String) -> void:
	key=id
	if completed.has(key): return
	omitted.shader=preload("res://sets/prepare-surface.gdshader")
	var by_material: Dictionary={}
	for piece: GeometryInstance3D in stage.find_children("*","GeometryInstance3D",true,false):
		if not piece.is_visible_in_tree(): continue
		if piece is MeshInstance3D and piece.mesh!=null and piece.material_override==null:
			for surface in piece.mesh.get_surface_count():
				var material: Material=piece.get_active_material(surface)
				var saved: Material=piece.get_surface_override_material(surface)
				add(by_material,material,[piece,surface,saved],false)
				piece.set_surface_override_material(surface,omitted)
		else:
			var material:=piece.material_override
			if material==null and piece is MultiMeshInstance3D and piece.multimesh and piece.multimesh.mesh:
				material=piece.multimesh.mesh.surface_get_material(0)
			add(by_material,material,[piece,-1,null],piece is MultiMeshInstance3D)
			piece.hide()
	groups=by_material.values()

func add(by_material: Dictionary,material: Material,entry: Array,instanced: bool) -> void:
	var id: int=(material.get_instance_id() if material else 0)*2+int(instanced)
	if not by_material.has(id): by_material[id]=[]
	by_material[id].append(entry)

func next() -> bool:
	if index>=groups.size():
		completed[key]=true
		groups.clear()
		return true
	var first: Array=groups[index][0]
	last_group=str(first[0].name)+"/"+str(first[1])
	for entry: Array in groups[index]:
		var piece: GeometryInstance3D=entry[0]
		if entry[1]==-1: piece.show()
		else: (piece as MeshInstance3D).set_surface_override_material(entry[1],entry[2])
	index+=1
	return false

func fraction() -> float:
	return 1. if groups.is_empty() else float(index)/groups.size()
