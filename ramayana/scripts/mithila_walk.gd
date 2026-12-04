extends Node3D

const BLOCK:=preload("res://scripts/road_blocking.gd")
const HAND:=preload("res://scripts/chapter_hand.gd")
const GROUND:=preload("res://scripts/ground_shadow.gd")
var projection:=preload("res://scripts/chapter_plate.gd").new()
var cast_shadow: Dictionary={}
var cane: Node3D
var wrist: int
var cast: Dictionary
var backdrop: TextureRect
var frame_camera: Camera3D

func stage_cast(performers: Dictionary,light: DirectionalLight3D,plate: Texture2D,staff: PackedScene,screen: TextureRect,camera: Camera3D,line: int,speaker: String,quality: int=0) -> void:
	cast=performers
	backdrop=screen
	frame_camera=camera
	if not cane:
		# The river panorama includes the field beyond both sides of the travelling shot.
		projection.set_shader_parameter("photograph_framing",Vector4(.478493,.502929,.198455,.595505))
		cane=staff.instantiate()
		add_child(cane)
		for piece: MeshInstance3D in cane.find_children("*","MeshInstance3D",true,false):
			var pigment:=piece.mesh.surface_get_material(0) as StandardMaterial3D
			if pigment: pigment.vertex_color_use_as_albedo=true
		var lighting:=preload("res://scripts/chapter_light.gd").new()
		lighting.inspect(self,light,"forest-film")
		lighting.select(true)
		lighting.detail(quality)
		wrist=cast.vishvamitra.rig.find_bone("hand_l")
		for id: String in BLOCK.PLACES:
			var patch:=MeshInstance3D.new()
			add_child(patch)
			var shadow:=GROUND.new()
			shadow.bind(patch,cast[id].rig,light)
			cast_shadow[id]=shadow
	projection.mount(backdrop,plate)
	frame_camera.far=24.
	for id: String in BLOCK.PLACES:
		var performer=cast[id]
		performer.carry(null)
		performer.transform=BLOCK.place(id,line,0.)
		performer.play("chapter/"+(str(BLOCK.LEADS[line]) if id==speaker else "Pace"+id.capitalize()),id==speaker,0.)
		performer.show()

func compose(t: float,line: int,speaker: String) -> void:
	var centre:=BLOCK.centre(line,t)
	var at:=cast[speaker].position as Vector3
	var progress:=smoothstep(0.,float(BLOCK.BEATS[line]),t)
	var eye: Vector3
	var target: Vector3
	match line:
		0:
			eye=Vector3(centre.x*.65-.40,1.26+.17*progress,centre.z*.36+2.10)
			target=centre+Vector3(.0,1.05+.09*progress,.0)
			frame_camera.fov=36.5-3.2*progress
		1:
			eye=at+Vector3(.91,1.51,2.79+.22*progress)
			target=at+Vector3(-.02,1.38+.045*progress,.0)
			frame_camera.fov=37.8
		2:
			eye=at+Vector3(.83,1.54,2.59)
			target=at+Vector3(.08,1.38,0.)
			frame_camera.fov=35.2
		_:
			eye=at+Vector3(.72,1.55,2.98+.19*progress)
			target=at+Vector3(-.08,1.35,0.)
			frame_camera.fov=35.5+2.7*progress
	frame_camera.position=eye
	frame_camera.look_at(target)
	projection.photograph(frame_camera,backdrop.size.aspect())

func advance(dt: float,t: float,scene_t: float,line_t: float,voice: Dictionary,line: int,speaker: String) -> void:
	for id: String in BLOCK.PLACES:
		cast[id].transform=BLOCK.place(id,line,t)
	compose(t,line,speaker)
	for id: String in BLOCK.PLACES:
		var performer=cast[id]
		var shadow=cast_shadow[id]
		var subject:=id==speaker
		var face: Vector3=performer.position+Vector3.UP*1.55
		var seen:=frame_camera.is_position_in_frustum(face) or frame_camera.is_position_in_frustum(face-Vector3.UP*.69)
		performer.visible=seen
		shadow.plane.visible=seen
		if not seen: continue
		var listener: String="rama" if speaker=="vishvamitra" else "vishvamitra"
		var focus: Vector3=cast[listener if subject else speaker].face_acting.eyes_world()
		if subject and line==1:
			var look:=smoothstep(1.07,1.99,t)*(1.-smoothstep(3.92,5.09,t))
			focus=focus.lerp(Vector3(5.6,1.85,-3.85),look)
		var performance_time:=t if subject else fposmod(t,BLOCK.CYCLE)
		performer.step(dt,scene_t,line_t,voice if subject else {},"warm",1.,performance_time,focus)
		shadow.sample(performer.position)
	cane.visible=cast.vishvamitra.visible
	if cane.visible:
		var rig: Skeleton3D=cast.vishvamitra.rig
		var hand:=rig.global_transform*rig.get_bone_global_pose(wrist)
		var axes:=hand.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
		var middle:=hand*HAND.marker(.0205)
		cane.global_transform=Transform3D(axes,middle-axes.y*BLOCK.STAFF_GRIP)
