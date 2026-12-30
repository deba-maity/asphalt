extends "res://mithila/space/company/extra.gd"

# A voiced appearance has its own rig even in encounters whose speakers
# were previously represented by a distant point on the horizon.
const Acting = preload("res://scripts/face_performance.gd")
var actor: Acting
var speaker := ""
var previous := ""

func enter(root: Node3D, role: String) -> bool:
	if not fit(root, role, true): return false
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.get_blend_shape_count() < 15: continue
		actor = Acting.new()
		speaker = role.to_lower()
		actor.bind(rig, mesh, speaker)
		break
	if not actor:
		model.queue_free()
		return false
	# Sky and mountain apparitions aren't standing on the player's floor.
	model.remove_meta(&"foot_rig")
	return true

func speak(at: Vector3, size: float, focus: Vector3, audio, t: float, dt: float) -> Vector3:
	var facing := model.get_parent_node_3d().to_local(focus)-at
	var bearing := Basis(Vector3.UP,atan2(facing.x,facing.z))
	play(Transform3D(bearing.scaled(Vector3.ONE*stature*size),at),t)
	var take := {}
	var clock := .0
	if audio.speech.playing and str(audio.active_take.get("speaker","")).to_lower() == speaker:
		take = audio.active_take
		clock = audio.dialogue_seconds(.0)
	var line := str(take.get("id",take.get("file","")))
	if line != previous:
		actor.cue()
		previous = line
	# The clip supplies the body performance, never the dialogue shapes.
	actor.last.fill(-1.)
	actor.speak(dt,t,clock,take,"warm",not take.is_empty())
	actor.look_at_mark(focus,dt,1.,"warm",t,true)
	return actor.eyes_world()
