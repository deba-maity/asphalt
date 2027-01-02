extends RefCounted

# One six-metre patch, repeated around the camera. It follows a world
# grid and is already at zero height when the next patch rotates in.
const FIELD:=preload("res://mithila/space/promise/meadow.gdshader")
static var shape:ArrayMesh
var material:=ShaderMaterial.new()
var all:=MultiMesh.new()
var previous:=-1
var active:=false

static func tuft_mesh()->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=62834
	var positions:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var anchors:=PackedVector2Array()
	var dye:=PackedColorArray()
	var indices:=PackedInt32Array()
	for row in 18:
		for column in 18:
			var p:=(Vector2(column,row)+Vector2(rng.randf(),rng.randf()))/3.-Vector2(3.,3.)
			var spin:=rng.randf()*TAU
			var code:=Color(rng.randf(),rng.randf(),rng.randf(),1.)
			for side in 2:
				var first:=positions.size()
				# Offset fans with independent roots and a lean towards the tips.
				# Intersecting upright cards read as crosses from above.
				var angle:=spin+side*(.623+code.g*.682)
				var axis:=Vector2.from_angle(angle)
				var lean:=axis.orthogonal()*(.207+.261*code.b)
				var root_offset:=(axis*.152+lean*.229)*side
				for k in 4:
					var x:=float(k%2)
					var y:=float(k/2)
					var base:=axis*(x-.5)*(1.-.41*y)+lean*y+root_offset
					positions.append(Vector3(base.x,y,base.y))
					anchors.append(p)
					uv.append(Vector2(x,1.-y))
					dye.append(code)
				for i:int in [0,1,2,1,3,2]:indices.append(first+i)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=anchors
	arrays[Mesh.ARRAY_COLOR]=dye
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func begin(root:Node3D,grove,mask:Texture2D,river:PackedVector2Array)->void:
	active=true
	if not shape:shape=tuft_mesh()
	material.shader=FIELD
	material.set_shader_parameter("cover",mask)
	material.set_shader_parameter("branches",grove.atlas)
	material.set_shader_parameter("dusk",grove.evening)
	material.set_shader_parameter("rivers",river)
	all.transform_format=MultiMesh.TRANSFORM_3D
	all.use_colors=true
	all.mesh=shape
	all.instance_count=81
	all.visible_instance_count=0
	var i:=0
	for ring in range(5):
		for y in range(-ring,ring+1):
			for x in range(-ring,ring+1):
				if maxi(absi(x),absi(y))!=ring:continue
				all.set_instance_color(i,Color.WHITE)
				all.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x*6.,.0,y*6.)))
				i+=1
	var grass:=MultiMeshInstance3D.new()
	grass.multimesh=all
	grass.material_override=material
	grass.extra_cull_margin=128.
	grass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(grass)

func frame(walker:Vector3,quality:int)->void:
	if not active:return
	material.set_shader_parameter("walker",walker)
	if previous!=quality:
		previous=quality
		all.visible_instance_count=[9,49,81][quality]
		material.set_shader_parameter("reach",[5.88,17.83,23.85][quality])
