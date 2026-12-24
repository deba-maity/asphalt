extends SceneTree

# Headless release check. Compare every directed pause against the actual
# Ogg duration. A new take cannot silently inherit another line's timing.
const TIMING=preload("res://mithila/space/promise/speech_timing.gd")
var minimum:=INF
var maximum:=.0
var checked:=0
var failed:=false

func verify(ok:bool,context:String)->void:
	if ok:return
	push_error(context)
	failed=true

func inspect(book:String,table:Dictionary)->void:
	var scenes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/"+book+".json"))
	# Initialize-MithilaProject filters the archive to the current routes
	# and only ships the first line at the palace. Derive the expected
	# list from the playable objectives, including their optional branches.
	if book=="procession" and scenes.size()!=table.size():
		var routes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/quarters.json")).routes
		var release:={"vow":table.vow}
		for area:Array in routes.values():
			for row:Dictionary in area:
				for item:Dictionary in row.get("options",[row]):
					var scene:String=item.scene
					if scene.is_empty():continue
					verify(table.has(scene),"Missing dialogue timing "+scene)
					release[scene]=table.get(scene,[])
		release.palace=table.palace.slice(0,1)
		table=release
		verify(scenes.keys().all(func(k):return table.has(k)),"Unexpected scene in release script")
	var names:=0
	var takes:=0
	for name:String in scenes:
		# The road player, and Dasharatha's turning away from his son, have
		# their own timing and do not use the default directed pauses.
		if name.begins_with("walk_") or (book=="kosala" and name=="word"):continue
		var rows:Array=scenes[name]
		var pauses:Array=table.get(name,[])
		names+=1
		verify(pauses.size()==rows.size(),book+" "+name+" missing timing")
		for i in mini(pauses.size(),rows.size()):
			var row:Array=rows[i]
			var id:String=row[2]
			var expected:=("promise" if book=="procession" else book+"-")+name+"-"+str(i)
			verify(id==expected,id+" mismatched take")
			var span:=TIMING.duration(row)
			verify(is_equal_approx(span,float(row[3])+float(pauses[i])),id+" wrong hold")
			var stream=load("res://voices/"+id+".ogg") as AudioStream
			verify(stream!=null,id+" missing recording")
			if not stream:continue
			var hold:=span-stream.get_length()
			verify(hold>=.12 and hold<=1.2,id+" natural tail "+str(hold))
			minimum=minf(minimum,hold)
			maximum=maxf(maximum,hold)
			takes+=1
	verify(names==table.size(),book+" stale timing")
	print(book," ",names," scenes, ",takes," directed lines")
	checked+=takes

func _initialize()->void:
	var player:={"current_line":"pending","speech":{"playing":true}}
	var walk:={"director":{"audio":player},"line":0,"lines":[["","","pending"]],"line_time":1.,"line_clock":1.,"voiced_last_frame":false}
	verify(not TIMING.ready(walk),"the last syllable is still playing")
	player.speech.playing=false
	verify(not TIMING.ready(walk),"lost final mixer callback")
	verify(TIMING.ready(walk),"finished playback held the scene")
	player.speech.playing=true
	walk.line_clock+=TIMING.MAX_DRAIN
	verify(TIMING.ready(walk),"stalled playback blocked the scene")
	walk.line_clock=1.
	player.current_line="different"
	verify(TIMING.ready(walk),"old take held the new cue")
	player.current_line="pending"
	walk.line_clock=.86
	verify(not TIMING.ready(walk),"finished playback cut the pause short")
	for pair in [["procession",TIMING.MITHILA],["kosala",TIMING.KOSALA],["dandaka",TIMING.DANDAKA]]:
		inspect(pair[0],pair[1])
	print("Checked ",checked," directed holds. Shortest ",minimum," and longest ",maximum," seconds")
	quit(1 if failed else 0)
