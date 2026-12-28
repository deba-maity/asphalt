extends RefCounted
# A brief conversation on the road can use the existing voice channel.
# Never hold the player at a destination to finish an optional exchange.
# Seconds from one recording's end to the reply. A joke can come
# straight back, while a hard question takes a breath to answer.
const ROAD_ALLOWANCE:=.24
const TIMING=preload("res://mithila/space/promise/speech_timing.gd")
const LAST_WORD_MARGIN:=.86
const PAUSES:={
	"walk_quay":[.31],"walk_flowers":[.21],"walk_summons":[.57],
	"walk_promise":[.24,.69],"walk_lamp":[.53],"walk_staff":[.28],
	"walk_market":[.51],"walk_steps":[.32],"walk_gate":[.72],
	"walk_horses":[.27],"walk_forest":[.33],"walk_banyan":[.26],
	"walk_figs":[.35],"walk_deer":[.23],"walk_roof":[.36],
	"walk_silence":[.67],"walk_father":[.54],"walk_water":[.74],
	"walk_dust":[.19],"walk_jars":[.23,.18]
}

var walk
var key:=""
var rows:Array=[]
var initial:=Vector2.ZERO
var length:=.0
var slot:=-1
var time:=.0
var speaking:=false
var last_playing:=false
var finished:=false
var clip:=""
var speakers:Array=[]
var speaker
var question:=false

func select_for(w) -> void:
	stop()
	walk=w
	key=""
	clip=""
	slot=-1
	time=.0
	length=.0
	finished=false
	speakers.clear()
	var source=w.target.get("exchange","")
	if source is Dictionary:
		var branch:String=source.keys()[0]
		key=source[branch].get(w.chosen.get(branch,""),"")
	else:key=source
	rows=w.book.get(key,[])
	initial=w.at()
	for i in rows.size():
		var row:Array=rows[i]
		length+=span(i)
		var actor=w.view.actors[row[0].to_lower()]
		if actor not in speakers:speakers.append(actor)

func span(i:int) -> float:
	var pause:=.39
	if key in PAUSES:
		if i+1==rows.size():pause=.27
		elif i<PAUSES[key].size():pause=PAUSES[key][i]
	var take:Dictionary=walk.director.audio.take(rows[i][2])
	return maxf(float(rows[i][3]),float(take.get("seconds",.0)))+pause

func needs_early_start() -> bool:
	return key in ["walk_quay","walk_flowers","walk_promise","walk_staff","walk_banyan","walk_deer","walk_figs","walk_jars"]

func ready() -> bool:
	if walk.toast_clock>.0 or walk.hero.rolling:return false
	var moved:=initial.distance_to(walk.at())
	var settled:bool=walk.guide_time>=3.4 and moved>=5.4
	if needs_early_start():
		# These roads can end mid-reply if a brief slowdown admits
		# the first line. Budget every remaining word at full sprint.
		# Trijata can walk up to greet Bharata inside the 4.5 m zone.
		if moved<.36 or walk.guide_time<.24:return false
		if key=="walk_promise":
			# The palace wings block the diagonal to Kausalya. Let
			# Lakshmana speak on the first steps out of the chamber.
			var door:Dictionary=walk.rows[walk.leg-1]
			if walk.at().distance_to(Vector2(door.x,door.z))>walk.REACH+1.:return false
		else:
			var reach:float=4.5 if walk.target.person!="" and walk.target.task=="" else walk.REACH
			var spare:float=(walk.distance-reach)/walk.hero.SPRINT-length
			# Preserve room for the final syllables when a busy mixer trails
			# the scene clock, especially at the banyan and the great tree.
			if spare<.0 or (not settled and spare>ROAD_ALLOWANCE*rows.size()+LAST_WORD_MARGIN):return false
	else:
		var pace:=maxf(1.7,walk.hero.velocity.length())
		if not settled or walk.distance<walk.REACH+length*pace+2.2:return false
	for actor in speakers:
		if not actor.visible or actor.position.distance_to(walk.hero.position)>8.1:return false
	return true

func stop() -> void:
	if not speaking:return
	speaking=false
	finished=true
	walk.remember(key,mini(rows.size(),slot+1))
	for actor in speakers:actor.walk_exchange={}
	if walk.director.audio.current_line==clip:walk.director.audio.finish_line()

func set_map(open:bool) -> void:
	if speaking and walk.director.audio.current_line==clip:
		walk.director.audio.pause_dialogue(open)

func next() -> void:
	slot+=1
	if slot>=rows.size():
		stop()
		return
	time=.0
	var row:Array=rows[slot]
	speaker=walk.view.actors[row[0].to_lower()]
	question=key in PAUSES and String(row[1]).ends_with("?")
	clip=row[2]
	var sound=walk.director.audio
	sound.speak(clip)
	last_playing=sound.speech.playing
	speaking=true
	for actor in speakers:
		actor.face_acting.cue()
		var voice:Dictionary=sound.take(clip) if actor==speaker else {}
		var prior:Dictionary=actor.walk_exchange
		actor.walk_exchange={"voice":voice,"time":.0,"mood":row[4],"focus":Vector3.INF,"id":walk.view.actors.find_key(actor)}
		if key in PAUSES:actor.walk_exchange.turn=prior.get("turn",.0)

func line_complete() -> bool:
	var planned:=span(slot)
	if key not in PAUSES:return time>=planned
	# Long frames can leave the mixer a syllable behind. Allow its
	# finish signal one frame after playback stops. A destination
	# or a player action can still take the voice channel immediately.
	var sound=walk.director.audio
	var playing:bool=sound.current_line==clip and sound.speech.playing
	var quiet:=not playing and not last_playing
	last_playing=playing
	if time<planned:return false
	if quiet:return true
	# The final line can drain while control stays live. A real action
	# always takes the channel at once. There is no reason for a timer
	# to cut a reply short when the player is still on the road.
	return slot+1<rows.size() and time>=planned+TIMING.MAX_DRAIN

func tick(dt:float) -> void:
	if finished or rows.is_empty():return
	if not speaking:
		if not ready():return
		next()
	else:
		time+=dt
		if line_complete():next()
		if not speaking:return
	var at:float=walk.director.audio.dialogue_seconds(time)
	var source:String=rows[slot][0].to_lower()
	for actor in speakers:
		# Every listener hears this recording. Only the speaker gets
		# mouth shapes in walk_exchange.
		actor.response.cue(actor.walk_exchange.id,key,slot,source,"ask" if question else rows[slot][4],at,speaker.walk_exchange.voice)
		var other=speaker if actor!=speaker else speakers[1] if actor==speakers[0] else speakers[0]
		look_across(actor,other,at,dt)
		actor.walk_exchange.time=at

func look_across(actor,other,at:float,dt:float) -> void:
	var eyes:Vector3=actor.eye_position()
	var ahead:Vector3=actor.basis.z
	var look:Vector3=other.eye_position()-eyes
	if key not in PAUSES:
		# Keep inherited road scenes on their original timing.
		var angle:=clampf(ahead.signed_angle_to(look.slide(Vector3.UP),Vector3.UP),-.89,.89)
		var glance:=smoothstep(.07,.39,time)*(1.-smoothstep(1.36,2.33,time))
		actor.walk_exchange.focus=eyes+ahead.rotated(Vector3.UP,angle*glance)*2.+Vector3.UP*clampf(look.y,-.18,.18)
		return
	# The listener turns after the voice catches their attention.
	# A question holds their gaze through the opening of the answer.
	var duration:float=rows[slot][3]
	var lead:bool=actor==speaker
	var begin:float=.04 if lead else .12+actor.response.lag
	var release:=minf(duration-.38,begin+(.91 if lead else 1.23))
	var attention:=smoothstep(begin,begin+.31,at)*(1.-smoothstep(release,release+.57,at))
	if question or not lead and slot+1<rows.size():
		var answer:=smoothstep(duration-1.11,duration-.51,at)
		attention=maxf(attention,answer*(1.-smoothstep(duration-.08,duration+.43,at)))
	ahead=ahead.normalized()
	var side:float=actor.basis.x.normalized().dot(look)
	var along:=ahead.dot(look)
	var turn:float=actor.walk_exchange.turn
	# A companion passing directly behind can cross from left to
	# right. Finish looking over the nearer shoulder before changing.
	if along<.0 and absf(side)<.28 and absf(turn)>.05:side=signf(turn)*.28
	var limit:=lerpf(.87,.58,smoothstep(2.,5.5,actor.velocity.length()))
	var angle:=clampf(atan2(side,along),-limit,limit)*attention
	turn=move_toward(turn,angle,dt*3.24)
	actor.walk_exchange.turn=turn
	actor.walk_exchange.focus=eyes+ahead.rotated(Vector3.UP,turn)*2.+Vector3.UP*clampf(look.y,-.18,.18)*attention
