extends SceneTree

# Run against an imported project or its Windows pack, with --headless
# --audio-driver Dummy --script road_speech.gd -- --mithila-preview.
# Pass --mix after the separator to check real audio. Do not use
# --fixed-fps with --mix. The default run advances the game clock by hand.
const WAYS:="res://voices/kosala-ways.json"
const ROUTES:={
	"deer":["vatsa",2],"jars":["nandigrama",3],"figs":["vatsa",2],
	"flowers":["ayodhya",4],"quay":["ayodhya",4],"promise":["farewell",2],
	"staff":["sarayu",2],"banyan":["prayaga",2]
}
var d
var areas:Dictionary
var failed:=false
var attempts:=0
var capture:AudioEffectCapture
var first:=-1
var last:=-1
var frames:=0
var ended:=false

func _initialize() -> void:
	call_deferred("run")

func require(ok:bool,why:String) -> void:
	if ok or failed:return
	failed=true
	print("FAIL: ",why)

func run() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-kosala-speech.cfg"
	d.profile.quality=0
	var args:=OS.get_cmdline_user_args()
	if "--mix" in args:
		# Only the voice goes through this bus. A cut clip cannot pass
		# by borrowing audible frames from the next line or the music.
		capture=AudioEffectCapture.new()
		capture.buffer_length=2.
		AudioServer.add_bus()
		var bus:=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Road speech")
		AudioServer.add_bus_effect(bus,capture)
		d.audio.speech.bus="Road speech"
		d.audio.speech.finished.connect(func():ended=true)
	areas=JSON.parse_string(FileAccess.get_file_as_string(WAYS)).areas
	for road:String in ROUTES:
		for mode in ["change","sprint","pause","late"]:
			if failed or mode=="late" and road!="deer":continue
			if mode=="pause" and road not in ["deer","jars","figs"]:continue
			if "--change-only" in args and mode!="change":continue
			await travel(road,mode)
	if capture:
		d.audio.speech.bus="Master"
		AudioServer.remove_bus(AudioServer.bus_count-1)
	if not failed:print("OK road speech ",attempts," routes, mixer=",capture!=null)
	d.quit_game(1 if failed else 0)

func read_voice(hold:bool) -> void:
	if not capture or not capture.can_get_buffer(1):return
	var samples:=capture.get_buffer(capture.get_frames_available())
	if hold:return
	for pair in samples:
		if absf(pair.x)>.00794:
			if first<0:first=frames
			last=frames
		frames+=1

func check_line(row:Array,start:float,stop:float) -> void:
	var info:="  %s start=%.3f caption_end=%.3f" % [row[2],start,stop]
	require(stop-start>=float(row[3]),"cut caption "+row[2])
	if capture:
		var heard:=float(last-first)/AudioServer.get_mix_rate()
		info+=" audible=%.3f end=%s" % [heard,"natural" if ended else "interrupted"]
		require(ended and heard>=float(row[3])-.135,"cut speech "+row[2])
	print(info)

func travel(road:String,mode:String) -> void:
	var area:String=ROUTES[road][0]
	var leg:int=ROUTES[road][1]
	var target:Dictionary=areas[area].legs[leg]
	var from:Dictionary=areas[area].legs[leg-1]
	if from.has("options"):from=from.options[1 if road in ["figs","flowers"] else 0]
	var start:=Vector2(from.x,from.z)
	if mode=="late":start=Vector2(-19.,11.)
	var aim:=Vector2(target.x,target.z)-start
	var choice:={}
	if area=="vatsa":choice.meal="figs" if road=="figs" else "venison"
	if area=="ayodhya":choice.road=road
	d.route_data={"area":area,"leg":target.step,"choices":choice,"x":start.x,"z":start.y,
		"heading":atan2(aim.x,aim.y)}
	d.start_at(area,false,0)
	var w=d.walk
	var timeout:=Time.get_ticks_msec()+30000
	while not w.ready_to_play:
		d._process(.033)
		await process_frame
		OS.delay_msec(3)
		require(Time.get_ticks_msec()<timeout,"load timeout "+area)
		if failed:return
	w.guide.stamp(from.title)
	var talk=w.exchange
	var path:PackedVector2Array=w.paths.route(w.at(),w.target_point)
	require(not path.is_empty() and w.at().distance_to(start)<.01,"bad checkpoint")
	require(talk.key=="walk_"+road,"wrong branch "+talk.key)
	print("ROAD ",talk.key," ",mode)
	var playing:=-1
	var spoken:=0
	var began:=.0
	var elapsed:=.0
	var map_time:=.0
	var paused:=false
	var rolled:=false
	var stopped:=false
	if capture:capture.clear_buffer()
	while not failed:
		await process_frame
		var dt:=minf(.099,root.get_process_delta_time()) if capture else .05
		read_voice(w.show_map)
		if map_time>.0:
			d._process(dt)
			map_time-=dt
			require(w.show_map and d.audio.speech.stream_paused,"voice through map")
			require(playing==talk.slot and is_equal_approx(elapsed-began,talk.time),"map advanced speech")
			if map_time<=.0:
				w.toggle_map()
				require(not d.audio.speech.stream_paused and d.audio.current_line==talk.clip,"map lost reply")
			continue
		if w.distance<=w.REACH and not w.hero.rolling:break
		var here:Vector2=w.at()
		while path.size()>1 and here.distance_to(path[0])<.48:path.remove_at(0)
		var goal:Vector2=path[0] if path.size()>1 else w.target_point
		w.test_move=true
		w.manual_move=(goal-here).normalized().rotated(w.view.yaw)
		# Ease off just as the old 3.4 s guard opened, then sprint
		# again regardless of whether a recording has started.
		var slow:=mode=="change" and elapsed>=2.956 and elapsed<3.46
		w.view.move_finger=-1 if slow or mode=="late" else 1
		if mode=="pause":
			if playing==0 and talk.time>.5 and talk.time<1.66:
				w.manual_move=Vector2.ZERO
				if w.hero.velocity.length()<.05:stopped=true
			if not paused and playing==talk.rows.size()-1 and talk.time>.48:
				w.toggle_map()
				paused=true
				map_time=.8
				continue
			if w.distance<5.4 and not rolled:
				w.roll()
				rolled=w.hero.rolling
		# With a manually advanced game clock the live mixer runs on
		# wall time. Signal its estimated end only in this synthetic run.
		# --mix always waits for the real voice to drain.
		if not capture and playing>=0 and talk.time>=float(talk.rows[playing][3]):
			d.audio.speech.stop()
		d._process(dt)
		elapsed+=dt
		require(elapsed<32.,"route timeout")
		var active:int=talk.slot if talk.speaking else -1
		if active==playing:continue
		if playing>=0:check_line(talk.rows[playing],began,elapsed)
		playing=active
		if playing<0:continue
		require(playing==spoken,"restarted or skipped a line")
		require(d.audio.current_line==talk.clip and w.guide.has_caption(),"missing line "+talk.clip)
		for actor in talk.speakers:
			require(actor.walk_exchange.focus.is_finite(),"invalid gaze")
			require(actor.walk_exchange.voice.is_empty()==(actor!=talk.speaker),"wrong mouth animation")
		spoken+=1
		began=elapsed
		first=-1
		last=-1
		frames=0
		ended=false
	if failed:return
	if mode=="pause":require(paused and stopped and rolled,"missed stop, map or roll")
	if mode=="late":
		require(spoken==0 and w.solved_here.history.is_empty(),"started too close to the tree")
	else:
		require(spoken==talk.rows.size() and playing<0,"unfinished exchange at destination")
		var log:Array=w.solved_here.history
		require(log.size()==1 and log[0][0]==talk.key and log[0][1]==spoken,"bad journal")
	if failed:return
	w.action()
	require(w.phase=="scene" and w.passage==target.scene,"action delayed")
	require(d.audio.current_line==w.lines[0][2],"scene lost the voice channel")
	w.end_scene()
	match target.task:
		"":require(w.leg==leg+1 and w.phase=="roam","skip failed to advance")
		"range":require(w.phase=="range","skip missed archery")
		_:require(w.phase=="activity" and w.tasks.mode==target.task,"skip missed "+target.task)
	print("  action=%.3f skip=ok" % elapsed)
	attempts+=1
