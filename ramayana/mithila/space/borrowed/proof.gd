extends "res://mithila/space/borrowed/excursion.gd"

# The scene is reconstructed from the witnesses. The tracks, the strip of
# cloth and the other field signs are invented clues, not a second visit to
# the gate by Rama. Nothing the player picks changes Vibhishana's account.
const WEST=preload("res://mithila/space/borrowed/sally.gd")
const TRACE=preload("res://mithila/space/borrowed/proof_traces.gd")
const CLUES:=["prints","cloth","wheel","scent"]
const AT:=TRACE.AT
const LANDMARKS:=["The causeway","The thorn tree","The gate","A fallen basket"]
const DETAILS:=[
	["Great strides","Inside the ruts","Heavy heel"],
	["The knot","The red cloth","Broken twig"],
	["Repaired rim","Scattered nails","The gouge"],
	["Fresh grain","Warm ash","Sesame oil"]]
const CLUE_PICKS:=[1,0,2,2]
const TESTS:=[
	"We saw the woman climb into the car. Where did she step?",
	"I thought the wind had torn her cloth on the thorns.",
	"The left wheel dragged. Where did the car turn?",
	"What was the runner carrying away from the gate?"]
const FOUND:=[
	"Feet on both sides. Between the ruts the dust is smooth.",
	"That strip was tied to the branch. Someone wanted me to find it.",
	"The gouge crosses our prints. He took the road behind us after we moved.",
	"Oil and grain for an offering. The oil spilled towards the wood."]
const REMINDERS:=[
	"The soldiers walked beside it. Look where she would have stepped.",
	"Look at the way the cloth is fastened.",
	"Find the deepest cut. Follow it over our tracks.",
	"There is a trail from the basket all the way to the trees."]
const RECALL:=[
	["He showed us a woman","She stepped on the ground","He carried her through the wood"],
	["The branch caught her dress","She left a sign for us","Someone put the cloth there"],
	["He fled to the palace","He used the road we cleared","He came back to fight"]]
const RECALL_RIGHT:=[0,2,1]
const CALLOUTS:=["What did Hanuman actually see?","What can the knot tell us?","What happened when our men withdrew?"]
const EXIT:=TRACE.EXIT
const SITES:=TRACE.SITES
const PLACES:=["The banyan","Lanka","The wounded"]
const PATH_NAMES:=["Angada","Hanuman","Jambavan"]
const PATHS:=["ridge","hollow","bank"]
const STRATEGIES:=["Over the ridge. I can warn you when the watch changes.","Below the roots. I will draw their spears.","Along the bank. I know the ground the horses cannot use."]
var rows_seen:=[]
var frames:=[]
var boards:=[]
var selected:=0
var reading:=false
var waiting:=false
var wrong:=0
var looked_at:=-1
var cards:=[]
var episode:=0
var cooldown:=.0
var darken:=.0
var track_index:=-1
var choice_seen:=false
var next_start:=Vector2.ZERO
var table:Node3D
var harness:Node3D
var allies:=[]
var trail_end:=false
var slips:=0
var yes:=false
var tree:MeshInstance3D
var prince
var examiner
var waterline:=[]
var marker_count:=0

func setup() -> void:
	lead("hanuman" if mode in ["track","escape"] else "lakshmana",Vector2(.0,-15.113) if mode=="escape" else Vector2(.0,1.417),4.867)
	area_rect=Rect2(-15.,-17.4,30.,36.)
	if mode in ["compare","supply"]:WEST.council(stage,base,mode)
	else:WEST.approach(stage,false,false)
	match mode:
		"track":
			make_signs()
			for i in 4:spot(CLUES[i],AT[i],LANDMARKS[i],2.112,1.471)
			choose(2 if w.chosen.get("vii_watch")=="gates" else 0)
			speak("Hanuman","I will show you where I stood. This is what the ground looked like.",4.117)
		"compare":
			actor_at("hanuman",Vector2(-1.081,-.971),.618)
			examiner=actor_at("pilot",Vector2(1.196,-.731),-.618)
			WEST.WAR.tyre(stage,base+Vector3(.963,.013,.316),1)
			kit.bowl(stage,base+Vector3(-.851,.0,.108))
			steering=false
			ready_question()
		"escape":
			rotation=PI
			ahead=Vector2.DOWN
			person.rotation.y=.0
			draw_tracks()
			next_lane()
		"errand":
			actor_at("pilot",Vector2(-2.41,2.634),2.73)
			actor_at("hanuman",SITES[2],.0)
			actor_at("angada",SITES[1],.0)
			tree=w.props.part("shyama",stage,world(SITES[0]),1.117,false)
			tree.scale=Vector3.ONE*1.321
			TRACE.runner(stage,base)
			for j in 3:
				var loc:Vector2=SITES[j]
				spot("way"+str(j),loc,PLACES[j],2.693,1.873)
				boards.append(WEST.WAR.standard(stage,world(loc+Vector2(1.121,-1.367)),YARD.SIDE[j]))
			selection=1
			choose(1)
			speak("Vibhishana","Find the runner’s road. It will lead us to the rite.",3.826)
		"supply":
			var q_array:=[Vector2(-4.618,-3.41),Vector2(.171,-5.681),Vector2(4.819,-3.127)]
			for j in 3:
				var id:String=PATH_NAMES[j].to_lower()
				actor_at(id,q_array[j])
				spot(id,q_array[j],PATH_NAMES[j],2.072,2.14)
				WEST.WAR.standard(stage,world(q_array[j]+Vector2(.731,-1.723)),YARD.SIDE[j])
			choose(1)

func make_signs() -> void:
	frames=TRACE.study(stage,base)
	boards=TRACE.ORIGINS

func draw_tracks() -> void:
	var forks:=TRACE.chase(stage,base,feet)
	for i in EXIT.size():
		spot("rut"+str(i),EXIT[i],"Wheel marks",1.746,1.17,false)
		spot("prints"+str(i),forks[i],"Boot prints",1.642,1.17,false)

func next_lane() -> void:
	trail[episode*2].active=true
	trail[episode*2+1].active=true
	choose(episode*2+(1 if episode in [1,2,4] else 0))

func ready_question() -> void:
	reading=true
	selected=1
	wrong=0
	yes=false
	cards=RECALL[episode]
	looked_at=[0,1,2][episode]
	hold_time=.249
	speak("Vibhishana",FOUND[looked_at],4.06)

func pose(dt:float,axis:Vector2) -> void:
	cooldown=maxf(.0,cooldown-dt)
	darken=maxf(.0,darken-dt)
	if reading:
		read_time=maxf(.0,read_time-dt)
		hold_time=maxf(.0,hold_time-dt)
		if absf(axis.x)<.222:swayed=false
		elif absf(axis.x)>.446 and not swayed:
			swayed=true
			selected=wrapi(selected+int(signf(axis.x)),0,3)
		var look:=Vector3.ZERO
		if mode=="track":
			var obj:Node3D=frames[looked_at]
			var point_here:Vector3=obj.to_global(boards[looked_at][selected])
			look=point_here.lerp(obj.position+Vector3.UP*(.82 if looked_at==1 else .121),.243)
			var eye:=look+Vector3(-.397,.719 if looked_at==1 else 1.886,1.823)
			frame(eye,look,42.,dt)
			walking(dt,"crouch",look)
		else:
			present(dt)
			frame(base+Vector3(2.48,2.186,3.347),base+Vector3(.031,1.038,-.483),43.,dt)
		if waiting and read_time<=.0:leave_evidence()
		return
	trek(dt,axis)
	if mode=="supply":
		for j in 3:
			var leader=standing[PATH_NAMES[j].to_lower()]
			var target:Vector3=person.position-leader.position
			leader.rotation.y=lerp_angle(leader.rotation.y,atan2(target.x,target.z),1.-exp(-8.*dt))
			leader.play(elapsed,dt,"talk" if choice_seen and j==picked else "idle",world(feet,1.51))
		if choice_seen and (not near or track_index!=picked):choice_seen=false
	elif mode=="errand":
		var witness=standing.pilot
		witness.acting(witness.rest_clip,dt,elapsed,w.clock,{},.0,"resolve",world(feet,1.26),true)
		for id in ["angada","hanuman"]:standing[id].play(elapsed,dt,"idle",world(feet,1.41))
	if mode=="escape" and near and picked%2==0:interact(picked)
	walking(dt)
	chase(dt)

func check_card() -> void:
	if hold_time>.0:return
	if waiting:
		leave_evidence()
		return
	var right:int=CLUE_PICKS[looked_at] if mode=="track" else RECALL_RIGHT[episode]
	if selected!=right:
		wrong+=1
		darken=.234
		speak("Hanuman" if mode=="track" else "Vibhishana",REMINDERS[looked_at] if mode=="track" else FOUND[looked_at],3.611)
		return
	if mode=="track":
		rows_seen.append(CLUES[looked_at])
		var name:="Hanuman"
		if looked_at==1 and w.chosen.get("vii_private","brother")=="earth":
			speak(name,"She told me of a mark of red earth. This is cloth tied to a branch.",4.133)
		else:speak(name,FOUND[looked_at],3.761)
	else:
		speak("Lakshmana",["He offered us an image. We never saw her step down.","He wanted us to find the cloth.","He was waiting for the road to clear."][episode],2.933)
	waiting=true
	hold_time=.527
	w.impact("march",-16.,1.327)

func leave_evidence() -> void:
	waiting=false
	reading=false
	cut=true
	read_time=.0
	if mode=="compare":
		episode+=1
		if episode==3:
			w.chosen.ix_memory="earth" if w.chosen.get("vii_private")=="earth" else "brother"
			finish()
		else:ready_question()
		return
	steering=true
	arrive(looked_at)
	if rows_seen.size()==4:
		w.chosen.ix_message=rows_seen[0]
		w.chosen.ix_signs=rows_seen.duplicate()
		finish()

func decide() -> void:
	if reading:check_card()
	else:super.decide()

func interact(i:int) -> void:
	if cooldown>.0:return
	match mode:
		"track":
			cancel_path()
			steering=false
			reading=true
			looked_at=i
			cards=DETAILS[i]
			hold_time=.263
			read_time=.0
			selected=0 if i!=1 else 1
			wrong=0
			cut=true
		"escape":
			if i%2:
				speak("Hanuman","Boot prints. The soldiers went back to the gate on foot. Where are the wheels?",4.439)
				slips+=1
				choose(episode*2)
				return
			trail[episode*2+1].active=false
			arrive(i)
			episode+=1
			if episode==EXIT.size():
				w.chosen.ix_runner=slips
				finish()
			else:
				next_lane()
				if episode==2:speak("Hanuman","The axle left a scar straight across my own tracks.",3.446)
		"errand":
			if i==0:
				w.chosen.ix_road="banyan"
				finish()
			else:
				speak("Angada" if i==1 else "Hanuman","He turned away from Lanka. Only soldiers went back." if i==1 else "The jars here held water. Look for a trail of oil.",3.861)
				arrive(i)
				cooldown=.273
		"supply":
			if choice_seen and i==track_index:
				w.chosen.ix_path=PATHS[i]
				w.chosen.ix_assist=PATH_NAMES[i].to_lower()
				finish()
			else:
				cooldown=.486
				choice_seen=true
				track_index=i
				speak(PATH_NAMES[i],STRATEGIES[i],4.93)
				cancel_path()

func point(p:Vector2) -> void:
	if not reading:
		super.point(p)
		return
	selected=clampi(int(p.x*3./w.size.x),0,2)
	act()

func alternate() -> void:
	if reading and not waiting:
		selected=wrapi(selected+1,0,3)
		return
	super.alternate()

func secondary() -> String:
	if reading:return "" if waiting else "Look across"
	return super.secondary()

func advice() -> String:
	match mode:
		"track":return TESTS[looked_at] if reading else "Follow Hanuman’s account. Inspect the four signs."
		"compare":return CALLOUTS[mini(episode,2)]
		"escape":return "Reconstruct the chariot’s path by following both wheel ruts."
		"errand":return "Find a trail of spilled oil leading away from the city."
	return "Ask the captains about their routes. Choose one to lead."

func prompt() -> String:
	if hold_time>.0:return ""
	if reading:return "Continue" if waiting else "Mark" if mode=="track" else "Answer"
	if not near:return "Approach"
	if mode=="supply":return "Go together" if choice_seen else "Ask"
	return "Inspect" if mode=="track" else "Trace"

func draw(g) -> void:
	if reading:
		for j in 3:
			var p:=Vector2(g.size.x*(j+.5)/3.,g.size.y*.652)
			var width:=minf(g.size.x*.313,384.)
			var label_box:=Rect2(p-Vector2(width*.5,29.),Vector2(width,58.))
			var tint:=Color("8b3a2bdd") if darken>.0 and j==selected else Color("584127e9") if j==selected else Color("161616e1")
			g.draw_rect(label_box,tint)
			var right:int=CLUE_PICKS[looked_at] if mode=="track" else RECALL_RIGHT[episode]
			if j==selected or wrong>=2 and right==j:g.draw_rect(label_box,g.GOLD,false,2.)
			g.text_ink(cards[j],p+Vector2(.0,7.),19,g.GOLD if j==selected else g.CREAM,width-16.,true)
		if read_time>.0:g.speech(teller,report)
	else:super.draw(g)
	var n:=4 if mode=="track" else 3 if mode=="compare" else 5 if mode=="escape" else 0
	for i in n:
		var count:=rows_seen.size() if mode=="track" else episode
		g.diamond(Vector2(g.size.x*.5+24.*(i-(n-1)*.5),g.size.y*.737),6.,g.GOLD if i<count else g.CREAM)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.reading=reading
	data.waiting=waiting
	data.episode=episode
	data.looked_at=looked_at
	data.selected=selected
	data.seen=rows_seen
	data.discuss=choice_seen
