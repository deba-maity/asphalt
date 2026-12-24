extends RefCounted
# The loose arrow fans into three files of shafts. The front rank uses
# actual arrows. The remainder have a single instanced flight silhouette.
const RAIN=preload("res://mithila/space/dandaka/flight.gdshader")
const STORM:=5000
const SPAN:=2.34
var count:=0
var starts:=Vector3.ZERO
var sources:Array[Vector3]=[]
var planes:MultiMeshInstance3D
var shader:ShaderMaterial
var sound:=0
var ground:MultiMeshInstance3D
var plume:ShaderMaterial
var at:=.0

func silhouette() -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Shaft, barbed head, two swept feathers. No texture lookups.
	var verts:=[Vector2(.05,.0091),Vector2(.05,-.0091),Vector2(.78,.0091),Vector2(.78,-.0091),
		Vector2(.739,-.036),Vector2(.891,.0),Vector2(.739,.036),
		Vector2(.0,.042),Vector2(.197,.0),Vector2(.0,-.042)]
	for idx in [0,1,2,1,3,2,4,5,6,0,7,8,1,8,9]:
		surface.set_uv(Vector2(1. if idx>=4 else .0,.0))
		surface.add_vertex(Vector3(verts[idx].x,verts[idx].y,.0))
	return surface.commit()

func build(a) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=37795
	count=STORM if a.mode=="storm" else 1134
	planes=MultiMeshInstance3D.new()
	a.stage.add_child(planes)
	planes.name="ArrowsBeyondFirstRank"
	planes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shader=ShaderMaterial.new()
	shader.shader=RAIN
	shader.set_shader_parameter("mark_color",Vector3(.61,.92,1.) if a.mode=="gandharva" else Vector3(1.,.55,.142))
	shader.set_shader_parameter("wind",-1.1 if a.mode=="gandharva" else 1.)
	planes.material_override=shader
	var mm:=MultiMesh.new()
	mm.mesh=silhouette()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.instance_count=count-a.volley.multimesh.instance_count
	var data:=PackedFloat32Array()
	data.resize(mm.instance_count*16)
	# Upload in one buffer. Per-frame flight needs one time uniform.
	for j in mm.instance_count:
		var i:=j*16
		data[i]=1.
		data[i+5]=1.
		data[i+10]=1.
		data[i+12]=rng.randf()
		data[i+13]=rng.randf()
		data[i+14]=.333*(j%3)
		data[i+15]=rng.randf()
	mm.buffer=data
	planes.multimesh=mm
	planes.custom_aabb=AABB(Vector3(-25.,-.5,-39.),Vector3(50.,19.,46.))
	planes.hide()
	ground=MultiMeshInstance3D.new()
	a.stage.add_child(ground)
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume=ShaderMaterial.new()
	plume.shader=preload("res://mithila/space/dandaka/dust.gdshader")
	plume.set_shader_parameter("depth",.0)
	ground.material_override=plume
	var dust:=MultiMesh.new()
	dust.mesh=QuadMesh.new()
	dust.transform_format=MultiMesh.TRANSFORM_3D
	dust.use_custom_data=true
	dust.instance_count=27
	for j in dust.instance_count:
		dust.set_instance_custom_data(j,Color(rng.randf_range(3.8,7.15),rng.randf_range(.37,.58),rng.randf_range(.41,.931),rng.randf()))
		sources.append(Vector3((j%9-4)*3.14,.0,-11.5-floori(j/9.)*5.6+rng.randf_range(-1.91,1.26)))
	ground.multimesh=dust
	ground.custom_aabb=planes.custom_aabb
	ground.hide()

func release(a,origin:Vector3) -> void:
	starts=origin-a.base
	shader.set_shader_parameter("seed_point",starts)
	planes.show()
	ground.show()
	a.volley.show()
	a.w.impact("shafts",-6.,.87 if a.mode=="storm" else 1.21)

func blast(a,t:float) -> void:
	shader.set_shader_parameter("age",t)
	var field:MultiMesh=a.volley.multimesh
	for j in field.instance_count:
		var position:Vector3=a.army.stations[j%a.army.total]+a.army.root.position+Vector3.UP
		var rank:=floori((j%a.army.total)/float(a.army.width))
		var r:=clampf((t-.049*rank-.013*(j%7))/(.246+.014*rank),.0,1.)
		var fly:=starts.lerp(position,r)
		var tangent:=position-starts
		var lift:=.84+float(j%5)*.293+.414*rank
		fly.y+=lift*4.*r*(1.-r)
		tangent.y+=4.*lift*(1.-2.*r)
		if r>=1. or r<=.0:fly.y=-4.
		var facing:=Basis.looking_at(tangent,Vector3.UP,true).scaled(Vector3(3.1,3.1,1.391))
		field.set_instance_transform(j,Transform3D(facing,fly))
	if sound<3 and t>.286+.191*sound:
		a.w.impact("drum",-8.-1.7*sound,1.11-.183*sound)
		a.w.director.audio.effect("kosala-timber",-10.-1.3*sound,.82+.17*sound)
		sound+=1
	var kick:=.0
	for j in 3:
		var beat:=t-.283-.191*j
		if beat>.0:kick+=exp(-21.*beat)*sin(84.*beat)
	# Keep the release hand and shoulder against the sky through all three
	# ranks. Anchor to where the player actually fired, including a side step.
	var stable:bool=a.w.director.profile.reduce_motion
	var lift:=.0 if stable else smoothstep(.0,.781,t)
	var eye:Vector3=a.w.hero.position+Vector3(1.061+.057*lift,1.873+.147*lift,2.337+.152*lift)
	if not stable:eye.y+=kick*.049
	var horizon:Vector3=a.base+Vector3(.0,3.231+.417*lift,-13.5)
	a.w.view.frame(eye,horizon,54.,.0,true)
	plume.set_shader_parameter("drift",t*2.3)
	plume.set_shader_parameter("depth",.821*(1.-smoothstep(.67,1.,t)))
	for j in sources.size():
		var fraction:=smoothstep(.261+floori(j/9.)*.162,.59+floori(j/9.)*.162,t)
		var point:=sources[j]
		point.y=-2.31+3.79*fraction
		ground.multimesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,point))
	a.army.fallen=smoothstep(.227,.91,t)
	a.army.advance(.0,.0)
	a.army.root.position.z-=12.9
	at=t
