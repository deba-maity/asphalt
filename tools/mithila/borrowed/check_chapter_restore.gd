extends SceneTree

# Load real ConfigFile samples from a run. The originals are read only.
# Use a dedicated --label so the restore cannot replace another QA profile.
const CLOCK=preload("encounter_clock.gd")
var d

func _initialize() -> void:
	call_deferred("main")

func main() -> void:
	var args:=OS.get_cmdline_user_args()
	var arg:=args.find("--checkpoints")
	if DisplayServer.get_name()!="headless" or "--external-input" not in args or "--label=restore-chapters" not in args or arg<0 or arg+1>=args.size():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	await process_frame
	for chapter in 10:
		d.show_menu()
		await process_frame
		var file:=args[arg+1].path_join("checkpoint-%d.cfg"%(chapter+1))
		if not await resume_sample(file,chapter):
			print("FAIL resume ",chapter+1," ",file," ",d.scene_id," ",d.mode)
			await d.quit_game(2)
			return
	print("PASS ten disk checkpoints, chapter resume, difficulty and speech")
	await d.quit_game()

func resume_sample(file:String,index:int) -> bool:
	var sample:=ConfigFile.new()
	if d.profile.path!="user://verification-restore-chapters.cfg" or sample.load(file)!=OK:return false
	var difficulty:int=sample.get_value("game","difficulty",-1)
	var language:String=sample.get_value("sound","speech","")
	var copy:=FileAccess.open(d.profile.path,FileAccess.WRITE)
	if not copy:return false
	copy.store_buffer(FileAccess.get_file_as_bytes(file))
	copy.close()
	d.profile.restore(true,true)
	d.audio.select_language(d.profile.speech_language)
	var area:String=d.hud.ATLAS.saved_area(d,index)
	if not area in d.hud.ATLAS.route(d,index):return false
	if difficulty!=d.profile.difficulty or language!=d.profile.speech_language:return false
	var data:Dictionary=d.profile.pilgrimage if index==0 else d.hud.ATLAS.record(d,index)
	var saved_step:=int(data.get("leg",0))
	d.hud.play_chapter(index)
	if not await CLOCK.advance(d,1./30.):return false
	if d.scene_id!=area or not d.campaign_save or not d.walk.ready_to_play:return false
	if index>0:
		var after:=int(d.walk.rows[d.walk.leg].get("step",0))
		if saved_step!=after:
			print("Unmatched step ",saved_step," vs ",after)
			return false
	print("RESUME ",index+1," ",area," step ",saved_step," ",language," difficulty ",difficulty)
	return true
