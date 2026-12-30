extends RefCounted
# Four kinds of encounter share controls, speaker handoffs and restoration.
# Each activity has its own checkpoint, including both ways through the market.
const TEXT=preload("res://mithila/space/borrowed/homecoming_words.gd")
const SKY=preload("res://mithila/space/borrowed/home_sky.gd")
const ROAD=preload("res://mithila/space/borrowed/home_road.gd")
const TRUST=preload("res://mithila/space/borrowed/home_trust.gd")
const HALL=preload("res://mithila/space/borrowed/home_hall.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const FLAT:=Rect2(-250.,-250.,500.,500.)
const ROLES:={"vibhishana":"pilot","sumitra":"mother","vasishtha":"vasishtha"}
var w
var driver
var key:String
var state:=""
var age:=.0
var t:=.0
var phase:=0
var cut:=true
var stage:Node3D
var scene:=""
var line:=0
var sentence_length:=.0
var rows:Array=[]
var after:=""
var primary:=""
var previous:=""
var choices:Array=[]
var marks:Array[Vector3]=[]
var pick:=0
var ready:=true
var has_axis:=false
var mover:=""
var cast:Dictionary={}
var poses:Dictionary={}
var faced:Dictionary={}
var moved:Dictionary={}
var hands:=HANDS.new()
var family
var distance:=.0
var busy:=false
var shadow_visibility:Dictionary={}

func begin(journey,which:String) -> void:
	w=journey
	key=which.get_slice("_",1)
	stage=w.tasks.stage
	family=w.props.family
	for id in w.view.actors:w.view.actors[id].hide()
	for id in w.view.shadow_planes:
		var plane=w.view.shadow_planes[id]
		shadow_visibility[id]=plane.visible
		plane.hide()
	match key:
		"departure","span","kishkindha","memories","riverflight","tracks":driver=SKY.new()
		"watch","greeting","account","pair","embrace","give","release":driver=TRUST.new()
		"threshold","return","oceans","crown","pearls","reign":driver=HALL.new()
		_:driver=ROAD.new()
	driver.setup(self)
	tick(.0,Vector2.ZERO)

func actor(id:String,at:Vector3,yaw:=.0):
	var human:bool=id in w.view.actors
	var person=w.view.actors[id] if human else VANARA.spawn(stage,id)
	person.show()
	if human:
		if id=="mother":person.studio_fit.assign(person,"sumitra")
		if id=="ascetic":person.studio_fit.assign(person,"hanumanascetic")
		if id=="pilot":person.studio_fit.assign(person,"vibhishana")
		person.walk_clearance=null
		person.stop()
		if id in w.view.shadow_planes and at.y<10.:w.view.shadow_planes[id].visible=w.view.quality==0
	person.global_position=at
	person.rotation.y=yaw
	cast[id]=person
	return person

func enter(s:String,immediate:=true) -> void:
	state=s
	t=.0
	busy=false
	cut=immediate
	marks.clear()
	choices.clear()
	pick=0
	has_axis=false
	w.tasks.freeze=s=="talk" or s in ["parting","salute","pour","enthroned","lift","transfer","pearls","alight","join","show"]
	if s=="end":w.tasks.complete()

func say(tag:String,then:="end") -> void:
	enter("talk")
	rows=TEXT.lines(tag,w.chosen)
	scene=tag
	line=0
	after=then
	voice()

func voice() -> void:
	var fallback:=clampf(1.341+str(rows[line][1]).length()*.048,2.747,6.53)
	sentence_length=w.director.audio.event_line(rows[line][0],rows[line][1],fallback)

func choose(labels:Array,index:=0) -> void:
	enter("choose")
	choices=labels.duplicate()
	pick=clampi(index,0,labels.size()-1)

func listen() -> void:
	t=.0
	line+=1
	w.director.audio.finish_line()
	if line<rows.size():
		cut=true
		voice()
		return
	if after=="end":enter("end")
	else:driver.resume(after)

func speaker() -> String:
	if state!="talk" or line>=rows.size():return ""
	var name:String=rows[line][0].to_lower()
	if name=="hanuman" and "ascetic" in cast:return "ascetic"
	return ROLES.get(name,name)

func turn(id:String,p:Vector3,dt:float) -> void:
	var person=cast[id]
	var delta:Vector3=p-person.global_position
	if absf(delta.x)+absf(delta.z)<.025:return
	var yaw:=atan2(delta.x,delta.z)
	person.rotation.y=lerp_angle(person.rotation.y,yaw,1. if cut else 1.-exp(-5.72*dt))

func step(id:String,place:Vector3,pace:Vector3,dt:float) -> void:
	var person=cast[id]
	moved[id]=true
	if id in w.view.actors:
		person.walk(pace,dt,FLAT,age)
		person.global_position=place
		if pace.length()>.09:turn(id,place+pace,dt)
	else:
		person.global_position=place
		if pace.length()>.09:person.face_direction(pace,dt,10.)
		person.play(age,dt,"run" if pace.length()>.14 else "idle",Vector3.INF,pace.length()*.204)

func stand(dt:float) -> void:
	var talking:=speaker()
	for id in cast:
		var who=cast[id]
		if id in moved or not who.visible:continue
		var gaze:String=faced.get(id,talking if talking!="" and talking!=id else mover)
		var see:Vector3=who.to_global(Vector3(.0,1.54,3.6))
		if gaze in cast and gaze!=id and cast[gaze].visible:
			see=cast[gaze].eye_position()
			if key=="pearls" and id=="sita" and state=="talk" and scene=="pearls":
				# Begin facing the king, then turn to the recipient on his name.
				var yaw:=lerpf(-1.068,.384,smoothstep(.0,.79,t) if line==2 else .0)
				who.rotation.y=yaw
				if line==2:see=cast.hanuman.eye_position()
				elif gaze=="rama":
					# The seated body is lowered after the dialogue pose.
					see.y=cast.rama.global_position.y+1.245
			elif id in faced and not (key=="pearls" and id=="rama"):turn(id,see,dt)
		if id in w.view.actors:
			var clip:String=poses.get(id,who.rest_clip)
			if not who.player.has_animation(clip):clip=who.rest_clip
			var audio=w.director.audio
			var speaking:bool=talking==id and audio.speech.playing
			who.acting(clip,dt,t,age,audio.active_take if speaking else {},audio.dialogue_seconds(t) if speaking else .0,"warm",see,true)
		else:who.play(age,dt,poses.get(id,"talk" if talking==id else "idle"),see)

func held(person,thing:Node3D,span:float,height:float,offset:float=.0) -> void:
	var at:Vector3=family.bind_point(person,"spine_03",Vector3(.0,height,.393))
	var fit:=hands.balance(person,at,span)
	thing.global_position=fit+Vector3.UP*offset
	thing.rotation.y=person.rotation.y
	hands.carry(person,fit,span,1.,.154)

func frame(dt:float,eye:Vector3,focus:Vector3,lens:=44.) -> void:
	w.view.frame(eye,focus,lens,dt,cut,state in ["talk","pearls","enthroned","salute","transfer"])
	cut=false

func face(dt:float,side:=1.,back:=2.26) -> void:
	var voice:=speaker()
	if voice not in cast:voice=mover
	var person=cast[voice]
	var target:Vector3=person.eye_position()-Vector3.UP*.154
	var look:Vector3=person.global_basis.z.normalized()
	var axis:Vector3=person.global_basis.x.normalized()*side
	frame(dt,target+look*back+axis*1.15+Vector3.UP*.278,target+axis*.168,36.)

func tick(dt:float,axis:Vector2) -> void:
	hands.restore()
	family.restore()
	moved.clear()
	t+=dt
	age+=dt
	if state=="talk":
		if t>=sentence_length:listen()
	elif state=="choose":
		var magnitude:=absf(axis.x)
		if magnitude>.435 and not has_axis:
			pick=posmod(pick+signi(roundi(axis.x*10.)),choices.size())
			has_axis=true
		if magnitude<.24:has_axis=false
	else:driver.update(dt,axis)
	if state=="end":return
	stand(dt)
	driver.render(dt)
	var label:=prompt()+"|"+secondary()
	if previous!=label:
		previous=label
		w.guide.refresh()

func prompt() -> String:
	if state=="talk":return "Next"
	if state=="choose":return "Confirm"
	if state=="end":return ""
	return driver.verb()

func secondary() -> String:
	if state=="choose":return "Change"
	if state in ["talk","end"]:return ""
	return driver.extra()

func alternate() -> void:
	if state=="choose":pick=(pick+1)%choices.size()
	elif not secondary().is_empty():driver.other()

func advice() -> String:
	if state in ["talk","end"]:return ""
	return driver.hint()

func in_play() -> bool:return busy

func act() -> void:
	if state=="talk":
		if t>.168:listen()
	elif state=="choose":driver.accept(pick)
	elif state!="end":driver.press()

func panel(size:Vector2,i:int) -> Rect2:
	var width:=minf(218.,(size.x-508.)/choices.size())
	return Rect2(size.x*.5+(i-choices.size()*.5)*width,size.y-214.,width-6.,82.)

func point(p:Vector2) -> void:
	if state=="talk":
		act()
		return
	if state=="choose":
		for i in choices.size():
			if panel(w.guide.size,i).grow(3.).has_point(p):
				pick=i
				driver.accept(i)
				return
	elif state!="end":driver.tap(p)

func mark(g,pos:Vector3,hot:=false,tag:="") -> void:
	var pt:Vector2=g.projected(pos)
	pt=pt.clamp(Vector2(71.,178.),g.size-Vector2(95.,154.))
	var col:Color=g.MINT if hot else g.GOLD
	g.draw_arc(pt,18.4,.0,TAU,26,g.INK,5.8,true)
	g.draw_arc(pt,18.4,.0,TAU,26,col,2.5,true)
	g.diamond(pt,7.,col,hot)
	if tag!="":g.text_ink(tag,pt-Vector2(0,29),20,col,240.,true,true)

func draw(g) -> void:
	if state=="talk":g.speech(rows[line][0],rows[line][1])
	elif state=="choose":
		for i in choices.size():
			var box:=panel(g.size,i)
			g.strip(box)
			if i==pick:g.draw_rect(box,g.GOLD,false,2.65,true)
			g.text_ink(choices[i],box.get_center()+Vector2.DOWN*8.,22,g.GOLD if i==pick else g.CREAM,box.size.x-10.,true,true)
	elif state!="end":driver.paint(g)

func sample(data:Dictionary) -> void:
	var report:={"task":key,"state":state,"line":line,"speaker":speaker(),"words":scene,"choice":pick,
		"options":choices,"phase":phase,"distance":distance,"prompt":prompt(),"extra":secondary(),"mover":mover}
	driver.sample(report)
	data.homecoming=report

func end() -> void:
	if state=="talk":w.director.audio.finish_line()
	hands.restore()
	family.restore()
	driver.end()
	driver=null
	for id in shadow_visibility:w.view.shadow_planes[id].visible=shadow_visibility[id]
