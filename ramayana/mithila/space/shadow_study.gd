extends RefCounted

# The light sees only inexpensive silhouette copies sharing the performers' live skeletons.
# Their mask never includes the scenery, whose shadows were baked with the set.
const INK:=preload("res://mithila/space/silhouette.gdshader")
const LIGHT:=Vector3(-.364,.743,.561)
var target:=SubViewport.new()
var lens:=Camera3D.new()
var black:=Environment.new()
var silhouette:=ShaderMaterial.new()
var receivers: Array[ShaderMaterial]=[]
var sources: Array[MeshInstance3D]=[]
var shapes: Array[Mesh]=[]
var casters: Array[MeshInstance3D]=[]
var tier:=0
var accumulated:=0.
var active:=false
var width:=10.

func attach(parent: Control,scene: SubViewport,level: int) -> void:
	target.world_3d=scene.find_world_3d()
	target.handle_input_locally=false
	target.gui_disable_input=true
	target.positional_shadow_atlas_size=0
	target.audio_listener_enable_3d=false
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	parent.add_child(target)
	target.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=width
	lens.near=.2
	lens.far=25.
	lens.cull_mask=2
	lens.current=true
	black.background_mode=Environment.BG_COLOR
	black.background_color=Color.BLACK
	lens.environment=black
	silhouette.shader=INK
	apply_quality(level)

func apply_quality(level: int) -> void:
	tier=level
	target.size=Vector2i.ONE*(512 if tier==2 else 320) if tier>0 else Vector2i(2,2)
	if tier>0:
		for i in range(casters.size(),sources.size()): make_copy(sources[i],shapes[i])
	for copy in casters: copy.visible=tier>0
	for receiver in receivers: receiver.set_shader_parameter("use_silhouette",tier>0)
	accumulated=1.
	if tier==0: target.render_target_update_mode=SubViewport.UPDATE_DISABLED

func receive(surface: ShaderMaterial) -> void:
	receivers.append(surface)
	surface.set_shader_parameter("silhouette_map",target.get_texture())
	surface.set_shader_parameter("use_silhouette",tier>0)
	surface.set_shader_parameter("shadow_width",width)

func cast_mesh(source: MeshInstance3D,shape: Mesh=null) -> void:
	if not source.mesh or source.layers!=1: return
	sources.append(source)
	shapes.append(shape)
	if tier>0: make_copy(source,shape)

func make_copy(source: MeshInstance3D,shape: Mesh) -> void:
	var copy:=MeshInstance3D.new()
	copy.mesh=shape if shape else source.mesh
	copy.skin=source.skin
	copy.layers=2
	copy.lod_bias=.70
	copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.material_override=silhouette
	var rig:=source.get_node_or_null(source.skeleton) as Skeleton3D if not source.skeleton.is_empty() else null
	source.add_child(copy)
	if rig: copy.skeleton=copy.get_path_to(rig)
	copy.visible=tier>0
	casters.append(copy)

func cast_actor(actor,shape: Mesh) -> void:
	for mesh: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if mesh.skin and mesh.get_node_or_null(mesh.skeleton)==actor.rig:
			cast_mesh(mesh,shape)
			return

func cast_tree(node: Node3D) -> void:
	if node is MeshInstance3D: cast_mesh(node)
	for mesh: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		cast_mesh(mesh)

func expose(focus: Vector3,dt: float) -> void:
	if tier==0: return
	accumulated+=dt
	var period:=1./(30. if tier==2 else 20.)
	if active and accumulated<period-.001: return
	accumulated=fmod(accumulated,period)
	var center:=focus+Vector3.UP*.74
	lens.position=center+LIGHT*12.
	lens.look_at(center,Vector3.UP)
	var projection:=lens.global_transform.affine_inverse()
	for receiver in receivers: receiver.set_shader_parameter("light_view",projection)
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
	active=true
