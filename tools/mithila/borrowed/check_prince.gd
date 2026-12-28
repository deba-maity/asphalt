extends SceneTree

const CLOCK=preload("encounter_clock.gd")
var d
var failed:=false

func _initialize() -> void:
	call_deferred("main")

func check(ok:bool,reason:String) -> void:
	if ok:return
	failed=true
	printerr("FAIL ",reason)

func run(skip:bool) -> void:
	d.profile.steady_light=skip
	d.profile.reduce_motion=skip
	d.profile.difficulty=0 if skip else 4
	d.route_data={"area":"brahmastra","leg":20,"x":.0,"z":-12.,"choices":{}}
	d.start_at("brahmastra",true,0)
	var shots:={}
	var volleys:={}
	var switched:=false
	var elapsed:=.0
	while elapsed<40. and not failed:
		var dt:=1./14.
		if not await CLOCK.advance(d,dt):break
		elapsed+=dt
		var w=d.walk
		if w.phase=="roam":w.action()
		if w.phase!="activity" or not w.tasks.driver:continue
		if w.tasks.mode=="court_snare":
			check(volleys.size()==4 and (skip or (shots.size()==2 and switched)),"Missing lines or volleys")
			check(is_zero_approx(w.district.grade.get_shader_parameter("dread")),"Court lighting did not reset")
			print("COURT skip=",skip," dialogue=",shots.keys()," volleys=",volleys.keys())
			return
		if w.tasks.mode!="court_indrajit":break
		var a=w.tasks.driver.scene
		if a.state=="dialogue":
			if skip:
				var key:=InputEventKey.new()
				key.keycode=KEY_F
				key.pressed=true
				check(a.event(key),"Skipped input")
			elif a.time>1.6:
				shots[a.talk_line]=true
				check(w.view.camera.is_position_in_frustum(a.human.eye_position()),"Prince outside frame")
				check(a.string_line==a.talk_line and w.district.grade.get_shader_parameter("dread")>.2,"Missing shot or grade")
			continue
		if a.state!="evade" or a.volley>=4:continue
		check(is_zero_approx(w.district.grade.get_shader_parameter("dread")),"Lighting leaked into play")
		if not volleys.has(a.volley):
			volleys[a.volley]=true
			var visible:=0
			for lane in a.threat_lines:
				if lane.visible:visible+=1
			check(visible==2 and not a.threat_lines[1+a.LANES[a.volley]].visible,"Wrong opening")
		if not skip and a.distance>.6:a.act()
		if a.flung and not skip and not switched:
			check(a.arrows.size()==6,"Expected six arrows")
			var impact:float=a.waiting
			d.profile.difficulty=1
			if not await CLOCK.advance(d,dt):break
			check(is_equal_approx(a.waiting,impact),"In-flight timing changed with difficulty")
			d.profile.difficulty=4
			switched=true
		check(a.misses==0,"Safe lane did not protect Hanuman")
	check(false,"Stalled in %s at %.2f" % [d.scene_id,elapsed])

func main() -> void:
	if DisplayServer.get_name()!="headless" or "--external-input" not in OS.get_cmdline_user_args():
		quit(1)
		return
	root.size=Vector2i(1280,720)
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-court.cfg"
	d.profile.books={}
	d.profile.quality=0
	for skip in [false,true]:
		d.show_menu()
		await process_frame
		await run(skip)
		if failed:break
	if not failed:print("PASS Indrajit, dialogue, skip, lighting, silent lanes, guided evade and live switch")
	await d.quit_game(1 if failed else 0)
