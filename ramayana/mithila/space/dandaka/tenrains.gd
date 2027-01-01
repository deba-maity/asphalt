extends RefCounted
# A low cane roof at Sutikshna's door. The storm carries on beyond the
# eaves, with the sound of rain and the family seated out of its reach.
const ROOF:=Vector3(-18.,.0,-63.636)
const LAMP:=Vector3(-1.682,.043,.723)
const SEATS:=["sita","rama","lakshmana"]
var w
var set_piece:Node3D
var droplets:MultiMeshInstance3D
var glow:MeshInstance3D
var saved:=[]
var visible_rain:=true
var screen:ShaderMaterial

func porch() -> void:
	# The roof and bench occupy the same footprint as the seated family.
	# The storm screen disappears with the bench when they stand up.
	w.district.scenery.prop(set_piece,"WeatherEaves",Vector3.ZERO)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	shade.set_shader_parameter("floor_height",.008)
	var cast:MeshInstance3D=w.district.scenery.prop(set_piece,"WeatherShade",Vector3.ZERO)
	cast.material_override=shade
	cast.lod_bias=128.

func lamp() -> void:
	w.district.scenery.prop(set_piece,"RainLamp",LAMP)
	var wick:=ShaderMaterial.new()
	wick.shader=preload("res://mithila/space/scenery/lamplight.gdshader")
	w.district.scenery.prop(set_piece,"RainWick",LAMP+Vector3.UP*.403).material_override=wick
	var flame:=LAMP+Vector3.UP*.596
	glow=MeshInstance3D.new()
	set_piece.add_child(glow)
	glow.position=flame+Vector3.UP*.064
	var face:=QuadMesh.new()
	face.size=Vector2(1.367,1.541)
	glow.mesh=face
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light:=ShaderMaterial.new()
	light.shader=preload("res://mithila/space/kosala/wick.gdshader")
	light.set_shader_parameter("strength",2.731)
	glow.material_override=light

func rain() -> void:
	droplets=MultiMeshInstance3D.new()
	set_piece.add_child(droplets)
	droplets.custom_aabb=AABB(Vector3(-4.,-.13,-4.),Vector3(8.,3.27,9.))
	droplets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=139
	for j in mm.instance_count:
		mm.set_instance_transform(j,Transform3D.IDENTITY)
		mm.set_instance_custom_data(j,Color(fposmod(j*.397586,1.),fposmod(j*.22738,1.),fposmod(j*.16756,1.),fposmod(j*.619314,1.)))
	screen=ShaderMaterial.new()
	screen.shader=preload("res://mithila/space/dandaka/drip.gdshader")
	droplets.multimesh=mm
	droplets.material_override=screen

func start(walk,_key:String,_center:Vector3) -> void:
	w=walk
	set_piece=w.props.bundle(w.props.root,ROOF)
	porch()
	lamp()
	rain()
	visible_rain=w.props.shower.shower.visible
	w.props.shower.shower.hide()
	for carried in w.props.armoury.carried:
		saved.append(carried.visible)
		carried.hide()
	w.director.audio.effect("promise-fire",-24.,1.283)
	pose(.0)

func pose(f:float) -> void:
	screen.set_shader_parameter("age",float(w.acting_clock))
	var teacher=w.view.actors.bharadvaja
	teacher.position=ROOF+Vector3(1.569,.0,.776)
	teacher.rotation.y=-1.888
	for j in 3:
		var actor=w.view.actors[SEATS[j]]
		actor.position=ROOF+Vector3((j-1)*.763,.0,-.026)
		actor.rotation.y=.376 if j==0 else -.481+.679*smoothstep(.246,.817,f) if j==1 and w.line==1 else -.334 if j==1 else -.611
		if w.line==2:actor.rotation.y=.919 if j!=2 else 1.127
		w.props.family.body(actor).lower(1.,.061+.024*j,false,true,.026)
		w.view.sync_shadow(SEATS[j])
	w.view.sync_shadow("bharadvaja")

func lens(i:int,f:float) -> Array:
	if i==0:
		var aim:=ROOF+Vector3(-.449,1.051,.0)
		var eye:=aim+Vector3(.614-f*.614,.371-f*.267,3.861-1.449*f)
		return [eye,aim,34.,false]
	if i==1:
		var aim:=ROOF+Vector3(-.174,1.142,.0)
		return [aim+Vector3(-1.074+.728*f,.016,1.673),aim,32.,false]
	var aim:=ROOF+Vector3(.979,1.302,.441)
	return [aim+Vector3(-1.881+.647*f,.146,2.37),aim,37.,false]

func leave() -> void:
	w.props.shower.shower.visible=visible_rain
	for j in saved.size():w.props.armoury.carried[j].visible=saved[j]
	w.props.hands.restore()
	w.props.family.restore()
	set_piece.hide()
	set_piece.queue_free()
