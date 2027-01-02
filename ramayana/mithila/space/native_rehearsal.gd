extends RefCounted

# On Windows GL the first draw of a material can synchronously compile
# its program. Split that work across covered frames so the loading card
# keeps updating. Only touch the private viewport's draw masks. Gameplay,
# actor visibility, simulation time and the light layers stay unchanged.
static var tried:Dictionary={}
var active:=false
var groups:Dictionary={}
var keys:Array=[]
var current:=""
var covered:Array[GeometryInstance3D]=[]
var start_progress:=.0
var end_progress:=1.

func begin(view,from:=.0,to:=1.) -> bool:
	if DisplayServer.get_name()!="Windows" or RenderingServer.get_current_rendering_method()!="gl_compatibility":
		return false
	# Let this frame's costume and prop callbacks run before collecting.
	view.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	start_progress=from
	end_progress=to
	active=true
	return true

func program(item:GeometryInstance3D) -> String:
	var multi:=item is MultiMeshInstance3D
	var material:=item.material_override
	if not material:
		if multi:
			var batch:MultiMesh=item.multimesh
			if not batch or not batch.mesh or not batch.mesh.get_surface_count():return ""
			material=batch.mesh.surface_get_material(0)
		elif item is MeshInstance3D and item.mesh and item.mesh.get_surface_count():
			material=item.get_active_material(0)
	var key:="surface"
	if material is ShaderMaterial and material.shader:key=material.shader.resource_path
	return ("batch/" if multi else "mesh/")+key

func collect(view) -> void:
	for item:GeometryInstance3D in view.world.find_children("*","GeometryInstance3D",true,false):
		if not item.is_visible_in_tree() or not (item.layers&view.camera.cull_mask):continue
		covered.append(item)
		var key:=program(item)
		if key.is_empty() or tried.has(key):continue
		if not groups.has(key):groups[key]=[]
		groups[key].append(item)
	keys=groups.keys()
	if keys.size()<2:
		keys.clear()
		covered.clear()
		return
	for item in covered:
		RenderingServer.instance_set_layer_mask(item.get_instance(),item.layers&(~view.camera.cull_mask))

func reveal(items:Array) -> void:
	for item in items:
		if is_instance_valid(item):
			RenderingServer.instance_set_layer_mask(item.get_instance(),item.layers)

func progress() -> float:
	var share:=float(groups.size()-keys.size())/maxi(1,groups.size())
	return lerpf(start_progress,end_progress,share)

# Return true on the last submission. The caller still waits for that
# complete camera view to draw before accepting input or starting speech.
func advance(view) -> bool:
	if current.is_empty():
		collect(view)
	else:
		if view.viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME)>0:
			tried[current]=true
		for item in groups[current]:
			if is_instance_valid(item):
				RenderingServer.instance_set_layer_mask(item.get_instance(),item.layers&(~view.camera.cull_mask))
	view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	if not keys.is_empty():
		current=keys.pop_front()
		reveal(groups[current])
		return false
	reveal(covered)
	current=""
	covered.clear()
	groups.clear()
	active=false
	return true
