extends "res://../tools/chapter_audit.gd"

const ACTOR:=preload("res://scripts/film_actor.gd")
const LINES:={
	"sita":["seasons-0","warm"], "rama":["wedding-2","vow"], "lakshmana":["road-0","warm"],
	"vishvamitra":["road-1","tender"], "janaka":["janaka-0","warm"], "kaikeyi":["boons-0","resolve"],
	"dasharatha":["boons-1","loss"], "bharata":["sandals-1","loss"], "ravana":["stranger-1","resolve"]
}


func audit() -> void:
	var speech: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var report:={}
	var errors: Array[String]=[]
	for identity: String in LINES:
		var key: String=LINES[identity][0]
		var expression: String=LINES[identity][1]
		var actor:=ACTOR.new()
		root.add_child(actor)
		var dir:="res://actors/"
		var face_texture:="portrait-skin" if identity=="rama" else identity+"-face"
		var normal_texture:="portrait-skin-normal" if identity=="rama" else identity+"-normal"
		actor.dress(identity,load(dir+identity+".glb"),load(dir+identity+"-head.glb"),load(dir+face_texture+".webp"),load(dir+normal_texture+".webp"),load(dir+"chapter_dialogue.res"))
		var performed: Array=take(actor,speech[key],expression,30)
		var fine: Array=take(actor,speech[key],expression,60)
		var peak_error:=0.
		var changed:={}
		var blink:=0.
		for i in performed.size():
			var coarse: PackedFloat32Array=performed[i]
			# Both simulations start at the same sample of the recorded voice.
			var reference: PackedFloat32Array=fine[2*i]
			for j in 14:
				if coarse[j]>.12: changed[j]=true
				peak_error=maxf(peak_error,absf(coarse[j]-reference[j]))
			blink=maxf(blink,coarse[14])
		actor.play("Listen",false,0.)
		actor.step(1./30.,0.,0.,{},expression,1.,0.,Vector3(.6,1.60,1.1))
		var lingering:=0.
		for index in range(1,15):
			lingering=maxf(lingering,actor.portrait.get_blend_shape_value(actor.face_acting.mouth_slots[index]))
		report[identity]={"line":key,"used_speech_shapes":changed.size(),"max_30_to_60_weight_difference":peak_error,
			"maximum_blink_weight":blink,"speech_weight_as_listener":lingering}
		if changed.size()<4 or peak_error>.16 or lingering>.01 or blink<.5:
			errors.append("Facial performance lost speech, blink or listening continuity on "+key)
		actor.free()
	var out:=FileAccess.open("res://../tools/cache/ch123-face-audit.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(report,"  "))
	print("CHAPTER_FACES ",JSON.stringify(report)," ",errors)
	quit(0 if errors.is_empty() else 1)

func take(actor,voice: Dictionary,expression: String,cap: int) -> Array:
	actor.play("Speak",true,0.)
	var samples: Array=[]
	var duration:=maxf(8.5,float(voice.seconds)+.4)
	for i in range(floori(duration*cap)+1):
		var t:=float(i)/cap
		var target:=Vector3(.56,1.68,1.1) if t<1.62 else Vector3(-.40,1.60,.83)
		actor.step(1./cap,t,t,voice,expression,1.,t,target)
		var values:=PackedFloat32Array()
		for index in range(1,15):
			values.append(actor.portrait.get_blend_shape_value(actor.face_acting.mouth_slots[index]))
		values.append(actor.portrait.get_blend_shape_value(actor.face_acting.slots["Blink"]))
		samples.append(values)
	return samples
