## Project the sun disk through the same alpha-tested sprays used by Godot.
## Run on an isolated viewport at 2048x2048. The masks contain no colour data.
extends SceneTree

const SETS=preload("film_sets.gd")
const LEAVES="res://mithila/space/promise/bough.gdshader"
const SIZE=2048
const AXIS=Vector3(-.364,.743,.561)
const PROJECT="""
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	elevation=world.y;
	world.xz+=cast_slope*world.y+pixel_offset;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}
"""
const FIELD="""
uniform vec2 cast_slope;
uniform vec2 pixel_offset;
varying float elevation;
"""


func _initialize() -> void:
	run.call_deferred()


func projection(leaf:bool) -> Shader:
	var source:="shader_type spatial;\nrender_mode unshaded,cull_disabled,shadows_disabled;\n"+FIELD+"void vertex(){"
	if leaf:
		# Preserve species, UV packing, vertex colour, wind and petal selection.
		var code:=FileAccess.get_file_as_string(LEAVES)
		var cut:=code.find("\n}",code.find("void vertex()"))
		assert(cut>0)
		source=code.left(cut).replace("void vertex()",FIELD+"void vertex()").replace("TIME","0.78")
	source+=PROJECT+"void fragment(){\nif(elevation<.023)discard;\n"
	if leaf:source+="if(tag<=20. && texture(branches,UV).a<.385)discard;\n"
	var shader:=Shader.new()
	shader.code=source+"ALBEDO=vec3(0.);\n}"
	return shader


func materials(hall:Node3D) -> Array:
	var solid:=ShaderMaterial.new()
	solid.shader=projection(false)
	var leaves:=projection(true)
	var masks:=[solid]
	var rows:=SETS.surfaces(hall)
	for child in hall.get_children():
		if child is VisualInstance3D:child.hide()
	for row in rows:
		var node:GeometryInstance3D=row[0]
		var mesh:Mesh=row[1]
		var index:int=row[2]
		var mat:=solid
		if row[4]:
			mat=ShaderMaterial.new()
			mat.shader=leaves
			var source:=node.material_override as ShaderMaterial
			if source==null:
				source=(node.get_active_material(index) if node is MeshInstance3D else mesh.surface_get_material(index)) as ShaderMaterial
			for uniform_name in ["branches","potted","palace","woods"]:
				mat.set_shader_parameter(uniform_name,source.get_shader_parameter(uniform_name))
			masks.append(mat)
		node.show()
		node.material_override=null
		node.extra_cull_margin=54.
		if node is MeshInstance3D:node.set_surface_override_material(index,mat)
		else:mesh.surface_set_material(index,mat)
	return masks


func run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3 or not args[1] in ["janaka","road","wedding"] or args[2].to_int()<1:
		push_error("Expected an output folder, film name and sample count")
		quit(1)
		return
	var folder:=args[0].path_join(args[1])
	var count:=args[2].to_int()
	var hall:=SETS.create(root,args[1])
	var masks:=materials(hall)
	var cam:=Camera3D.new()
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color.WHITE
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=48.
	cam.far=132.
	root.add_child(cam)
	cam.position=Vector3(0.,64.,0.)
	cam.look_at(Vector3.ZERO,Vector3.FORWARD)
	cam.make_current()
	root.size=Vector2i(SIZE,SIZE)
	var sun:=AXIS.normalized()
	var tangent:=Vector3(sun.z,0.,-sun.x).normalized()
	var across:=sun.cross(tangent)
	DirAccess.make_dir_recursive_absolute(folder)
	for j in 5:await process_frame
	for i in count:
		var t:=sqrt((i+.5)/count)
		var a:=TAU*.61803398875*i
		var light:=sun+.013*t*(cos(a)*tangent+sin(a)*across)
		var slope:=-Vector2(light.x,light.z)/light.y
		var shift:=(Vector2(fposmod(.5+.754877666*i,1.),fposmod(.5+.569840291*i,1.))-Vector2(.5,.5))*(48./SIZE)
		for mat in masks:
			mat.set_shader_parameter("cast_slope",slope)
			mat.set_shader_parameter("pixel_offset",shift)
		await RenderingServer.frame_post_draw
		var field:=root.get_texture().get_image()
		assert(field.get_size()==Vector2i(SIZE,SIZE))
		field.convert(Image.FORMAT_L8)
		var sink:=FileAccess.open(folder.path_join("%04d.z"%i),FileAccess.WRITE)
		sink.store_buffer(field.get_data().compress(FileAccess.COMPRESSION_DEFLATE))
		sink.close()
		if i%32==0:print(args[1]," sun ",i+1," / ",count)
	var stamp:=FileAccess.open(folder.path_join("samples"),FileAccess.WRITE)
	stamp.store_string(str(count))
	stamp.close()
	hall.free()
	quit()
