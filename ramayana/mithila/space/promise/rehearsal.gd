extends RefCounted
# Ask the WebGL driver for the courtyard's remaining render programs before
# handing the player control. Reuse each actual material with its native mesh
# type, including the instanced crowd. This pass only sees the hidden layer.
const LAYER:=1<<12
var root: Node3D

func sample(group: MultiMesh,ink: Material) -> void:
	if not group.mesh:return
	var copy:=MultiMesh.new()
	copy.transform_format=MultiMesh.TRANSFORM_3D
	copy.use_colors=group.use_colors
	copy.use_custom_data=group.use_custom_data
	copy.mesh=group.mesh
	copy.instance_count=1
	copy.set_instance_transform(0,Transform3D.IDENTITY)
	if copy.use_colors:copy.set_instance_color(0,Color.WHITE)
	if copy.use_custom_data:copy.set_instance_custom_data(0,Color.WHITE)
	var guest:=MultiMeshInstance3D.new()
	guest.multimesh=copy
	guest.material_override=ink
	root.add_child(guest)

# The musicians and the king can enter long after the first frame. Compile
# their unique materials while the player still sees the area loading screen.
# Use a single tile per shader with the actual textures but no live skeleton.
func wardrobe(walk) -> void:
	if not OS.has_feature("web"): return
	var inks: Dictionary={}
	var kosala=walk.get("props")
	var cast:=["ketu","janaka","dasharatha","vishvamitra"]
	if kosala:
		cast=walk.view.actors.keys()
		if kosala.shafts:inks["laminate"]=kosala.shafts
		if kosala.palace:
			inks["palace"]=kosala.palace.ceiling
			inks["wick"]=kosala.palace.glow
	for role in cast:
		if not walk.view.actors.has(role): continue
		var actor: Node=walk.view.actors[role]
		for item: MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
			if not item.mesh: continue
			for surface in item.mesh.get_surface_count():
				var ink:=item.get_active_material(surface) as ShaderMaterial
				if not ink or not ink.shader: continue
				var file:=ink.shader.resource_path.get_file()
				# Vishvamitra enters again as soon as the outlet opens. Warm
				# the beard material here so the cut cannot block on WebGL.
				if file in ["diadem.gdshader","mantle.gdshader","mala.gdshader","groom.gdshader"] or (kosala and file in ["loom.gdshader","adornment.gdshader"]):
					inks[file]=ink
	if walk.view.actors.has("ketu"):
		inks["music.gdshader"]=walk.district.drum.material_override
	# Loading an evening checkpoint directly can skip the ford. The reverse
	# shot on the two households then reveals the fountain for the first
	# time. Its water and stone need the non-instanced shader variants.
	var spring: MeshInstance3D=walk.district.spring
	if spring and spring.mesh:
		inks["water"]=walk.district.water
		# The single stonework mesh needs a different program from the
		# instanced facade tiles already visible in the street.
		inks["stone"]=walk.district.terraces.paint
	var tile:=QuadMesh.new()
	tile.size=Vector2(.19,.19)
	var index:=0
	for key in inks:
		var swatch:=MeshInstance3D.new()
		swatch.mesh=tile
		swatch.material_override=inks[key]
		root.add_child(swatch)
		swatch.position=Vector3((index%6-2.5)*.23,1.31-floorf(index/6.)*.23,1.04)
		index+=1

# Ask for the instanced water plants before crossing the first draw distance
# at the ford. The wedding urn and the petal in Rama's hand are standalone
# meshes, so they need different programs from the street decorations.
func props(walk) -> void:
	if not OS.has_feature("web"):return
	var district=walk.district
	# A stationary opening shot does not naturally draw any footprints.
	# Keep the actual event ring empty until a heel lands.
	sample(district.footfalls.batch,district.footfalls.material)
	if walk.area=="ayodhya":
		var path=walk.props.path
		sample(path.inlays,path.ground.material_override)
	if walk.area=="ford" and walk.archery.shaft_ink:
		# A lodged arrow reuses the same mesh, vertex layout and finish.
		var arrow:=preload("res://scripts/arrow.gd").new()
		root.add_child(arrow)
		var shaft:MeshInstance3D=arrow.get_child(0)
		shaft.reparent(root,false)
		arrow.free()
		shaft.position=Vector3(-.31,.87,.72)
		shaft.rotation.y=PI*.5
		shaft.material_override=walk.archery.shaft_ink
		var face:MeshInstance3D=walk.archery.swing_face.duplicate()
		face.position=Vector3(.35,.94,-.66)
		root.add_child(face)
	if walk.area in ["ford","court","ayodhya"]:
		# The first fountain in Ayodhya lies beyond the starting
		# camera's draw distance. Its distant mesh is also instanced.
		var pending: Array=[district.rushes]
		if walk.area=="ayodhya":pending.append(district.water)
		for row in district.terraces.rows:
			for group:MultiMesh in [row.body,row.far]:
				if not group or not group.mesh:continue
				for index in group.mesh.get_surface_count():
					var ink:=group.mesh.surface_get_material(index)
					if ink in pending:
						sample(group,ink)
						pending.erase(ink)
						if pending.is_empty():return

func load_stage(walk) -> void:
	if DisplayServer.get_name()=="headless":return
	var view=walk.view
	var crowd=walk.district.crowd
	var birds=walk.district.birds
	root=Node3D.new()
	view.world.add_child(root)
	wardrobe(walk)
	props(walk)
	if birds.wings.instance_count>0:
		sample(birds.wings,birds.material)
	if crowd.contact.instance_count>0:
		sample(crowd.contact,crowd.ground_ink)
		for i in crowd.groups.size():
			if crowd.groups[i].instance_count>0:
				sample(crowd.groups[i],crowd.inks[i])
				break
	# On HD the two brothers use sun shadows. The first musician brings
	# in the projected foot shadow later, when the camera is already live.
	if view.shadow_planes.has(view.lead):
		var contact:=MeshInstance3D.new()
		contact.mesh=view.shadow_planes[view.lead].mesh
		contact.material_override=view.shadow_planes[view.lead].material_override
		root.add_child(contact)
	var wicks=walk.district.lanterns
	if wicks.wick:
		sample(wicks.wick,wicks.ink)
		sample(wicks.halo,wicks.glow)
	# The hand-held taper and wick are single meshes. The street lamps
	# above are instanced and use different WebGL programs.
	if walk.area=="vigil" and walk.lights and is_instance_valid(walk.lights.taper):
		for part in [walk.lights.taper,walk.lights.light]:
			var sample_part:=MeshInstance3D.new()
			sample_part.mesh=part.mesh
			sample_part.material_override=part.material_override
			sample_part.position=Vector3(.0,.92,.0)
			root.add_child(sample_part)
	if walk.area!="tataka":
		var wick:=MeshInstance3D.new()
		wick.mesh=walk.district.glow_shape
		wick.material_override=walk.district.flicker
		root.add_child(wick)
		wick.position.y=.84
	for mesh: GeometryInstance3D in root.get_children():
		mesh.layers=LAYER
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.camera.cull_mask=LAYER
	view.camera.position=Vector3(0.,1.48,3.)
	view.camera.look_at(Vector3.UP*.85)
	view.viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func end(view) -> void:
	if not root:return
	root.hide()
	root.queue_free()
	root=null
	view.camera.cull_mask=1
