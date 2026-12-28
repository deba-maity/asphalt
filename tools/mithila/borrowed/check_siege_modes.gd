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

func run(mode:String,area:String,leg:int,level:int) -> void:
	d.profile.difficulty=level
	d.route_data={"area":area,"leg":leg,"x":.0,"z":-12.,"choices":{}}
	d.start_at(area,true,0)
	var shots:=0
	var started:=false
	var dt:=1./14.
	var previous:=-1
	var seen:=false
	for frame in 960:
		if not await CLOCK.advance(d,dt):break
		var w=d.walk
		if w.phase=="roam":w.action()
		if w.phase!="activity" or not w.tasks.driver:continue
		if w.tasks.mode!=mode:
			check(false,"Expected "+mode+" found "+w.tasks.mode)
			return
		var actor=w.tasks.driver
		if not started:
			started=true
			var seconds:float=(1.46 if mode=="field_shadow" else 1.81)*[1.9,1.32,1.,.87,.73][level]
			check(is_equal_approx(actor.window,seconds),"Wrong warning duration")
		if actor.win:
			check(shots==actor.plans.size() and actor.misses==0,"Missed a required guard")
			if mode=="field_shadow" and level==4:check(seen,"No mid-air switch")
			print("SIEGE ",level," ",mode," interceptions ",actor.intercepted)
			return
		if w.interact_lock>.0:continue
		if mode=="field_wall" and actor.course<2 and not actor.open_line():
			if level>0:w.roll()
			continue
		if not actor.quiver.lifting:
			if actor.quiver.recoil>=.0 or not actor.quiver.flights.is_empty():continue
			w.action()
			if actor.quiver.lifting:
				shots+=1
				check(previous<actor.course,str("Needed another draw ",mode," level ",level," guard ",actor.course," t ",actor.beat," hint ",actor.hint))
				previous=actor.course
		elif level>0 and actor.quiver.ready() and actor.valid():
			if mode=="field_shadow" and level==4 and actor.course==0 and not seen:
				if not actor.running:continue
				var old:float=actor.stream_duration
				d.profile.difficulty=0
				if not await CLOCK.advance(d,dt):break
				check(is_equal_approx(old,actor.stream_duration),"Incoming shot moved on a difficulty switch")
				d.profile.difficulty=level
				seen=true
			else:w.action()
		if failed:return
	check(false,"Stalled in "+mode+" level "+str(level))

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
	d.profile.path="user://verification-siege.cfg"
	d.profile.books={}
	d.profile.quality=0
	for item in [["field_shadow","arrowcoils",40],["field_wall","fourfronts",50],["field_lances","fourfronts",30]]:
		for level in 5:
			d.show_menu()
			await process_frame
			await run(item[0],item[1],item[2],level)
			if failed:break
		if failed:break
	if not failed:print("PASS 15 siege fights at 14 fps, one-button guidance, flank changes and mid-air switching")
	await d.quit_game(1 if failed else 0)
