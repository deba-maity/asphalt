extends SceneTree

const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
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
	var elder:=BIRD.new()
	var younger:=BIRD.new()
	elder.build(stage,"Sampati")
	younger.build(stage)
	audio_player.prepare_audio()
	for language in ["en","hi"]:
		audio_player.select_language(language)
		for clip in ["iv-jatayunames-2","vi-vi_brother-0"]:
			audio_player.speak(clip)
			var speaker:String=audio_player.active_take.get("speaker","")
			check(audio_player.active_take.get("bank","en")==language,"Wrong bank")
			var peak:=.0
			var previous:=.0
			var changes:=0
			var other:=.0
			for i in 60:
				await process_frame
				OS.delay_msec(18)
				elder.testimony(i*.022,true)
				younger.flight(i*.022,.0,.1,.2,Vector3.BACK)
				var now:=elder.jaw.rotation.x if speaker=="Sampati" else younger.jaw.rotation.x
				other=maxf(other,younger.jaw.rotation.x if speaker=="Sampati" else elder.jaw.rotation.x)
				if absf(previous-now)>.006:changes+=1
				previous=now
				peak=maxf(peak,now)
			check(other<.013 and peak>.04 and changes>4,"Motion or listener mismatch "+language+" "+clip)
			print("BIRD ",language," ",speaker," changes=",changes," open=",peak," listener=",other)
			audio_player.finish_line()
	await create_timer(.2).timeout
	stage.queue_free()
	audio_player.queue_free()
	await process_frame
	if not failed:print("PASS recorded dialogue, separate jaw motion for Sampati and Jatayu in both languages")
	quit(1 if failed else 0)
