extends RefCounted

# Hanuman listens before he gives away the refuge. What he noticed on
# the path determines how he questions the two men and earns an answer.
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const START:=Vector3(-31.,.0,26.)
const NEAR:=Vector3(.0,.0,1.61)
const WATCH:=["Their bows","Bark cloth","Their gaze"]
const QUESTIONS:=["Who sent you?","Why bark?","Who is lost?"]
const TRUST:=["Unstrung bows","A kept promise","The lost wife"]
const SUM:=[
	["Hanuman","You saw me on the path and kept your bows at rest."],
	["Hanuman","You gave up a kingdom to keep a promise. I know a king who would value such friends."],
	["Hanuman","One of you watches the ground for her tracks. The other watches his brother’s face."]]
const HINTS:=[
	["Hanuman","A king could arm his best archers with those bows. Yet neither has an arrow on the string."],
	["Hanuman","They wear bark, like men who have left their homes behind."],
	["Hanuman","One searches the path. The younger one keeps looking at his face."]]
const TALK:=[
	[["Hanuman","Two bows like these, and no one marching behind you. Who sent you to Pampa?"],
	["Lakshmana","No one sent us against your people. This is Rama, son of Dasharatha. I am Lakshmana, his younger brother."]],
	[["Hanuman","The marks of princes, the dress of ascetics. How did you come to wear bark?"],
	["Lakshmana","Our father gave his word. Rama left the kingdom to keep it. I followed him."],
	["Rama","Sita chose to follow me too."]],
	[["Hanuman","Your eyes are on every track by the lake. Whom do you hope to find?"],
	["Lakshmana","Ravana took Sita away. Jatayu gave his life trying to save her."],
	["Rama","Kabandha told us to seek the help of Sugriva."]]]
const OPENING:=[
	["Hanuman","Sugriva saw two men on the shore. He fears his brother has sent them to kill him."],
	["Hanuman","A pilgrim can approach where a warrior cannot."]]
const REVEAL:=[
	["Hanuman","I am Hanuman, a minister of Sugriva. My king is in exile too."],
	["Rama","Lakshmana, hear how he speaks. Not one word wasted. Our search has brought us to a friend."],
	["Hanuman","Leave the narrow paths to me. I will carry you to Rishyamuka."]]
var w
var mode:=""
var state:=""
var age:=.0
var t:=.0
var origin:=START
var mover
var rama
var brother
var hands:=HANDS.new()
var phase:=""
var words:Array=[]
var index:=0
var after:=""
var selected:=0
var complete:Array[int]=[]
var next_select:=.0
var held:=false
var last_label:=""
var watching:=Vector3.ZERO
var stepping:=false
var walk_to:=Vector3.ZERO
var assist:=false
var hidden:=false
var hanuman
var crossing
var closeup:=false
var planted:=false
var retreat:=.0
var previous:=""
var spoken:=0
var stopped:=false
var waiting:=false
var open_hand:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=which
	if w.area=="rishyamuka":
		crossing=load("res://mithila/space/borrowed/rockpath.gd").new()
		crossing.begin(w,which)
		return
	rama=w.view.actors.rama
	brother=w.view.actors.lakshmana
	mover=w.view.actors.ascetic
	w.tasks.speak_as(mover,"Hanuman")
	for id in ["rama","lakshmana","ascetic"]:
		w.view.actors[id].show()
		w.view.actors[id].walk_clearance=null
	if mode=="monkey_reveal":origin=Vector3(-28.,.0,17.)
	rama.position=origin+Vector3(-.794,.0,-.52)
	brother.position=origin+Vector3(.772,.0,-.482)
	mover.position=origin+NEAR
	mover.rotation.y=PI
	rama.rotation.y=.367
	brother.rotation.y=-.386
	match mode:
		"monkey_watch":
			mover.position=origin+Vector3(-1.73,.0,5.28)
			lines(OPENING,"observe")
		"monkey_greet":
			mover.position=origin+Vector3(-2.43,.0,7.431)
			state="walk"
		"monkey_ask":
			state="ask"
			selected=int(w.chosen.get("pampa_sign",.0))
		"monkey_reveal":
			hanuman=VANARA.spawn(w.tasks.stage,"hanuman")
			hanuman.hide()
			hanuman.position=origin+NEAR
			hanuman.rotation.y=PI
			state="pledge"
	update_cast(.0)

func lines(rows:Array,next:String) -> void:
	words=rows
	index=0
	t=.0
	state="speech"
	after=next
	spoken+=1

func advance() -> void:
	w.director.audio.finish_line()
	index+=1
	t=.0
	if index<words.size():
		spoken+=1
		return
	state=after
	if state=="end":
		w.tasks.complete()
	elif state=="reveal":
		hidden=true
		mover.hide()
		w.view.shadow_planes.ascetic.hide()
		hanuman.show()
		lines(REVEAL,"end")
	elif state=="weigh":
		complete.clear()
		selected=int(w.chosen.get("pampa_question",0))
		held=true
	elif state in ["observe","ask"]:
		for k in 3:
			if not selected in complete:break
			selected=(selected+1)%3

func options() -> Array:
	if state=="pledge":return ["Offer help","Seek friendship"]
	if state=="weigh":return TRUST
	if state=="boundary":return ["Open your hands","Walk on"]
	return QUESTIONS if state=="ask" else WATCH

func change(amount:int) -> void:
	for k in options().size():
		selected=posmod(selected+amount,options().size())
		if not selected in complete:return

func prompt() -> String:
	if crossing:return crossing.prompt()
	match state:
		"speech":return "Next"
		"walk":return "Approach"
		"boundary":return "Wait here" if selected==0 else "Go closer"
		"weigh":return "Speak"
		"salute":return "Greet"
		"observe":return "Look"
		"ask":return "Ask"
		"pledge":return "Answer"
	return ""

func advice() -> String:
	if crossing:return crossing.advice()
	var keys:String="Swipe or tap" if w.touch else w.steer_keys()
	match state:
		"walk":return ("Stick" if w.touch else w.move_keys())+" to approach in a pilgrim’s robes."
		"salute":return "Show both hands before you speak."
		"observe":return keys+" to choose a detail. Read all three."
		"ask":return keys+" to choose your next question."
		"boundary":return "The younger man has seen you. Signal from here or move closer."
		"weigh":return "What convinced you that Vali did not send them?"
		"pledge":return keys+" to answer Rama."
	return ""

func act() -> void:
	if crossing:
		crossing.act()
		return
	if state=="speech":
		if t>=.166:advance()
		return
	if state=="walk":
		assist=true
		walk_to=origin+NEAR
	elif state=="boundary":
		stopped=true
		waiting=selected==0
		open_hand=waiting
		w.chosen.pampa_caution=not waiting
		if waiting:
			assist=true
			walk_to=origin+NEAR
			lines([["Lakshmana","His hands are open, brother."],["Rama","Let him come closer."]],"walk")
		else:
			state="walk"
			assist=true
			walk_to=origin+NEAR
	elif state=="salute":
		planted=true
		if w.chosen.get("pampa_caution",false):
			lines([["Hanuman","I carry no weapon. Will you let me come nearer?"],["Lakshmana","Come where we can see you. Who are you?"]],"end")
		else:
			lines([["Hanuman","Peace to you both. The animals of this shore know every pilgrim. Today even the deer have stopped to watch."],["Rama","We are listening."]],"end")
	elif state=="observe":
		if complete.is_empty():w.chosen.pampa_sign=selected
		complete.append(selected)
		lines([HINTS[selected]],"end" if complete.size()==3 else "observe")
	elif state=="ask":
		if complete.is_empty():w.chosen.pampa_question=selected
		complete.append(selected)
		var reply:Array=TALK[selected].duplicate(true)
		if selected==2 and w.chosen.get("v_private","")=="quiet":
			reply[0][1]="You walked in silence beside the blue lotuses. Whose name were you holding back?"
		elif selected==0 and w.chosen.get("pampa_caution",false):
			reply[0][1]="My haste alarmed you. Tell me, who sent two armed princes here?"
		elif selected==1 and w.chosen.get("v_signal_path","")=="brother":
			reply[0][1]="A younger brother leading through the thorns, both of you in bark. What drew you from the court?"
		lines(reply,"weigh" if complete.size()==3 else "ask")
	elif state=="weigh":
		w.chosen.pampa_witness=["bow","promise","search"][selected]
		var reply:Array=[SUM[selected]]
		if selected==0:reply.append(["Rama","We came to seek an ally. You were right to watch us first."])
		elif selected==1:reply.append(["Lakshmana","Then he knows what it costs to give your word."])
		else:reply.append(["Rama","She would have asked your name before I did. Tell me."])
		lines(reply,"end")
	elif state=="pledge":
		w.chosen.pampa_answer="friendship" if selected else "help"
		var reply:=["Hanuman","Then let two exiles meet as friends."] if selected else ["Hanuman","Your search will not end at the water. My people can go where no road leads."]
		lines([reply],"reveal")

func box(g,i:int) -> Rect2:
	var n:=options().size()
	var width:=minf(223.,(g.size.x-78.)/n)
	var cx:float=g.size.x*.5+width*(i-(n-1.)*.5)
	return Rect2(cx-width*.5+5.,g.size.y-235.,width-10.,87.)

func point(p:Vector2) -> void:
	if crossing:
		crossing.point(p)
		return
	if state in ["observe","ask","pledge","boundary","weigh"]:
		for i in options().size():
			if i not in complete and box(w.guide,i).has_point(p):
				selected=i
				act()
				return
	elif state=="walk":
		walk_to=origin+NEAR
		walk_to.x+=clampf((p.x/w.guide.size.x-.5)*1.5,-.52,.52)
		assist=true
	else:act()

func in_play() -> bool:
	if crossing:return crossing.in_play()
	return assist and state=="walk"

func walk(dt:float,axis:Vector2) -> void:
	var drive:=axis
	if drive.length()>.1:assist=false
	var heading:=Vector3(drive.x,.0,drive.y)
	var dest:=origin+NEAR
	if assist:heading=(walk_to-mover.position).normalized()
	var distance:float=mover.position.distance_to(dest)
	if not stopped and distance<3.04:
		mover.stop()
		mover.rotation.y=PI
		state="boundary"
		assist=false
		selected=0
		t=.0
		return
	if waiting:heading=heading.limit_length(.68)
	mover.walk(heading.limit_length(1.)*1.858,dt,Rect2(origin.x-4.1,origin.z+1.,8.2,7.2),age,{},.0,rama.eye_position())
	if distance<.827:
		mover.stop()
		mover.rotation.y=PI
		assist=false
		state="salute"
		t=.0

func tick(dt:float,axis:Vector2) -> void:
	if crossing:
		crossing.tick(dt,axis)
		return
	age+=dt
	t+=dt
	if state=="speech":
		var span:float=w.director.audio.event_span(words[index],clampf(str(words[index][1]).length()*.048+.96,2.471,6.34))
		if t>=span:advance()
	elif state=="walk":walk(dt,axis)
	elif state in ["observe","ask","pledge","boundary","weigh"]:
		if absf(axis.x)<.36:held=false
		elif not held:
			change(1 if axis.x>.0 else -1)
			held=true
	update_cast(dt)
	if last_label!=prompt():
		w.guide.refresh()
		last_label=prompt()

func update_cast(dt:float) -> void:
	hands.restore()
	var speaking:bool=state=="speech"
	var source:String=words[index][0] if speaking else ""
	var listener:Vector3=hanuman.eye_position() if hidden else mover.eye_position()
	var concerned:bool=state in ["walk","salute"] and w.chosen.get("pampa_caution",false)
	var search:bool=mode=="monkey_watch"
	var focus:=origin+Vector3(.0,1.404,.0)
	for j in 2:
		var who=brother if j else rama
		var gaze:=listener
		if search:
			gaze=rama.eye_position() if j else origin+Vector3(-1.79,.0,1.24)
			who.rotation.y=-.972 if j else -.233
		elif source=="Rama" and j:gaze=rama.eye_position()
		elif source=="Lakshmana" and not j:gaze=brother.eye_position()
		var mood:="warn" if concerned else "loss" if search or selected==2 else "warm"
		who.acting(who.rest_clip,dt,age+.241*j,age,{},.0,mood,gaze,true)
		if (j and source=="Lakshmana") or (not j and source=="Rama"):
			focus=who.eye_position()
			hands.touch(who,false,who.to_global(Vector3(-.352,1.23+.073*sin(t*3.8),.416)),Vector3.RIGHT,Vector3.BACK,smoothstep(.0,.429,t),.24)
		elif j and concerned:
			hands.touch(who,false,who.to_global(Vector3(-.368,1.658,-.079)),Vector3.RIGHT,Vector3.UP,.936,.721)
		w.view.sync_shadow("lakshmana" if j else "rama")
	if hidden:
		hanuman.play(age,dt,"bow" if index==0 and t<1.24 else "talk" if source=="Hanuman" else "idle",rama.eye_position(),1.)
	elif state!="walk":
		mover.acting(mover.rest_clip,dt,age,age,{},.0,"warm",rama.eye_position(),true)
		if planted:
			hands.carry(mover,mover.to_global(Vector3(.0,1.367,.398)),.048,smoothstep(.0,.589,age),.16)
		elif open_hand:
			for side:float in [-1.,1.]:
				hands.touch(mover,side>.0,mover.to_global(Vector3(side*.457,1.238,.31)),Vector3.UP,Vector3.FORWARD,.93,.22)
		elif source=="Hanuman" and not search:
			hands.touch(mover,true,mover.to_global(Vector3(.378,1.238,.41)),Vector3.RIGHT,Vector3.FORWARD,smoothstep(.0,.314,t),.201)
	if not hidden:w.view.sync_shadow("ascetic")
	if source=="Hanuman" and not search:focus=listener
	camera(dt,focus,source)

func clue() -> Vector3:
	match selected:
		0:return rama.to_global(Vector3(-.35,1.575,-.218))
		1:return rama.to_global(Vector3(.247,.943,.18))
	return brother.eye_position()

func camera(dt:float,focus:Vector3,source:String) -> void:
	var cut:bool=source!=previous or age==.0
	previous=source
	var eye:=origin+Vector3(3.118,1.936,3.523)
	var lens:=38.
	if state=="walk":
		eye=mover.position+Vector3(.814,1.983,3.213)
		focus=mover.position.lerp(origin,.538)+Vector3.UP*1.306
		lens=44.
	elif mode=="monkey_watch":
		eye=origin+Vector3(-2.365,1.919,3.157)
		focus=origin.lerp(clue(),.51)+Vector3.UP*.732
		lens=33.
	elif source=="Hanuman" or state=="pledge":
		eye=origin+Vector3(1.03,1.709,-.119)
		focus=(hanuman.eye_position() if hidden else mover.eye_position())-Vector3.UP*.136
		lens=32.
	elif source=="Lakshmana" or source=="Rama":
		eye=origin+Vector3(.0 if source=="Lakshmana" else -.021,1.689,1.391)
		eye.x+=-.664 if source=="Lakshmana" else .641
		focus.y-=.116
		lens=30.
	w.view.frame(eye,focus,lens,dt,cut)

func draw(g) -> void:
	if crossing:
		crossing.draw(g)
		return
	if state=="speech":
		g.speech(words[index][0],words[index][1])
	elif state=="walk":
		var p:Vector2=g.projected(origin+NEAR+Vector3.UP*.271)
		g.diamond(p,17.,g.MINT,true)
	elif state in ["observe","ask","pledge","boundary","weigh"]:
		if state=="observe":
			var p:Vector2=g.projected(clue())
			g.draw_arc(p,27.,.0,TAU,34,g.INK,6.4,true)
			g.draw_arc(p,27.,.0,TAU,34,g.GOLD,2.55,true)
		for j in options().size():
			var panel:=box(g,j)
			g.strip(panel)
			var tone:Color=g.MINT if j in complete else g.GOLD if selected==j else g.CREAM
			if j==selected:g.draw_rect(panel,tone,false,2.7,true)
			var label:String="Heard" if j in complete and state=="ask" else "Seen" if j in complete else options()[j]
			g.text_ink(label,panel.get_center()+Vector2.DOWN*7.,21,tone,panel.size.x-10.,true,true)

func sample(data:Dictionary) -> void:
	if crossing:
		crossing.sample(data)
		return
	data.monkey={"state":state,"select":selected,"answered":complete,"line":index,"spoken":spoken,
		"revealed":hidden,"gap":mover.position.distance_to(origin+NEAR),"prompt":prompt()}

func end() -> void:
	if crossing:
		crossing.end()
		return
	hands.restore()
	for id in w.view.shadow_planes:w.view.shadow_planes[id].visible=w.view.quality==0
