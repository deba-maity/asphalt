extends SceneTree
# Record the final chapter skinning transforms, including secondary motion.
# The binary sidecar is for offline scans of moving surfaces. No game assets
# or save slots are modified by this test.
const Actor=preload("res://mithila/space/performer.gd")
const Files=preload("res://mithila/space/assets.gd")
const BOUNDS=Rect2(-42.,-42.,84.,84.)
var frames: FileAccess
var capture: Dictionary
var output: String
var cache: Dictionary={}
var fps_values: PackedStringArray
var role: String
var issues:=0

func _initialize() -> void:
	call_deferred("test")

func record(actor: Actor,scene: String,dt: float,t: float) -> void:
	var pose:=PackedVector3Array()
	var rig:=actor.rig
	for i in rig.get_bone_count():
		var tm:=rig.get_bone_global_pose(i)*rig.get_bone_global_rest(i).affine_inverse()
		for p: Vector3 in [tm.basis.x,tm.basis.y,tm.basis.z,tm.origin]:
			if not p.is_finite():issues+=1
			pose.append(p)
	var swing: Array=[]
	for angle in actor.finery.sway:
		swing.append([angle.x,angle.y])
		if angle.length()>.63:issues+=1
	var ref:=str(scene)
	if not capture.skeleton.has(ref):
		var names: Array=[]
		for i in rig.get_bone_count():names.append(str(rig.get_bone_name(i)))
		capture.skeleton[ref]=names
	var offset:=frames.get_position()
	frames.store_buffer(pose.to_byte_array())
	var correction: Array=[]
	if actor.reach:
		for arm in actor.reach.arms:
			correction.append([arm.angle,arm.extra])
	capture.samples.append([scene,actor.motion,t,dt,offset,swing,correction])

func walk(actor: Actor,rate: int) -> void:
	var dt:=1./float(rate)
	var opening:={"rama":2,"lakshmana":0,"vishvamitra":1}
	var dialogue_line:int=opening.get(role,2)
	var speech: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))["road-"+str(dialogue_line)]
	for i in 11*rate:
		var t:=float(i)*dt
		var wish:=Vector3.ZERO
		if t>.52 and t<2.01:wish=Vector3(.02,0.,1.85)
		elif t>=2.01 and t<3.45:wish=Vector3(-1.3,0.,2.9)
		elif t>4.0 and t<5.7:wish=Vector3(.12,0.,-1.6)
		elif t>6.02 and t<7.45:wish=Vector3(2.75,0.,.74)
		elif t>7.95 and t<9.31:wish=Vector3(-1.22,0.,-.35)
		var speaking:=opening.has(role) and t>.64 and t<(.64+float(speech.seconds)+.57)
		actor.spoken_line=dialogue_line if speaking else -1
		var gaze:=actor.to_global(Vector3(1.88*sin(3.46*t),1.73+.24*sin(1.67*t),2.1))
		actor.walk(wish,dt,BOUNDS,t,speech if speaking else {},maxf(.0,t-.64),gaze)
		record(actor,"road",dt,t)
		if role in ["ketu","malini"]:capture.samples[-1].append(fposmod(actor.gait_phase-actor.pace_offset,1.)*1.28187192)

func performance(actor: Actor,scene: String,rate: int) -> void:
	var dt:=1./float(rate)
	var takes: Array=[actor.rest_clip,actor.pace_clip]
	if role=="rama":
		if scene=="janaka":
			takes.append_array(["chapter/Answer","chapter/CeremonialLift","chapter/ReturnTheBow"])
		if scene=="wedding":takes.append_array(["promise/Word","chapter/TakeHand"])
	if role=="lakshmana":
		takes.append("promise/Listen" if scene=="janaka" else "promise/Salute")
	if role in ["janaka","dasharatha"]:
		if scene=="janaka":
			takes=["promise/RestElder","promise/PaceElder"]
			if role=="janaka":takes.append_array(["chapter/RestJanaka","chapter/Welcome","chapter/KeepTheBow","chapter/WitnessJanaka"])
			else:takes.append("promise/Father")
		if scene=="wedding":
			takes=["promise/WitnessElder","promise/Blessing" if role=="janaka" else "promise/GatherHands"]
	if role=="ketu":
		takes=["promise/RestDrummer","promise/PaceDrummer","promise/Pulse","promise/Pulse","promise/RestDrummer"]
	if role=="malini":
		takes=["promise/RestPiper","promise/PacePiper","promise/Reed","promise/Reed","promise/RestPiper"]
	if role=="sita" and scene=="wedding":
		takes.append_array(["promise/Promise","promise/VowSita","chapter/GiveHand"])
	var clock:=.0
	for clip: String in takes:
		if not actor.player.has_animation(clip):continue
		var span:=minf(actor.player.get_animation(clip).length,12.)
		for i in ceili(span*rate):
			var t:=i*dt
			var gaze:=Vector3(1.5*sin(1.2*clock),1.69+.17*cos(3.71*t),1.4)
			actor.acting(clip,dt,t,clock,{},.0,"warm",gaze)
			record(actor,scene,dt,clock)
			if role in ["ketu","malini"]:capture.samples[-1].append(t)
			clock+=dt

# Rama's chapter gestures are full animation clips. The road question
# additionally overlays the arm action on the player's real stride.
func rama_delivery(actor:Actor,scene:String,rate:int,interrupt:bool) -> void:
	var voices:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var blocking:=preload("res://mithila/space/promise/blocking.gd")
	var clock:=.0
	var dt:=1./rate
	var total:=0
	for key:String in voices:
		var voice:Dictionary=voices[key]
		if str(voice.speaker).to_lower()!="rama" or not actor.face_acting.atlas.has(voice.key):continue
		var slug:=key.trim_prefix("promise").get_slice("-",0)
		var slot:=key.get_slice("-",1).to_int()
		var room:="road" if slug=="road" else ("wedding" if slug in ["vow","wedding"] else "janaka")
		if room!=scene:continue
		var actions:Array=blocking.ACTING.get(slug,[])
		var clip:String=actions[slot] if slot<actions.size() else "promise/Answer"
		if slug=="janaka":clip="chapter/Answer"
		if room=="wedding":clip="promise/Word"
		if not actor.player.has_animation(clip):clip=actor.rest_clip
		var length:float=actor.player.get_animation(clip).length
		var duration:float=voice.seconds
		var exit_at:=duration*(.514 if interrupt else 1.)+.32
		for i in range(-roundi(rate*.26),ceili(rate*(exit_at+.76))):
			var t:=float(i)*dt
			var talking:=t>=.0 and t<exit_at
			var focus:=actor.to_global(Vector3(1.31*sin(clock*1.59),1.65+.09*sin(t*3.1),1.68))
			var at:=clampf(t,.0,duration+.32)
			var line:Dictionary=voice if talking else {}
			if room=="road":
				actor.spoken_line=slot if talking else -1
				var walk:=Vector3(.68,.0,1.44) if interrupt else Vector3.ZERO
				actor.walk(walk,dt,BOUNDS,clock,line,at,focus)
			else:
				var position:=length*clampf(at/maxf(1.,duration),.0,1.)
				actor.acting(clip if talking else actor.rest_clip,dt,position if talking else clock,clock,line,at,
					"tender" if room=="wedding" else "warm",focus,not talking)
			record(actor,scene,dt,t)
			capture.samples[-1][1]="take/"+key
			clock+=dt
		total+=1
	print("RAMA_LINES ",scene," ",total," skipped ",interrupt)
	if total==0:issues+=1

func delivery(actor:Actor,scene:String,rate:int,interrupt:bool) -> void:
	if role=="rama":
		rama_delivery(actor,scene,rate,interrupt)
		return
	var voices:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	var dt:=1./float(rate)
	var current:=.0
	var total:=0
	for key:String in voices:
		var voice:Dictionary=voices[key]
		if not actor.phrases.available(voice):continue
		if str(voice.speaker).to_lower()!=role:
			issues+=1
			continue
		var rest:=actor.rest_clip
		if role in ["janaka","dasharatha"]:
			if key.begins_with("promise"):rest="promise/RestElder"
			actor.pace_clip="promise/PaceElder"
			if key=="promisevow-0":rest="promise/Blessing"
		var duration:float=float(voice.seconds)
		var limit:=duration+.32
		if interrupt:limit*=.61
		var active:=false
		for i in range(-roundi(rate*.28),ceili((limit+.71)*rate)):
			var t:=float(i)*dt
			var speaking:=t>=0. and t<limit
			var offset:=Vector3(.42*sin(current),1.68+.047*cos(3.1*t),1.5)
			var line:Dictionary=voice if speaking else {}
			var speech:=clampf(t,.0,duration+.32)
			var target:=actor.to_global(offset)
			if interrupt and t<minf(.77,limit*.67):
				actor.walk(Vector3(.36,.0,1.3),dt,BOUNDS,current,line,speech,target)
			else:
				if actor.travelling:
					actor.stop()
					actor.travelling=false
				if rest=="promise/Blessing":
					actor.acting(rest,dt,maxf(.0,t)*6./(duration+.32),current,line,speech,"tender",target)
				else:actor.acting(rest,dt,current,current,line,speech,"warm",target,true)
			if actor.phrases.influence>.53:active=true
			record(actor,scene,dt,t)
			capture.samples[-1][1]="take/"+key
			if role=="ketu":
				var bob:=.0115*cos(TAU*(actor.gait_phase-actor.pace_offset)*2.) if actor.travelling else .0
				capture.samples[-1].append(t)
				capture.samples[-1].append(bob)
			current+=dt
		if not active or not actor.phrases.signature.is_empty():issues+=1
		total+=1
	print("LINES ",total," skipped ",interrupt)
	if total!=actor.phrases.phrases.size():issues+=1

func strikes(actor:Actor,scene:String,rate:int)->void:
	var cue=preload("res://mithila/space/promise/rounds.gd").new()
	var clip:="promise/Reed" if role=="malini" else "promise/Pulse"
	var dt:=1./rate
	cue.mode="search"
	for tempo:float in [.995,1.032,1.085]:
		cue.call_rate=tempo
		cue.call_time=.0
		for i in range(-ceili(rate*.45),ceili(rate*1.12)):
			var t:=float(i)*dt
			cue.call_time=.0 if t>=.0 else -10.
			cue.clocks=t if t>=.0 else 2.35+t
			cue.drum=2.35-t if t>=.0 else -t
			var at:float=cue.music_time(role)
			actor.acting(clip,dt,at,cue.clocks,{},.0,"warm",Vector3.INF,true)
			record(actor,scene,dt,t)
			capture.samples[-1].append(at)
			capture.samples[-1].append(tempo)
	cue.mode="dance"
	for i in ceili(4.4*rate):
		var t:=float(i)*dt
		cue.clocks=t
		cue.last_note=floori(t/.55)
		cue.tune_clock=cue.last_note*.55
		cue.sample=0
		var at:float=cue.music_time(role)
		actor.acting(clip,dt,at,t,{},.0,"warm",Vector3.INF,true)
		record(actor,scene,dt,t)
		capture.samples[-1][1]="score/"+clip.get_file()
		capture.samples[-1].append(at)
		capture.samples[-1].append(1.)

func circle(actor:Actor,rate:int) -> void:
	var scene:=preload("res://mithila/space/promise/vows.gd").new()
	var dt:=1./rate
	for i in 11*rate:
		var t:=dt*float(i)
		scene.walk_round(actor,role,dt,t,31.+t)
		record(actor,"wedding",dt,t)
		capture.samples[-1][1]="round/"+actor.motion.get_slice("/",1)

# Guest studies use the cast skeleton but no facial expression layers.
# The artist can inspect every joint, including the sari and hair supports.
# Pause at the latch, then let the string retreat before a full draw.
# Elapsed time and animation time diverge while the player releases Lift.
func draw(actor:Actor,scene:String,rate:int) -> void:
	const Bow=preload("res://scripts/ceremonial_bow.gd")
	var dt:=1./rate
	var t:=.0
	var elapsed:=.0
	var latched:=-1.
	var speed:=.0
	while elapsed<13.:
		elapsed+=dt
		if t>=Bow.BREAK:
			t+=dt
		else:
			var upper:=latched<.0
			var held:=upper or (elapsed-latched>.95 and elapsed-latched<1.64) or elapsed-latched>2.95
			var weight:=smoothstep(.53,1.09,t)*(1.-smoothstep(1.35,1.83,t)) if upper else smoothstep(2.30,3.10,t)
			speed=move_toward(speed,1.065-.29*weight if held else -.79,dt*(6.9 if held else 8.8))
			t=clampf(t+speed*dt,.0 if upper else Bow.LATCH,Bow.LATCH if upper else Bow.BREAK)
			if upper and t>=Bow.LATCH:
				speed=.0
				latched=elapsed
		if t>Bow.END:return
		actor.pose("chapter/CeremonialLift",t,.18)
		actor.take_weight(smoothstep(2.19,3.07,t)*(1.-smoothstep(Bow.BREAK,Bow.BREAK+.08,t)),elapsed)
		var gaze:=actor.to_global(Vector3(.11,.61,.49)).lerp(actor.to_global(Vector3(.02,1.51,4.15)),smoothstep(.79,1.96,t))
		actor.finish_pose(dt,elapsed,{},.0,"alarm" if t>=Bow.BREAK else "resolve",gaze)
		record(actor,scene,dt,t)
	issues+=1

func company(actor:Actor,scene:String) -> void:
	var library:Dictionary={
		"malini":[[0,"Call",[.34,.627,.917,1.32]],[3,"Salute",[.534,1.11,1.636,2.08]],[6,"Raise",[.134,.448,.738,1.226]]],
		"lakshmana":[[1,"Answer",[.214,.611,.996,1.613]],[2,"RestElder",[.291,1.435,2.429,4.12]],
			[4,"Indicate",[.43,.731,1.038,1.681]],[5,"Listen",[.395,1.36,2.459,4.617]]]}
	for item:Array in library[role]:
		var clip:String="promise/"+str(item[1])
		for t:float in item[2]:
			actor.pose(clip,t,.0)
			actor.finish_pose(.182,t,{},.0,"warm",Vector3.INF)
			record(actor,scene,.182,t)
			capture.samples[-1][1]=str(item[0])

func test() -> void:
	var args:=OS.get_cmdline_user_args()
	role=args[0]
	output=args[1]
	fps_values=args[2].split(",")
	frames=FileAccess.open(output+".bin",FileAccess.WRITE)
	capture={"identity":role,"skeleton":{},"samples":[]}
	for scene: String in args[3].split(","):
		for path in Files.files(role,scene)+[Files.MOTION,Files.DIALOGUE,Files.ROAD_QUESTION,Files.ROAD_STRIDE]:
			if not cache.has(path):cache[path]=load(path)
		for rate in fps_values:
			var actor:=Actor.new()
			root.add_child(actor)
			actor.assemble(role,scene,cache)
			if role in ["ketu","malini"]:
				actor.chaperone=true
				actor.pace_offset=.37
			var first: int=capture.samples.size()
			if args.size()>4 and args[4]=="company":company(actor,scene)
			elif args.size()>4 and args[4]=="strikes":strikes(actor,scene,int(rate))
			elif args.size()>4 and args[4]=="circle":circle(actor,int(rate))
			elif args.size()>4 and args[4]=="draw":draw(actor,scene,int(rate))
			elif args.size()>4:delivery(actor,scene,int(rate),args[4]=="interrupt")
			elif scene=="road":walk(actor,int(rate))
			else:performance(actor,scene,int(rate))
			print("TEST ",role," ",scene," ",rate," Hz ",capture.samples.size()-first," samples ",actor.finery.labels)
			actor.free()
	frames.close()
	var index:=FileAccess.open(output+".json",FileAccess.WRITE)
	index.store_string(JSON.stringify(capture))
	index.close()
	print("TEST FINISHED ",capture.samples.size()," frames, ",issues," issues")
	quit(1 if issues else 0)
