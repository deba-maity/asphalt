extends SceneTree
# Run against an isolated staging project or game pack. Never touch a
# player's profile. Movement uses the same path solver and input handlers.
var d
var fast:=false
var skip:=false
var east:=false
var done:=false
var route:=PackedVector2Array()
var goal:=Vector2.INF
var prior:=""
var ticks:=0
var time:=.0
var checkpoint:=.0
var place:=""
var amount:=0
var segments:Dictionary={}
var sessions:Dictionary={}
var encounters:Dictionary={}
var opening:=""
var stop_before:=""
var max_grasp:Dictionary={}
var last:=Vector2.INF
var stuck:=.0

var checks:=0
var manual:=false
var reloads:=false
var deep_reload:=false
var roundtrip:=""
var resumed:Dictionary={}
var chapter
var focus_ticks:=0
var scripted:=false
var defeat:=false
var maps:=false
var visited:=false
var revisiting:=false
var initial_save:Dictionary={}
var hash_before:=""
var papers:Dictionary={}
var phase_seconds:Dictionary={}
var by_task:Dictionary={}
var tries:Dictionary={}
var live_lines:Dictionary={}
var live_exchanges:Dictionary={}
var declared:Dictionary={}
var expected_seconds:=.0
var impact_groups:Dictionary={}
var heard:Dictionary={}
var carts:Dictionary={}
var viewed:Dictionary={}
var journal:=false
var cadence:=false
var prior_input:=Vector2.ZERO
var last_mode:=""
var next_input:=.0
var suspensions:Dictionary={}
var memories:Dictionary={}

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	d=load("res://main.tscn").instantiate()
	root.add_child(d)
	d.set_process(false)
	d.focused=true
	d.profile.config=ConfigFile.new()
	d.profile.path="user://verification-dandaka.cfg"
	d.profile.checkpoint="city"
	d.profile.pilgrimage={"area":"ford","leg":2}
	d.profile.ayodhya={"area":"regency","play":1397.}
	d.profile.dandaka={}
	d.profile.quality=0
	var args:=OS.get_cmdline_user_args()
	fast="--warp" in args
	skip="--skip" in args
	east="--east" in args
	manual="--manual" in args
	reloads="--reload" in args
	deep_reload="--checkpoint-scenes" in args
	scripted="--voices" in args
	defeat="--defeat" in args
	maps="--maps" in args
	visited="--revisit" in args
	journal="--journal" in args
	cadence="--cadence" in args
	chapter=d.DANDAKA
	var first:String=chapter.AREAS[0]
	for arg in args:
		if arg.begins_with("--from="):first=arg.split("=")[1]
		if arg.begins_with("--until="):stop_before=arg.split("=")[1]
		if arg.begins_with("--label=dandaka"):d.profile.path="user://verification-"+arg.get_slice("=",1).validate_filename()+".cfg"
	opening=first
	if first==chapter.AREAS[0]:chapter.begin(d,true)
	else:
		d.route_data={}
		d.start_at(first,true,0)

func fail(message:String) -> void:
	if done:return
	print("FAIL ",message," ",place," ",prior)
	done=true
	d.quit_game(1)

func check(valid:bool,why:String) -> void:
	checks+=1
	if not valid:fail(why)

func _process(_delta:float) -> bool:
	if not d or done or revisiting:return false
	var dt:=.092 if fast else 1./30.
	for n in (7 if fast else 1):
		if done:break
		d.focused=true
		if d.mode=="chapter_end":
			finish()
			break
		if d.mode!="travel":
			fail("Unexpected mode "+d.mode)
			break
		var w=d.walk
		if not is_instance_valid(w) or not w.director or not w.guide:
			fail("No journey")
			break
		if w.ready_to_play:
			time+=dt
			drive(w,dt)
			focus_ticks=0
		else:
			OS.delay_msec(3)
			focus_ticks+=1
			if focus_ticks>5400:
				fail("Cannot load "+w.area+" "+str(w.build_step))
				break
		if done or w!=d.walk:break
		d._process(dt)
		ticks+=1
		if not is_instance_valid(w) or not w.ready_to_play or w!=d.walk:break
	return false

func move(w,p:Vector2,dt:float) -> void:
	var at:Vector2=w.at()
	if goal!=p or route.is_empty() or stuck>.72:
		goal=p
		route=w.paths.route(at,p)
		if route.is_empty():
			fail("No route "+str([at,p]))
			return
		stuck=.0
	if last.distance_to(at)<.004:stuck+=dt
	else:stuck=.0
	while route.size()>1 and at.distance_to(route[0])<.48:route.remove_at(0)
	var seek:Vector2=route[0]-at if route.size()>1 else goal-at
	w.manual_move=seek.normalized().rotated(w.view.yaw)
	last=at

func press(w,key:int) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	w.handle(event)

func play(w) -> void:
	var a=w.tasks
	var sample:Dictionary={}
	w.sample_activity(sample)
	if not sample.has("activity"):
		fail("No combat sample")
		return
	var event=sample.activity
	if scripted:
		for effect in d.audio.effects:
			if str(effect).begins_with("dandaka-") and not heard.has(effect):
				var clip:AudioStream=d.audio.effects[effect]
				check(clip!=null and clip.get_length()>.14,"Missing sound effect "+str(effect))
				heard[effect]=true
		if w.host_audio and w.area=="agastya" and not heard.has("dandaka-thermal"):
			check(w.host_audio.playing and w.host_audio.stream.get_length()>6.,"Missing air over river")
			heard["dandaka-thermal"]=true
		if w.host_audio and w.area in ["refuge","janasthana","trishira"] and not heard.has("dandaka-march"):
			check(w.host_audio.playing and w.host_audio.stream.get_length()>8.,"Missing marching soldiers")
			heard["dandaka-march"]=true
	var mode:String=event.mode
	if journal and mode in ["soar","barrage","snare","flank","seat"] and not suspensions.has(mode) and event.age>.631:
		pause_test(w,event)
	if event.has("chariot") and event.chariot.charge:
		if not carts.has(mode):carts[mode]=[]
		var g:Dictionary=event.chariot
		if g.target not in carts[mode]:carts[mode].append(g.target)
	if event.has("chariot") and a.end_in>=.0 and mode!="barrage":
		if not carts.has(mode):carts[mode]=[]
		if "broken" not in carts[mode]:
			check(event.chariot.broken.size()==a.total(),"Unbroken cart "+mode)
			check(a.enemy.rider.broken!=null,"Wheels remained attached "+mode)
			carts[mode].append("broken")
	if event.has("flight") and event.flight.progress>.923:
		var swarm=a.enemy.storm
		var number:int=swarm.planes.multimesh.instance_count+a.enemy.volley.multimesh.instance_count
		if not impact_groups.has(mode):
			check(event.flight.impacts==3,"Expected three impacts "+mode)
			check(number==5000 if mode=="storm" else number>1000,"Missing arrows "+mode)
			check(swarm.planes.visible and swarm.ground.visible,"Missing volley "+mode)
			impact_groups[mode]=number
	if mode=="flank" and a.end_in>.0 and a.end_in<.165:
		check(event.flight_lane.waves==3 and event.flight_lane.avoided==3,"Flight lane error "+str(event.flight_lane))
	if event.has("snag") and a.end_in>.0 and a.end_in<.17:
		check(event.snag.away and event.snag.free and event.snag.cut==3,"Kingfisher still on the line")
	if event.has("herd") and a.end_in>.0 and a.end_in<.16:
		check(event.herd.down==2 and event.herd.escaping and event.herd.miss and event.hits==2,"Third stag escaped before impact")
	if event.has("grasp"):
		for i in 2:
			var pair:=mode+str(i)
			max_grasp[pair]=maxf(max_grasp.get(pair,.0),event.grasp[i])
	# Exercise the same inputs with no more than one decision every
	# 180 ms, keeping the stick in its previous position between them.
	if cadence and mode==last_mode and time<next_input:
		w.manual_move=prior_input
		return
	last_mode=mode
	next_input=time+.18
	if defeat and mode in ["spear","grip","intercept","tree","barrage","commanders","flank","triple","mace","last"] and event.attempts==0:return
	encounters[mode]=true
	if event.attempts>5 and mode!="build":
		fail("Too many retries "+str(event))
		return
	if event.has("escort"):
		var escort:Dictionary=event.escort
		if escort.state=="lead":
			if not escort.close:w.manual_move=Vector2(escort.seek[0],escort.seek[1]).limit_length(1.)
			elif escort.ready:press(w,KEY_E)
		elif escort.state=="arrived":
			check(escort.place==3 and escort.separation<2.11,"Escort separation")
		return
	if event.has("contact"):
		for i in 3:max_grasp["raising"+str(i)]=maxf(max_grasp.get("raising"+str(i),.0),event.contact[i])
	if event.has("soar"):
		var bird:Dictionary=event.soar
		if bird.state=="land":
			var gap:float=w.view.camera.position.distance_to(a.service.body.global_position)
			check(gap>3.32,"Camera crossed the wings on descent "+str(gap))
		if bird.state=="flight":
			if bird.ready:press(w,KEY_E)
			elif east:
				if not bird.assist:press(w,KEY_E)
			else:w.manual_move=Vector2(bird.seek[0],bird.seek[1])
		elif bird.state=="land":
			check(event.count==4 and bird.length>133. and bird.beats>3,"Jatayu flight incomplete")
			check(bird.recovery==0,"Jatayu left play area")
		return
	if event.has("silk"):
		var hand:Dictionary=event.silk
		var desired:=0 if east else 2
		max_grasp["silk"]=maxf(max_grasp.get("silk",.0),hand.gap)
		if event.open and hand.chosen!=desired:w.manual_move=Vector2.RIGHT*(1. if desired==2 else -1.)
		elif event.open:press(w,KEY_E)
		else:check(w.chosen.get("thread",-1)==desired,"Silk selection lost")
		return
	if event.has("seat"):
		var seat:Dictionary=event.seat
		for i in 4:max_grasp["seat"+str(i)]=maxf(max_grasp.get("seat"+str(i),.0),seat.grip[i])
		if event.open and event.ready:press(w,KEY_E)
		elif seat.state=="carry":w.manual_move=Vector2(seat.seek[0],seat.seek[1]).limit_length(1.)
		elif seat.state=="turn":w.manual_move=Vector2.RIGHT*signf(seat.angle)
		return
	if event.has("snare"):
		var beast:Dictionary=event.snare
		if beast.strength>.999:
			for i in 2:max_grasp["snare"+str(i)]=maxf(max_grasp.get("snare"+str(i),.0),beast.grip[i])
		if event.open and event.ready:press(w,KEY_E)
		elif beast.state=="approach":
			if not beast.quiet and event.ready and (not east or beast.disturbed):press(w,KEY_E)
			else:w.manual_move=Vector2(beast.seek[0],beast.seek[1]).limit_length(1.)
		elif beast.state=="feed":w.manual_move=Vector2.RIGHT
		elif beast.state=="slip":w.manual_move=Vector2.DOWN
		elif beast.state=="free":
			check(beast.loose and beast.past>.95,"Hoof still caught")
		return
	if event.has("tracks"):
		var sign:Dictionary=event.tracks
		if sign.state=="lead":w.manual_move=Vector2(sign.seek[0],sign.seek[1]).limit_length(1.)
		elif sign.state=="compare" and not sign.release:
			if sign.pair:press(w,KEY_E)
			else:w.manual_move=Vector2.RIGHT*(1. if sign.pick==0 else -1.)
		return
	if event.has("gift"):
		var lesson:Dictionary=event.gift
		if lesson.state=="gifts":
			if not lesson.considered.has(false):press(w,KEY_E)
			else:w.manual_move=Vector2.RIGHT
		elif lesson.state=="draw":
			if lesson.ready:press(w,KEY_E)
			elif manual:w.manual_move=Vector2.UP
			elif not lesson.assisted:press(w,KEY_E)
		elif lesson.state=="ease":
			check(lesson.bow,"Bow disappeared during lesson")
		return
	if event.has("posts"):
		var rack:Dictionary=event.posts
		if rack.total>=3 or not event.ready:return
		var next_slot:int=[4,0,3][rack.total]
		if manual:
			var touch:=InputEventScreenTouch.new()
			touch.index=1
			touch.position=w.size*Vector2(rack.points[next_slot][0],rack.points[next_slot][1])
			touch.pressed=true
			w.handle(touch)
			touch.pressed=false
			w.handle(touch)
		elif rack.slot==next_slot:press(w,KEY_E)
		else:w.manual_move=Vector2.RIGHT
		return
	if event.has("rope"):
		var rescue:Dictionary=event.rope
		if rescue.state=="sight":
			if manual:
				var point:=InputEventScreenTouch.new()
				point.index=1
				point.position=w.size*Vector2(event.goal[0],event.goal[1])
				point.pressed=true
				w.handle(point)
				point.pressed=false
				w.handle(point)
			elif rescue.ready:press(w,KEY_E)
			else:w.manual_move=Vector2(rescue.range[0]-rescue.aim[0],rescue.aim[1]-rescue.range[1]).normalized()
		elif rescue.state=="lower":
			w.manual_move=Vector2(clampf(-.98-rescue.offset,-1.,1.),-1.).normalized()
			if rescue.ready:press(w,KEY_E)
		elif rescue.state=="landing":check(rescue.height<.56,"Venu landed from a height")
		return
	if event.has("melee"):
		var duel:Dictionary=event.melee
		w.manual_move=Vector2(duel.seek[0],duel.seek[1])
		if not event.ready:return
		if mode=="barrage":
			if manual:
				w.manual_move=Vector2.ZERO
				if event.open and duel.progress>.732:press(w,KEY_E)
			elif event.count==2 and event.open and duel.progress>.726:press(w,KEY_R)
			if event.salvo.past and duel.deflections==4:
				check(event.salvo.sent>=76,"Missing Khara volleys")
				check(event.salvo.roll==4 if manual else event.salvo.side==3,"Barrage avoidance method")
			return
		if mode in ["grip","intercept"]:
			if event.open:press(w,KEY_E)
			return
		if mode=="last":
			if duel.state=="windup" and duel.progress>.782:press(w,KEY_R if manual else KEY_E)
			elif duel.state=="back" and not manual:
				w.manual_move=Vector2.ZERO
				press(w,KEY_E)
			elif duel.state=="open" and (event.open or event.get("need_draw",false)):fire(w,event,a,mode)
			return
		if mode=="mace":
			if event.open:fire(w,event,a,mode)
			return
		if mode=="triple":
			if manual and duel.state=="windup" and event.count==1:
				if duel.progress>.731:press(w,KEY_R)
			elif event.open:fire(w,event,a,mode)
			return
		if mode=="commanders":
			if manual and duel.state=="windup":
				if duel.progress>.684:press(w,KEY_R)
			elif event.open:fire(w,event,a,mode)
			return
		if event.open:
			if manual and event.count==0 and duel.state=="windup":
				press(w,KEY_R)
			else:press(w,KEY_E)
		return
	if east and mode=="flank" and not event.flight_lane.past:
		if event.phase>.699 and event.ready:press(w,KEY_R)
		return
	if event.has("flight_lane") and event.flight_lane.struck:
		if not event.aligned and event.flight_lane.past==false:
			w.manual_move=Vector2(event.footing[0]-event.x,.0).limit_length(1.)
		return
	if mode=="build":w.manual_move=(Vector2(event.adjust[0],event.adjust[1])*4.61).limit_length(1.)
	if mode in a.PASSAGE:
		if event.crossing.phase=="back":
			var rescue:Dictionary=event.crossing
			if rescue.close and rescue.elapsed>.777:press(w,KEY_E)
			else:w.manual_move=Vector2(rescue.seek[0],rescue.seek[1]).limit_length(1.)
			return
		if event.crossing.phase=="lift":
			w.manual_move=Vector2.UP
			max_grasp[mode]=maxf(max_grasp.get(mode,.0),event.crossing.grasp)
			return
		w.manual_move=Vector2(clampf((event.rail-event.x)*2.14,-.82,.82),-1.).normalized()
		press(w,KEY_E)
		return
	if not event.aligned:
		var next:=Vector2(event.footing[0],event.footing[1])
		w.manual_move=(next-Vector2(event.x,event.z)).limit_length(1.)
	if mode=="barrage" or event.has("chariot") and event.chariot.charge:
		if event.phase>.81 and event.ready:press(w,KEY_R)
		return
	if not event.ready or not event.aligned:return
	if event.has("snag") and event.snag.perched:
		press(w,KEY_E)
		return
	if event.has("arc") and event.arc.marked<7:
		if not event.arc.active:press(w,KEY_E)
		elif manual:
			var drag:=InputEventScreenDrag.new()
			drag.position=Vector2(event.arc.right[0],event.arc.right[1])
			w.handle(drag)
		else:w.manual_move=Vector2.RIGHT
		return
	if not event.open and not event.get("need_draw",false):return
	fire(w,event,a,mode)

func fire(w,event:Dictionary,a,mode:String) -> void:
	if manual and a.bow_ready:
		var spot:=Vector2(event.goal[0],event.goal[1])
		var view_id:=mode+str(event.count)
		if not viewed.has(view_id):
			check(Rect2(.017,.034,.966,.93).has_point(spot),"Offscreen shot "+view_id+" "+str(spot))
			check(not w.guide.hits_button(w.size*spot),"Control over target "+view_id)
			viewed[view_id]=spot
		var tap:=InputEventScreenTouch.new()
		tap.position=w.size*Vector2(event.goal[0],event.goal[1])
		tap.index=1
		tap.pressed=true
		w.handle(tap)
		tap.pressed=false
		w.handle(tap)
	else:press(w,KEY_E)

func verify_dialogue(w) -> void:
	var scenes:Dictionary=w.book
	var used:Dictionary={}
	var map:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(chapter.WAYS))
	for area in map.areas.values():
		for stop in area.legs:
			for variant in stop.get("options",[stop]):
				for key in [variant.scene,variant.get("exchange","")]+variant.get("after",[]):
					if key!="":used[key]=true
	check(used.size()==scenes.size(),"Unreachable dialogue")
	for scene in scenes:
		check(used.has(scene),"Unreachable scene "+scene)
		for row:Array in scenes[scene]:
			var key:String=row[2]
			check(not key.is_empty() and not declared.has(key),"Missing or repeated take "+scene)
			check(d.audio.performances.has(key),"Missing acting data "+key)
			if done:return
			var voice:Dictionary=d.audio.performances[key]
			var stream:AudioStream=load("res://voices/"+key+".ogg")
			check(stream!=null,"Could not load "+key)
			if done:return
			var seconds:=stream.get_length()
			check(absf(seconds-row[3])<.01,"Audio duration "+key)
			check(absf(seconds-voice.seconds)<.01,"Acting duration "+key)
			check(absf(voice.mouth.size()/24.-seconds)<.05,"Lip duration "+key)
			check(voice.speaker==row[0],"Wrong speaker "+key)
			declared[key]=seconds
			expected_seconds+=seconds
	print("AUDIO ",declared.size()," resources, ",expected_seconds," seconds in ",scenes.size()," scenes")

func verify_playing(row:Array,record:Dictionary) -> void:
	var key:String=row[2]
	if record.has(key):return
	var sound=d.audio
	check(sound.current_line==key and sound.speech.playing,"Speech did not start "+key)
	check(sound.speech.stream!=null and absf(sound.speech.stream.get_length()-row[3])<.01,"Clip timing "+key)
	record[key]=true

func pause_test(w,event:Dictionary) -> void:
	var key:String=event.mode
	w.suspend()
	if w.host_audio:check(w.host_audio.stream_paused,"Loop did not pause "+key)
	w.resume()
	if w.host_audio:check(not w.host_audio.stream_paused,"Loop did not resume "+key)
	var snap:Dictionary={}
	w.sample_activity(snap)
	check(snap.activity.mode==key and snap.activity.count==event.count,"Pause reset the activity "+key)
	suspensions[key]=true

func read_story(w) -> void:
	var journal_page=load("res://mithila/space/dandaka/record.gd").new()
	journal_page.open(d.hud,w)
	check(journal_page.memory==int(w.chosen.thread),"Journal overwrote the cloth")
	check(journal_page.cottage,"Seat missing in the journal")
	for j in journal_page.pages.size():
		var page:Dictionary=journal_page.pages[j]
		if page.scene not in ["fabric","trio","captains"] or page.lines.size()>2:continue
		journal_page.move_by(j-journal_page.cursor)
		journal_page.read_aloud()
		check(journal_page.playing==0 and journal_page.voice.playing,"No journal voice for "+page.scene)
		check(journal_page.voice.stream.resource_path.ends_with(str(page.lines[0][2])+".ogg"),"Journal voice mismatch")
		journal_page.stop_reading()
		memories[page.scene]=true
	check(memories.size()==3,"Missing story pages "+str(memories))
	journal_page.queue_free()

func drive(w,dt:float) -> void:
	w.test_move=true
	if scripted and declared.is_empty():
		verify_dialogue(w)
		if done:return
	if w.props.porter and w.props.porter.visible:
		max_grasp["timber"]=maxf(max_grasp.get("timber",.0),w.props.porter.error)
	if scripted and w.phase=="roam" and w.exchange.speaking:
		verify_playing(w.exchange.rows[w.exchange.slot],live_exchanges)
	phase_seconds[w.phase]=phase_seconds.get(w.phase,.0)+dt
	if w.phase=="activity":
		var task:String=w.tasks.mode
		by_task[task]=by_task.get(task,.0)+dt
		tries[task]=maxi(tries.get(task,0),w.tasks.attempts)
	prior_input=w.manual_move
	w.manual_move=Vector2.ZERO
	var key:String=w.area+"-"+str(w.leg)
	if not roundtrip.is_empty():
		check(key==roundtrip,"Reload changed the objective "+roundtrip+" to "+key)
		roundtrip=""
	if place!=w.area:
		if w.area==stop_before:
			print("PASS section before ",w.area," objectives=",amount," contacts=",max_grasp," service=",by_task)
			done=true
			d.quit_game()
			return
		place=w.area
		print("AREA ",place," saved=",d.profile.dandaka.get("area",""))
		check(d.profile.dandaka.area==place,"Arrival checkpoint")
		check(w.paths.clear_floor(w.at()),"Spawn in obstacle "+str(w.at()))
		check(w.view.actors.has(w.view.lead),"Missing player")
		if opening=="atri" and w.area!="atri":
			check(w.chosen.get("thread",-1)==(0 if east else 2),"Silk choice lost at "+place)
			if w.props.bench:check(w.props.bench.table.get_child_count()>=3,"Silk missing in cottage")
		if w.area in ["janasthana","trishira","khara"]:
			check(w.props.plate.plates.size()==4 and not w.props.plate.spent,"Missing fitted armour")
		for row in w.rows:
			for item in row.get("options",[row]):
				check(w.paths.clear_floor(Vector2(item.x,item.z)),"Blocked target "+item.title)
				if item.scene!="":check(w.book.has(item.scene),"Scene missing "+item.scene)
		segments[place]=true
	if journal and w.area=="homefire" and opening=="atri" and memories.is_empty():read_story(w)
	if maps and not papers.has(place) and w.phase=="roam" and w.interact_lock<=.0:
		papers[place]=true
		w.toggle_map()
		check(w.show_map,"Map did not open")
		w.guide.flip_map()
		check(w.guide.regional,"Regional map did not open")
		w.guide.flip_map()
		if w.options.size()>1:w.pin_route(1 if east else 0)
		else:w.toggle_map()
		check(not w.show_map,"Map did not close")
	if key!=prior and w.phase!="out":
		print("  ",key," ",w.target.title," ",w.phase," ",roundi(time))
		amount+=1
		goal=Vector2.INF
		prior=key
		checkpoint=time
		check(d.profile.dandaka.leg==w.rows[w.leg].step,"Objective not saved")
		check(w.hero.position.is_finite(),"Nonfinite foot position")
		if key=="khara-2":
			check(w.props.plate.spent,"Armour should be off")
			if not skip:check(false not in w.props.plate.broken,"Khara missed the fastening")
		var extra:bool=deep_reload and key in ["atri-3","agastya-3","dandaka-5","dandaka-6","dandaka-7","homefire-2","panchavati-3","janasthana-4","viradha-2","torrent-3","khara-4"]
		if (reloads and w.leg==1 or extra) and not resumed.has(key):
			resumed[key]=true
			roundtrip=key
			var id:String=d.profile.path
			var disk=load("res://scripts/profile.gd").new()
			disk.restore(true,true)
			check(disk.path==id,"Test path mismatch")
			for field in d.profile.dandaka:
				var before=d.profile.dandaka[field]
				var after=disk.dandaka.get(field)
				if before is float and after is float:check(is_equal_approx(before,after),"Save precision "+field)
				else:check(before==after,"Save field mismatch "+str([field,before,after]))
			check(disk.ayodhya.area=="regency","Ayodhya overwritten")
			check(disk.pilgrimage.area=="ford","Mithila overwritten")
			d.profile.dandaka=disk.dandaka
			chapter.begin(d)
			return
	if time-checkpoint>148.:
		var state:Dictionary={}
		w.sample_activity(state)
		fail("No progress at "+str([w.phase,w.at(),w.target_point,w.distance,state]))
		return
	match w.phase:
		"scene":
			if scripted:verify_playing(w.lines[w.line],live_lines)
			sessions[w.passage]=true
			if skip and w.line_clock>.13:press(w,KEY_F)
		"roam":
			var row:Dictionary=w.options[-1] if east else w.options[0]
			var p:=Vector2(row.x,row.z)
			if w.at().distance_to(p)<=w.REACH-.28:
				if w.interact_lock<=.0:press(w,KEY_E)
			else:move(w,p,dt)
		"activity":play(w)
		"out":pass
		_:fail("Unknown phase "+w.phase)

func finish() -> void:
	if opening==chapter.AREAS[0]:
		for mode in ["silk","bough","timber","oath","soar","snare","tracks","seat","steel","grip","intercept","flank","commanders","captains","barrage","mace","last","knots" if not east else "reeds","fordstone" if east else "fordrope"]:
			check(encounters.has(mode),"Missed routed encounter "+mode)
		for pair in max_grasp:
			if pair.begins_with("seat") or pair.begins_with("snare") or pair.begins_with("intercept") or pair=="silk":
				check(max_grasp[pair]<.013,"Loose contact "+pair+" "+str(max_grasp[pair]))
		if scripted and not skip:
			var omitted:=["dandaka-reedbed-0","dandaka-highpath-0"] if east else ["dandaka-shingle-0","dandaka-lowpath-0"]
			for key in declared:
				check(live_lines.has(key) or live_exchanges.has(key) or key in omitted,"No playback "+str(key))
			check(heard.size()>=9,"Missing Dandaka effect "+str(heard))
			check(impact_groups.get("storm",0)==5000,"The five thousand never fell")
		if done:return
	done=true
	var save:Dictionary=d.profile.dandaka
	var reached:int=save.solved.visits.size()
	var expected:int=chapter.AREAS.size()-chapter.AREAS.find(opening)
	if save.area!=chapter.END or reached!=expected:
		print("FAIL end ",save.area," places=",reached)
		quit(1)
		return
	print("PASS objectives=",amount," places=",reached," encounters=",encounters.size()," scenes=",sessions.size()," restore=",resumed.size()," checks=",checks," time=",time," active=",save.play," film=",save.film," ticks=",ticks)
	if journal:print("JOURNAL ",memories," paused=",suspensions)
	print("CHOICES ",save.choices)
	print("PHASES ",phase_seconds)
	print("COMBAT AND OTHER ACTIVITIES ",by_task)
	print("RETRIES ",tries)
	if scripted:
		print("LIVE ",live_lines.size()," scene lines, ",live_exchanges.size()," walking lines")
		var other_paths:=[]
		for line in declared:
			if not live_lines.has(line) and not live_exchanges.has(line):other_paths.append(line)
		print("OTHER ROUTES ",other_paths if other_paths.size()<11 else other_paths.size())
	print("CONTACT ",max_grasp)
	print("ARROWS ",impact_groups)
	if scripted:print("FX ",heard)
	print("CARTS ",carts," aimed shots=",viewed.size())
	if visited:revisit(save)
	else:d.quit_game()

func revisit(save:Dictionary) -> void:
	revisiting=true
	done=false
	hash_before=FileAccess.get_sha256(d.profile.path)
	initial_save=save.duplicate(true)
	chapter.VISITS.open(d)
	for id in chapter.AREAS:
		if not segments.has(id):continue
		chapter.VISITS.start(d,id)
		check(not d.campaign_save and d.walk.area==id,"Revisit moved the campaign")
		var frames:=0
		while not d.walk.ready_to_play and frames<9800:
			await process_frame
			OS.delay_msec(4)
			d.focused=true
			d._process(.033)
			frames+=1
		check(d.walk.ready_to_play,"Revisit load timeout "+id)
		if done:return
		check(d.walk.leg==0,"Revisit did not start at the beginning")
		check(d.walk.chosen==initial_save.solved.visits[id].choices,"Choice restored at wrong point")
		if d.walk.phase=="scene":press(d.walk,KEY_F)
		d.walk.checkpoint()
		check(FileAccess.get_sha256(d.profile.path)==hash_before,"Revisit changed disk")
		check(d.profile.dandaka==initial_save,"Revisit changed profile")
		if done:return
	print("REVISIT PASS ",segments.size()," places, ",checks," total checks")
	done=true
	d.quit_game()
