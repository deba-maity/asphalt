extends RefCounted
# A brief conversation on the road can use the existing voice channel.
# Never hold the player at a destination to finish an optional exchange.
var walk
var key:=""
var rows:Array=[]
var initial:=Vector2.ZERO
var length:=.0
var slot:=-1
var time:=.0
var speaking:=false
var finished:=false
var clip:=""
var speakers:Array=[]
var speaker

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
	for row in rows:
		length+=float(row[3])+.39
		var actor=w.view.actors[row[0].to_lower()]
		if actor not in speakers:speakers.append(actor)

func stop() -> void:
	if not speaking:return
	speaking=false
	finished=true
	walk.remember(key,mini(rows.size(),slot+1))
	for actor in speakers:actor.walk_exchange={}
	if walk.director.audio.current_line==clip:walk.director.audio.finish_line()

func set_map(open:bool) -> void:
	if speaking and walk.director.audio.current_line==clip:
		walk.director.audio.speech.stream_paused=open

func next() -> void:
	slot+=1
	if slot>=rows.size():
		stop()
		return
	time=.0
	var row:Array=rows[slot]
	speaker=walk.view.actors[row[0].to_lower()]
	clip=row[2]
	var sound=walk.director.audio
	sound.speak(clip)
	speaking=true
	for actor in speakers:
		actor.face_acting.cue()
		var voice:Dictionary=sound.performances.get(clip,{}) if actor==speaker else {}
		actor.walk_exchange={"voice":voice,"time":.0,"mood":row[4],"focus":Vector3.INF,"id":walk.view.actors.find_key(actor)}

func tick(dt:float) -> void:
	if finished or rows.is_empty():return
	if not speaking:
		if walk.guide_time<3.4 or walk.toast_clock>.0 or walk.hero.rolling:return
		if initial.distance_to(walk.at())<5.4:return
		# At a sprint the road can run out before the answer. Allow a
		# slower walk or a stop farther up the road to open a new window.
		var pace:=maxf(1.7,walk.hero.velocity.length())
		if walk.distance<walk.REACH+length*pace+2.2:return
		for actor in speakers:
			if not actor.visible or actor.position.distance_to(walk.hero.position)>8.1:return
		next()
	else:
		time+=dt
		if time>=float(rows[slot][3])+.39:next()
		if not speaking:return
	var player=walk.director.audio.speech
	var at:float=player.get_playback_position() if player.playing else time
	var source:String=rows[slot][0].to_lower()
	for actor in speakers:
		# Every listener hears this recording. Only the speaker gets
		# mouth shapes in walk_exchange.
		actor.response.cue(actor.walk_exchange.id,key,slot,source,rows[slot][4],at,speaker.walk_exchange.voice)
		var other=speaker if actor!=speaker else speakers[1] if actor==speakers[0] else speakers[0]
		# A short glance to the side, keeping their eyes on the road
		# while turning. The companion can be directly behind the lead.
		var eyes:Vector3=actor.eye_position()
		var ahead:Vector3=actor.basis.z
		var look:Vector3=other.eye_position()-eyes
		var angle:=clampf(ahead.signed_angle_to(look.slide(Vector3.UP),Vector3.UP),-.89,.89)
		var glance:=smoothstep(.07,.39,time)*(1.-smoothstep(1.36,2.33,time))
		actor.walk_exchange.focus=eyes+ahead.rotated(Vector3.UP,angle*glance)*2.+Vector3.UP*clampf(look.y,-.18,.18)
		actor.walk_exchange.time=at
