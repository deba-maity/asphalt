extends RefCounted
const INK:=preload("res://mithila/space/promise/mark.gdshader")
var journey
var district
var own_lights: Dictionary={}
var circle: MeshInstance3D
var marks: Array[MeshInstance3D]=[]
var banner: Node3D
var banner_beat: float
var ceremonial: Node3D

func install(owner) -> void:
	journey=owner
	district=journey.district
	ceremonial=Node3D.new()
	district.root.add_child(ceremonial)

func prop(key: String,at: Vector3,parent: Node3D,scale:=1.) -> MeshInstance3D:
	var piece: MeshInstance3D=district.pieces[key].duplicate()
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position=at
	piece.scale*=scale
	parent.add_child(piece)
	return piece

func stamp(parent: Node3D,at: Vector3,radius: float,dye: Color,reflected:=false) -> MeshInstance3D:
	var p:=MeshInstance3D.new()
	var tile:=PlaneMesh.new()
	tile.size=Vector2(2.*radius,2.*radius)
	p.mesh=tile
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=INK
	mat.set_shader_parameter("gold",dye)
	mat.set_shader_parameter("mirror",reflected)
	p.material_override=mat
	p.position=at
	parent.add_child(p)
	return p

func restore(values: Dictionary) -> void:
	# These are actual lamps built into the market. The saved chain survives
	# leaving the chapter and does not duplicate any of the market geometry.
	district.wicks=values.get("lights",{}).values()

func setup(rounds) -> void:
	banner=null
	marks.clear()
	circle=stamp(rounds.group,Vector3.UP*.035,1.29,Color("ffdf8c"))
	match rounds.action_type:
		"wheel":
			prop("Stand",Vector3.ZERO,rounds.group,.69)
			rounds.wheel=prop("Wheel",Vector3.UP*1.08,rounds.group,.69)
		"mirror":
			var pond: Array=rounds.plan[rounds.stop][3]
			var symbol: int=pond[2]
			var towards: Vector3=journey.place(rounds.look-rounds.origin).normalized()
			var far: Vector3=journey.place(rounds.look-rounds.origin)
			var position:=far+towards*5.2+towards.cross(Vector3.UP)*2.52
			banner=prop(rounds.NAMES[symbol],position,rounds.group,1.19)
			banner.rotation.y=atan2(-towards.x,-towards.z)
			# Keep the flag's reflected colour in the same pool even when viewed from an angle.
			var reflection:=stamp(rounds.group,position-towards*3.34+Vector3.UP*.163,1.34,rounds.DYES[symbol],true)
			reflection.rotation.y=banner.rotation.y
			reflection.scale.z=1.71
			reflection.scale.x=.69
			rounds.look+=Vector2(towards.z,-towards.x)*1.46
		"petals":
			prop("Urn",Vector3.ZERO,rounds.group,.89)
		"song","dance","voice":
			for j in range(4):
				var p: Vector2=rounds.OFFSETS[j]
				var disc:=stamp(rounds.group,journey.place(p)+Vector3.UP*.041,.89,rounds.DYES[j])
				marks.append(disc)

func notes(rounds) -> void:
	circle.visible=false
	for m in marks:m.visible=true

func tick(rounds,dt: float) -> void:
	if circle and circle.visible:
		circle.material_override.set_shader_parameter("power",.34+.25*cos(rounds.clocks*3.9))
	for j in marks.size():
		var p: float=.24
		if rounds.mode=="dance":
			if j==rounds.cue:p=1.
			elif journey.arrows and j==rounds.score[rounds.steps]:p=.93
			else:p=.03
		marks[j].material_override.set_shader_parameter("power",p)
		marks[j].scale=marks[j].scale.lerp(Vector3.ONE*(.94+.081*p),minf(dt*10.,1.))
