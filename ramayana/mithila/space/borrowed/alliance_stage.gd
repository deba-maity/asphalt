extends RefCounted
# A cut stays in the same clearing as the active encounter. Vanara actors
# and the travelling brothers share the frame and the story log.
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const FIRE=preload("res://mithila/space/kosala/riverside.gd")
const GOLD:=Color("f8c451")
const RED:=Color("b33232")
var w
var stage:Node3D
var base:=Vector3.ZERO
var mode:=""
var state:=""
var time:=.0
var playing:=false
var camera_cut:=true
var actors:={}
var poses:={}
var talk_keys:=[]
var line_prefix:="v_"
var listener:="rama"
var talk_line:=0
var next:=""
var reading:=[]
var who:=""
var caption:=""
var caption_time:=.0
var selected:=0
var options:=[]
var held:=false
var contact:=.0
var destination:=Vector3.INF
var mark:=Vector3.INF
var distance:=.0
var signal_for:=.0
var lens_offset:=Vector3.ZERO

func begin(journey,which:String) -> void:
	w=journey
	stage=w.tasks.stage
	base=w.tasks.base
	mode=which
	actors.rama=w.hero
	actors.lakshmana=w.view.actors.lakshmana
	w.hero.position=base
	w.hero.rotation.y=PI
	actors.lakshmana.position=base+Vector3(-1.34,.0,.332)
	setup()
	tick(.0,Vector2.ZERO)

func add(id:String,offset:Vector3,yaw:=.0):
	var body=VANARA.spawn(stage,id)
	body.position=base+offset
	body.rotation.y=yaw
	actors[id]=body
	body.play(.0,.0)
	return body

func show(id:String,on:bool) -> void:
	if id in ["rama","lakshmana"]:w.acting.showing(id,on)
	else:actors[id].visible=on

func enter(phase:String,cut:=true) -> void:
	state=phase
	time=.0
	camera_cut=cut
	selected=0
	held=false
	playing=false
	options.clear()
	destination=Vector3.INF
	mark=Vector3.INF
	caption_time=.0
	signal_for=.0
	distance=.0
	if phase=="finish":
		w.tasks.complete()
		return
	arrive(phase)

func tell(sequence:String,after:String,start_row:=0) -> void:
	# Sequences are actual dialogue rows in the chapter book. A player's
	# order of inspection controls both the hearing and later journal.
	next=after
	reading.clear()
	talk_keys.clear()
	for key in sequence.split("+"):
		talk_keys.append(line_prefix+key)
		reading.append_array(w.book[line_prefix+key])
	w.tasks.release()
	w.tasks.freeze=true
	state="dialogue"
	time=.0
	talk_line=clampi(start_row,0,reading.size()-1)
	w.director.audio.speak(reading[talk_line][2])
	playing=false
	camera_cut=true
	options.clear()

func advance(skip:=false) -> void:
	talk_line+=1
	time=.0
	camera_cut=true
	if not skip and talk_line<reading.size():
		w.director.audio.speak(reading[talk_line][2])
		return
	w.director.audio.finish_line()
	for key in talk_keys:w.remember(key,w.book[key].size())
	w.tasks.freeze=false
	enter(next)

func say(speaker:String,words:String,span:=1.9) -> void:
	who=speaker
	caption=words
	caption_time=w.director.audio.event_line(speaker,words,span)

func eye(id:String) -> Vector3:
	var body=actors[id]
	if id=="rama" or id=="lakshmana":return body.position+Vector3.UP*1.591
	return body.eye_position()

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	var body=actors[id]
	var delta:Vector3=focus-body.position
	var yaw:=atan2(delta.x,delta.z)
	if gesture!="down":body.rotation.y=rotate_toward(body.rotation.y,yaw,dt*3.72)
	if id=="rama" or id=="lakshmana":
		var clip:String="promise/Answer" if gesture=="talk" else body.rest_clip
		var voice:Dictionary={}
		var position_in_line:=.0
		if state=="dialogue" and reading[talk_line][0].to_lower()==id:
			voice=w.director.audio.take(reading[talk_line][2])
			position_in_line=w.director.audio.dialogue_seconds(time)
		body.acting(clip,dt,time,w.clock,voice,position_in_line,mood,focus,true)
		w.view.sync_shadow(id)
	else:body.play(time,dt,gesture,focus,weight)

func lens(at:Vector3,focus:Vector3,angle:float,dt:float) -> void:
	w.view.frame(at,focus,angle,dt,camera_cut)
	camera_cut=false

# Set the line of action from the actors' marks. A turn of the head or a
# blink must never send an over-shoulder camera through the listener.
func dialogue_axis(role:String,other:String) -> Vector3:
	var delta:Vector3=actors[other].position-actors[role].position
	delta.y=.0
	if delta.length_squared()<.02:return Vector3.BACK
	return delta.normalized()

func dialogue_side(toward:Vector3) -> Vector3:
	var across:=toward.cross(Vector3.UP)
	if (across.x if absf(across.z)<.1 else across.z)<.0:across=-across
	return across

func frame_speaker(role:String,other:String,dt:float,wide:=true) -> void:
	var focus:=eye(role)
	var toward:=dialogue_axis(role,other)
	var side:=dialogue_side(toward)
	var near:=Vector2(1.536,1.841) if wide else Vector2(.924,1.264)
	# A third speaker may stand right on the ideal camera line. Choose a
	# clear shoulder once at the cut. Breathing must not switch sides.
	if camera_cut or lens_offset.is_zero_approx():
		var best:=-INF
		for angle in [.0,.29,-.24,.55,-.44]:
			var offset:=near.rotated(angle)
			for sign_x:float in [1.,-1.]:
				var candidate:=side*offset.x*sign_x+toward*offset.y
				var clear:=1.
				for id in actors:
					if id==role or not actors[id].visible:continue
					var mark:=eye(id)-focus
					var t:=clampf(mark.dot(candidate)/candidate.length_squared(),.0,1.)
					if t<.06:continue
					var reach:=mark.distance_to(t*candidate)
					clear=minf(clear,smoothstep(.39,.855,reach))
				var score:=clear-.21*absf(angle)-(.18 if sign_x<.0 else .0)
				if score>best:
					lens_offset=candidate
					best=score
			if best>.99:break
	var target:=focus+toward*(.155 if wide else .135)-Vector3.UP*(.232 if wide else .156)
	var high:=.132 if wide else (.026 if role=="tara" else -.081)
	lens(focus+lens_offset+Vector3.UP*high,target,36.5 if wide else 34.,dt)

func conversation(dt:float) -> void:
	var row:Array=reading[talk_line]
	var role:String=row[0].to_lower()
	var other:=listener
	if role==listener or not actors[listener].visible:
		for id in actors:
			if id!=role and actors[id].visible:
				other=id
				if id!="lakshmana":break
	if talk_line>0:
		var previous:String=reading[talk_line-1][0].to_lower()
		if previous!=role and actors[previous].visible:other=previous
	if talk_keys[0]=="v_befriend":
		other="rama" if role=="sugriva" else "sugriva"
	var look:=eye(other)
	for id:String in actors:
		if not actors[id].visible:continue
		var ordinary:="talk" if role==id else "idle"
		face(id,look if id==role else eye(role),dt,poses.get(id,ordinary),1.,row[4] if role==id else "look")
	if not shot(role,other,dt):
		frame_speaker(role,other,dt)
	if time>w.director.audio.line_seconds(row[2],float(row[3])):advance()

func choose(axis:Vector2) -> void:
	if absf(axis.x)<.23:held=false
	elif not held and absf(axis.x)>.4:
		held=true
		selected=0 if axis.x<.0 else 1

func navigate(axis:Vector2,dt:float,r:Rect2,pace:=3.41) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.14:destination=Vector3.INF
	elif destination.is_finite():
		var towards:Vector3=destination-w.hero.position
		towards.y=.0
		wish=(towards*1.68).limit_length(1.)
		if towards.length()<.1:destination=Vector3.INF
	playing=wish.length()>.13
	w.hero.walk(wish*pace,dt,r,w.clock)
	if w.hero.step_side!="":w.director.audio.effect("leaf-step",-23.)
	distance=w.hero.position.distance_to(mark)

func tick(dt:float,axis:Vector2) -> void:
	time+=dt
	caption_time-=dt
	contact-=dt
	signal_for-=dt
	if state=="dialogue":conversation(dt)
	elif state!="finish":
		if not options.is_empty():choose(axis)
		step(dt,axis)

func act() -> void:
	if contact>.0:return
	contact=.113
	if state=="dialogue":advance()
	elif state!="finish":press()

func point(p:Vector2) -> void:
	if state=="dialogue":act()
	elif not options.is_empty():
		selected=0 if p.x<w.size.x*.5 else 1
		act()
	else:tap(p)

func event(e) -> bool:
	if state=="dialogue":
		if e is InputEventKey and e.keycode==KEY_F and e.pressed and not e.echo:
			advance(true)
			return true
	elif not options.is_empty() and e is InputEventScreenTouch and e.pressed:
		var p:Vector2=e.position
		if absf(p.x-w.size.x*.5)<314. and absf(p.y-w.size.y*.704)<46.:
			point(p)
			return true
	elif special(e):return true
	return false

func cursor(at:Vector3) -> Vector2:
	return w.view.camera.unproject_position(at)/Vector2(w.view.viewport.size)

func draw(g) -> void:
	if state=="dialogue":
		g.speech(reading[talk_line][0],reading[talk_line][1])
		return
	if state=="finish":return
	if caption_time>.0:g.speech(who,caption)
	if not options.is_empty():
		for i in 2:
			var centre:=Vector2(g.size.x*.5+(i-.5)*318.,g.size.y*.704)
			var box:=Rect2(centre-Vector2(151.,45.),Vector2(302.,90.))
			var color:Color=g.GOLD if selected==i else g.CREAM
			g.strip(box)
			if selected==i:g.draw_rect(box,color,false,2.6)
			g.text_ink(options[i],centre+Vector2.DOWN*7.,22 if w.director.profile.large_text else 20,color,284.,true)
	if mark.is_finite():
		var p:Vector2=g.projected(mark+Vector3.UP*.27)
		var ring:Vector2=g.projected(mark+Vector3.UP*.023)
		var screen:=Rect2(Vector2.ZERO,g.size).grow(26.)
		if screen.has_point(p):g.diamond(p,14.,g.GOLD)
		if screen.has_point(ring):g.draw_arc(ring,25.,.0,TAU,34,g.GOLD,2.3,true)
	overlay(g)

func sample(data:Dictionary) -> void:
	data.state=state
	data.time=time
	data.pick=selected
	if state=="dialogue":
		data.line=talk_line
		data.key=reading[talk_line][2]
	if mark.is_finite():
		var q:Vector3=mark-w.hero.position
		data.seek=[q.x,q.z]
		data.distance=q.length()
		var p:=cursor(mark)
		data.point=[p.x,p.y]
	report(data)

func prompt() -> String:return "Next" if state=="dialogue" else verb()
func advice() -> String:return "" if state=="dialogue" else hint()
func release() -> void:
	destination=Vector3.INF
	playing=false

func end() -> void:
	w.props.family.restore()
	w.tasks.freeze=false
	for id in ["rama","lakshmana"]:show(id,w.tasks.previous[id][1])
	leave()

func setup() -> void:pass
func step(_dt:float,_axis:Vector2) -> void:pass
func arrive(_phase:String) -> void:pass
func shot(_role:String,_other:String,_dt:float) -> bool:return false
func press() -> void:pass
func tap(_p:Vector2) -> void:act()
func special(_event) -> bool:return false
func verb() -> String:return ""
func hint() -> String:return ""
func overlay(_g) -> void:pass
func report(_data:Dictionary) -> void:pass
func leave() -> void:pass
