extends RefCounted

const Acting = preload("res://scripts/face_performance.gd")
var actor
var speaker: String
var rig: Skeleton3D
var head: int
var rest: Basis
var gaze := Vector2.ZERO
var idle := 0.
var acting: Acting
var eyes: MeshInstance3D
var lids: MeshInstance3D
var muzzle: MeshInstance3D
var tufts: MeshInstance3D
var last_take := ""

func bind(owner, model: Node3D, motion) -> void:
	actor = owner
	rig = motion.target
	head = motion.head
	rest = rig.get_bone_global_rest(head).basis.orthonormalized()
	speaker = actor.identity.to_lower()
	idle = float(speaker.hash() % 997) * .01
	if speaker == "jambavan":
		# Unlike the human and other vanara faces the bear has a rigid
		# skull, separate corneas, lids, whiskers and a hinged muzzle.
		for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if not piece.get_blend_shape_count(): continue
			match String(piece.mesh.get_blend_shape_name(0)):
				"Survey": eyes = piece
				"Blink": lids = piece
				"SpeechJaw": muzzle = piece
				"Attend": tufts = piece
	elif motion.portrait:
		acting = Acting.new()
		acting.bind(rig, motion.portrait, speaker)

func ready() -> bool:
	if speaker == "jambavan": return eyes and lids and muzzle
	return acting != null

func tick(dt: float) -> void:
	var audio = actor.articulation.audio
	if is_instance_valid(audio) and audio.speech.stream_paused: return
	idle += dt
	var blink := fposmod(idle, 4.37)
	var closure := smoothstep(.0, .061, blink) * (1. - smoothstep(.077, .173, blink))
	var aim := Vector2.ZERO
	if actor.interest.is_finite():
		var pose := rig.get_bone_global_pose(head)
		var axis := pose.basis.orthonormalized() * rest.inverse()
		var delta := axis.transposed() * (rig.to_local(actor.interest) - pose.origin)
		delta -= Vector3(.0, .092, .079)
		if delta.z > .001:
			aim.x = clampf(atan2(delta.x, delta.z) * 1.89, -.63, .63)
			aim.y = clampf(atan2(delta.y, Vector2(delta.x, delta.z).length()) * 1.78, -.49, .52)
	gaze = gaze.lerp(aim, 1. - exp(-dt * 15.))
	if not acting:
		if lids:
			lids.set_blend_shape_value(0, closure)
			lids.set_blend_shape_value(1, .15 + .14 * sin(idle * 1.43))
		if eyes:
			eyes.set_blend_shape_value(0, maxf(0., gaze.x))
			eyes.set_blend_shape_value(1, maxf(0., -gaze.x))
		if tufts: tufts.set_blend_shape_value(0, .39 + .26 * cos(idle * 2.8))
		if muzzle: muzzle.set_blend_shape_value(0, actor.articulation.jaw)
		return
	var take := {}
	var seconds := 0.
	if is_instance_valid(audio) and audio.speech.playing and str(audio.active_take.get("speaker","")).to_lower() == speaker:
		take = audio.active_take
		seconds = audio.dialogue_seconds(.0)
	var signature := str(take.get("id", take.get("file", "")))
	if signature != last_take:
		acting.cue()
		last_take = signature
	var mood := "resolve" if actor.gesture in ["strike", "guard", "ready"] else ("loss" if actor.gesture in ["down", "wounded"] else "warm")
	acting.speak(dt, idle, seconds, take, mood, not take.is_empty())
	if not take.is_empty() and take.get("shapes", []).is_empty():
		acting.shape("Mouth10", actor.articulation.jaw)
		acting.shape("Mouth14", actor.articulation.roundness * .63)
	if actor.final_pose: closure=maxf(closure,smoothstep(.485,.816,actor.final_pose.amount))
	acting.shape("Blink", closure)
	acting.shape("LookLeft", maxf(0., gaze.x))
	acting.shape("LookRight", maxf(0., -gaze.x))
	acting.shape("LookUp", maxf(0., gaze.y))
	acting.shape("LookDown", maxf(0., -gaze.y))
