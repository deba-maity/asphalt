extends SceneTree

const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const SOUND=preload("res://scripts/soundtrack.gd")
var failed:=false

func _initialize() -> void:
	call_deferred("main")

func check(ok:bool,reason:String) -> void:
	if not ok:printerr("FAIL ",reason)
	failed=failed or not ok

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var audio_player:=SOUND.new()
	root.add_child(audio_player)
	var stage:=Node3D.new()
	root.add_child(stage)
	var hero=VANARA.spawn(stage,"hanuman")
	var prince=VANARA.spawn(stage,"angada")
	var face:MeshInstance3D=hero.articulation.portrait
	var listener:MeshInstance3D=prince.articulation.portrait
	check(face and listener and face.mesh!=listener.mesh,"Missing Hanuman's separate portrait")
	check(face and face.get_blend_shape_count()==5 and hero.appearance.fitted(),"Unfitted Hanuman")
	check(listener and listener.get_blend_shape_count()==5 and prince.appearance.fitted(),"Unfitted Angada")
	for player_face:MeshInstance3D in [face,listener]:
		check(player_face and player_face.find_blend_shape_by_name("SpeechJaw")==0 and player_face.find_blend_shape_by_name("SpeechRound")==1,"Missing speech controls")
	if failed:quit(1);return
	for language in ["en","hi"]:
		audio_player.select_language(language)
		audio_player.prepare_audio()
		var id:="combat-66e7b059c0d6"
		var info:Dictionary=audio_player.take(id)
		check(info.get("bank","")==language,"Missing recording "+language)
		if failed:break
		audio_player.event_line("Hanuman",info.caption,.0)
		check(audio_player.current_line==id and audio_player.speech.playing,"Event lookup failed")
		var peak:=.0
		var changed:=0
		var last:=.0
		var count:=0
		for i in 80:
			await process_frame
			if not audio_player.speech.playing:break
			hero.play(i*.023,.023,"talk")
			prince.play(i*.023,.023,"idle")
			count+=1
			var opened:=face.get_blend_shape_value(0)
			check(is_equal_approx(opened,hero.articulation.jaw),"Unapplied mouth weight")
			check(is_zero_approx(prince.articulation.jaw),"Listener speaking")
			if absf(opened-last)>.017:changed+=1
			peak=maxf(peak,opened)
			last=opened
			if i==23:
				audio_player.pause_dialogue(true)
				hero.play(1.,.136,"talk")
				check(is_equal_approx(opened,face.get_blend_shape_value(0)),"Mouth moved through pause")
				audio_player.pause_dialogue(false)
			OS.delay_msec(15)
		check(peak>.1 and changed>=6,"Missing articulation "+language)
		print("VANARA ",language," frames ",count," peak ",peak," changes ",changed)
		audio_player.finish_line()
		hero.play(3.,.033,"idle")
		check(face.get_blend_shape_value(0)==.0 and face.get_blend_shape_value(1)==.0,"Mouth held after silence")
	stage.queue_free()
	await create_timer(.2).timeout
	audio_player.queue_free()
	await process_frame
	if not failed:print("PASS actual English and Hindi event audio, jaw shape, silent listener, pause and release")
	quit(1 if failed else 0)
