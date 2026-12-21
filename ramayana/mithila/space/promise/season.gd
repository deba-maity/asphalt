extends RefCounted
const FILES:=preload("res://mithila/space/assets.gd")
const DROP:=preload("res://mithila/space/promise/falling.gdshader")
const SHADE:=preload("res://mithila/space/promise/arbour.gdshader")

# Share geometry and code between the roaming camera and the film sets.
# Only reselect nearby patches when the viewer has physically moved.
class Patches:
	var poses:Array[Transform3D]=[]
	var data:=PackedColorArray()
	var batch:=MultiMesh.new()
	var order:=PackedInt32Array()

	func add(t:Transform3D,c:Color)->void:
		poses.append(t)
		data.append(c)

	func create(root:Node3D,surface:Mesh,mat:ShaderMaterial,margin:float)->void:
		if poses.is_empty():return
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=surface
		batch.use_colors=true
		batch.use_custom_data=true
		batch.instance_count=poses.size()
		batch.visible_instance_count=0
		for i in poses.size():batch.set_instance_color(i,Color.WHITE)
		order.resize(poses.size())
		order.fill(-1)
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.extra_cull_margin=margin
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)

	func update(eye:Vector3,reach:float)->void:
		if poses.is_empty():return
		var count:=0
		for i in poses.size():
			var t:=poses[i]
			if t.origin.distance_squared_to(eye)>reach*reach:continue
			if order[count]!=i:
				order[count]=i
				batch.set_instance_transform(count,t)
				batch.set_instance_custom_data(count,data[i])
			count+=1
		if batch.visible_instance_count!=count:batch.visible_instance_count=count

var avenue:=false
var last_walker:=Vector3.INF
var footfall:=0.
var flowers:=Patches.new()
var butterflies:=Patches.new()
var motes:=Patches.new()
var wing:=ShaderMaterial.new()
var glow:=ShaderMaterial.new()
var shadow:=Patches.new()
var colour:=ShaderMaterial.new()
var previous:=Vector3.INF
var last_level:=-1
var detail:Mesh
var simple:Mesh
var light:=preload("res://mithila/space/promise/understory.gd").new()

static func group(amount:int,resting:int)->Mesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=28773
	var vertices:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var colours:=PackedColorArray()
	var tex:=PackedVector2Array()
	var coord:=PackedVector2Array()
	# Narrow at the stalk and curled along both sides. A raised lip keeps
	# a speck of colour visible after the petal has landed.
	var shape:=[Vector3(-.51,.058,.0),Vector3(-.12,.094,-.263),
		Vector3(-.12,.0,.0),Vector3(-.12,.092,.26),Vector3(.267,.139,-.31),
		Vector3(.262,.033,.0),Vector3(.266,.126,.298),Vector3(.51,.099,.0)]
	var curled:=[Vector3(-.50,.065,.0),
		Vector3(-.33,.097,-.129),Vector3(-.341,.033,.0),Vector3(-.315,.083,.135),
		Vector3(-.02,.126,-.281),Vector3(-.018,.0,.0),Vector3(.023,.096,.294),
		Vector3(.217,.128,-.318),Vector3(.204,.023,.0),Vector3(.24,.131,.307),
		Vector3(.368,.117,-.243),Vector3(.376,.071,.0),Vector3(.379,.152,.229),
		Vector3(.479,.132,-.123),Vector3(.455,.086,.0),Vector3(.501,.11,.101)]
	var small:=[0,1,2, 0,2,3, 1,4,2, 2,4,5, 2,5,6, 2,6,3, 4,7,5, 5,7,6]
	var rounded:=[0,1,2, 0,2,3]
	for r in 3:
		for id:int in [1,4,2, 2,4,5, 2,5,6, 2,6,3]:rounded.append(3*r+id)
	rounded.append_array([10,13,14, 10,14,11, 11,14,15, 11,15,12])
	for i in amount+resting:
		var air:=i<amount
		var code:=Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
		var theta:=rng.randf()*TAU
		var reach:=rng.randf_range(.29,.94)
		if not air:
			reach=pow(reach,1.17)
			if i%3!=0:theta=roundf(theta*1.58)/1.58+rng.randf_range(-.16,.16)
		var centre:=Vector2.from_angle(theta)*reach
		var start:=vertices.size()
		var close:=air and amount>40
		var surface:Array=curled if close else shape
		var facets:Array=rounded if close else small
		for v:Vector3 in surface:
			vertices.append(v)
			colours.append(code)
			tex.append(Vector2(v.x+.5,1. if air else 0.))
			coord.append(centre)
		for k:int in facets:
			indices.append(start+k)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=tex
	arrays[Mesh.ARRAY_TEX_UV2]=coord
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func glints()->Mesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=297045
	var positions:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var seeds:=PackedColorArray()
	var centres:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for k in 36:
		var direction:=Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())
		var seed_value:=Color(rng.randf(),rng.randf(),rng.randf(),1.)
		var first:=positions.size()
		for i in 4:
			var v:=Vector2(float(i%2),float(i/2))
			positions.append(Vector3(v.x-.5,v.y-.5,.0))
			uv.append(v)
			centres.append(direction)
			seeds.append(seed_value)
		for i:int in [0,1,2,1,3,2]:indices.append(first+i)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=centres
	arrays[Mesh.ARRAY_COLOR]=seeds
	arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func pollinate(root:Node3D,batches:Dictionary,grove)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=6417
	if grove.evening<.265:
		for kind:String in ["Bed","Nymphaea","Thicket"]:
			for t:Transform3D in batches.get(kind,[]):
				var chance:=.271 if grove.forest else .467
				if rng.randf()>chance:continue
				var y:=.546 if kind=="Nymphaea" else t.basis.y.length()*.796
				var perch:=t.origin+Vector3(.134,y,.089)
				butterflies.add(Transform3D(t.basis.orthonormalized(),perch),Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
		wing.shader=preload("res://mithila/space/promise/butterfly.gdshader")
		butterflies.create(root,grove.meshes.get_meta("Butterfly"),wing,2.91)
	for k in flowers.poses.size():
		var t:=flowers.poses[k]
		if rng.randf()>.764:continue
		t.basis=Basis.from_scale(Vector3.ONE*clampf(t.basis.x.length(),4.3,6.7))
		motes.add(t,Color(rng.randf(),0.,0.,1.))
	for t:Transform3D in batches.get("Rushes",[]):
		if rng.randf()>.338:continue
		motes.add(Transform3D(Basis.from_scale(Vector3.ONE*4.36),t.origin),Color(rng.randf(),0.,0.,1.))
	glow.shader=preload("res://mithila/space/promise/pollen.gdshader")
	glow.set_shader_parameter("dusk",grove.evening)
	glow.render_priority=1
	motes.create(root,glints(),glow,8.)

func build(root:Node3D,grove,batches:Dictionary,layout:Dictionary,cache:Dictionary,level_y:float=-.008)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=11263
	var brush:=ShaderMaterial.new()
	colour.shader=DROP
	avenue=grove.locale=="court"
	colour.set_shader_parameter("avenue",avenue)
	brush.shader=SHADE
	brush.render_priority=-4
	brush.set_shader_parameter("crown",cache[FILES.ARBOUR])
	colour.set_shader_parameter("ground_y",level_y+.008)
	var river:=PackedVector2Array([Vector2(200.,201.),Vector2(200.,201.),Vector2(200.,201.)])
	var bands:Array=layout.get("water",[])
	for i in mini(3,bands.size()):river[i]=Vector2(bands[i][0],bands[i][1])
	for mat:ShaderMaterial in [brush,colour]:
		mat.set_shader_parameter("evening",grove.evening)
		mat.set_shader_parameter("rivers",river)
		mat.set_shader_parameter("islet",layout.get("islet",false))
	for kind:String in ["Fig","Mango"]:
		for stem:Transform3D in batches.get(kind,[]):
			var xz:=Vector2(stem.origin.x,stem.origin.z)
			var tree_size:=stem.basis.y.length()
			var size:float=clampf((4.776 if kind=="Fig" else 3.59)*tree_size,2.22,8.29)
			var species:int=grove.species(kind,stem.origin)
			flowers.add(Transform3D(Basis.from_scale(Vector3.ONE*size),stem.origin),Color(species*.1,rng.randf(),0.,1.))
			var key:=posmod(roundi(stem.basis.get_euler().y/(PI*.5)),4)
			var span:=14.*tree_size
			var centre:=xz+Vector2(1.934,-3.12)*tree_size
			var strength:=.855 if grove.planted.has(xz.snapped(Vector2.ONE*.01)) else .563
			var transform:=Transform3D(Basis.from_scale(Vector3(span,1.,span)),Vector3(centre.x,level_y+.006,centre.y))
			shadow.add(transform,Color(key*.25,1. if kind=="Fig" else 0.,strength,0.))
	for kind:String in ["Bed","Thicket","Urn","Verge"]:
		for site:Transform3D in batches.get(kind,[]):
			var size:=Vector3(2.57,1.,2.31)
			if kind=="Thicket":size=Vector3(5.,1.,3.56)
			if kind=="Urn":size=Vector3(1.56,1.,1.56)
			if kind=="Verge":size=Vector3(4.12,1.,1.86)
			var t:=site.scaled_local(size)
			t.origin.y=level_y+.004
			shadow.add(t,Color(.0,.0,.371 if kind=="Verge" else .723,1.))
	light.setup(cache[FILES.ARBOUR],river,grove.forest,grove.evening,layout.has("islet"))
	var quad:=PlaneMesh.new()
	quad.size=Vector2.ONE
	shadow.create(root,quad,brush,1.)
	light.shafts.set_shader_parameter("clouds",cache[FILES.HEAVENS])
	if not layout.has("islet"):pollinate(root,batches,grove)
	if flowers.poses.is_empty():return
	simple=group(32,62) if avenue else group(23,39)
	flowers.create(root,simple,colour,12.)

func frame(camera:Camera3D,level:int,walker:Vector3=Vector3(1000.,0.,0.),dt:=.0)->void:
	if not butterflies.poses.is_empty():wing.set_shader_parameter("walker",walker)
	if not flowers.poses.is_empty() and dt>.0:
		var step:=walker.distance_to(last_walker)
		var motion:=smoothstep(.011,3.79,step/dt) if step<1.93 else .0
		footfall=move_toward(footfall,motion,dt*(5.24 if motion>footfall else 1.97))
		last_walker=walker
		colour.set_shader_parameter("passer",walker)
		colour.set_shader_parameter("footfall",footfall)
	var eye:=camera.position
	if last_level!=level:light.quality(camera,level,shadow)
	if last_level==level and eye.distance_squared_to(previous)<2.38:return
	previous=eye
	var reach:=17. if level==0 else (23. if level==1 else 29.)
	if last_level!=level and simple:
		if level>0 and not detail:detail=group(79,189) if avenue else group(49,124)
		flowers.batch.mesh=detail if level>0 else simple
		colour.set_shader_parameter("distance_limit",reach)
	last_level=level
	flowers.update(eye,reach+8.)
	butterflies.update(eye,16. if level==0 else 24.)
	motes.update(eye,.0 if level==0 else 28.)
	shadow.update(eye,39. if level==0 else 56.)
