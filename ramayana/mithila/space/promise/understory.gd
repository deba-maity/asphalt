extends RefCounted

# Project the light transmitted through the tree crowns to a stationary
# field. One draw on area entry, independent of the number of trees. A
# view ray can then sample shadows and wisps of mist at different heights.
const INK:=preload("res://mithila/space/promise/canopy_map.gdshader")
const AIR:=preload("res://mithila/space/promise/sunflecks.gdshader")
var crown:Texture2D
var film:=false
var shafts:=ShaderMaterial.new()
var pane:MeshInstance3D
var field:SubViewport

func setup(atlas:Texture2D,river:PackedVector2Array,forest:bool,night:float,studio:bool)->void:
	crown=atlas
	film=studio
	shafts.shader=AIR
	shafts.render_priority=-2
	shafts.set_shader_parameter("night",minf(1.,1.59*night))
	shafts.set_shader_parameter("channels",river)
	shafts.set_shader_parameter("film",film)
	shafts.set_shader_parameter("forest",forest and not film)

func quality(camera:Camera3D,level:int,trees)->void:
	if level==0:
		if pane:pane.hide()
		return
	if pane==null:attach(camera,level,trees)
	shafts.set_shader_parameter("taps",12 if level==2 else 7)
	pane.show()

func attach(camera:Camera3D,level:int,trees)->void:
	var width:=64. if film else 192.
	var resolution:=768 if film else (1536 if level==2 else 1024)
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(resolution,resolution)
	viewport.transparent_bg=true
	viewport.disable_3d=true
	viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	viewport.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	camera.add_child(viewport)
	field=viewport
	var layer:=MultiMeshInstance2D.new()
	viewport.add_child(layer)
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_2D
	batch.mesh=plane
	batch.use_custom_data=true
	batch.use_colors=true
	var count:=0
	for code:Color in trees.data:
		if code.a>.5:break
		count+=1
	if count>0:
		batch.instance_count=count
		var scale:=float(resolution)/width
		for i in count:
			var t:Transform3D=trees.poses[i]
			var d:Color=trees.data[i]
			var size:=t.basis.x.length()
			var pos:=Vector2(t.origin.x,t.origin.z)*scale+Vector2.ONE*(resolution*.5)
			var uv:=Transform2D(0.,pos).scaled_local(Vector2.ONE*size*scale)
			batch.set_instance_transform_2d(i,uv)
			batch.set_instance_color(i,Color.WHITE)
			batch.set_instance_custom_data(i,Color(d.r,d.g,minf(1.,size*(.0319 if d.g>.5 else .0269)),1.))
		var ink:=ShaderMaterial.new()
		ink.shader=INK
		ink.set_shader_parameter("crowns",crown)
		layer.material=ink
		layer.multimesh=batch
	shafts.set_shader_parameter("light_field",viewport.get_texture())
	shafts.set_shader_parameter("span",width)
	pane=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	pane.mesh=quad
	pane.position.z=-.213
	pane.material_override=shafts
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.extra_cull_margin=3.
	camera.add_child(pane)
	pane.add_to_group(&"face_contact_receivers")
