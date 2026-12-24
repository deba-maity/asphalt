extends SceneTree

# Check the Chapter I directed player, including a real pause, rapid Next,
# a skip and the first usable action after the shot. Use an imported
# project and --headless --audio-driver Dummy --script <this file> --
# --mithila-preview. The mixer must run on wall time, without --fixed-fps.
const TIMING=preload("res://mithila/space/promise/speech_timing.gd")
var d
var failed:=false
var completed:=0
var capture:AudioEffectCapture
var first:=-1
var last:=-1
var frames:=0
var ended:=false

func _initialize() -> void:
	call_deferred("test")

func require(ok:bool,what:String) -> void:
	if ok or failed:return
	failed=true
	print("FAIL ",what)

func test() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verify-directed-cues.cfg"
	d.profile.quality=0
	AudioServer.add_bus()
	var bus:=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"Directed speech")
	capture=AudioEffectCapture.new()
	capture.buffer_length=2.
	AudioServer.add_bus_effect(bus,capture)
	d.audio.speech.bus="Directed speech"
	d.audio.speech.finished.connect(func():ended=true)
	var routes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json")).routes
	await run("city",routes.city,0,"natural")
	await run("court",routes.court,0,"pause")
	await run("court",routes.court,2,"natural")
	await run("city",routes.city,1,"natural")
	await run("city",routes.city,0,"skip")
	d.audio.speech.bus="Master"
	AudioServer.remove_bus(bus)
	if not failed:print("OK directed conversation, ",completed," naturally completed lines and a manual skip")
	d.quit_game(1 if failed else 0)

func read_mix(held:=false) -> void:
	var n:=capture.get_frames_available()
	if n==0:return
	var block:=capture.get_buffer(n)
	if held:return
	for pair in block:
		if absf(pair.x)>.00794:
			if first<0:first=frames
			last=frames
		frames+=1

func key(w,code:Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	w.handle(event)

func run(area:String,route:Array,leg:int,mode:String) -> void:
	if failed:return
	var step:Dictionary=route[leg]
	d.route_data={"area":area,"leg":step.step,"choices":{},"x":step.x,"z":step.z,"heading":PI}
	d.start_at(area,false,0)
	var w=d.walk
	var deadline:=Time.get_ticks_msec()+30000
	while not w.ready_to_play or w.interact_lock>.0:
		d._process(.033)
		await process_frame
		OS.delay_msec(2)
		require(Time.get_ticks_msec()<deadline,"load timeout "+area)
		if failed:return
	print("SCENE ",step.scene," ",mode," distance=",w.distance)
	require(w.distance<=w.REACH and w.target.scene==step.scene,"checkpoint "+step.scene)
	if failed:return
	capture.clear_buffer()
	key(w,KEY_E)
	require(w.phase=="scene" and w.line==0,"entry "+step.scene)
	if failed:return
	var paused:=false
	var lines:int=w.lines.size()
	if step.scene=="palace":require(lines==1,"single gate line")
	for i in lines:
		var row:Array=w.lines[i]
		require(w.phase=="scene" and w.line==i and d.audio.current_line==row[2],"cue "+row[2])
		first=-1
		last=-1
		frames=0
		ended=false
		key(w,KEY_E)
		require(w.line==i,"double Next skipped "+row[2])
		var duration:float=w.line_time
		var age:=.0
		deadline=Time.get_ticks_msec()+20000
		while w.phase=="scene" and w.line==i:
			await process_frame
			read_mix()
			var dt:=minf(.099,root.get_process_delta_time())
			d._process(dt)
			age+=dt
			if mode=="pause" and not paused and age>.56:
				paused=true
				d.pause_game()
				var frozen:float=w.line_clock
				var resume_at:=Time.get_ticks_msec()+625
				while Time.get_ticks_msec()<resume_at:
					await process_frame
					read_mix(true)
					d._process(minf(.099,root.get_process_delta_time()))
					require(is_equal_approx(frozen,w.line_clock) and d.audio.speech.stream_paused,"advanced during pause")
				d.unpause()
				require(d.audio.current_line==row[2] and not d.audio.speech.stream_paused,"lost dialogue on resume")
			elif mode=="skip" and age>.24:
				key(w,KEY_E)
				require(w.line==i+1 and d.audio.current_line==w.lines[i+1][2],"manual advance")
				key(w,KEY_F)
				require(w.phase=="roam","manual skip")
				break
			require(Time.get_ticks_msec()<deadline,"line timeout "+row[2])
			if failed:return
		if mode=="skip":break
		var seen:=float(last-first)/AudioServer.get_mix_rate()
		var tail:=duration-float(row[3])
		print("  ",row[2]," active=%.3f voice_span=%.3f hold=%.3f natural=%s" % [age,seen,tail,ended])
		require(ended and seen>=float(row[3])-.11,"interrupted "+row[2])
		require(age>=duration-.00001 and age<duration+TIMING.MAX_DRAIN+.10,"wrong duration "+row[2])
		completed+=1
		if failed:return
	require(d.audio.current_line=="" and not d.audio.speech.playing,"voice over next objective")
	require(w.leg==leg+1 and w.solved_here.has(str(leg)+"_"+step.scene),"progression "+step.scene)
	if w.leg==route.size():
		require(w.phase=="out","area exit "+step.scene)
	else:
		require(w.phase=="roam" and int(d.route_data.leg)==int(route[leg+1].step),"objective "+step.scene)
		require(w.at().distance_to(Vector2(d.route_data.x,d.route_data.z))<.005,"checkpoint position")
		key(w,KEY_M)
		require(w.show_map,"first input after "+step.scene)
		key(w,KEY_M)
		require(not w.show_map,"map release")
	if mode=="pause":require(paused,"missing pause")
