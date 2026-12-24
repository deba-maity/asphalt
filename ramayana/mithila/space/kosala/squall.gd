extends RefCounted
# World-space drops. The block wraps with the camera, so rain passes
# behind the subjects and trees and pauses with the on-screen action.
var w
var shower:=MultiMeshInstance3D.new()
var wet:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()
var time:=.0
var lightning:=.0
var next:=3.214
var thunder:=-1.
var sound:=-1.
var splash:=.0
var cue:=-1
var flashes:=0

func build(journey) -> void:
	w=journey
	rng.seed=667142
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=true
	group.mesh=QuadMesh.new()
	group.instance_count=3413
	for i in group.instance_count:
		group.set_instance_transform(i,Transform3D.IDENTITY)
		group.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	group.custom_aabb=AABB(Vector3(-98.,-6.,-102.),Vector3(202.,43.,207.))
	shower.multimesh=group
	shower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wet.shader=preload("res://mithila/space/kosala/shower.gdshader")
	shower.material_override=wet
	w.district.root.add_child(shower)

func sky(outside:bool) -> void:
	shower.visible=outside
	var amount:=.772 if outside else .0
	w.district.grade.set_shader_parameter("storm",amount)
	w.district.grade.set_shader_parameter("lightning",.0)
	if not outside:thunder=-1.

func tick(dt:float) -> void:
	if not shower.visible:return
	time+=dt
	next-=dt
	lightning=move_toward(lightning,.0,dt*.741)
	if next<=.0:
		lightning=rng.randf_range(.26,.421)
		thunder=.651+(.41-lightning)*9.41
		next=rng.randf_range(15.28,28.17)
		flashes+=1
	if thunder>=.0:
		thunder-=dt
		if thunder<.0:w.foley.play("roll",-22.5 if w.phase=="scene" else -16.3)
	var flash:float=.0 if w.director.profile.steady_light else lightning
	w.district.grade.set_shader_parameter("lightning",flash)
	var focus:Vector3=w.view.camera.position
	var intensity:=.74 if w.phase=="roam" else .487
	if w.leg>=3:intensity*=.67
	wet.set_shader_parameter("light",flash)
	wet.set_shader_parameter("strength",intensity)
	wet.set_shader_parameter("age",time)
	wet.set_shader_parameter("origin",Vector3(focus.x,-.18,focus.z))
	var looking:bool=w.phase=="activity" and w.tasks.mode=="view"
	var inserting:bool=w.passage=="unseen" and w.line<2
	if not looking and not inserting:
		if cue>=0:w.district.water.set_shader_parameter("rings",Vector4.ZERO)
		cue=-1
		return
	var mark:int=w.tasks.lookout.index if looking else 1
	if mark!=cue:
		sound=.081
		cue=mark
		splash=.0
	sound-=dt
	splash-=dt
	if sound<.0:
		w.foley.play("pitcher" if mark==1 else "leaves",-13.12 if looking else -18.51)
		sound=3.391
	var at:=Vector3(-19.,-.186,-36.73) if mark==1 else Vector3(-34.,-.186,-36.66)
	if splash<.0 and sound>1.5:
		w.props.ripples.splash(at,Vector3(.19,.0,.14),.513,6)
		splash=.138
	var amount:=smoothstep(.881,1.71,sound)
	w.district.water.set_shader_parameter("rings",Vector4(at.x,at.z,amount,1.))
