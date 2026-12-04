extends "res://../tools/chapter_audit.gd"

# Offline samples of the shipped deformation skeleton, including the animated half-angle bones.
const CASES:={
	"bharata":[["chapter/CarryPromise",.1],["chapter/CarryPromise",1.8],["chapter/CarryPromise",3.1],["AskMercy",1.2]],
	"rama-court":[["chapter/BlessPromise",2.3],["chapter/AttendJatayu",2.1],["chapter/CeremonialLift",.1],["chapter/CeremonialLift",1.21],["chapter/CeremonialLift",3.08],["Speak",1.3]],
	"sita-wedding":[["chapter/GiveHand",1.83],["chapter/GiveHand",3.87],["chapter/CallToTheWings",1.67],["chapter/AtTheDoorway",2.72]],
	"kaikeyi":[["chapter/NameTheWishes",.06],["chapter/NameTheWishes",1.36],["chapter/NameTheWishes",2.69],["chapter/AskForHisSon",2.07],["Breathe",1.12]],
	"janaka":[["chapter/KeepTheBow",1.64],["chapter/HearTheReport",.25],["chapter/RevealTheKing",1.79],["chapter/AcceptExile",1.51]],
	"rama-wedding":[["chapter/TakeHand",1.83],["chapter/TakeHand",3.87]],
	"rama":[["chapter/ForestShot",1.61],["chapter/ReadTheGrove",.93],["chapter/TrailWalk",.38],["chapter/TrailRun",.31],["chapter/TrailWait",1.4]]}


func row(x: Vector3) -> Array: return [x.x,x.y,x.z]

func audit() -> void:
	var result:={}
	for file_id: String in CASES:
		var model:=load("res://actors/"+file_id+".glb").instantiate() as Node3D
		root.add_child(model)
		var rig:=model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var secondary:=preload("res://scripts/bend_rig.gd").new()
		secondary.bind(rig)
		var animator:=AnimationPlayer.new()
		rig.get_parent().add_child(animator)
		animator.root_node=animator.get_path_to(rig.get_parent())
		animator.add_animation_library("chapter",load("res://actors/chapter_motion.res"))
		animator.add_animation_library("",load("res://actors/archer_motion.res" if file_id=="rama" else "res://actors/chapter_dialogue.res"))
		animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var clips: Array=[]
		for cue: Array in CASES[file_id]:
			animator.play(cue[0],0.)
			animator.advance(0.)
			animator.seek(cue[1],true)
			secondary.sample()
			var transforms:={}
			for i in rig.get_bone_count():
				var m:=rig.get_bone_global_pose(i)*rig.get_bone_global_rest(i).affine_inverse()
				transforms[rig.get_bone_name(i)]=[row(m.basis.x),row(m.basis.y),row(m.basis.z),row(m.origin)]
			clips.append({"take":cue[0],"time":cue[1],"bones":transforms})
		result[file_id]=clips
		model.free()
	var file:=FileAccess.open("res://../tools/cache/ch123-posed-bodies.json",FileAccess.WRITE)
	if not file: quit(1); return
	file.store_string(JSON.stringify(result))
	quit()
