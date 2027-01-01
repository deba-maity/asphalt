extends "res://mithila/space/borrowed/sequence.gd"

const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const STORM=preload("res://mithila/space/kosala/squall.gd")
const FIT=preload("res://mithila/space/kosala/grip.gd")
const NAMES:=["North","East","South","West"]
const SIGNS:=["The scouts saw snowfields beyond the cedars.","A river opens into many mouths at the sunrise.","Jatayu saw Sita carried away towards the southern sea.","The fishing villages face the setting sun."]
const PARTY:=["Shatabali","Vinata","Angada","Sushena"]
const CALL:=[3,0,1,2]
const HUES:=[Color("eee0b8"),Color("e28e41"),Color("a04b3b"),Color("577986")]
const DIR:=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]
var standing:Dictionary={}
var kin:Dictionary={}
const Extra = preload("res://mithila/space/company/extra.gd")
var ruma:Extra
var signs:=[]
var completed:=[]
var selection:=0
var issued:=0
var swayed:=false
var note:=""
var lock_time:=.0
var rain
var sunset:=.0
var ring:Node3D
var hands:=FIT.new()
var speaking:=""
var hidden:=false
var chosen:=""

func setup() -> void:
	for id in w.view.actors:w.view.actors[id].hide()
	match mode:
		"clouds":
			gather("rama",Vector3(-.87,0,.27))
			gather("lakshmana",Vector3(1.27,0,.39))
			rain=STORM.new()
			rain.build(w)
			rain.sky(true)
			var tree:MeshInstance3D=w.props.part("shyama",stage,base+Vector3(-3.91,0,-1.271),1.753,false)
			tree.scale=Vector3.ONE*.867
			if w.chosen.get("v_jewel","shawl")=="anklet":
				rows=rows.duplicate(true)
				rows[0][1]="Each time a drop hits the stone it sounds like her anklet. Four months of rain."
		"gates","peace","answer":
			preload("res://mithila/space/borrowed/kishkindha.gd").gate(w,stage,base+Vector3.FORWARD*5.186)
			gather("lakshmana",Vector3(.221,.0,1.478))
			gather("tara",Vector3(-1.,.0,-1.13))
			gather("angada",Vector3(.942,.0,-.901))
			selection=1 if w.chosen.get("v_first","tara")=="angada" else 0
			if mode=="answer" and w.chosen.get("v_enter","tara")=="angada":
				passage="v_heir"
				rows=w.book[passage]
		"command":
			gather("lakshmana",Vector3(-1.584,.0,.491))
			gather("sugriva",Vector3(.417,.0,-1.241))
			var consort:=Extra.new()
			if consort.fit(stage,"Ruma"):ruma=consort
			gather("jambavan",Vector3(1.663,.0,.109))
			gather("angada",Vector3(-.618,.0,1.451))
		"parties":
			gather("lakshmana",Vector3(-2.228,.0,.272))
			gather("sugriva",Vector3(.643,.0,-1.723))
			gather("hanuman",Vector3(.0,.0,.307))
			gather("angada",Vector3(1.73,.0,.133))
			for i in 4:
				signs.append(standard(i))
				var key:String=PARTY[i].to_lower()
				if key!="angada":gather(key,DIR[i]*2.957+Vector3.LEFT*.446)
			scout_call()
		"south":
			gather("sugriva",Vector3(-1.247,.0,-1.72))
			gather("rama",Vector3(1.281,.0,-1.47))
			gather("hanuman",Vector3(.548,.0,.67))
			gather("angada",Vector3(-.889,.0,.863))
			gather("jambavan",Vector3(-1.893,.0,.442))
		"token":
			gather("rama",Vector3(.573,.0,.026))
			gather("hanuman",Vector3(-.566,.0,.022))
			ring=make_ring(stage)

static func make_ring(parent:Node3D) -> Node3D:
	return preload("res://mithila/space/ensemble/signet.gd").make(parent)

func standard(i:int) -> Node3D:
	var g:=G.new()
	g.rod(Vector3(0,.0,.0),Vector3.UP*2.31,.051,.031,Color("60391f"))
	g.oval(Vector3.UP*2.348,Vector3(.073,.166,.071),Color("deaa51"),8)
	g.section(Vector3(.0,2.227,0),Vector3(1.321,2.141,.146),Vector3(.819,1.83,.117),Vector3(0,1.538,.0),HUES[i],HUES[i].lightened(.2))
	return g.finish(stage,base+DIR[i]*3.987)

func gather(id:String,p:Vector3) -> void:
	var whom
	if id in w.view.actors:
		whom=w.view.actors[id]
		whom.walk_clearance=null
		whom.show()
	else:
		whom=VANARA.spawn(stage,id)
		kin[id]=true
	standing[id]=whom
	whom.position=base+p
	whom.rotation.y=atan2(-p.x,-p.z)

func sight(id:String) -> Vector3:
	if id in kin:return standing[id].eye_position()
	return standing[id].position+Vector3.UP*(1.532 if id=="rama" else 1.513)

func present(dt:float) -> void:
	var source:String=speaking if speaking in standing else str(standing.keys()[0])
	if ruma:
		var mark:=base+Vector3(-.684,.0,-1.844)
		ruma.stand(mark,base+Vector3(.197,.0,.0),elapsed,.5)
	for id in standing:
		var who=standing[id]
		var target:Vector3=base+Vector3.UP*1.336
		if source!=id:target=sight(source)
		elif standing.size()>1:
			var listener:String=str(standing.keys()[0]) if standing.keys()[0]!=source else str(standing.keys()[1])
			target=sight(listener)
		if mode=="clouds" and index<=3:target=base+Vector3(.221,1.314,8.368)
		if mode=="parties":
			var caller:String=PARTY[CALL[mini(issued,3)]].to_lower()
			target=sight("sugriva" if id==caller else caller)
		if mode=="token" and index==0:target=base+Vector3.UP*1.173
		if mode in ["receive","stone"] and id in ["rama","hanuman"]:
			target=base+Vector3(.0,1.184,.236)
		var dir:Vector3=target-who.position
		who.rotation.y=lerp_angle(who.rotation.y,atan2(dir.x,dir.z),1.-exp(-5.109*dt))
		if id in kin:
			var action:="talk" if source==id and directed else "ready" if mode=="gates" else "idle"
			if mode=="token" and id=="hanuman" and index==3:action="bow"
			if mode=="parties" and issued<4 and id==PARTY[CALL[issued]].to_lower():action="talk"
			who.play(elapsed,dt,action,target)
		else:
			var clip:String=who.rest_clip
			if id==speaking and mode in ["clouds","command"] and index in [3,4]:clip="promise/Indicate"
			who.acting(clip,dt,line_age,w.clock,{},.0,"tender" if mode in ["clouds","token"] else "resolve",target,true)

func bind_speaker() -> void:
	# entered() in subclasses resolves the role to this scene's performer.
	if speaking in standing and not speaking in kin:w.tasks.speak_as(standing[speaking],actor)

func entered() -> void:
	cut=index==0 or actor.to_lower()!=speaking
	speaking=actor.to_lower()

func pose(dt:float,axis:Vector2) -> void:
	hands.restore()
	lock_time-=dt
	if not directed:
		if absf(axis.x)<.279 and absf(axis.y)<.279:swayed=false
		elif maxf(absf(axis.x),absf(axis.y))>.427 and not swayed:
			swayed=true
			if mode=="peace":selection=0 if axis.x<.0 else 1
			elif mode=="parties":select_party(wrapi(selection+(1 if axis.x>.0 or axis.y>.0 else -1),0,4))
		if mode=="peace":speaking="angada" if selection else "tara"
	present(dt)
	match mode:
		"clouds":
			if index>=3 and not hidden:
				hidden=true
				rain.sky(false)
			rain.tick(dt)
			if index<4:
				var t:=elapsed*.144
				frame(base+Vector3(-2.103+sin(t),2.243,-3.57),base+Vector3(.137,1.16,1.632),46.,dt)
			else:dialogue(dt)
		"parties":
			for i in 4:
				var banner:Node3D=signs[i]
				banner.position.y=.2+.091*sin(elapsed*4.71) if selection==i else .0
				banner.rotation.y=.216+.124*sin(elapsed*3.3+i)
				banner.position=base+DIR[i]*(3.987+(4.937 if i in completed else .0))+Vector3.UP*banner.position.y
			frame(base+Vector3(0.,11.2,7.11),base+Vector3.UP*.342,51.,dt)
		"token":
			token(dt)
		_:
			dialogue(dt)

# Choose the side of the conversation once, on the cut. Looking
# straight across the circle can put the lens inside a listener's
# headdress or directly behind their shoulders.
var close_speaker:=""
var close_offset:=Vector3.ZERO

func dialogue_offset(aim:Vector3,across:Vector3,off:Vector3) -> Vector3:
	var best:=Vector3.ZERO
	var least:=INF
	for span:float in [1.641,1.314]:
		for turn:float in [.787,-.787,.0,1.293,-1.293]:
			var delta:=across*span+off*turn
			var eye:=aim+delta
			var loss:=absf(.787-turn)*.061+absf(span-1.641)*.334
			for id in standing:
				if id==speaking or not standing[id].visible:continue
				var other:=sight(id)
				var depth:=clampf((other-aim).dot(delta)/delta.length_squared(),.0,1.)
				var clearance:=other.distance_to(aim+delta*depth)
				loss+=maxf(.0,.42+.137*depth-clearance)*3.5
				loss+=maxf(.0,.813-eye.distance_to(other))*2.6
			if loss<least:
				least=loss
				best=delta
			if loss<.001:return best
	return best

func dialogue(dt:float) -> void:
	var aim:=sight(speaking)
	var p:Vector3=standing[speaking].position
	var across:=Vector3(base.x-p.x,.0,base.z-p.z)
	if across.length_squared()<.01:
		# A speaker can be standing on the central mark, e.g. at the sea.
		across=Vector3(sin(standing[speaking].rotation.y),.0,cos(standing[speaking].rotation.y))
	else:across=across.normalized()
	var off:=Vector3(across.z,0.,-across.x)
	if mode=="command" and index==0:
		frame(base+Vector3(.812,2.319,4.771),base+Vector3(.012,1.052,-.081),47.,dt)
	elif mode=="peace" or (mode=="south" and index==0):
		frame(base+Vector3(2.29,2.379,4.533),base+Vector3(.012,1.077,-.081),51.,dt)
	elif mode=="peak":
		# Keep the camera outside the four scouts standing on the crest.
		frame(aim+across*3.741+off*1.427+Vector3.UP*1.247,aim-Vector3.UP*.175,34.,dt)
	else:
		if cut or close_speaker!=speaking:
			close_offset=dialogue_offset(aim,across,off)
			close_speaker=speaking
		frame(aim+close_offset,aim-Vector3.UP*.13,39.,dt)

var kept_close:=false

func token(dt:float) -> void:
	var rama=standing.rama
	var hanuman=standing.hanuman
	var take:=smoothstep(.258,2.463,line_age) if index==1 else 1. if index>1 else .0
	var lower:=smoothstep(.0,duration,line_age) if index==2 else 1. if index==3 else .0
	# Keep the signet on the offering palm until the receiving hand is under it.
	var p:=base+Vector3(.158-.309*take,1.220+.039*sin(take*PI)-.154*lower,.194)
	var release:=smoothstep(.471,.632,take)
	var give:=Vector3(.034+.09*release,-.029+.097*release,-.014)
	var receive:=Vector3(-.042-.078*(1.-release),-.085+.054*release,.013)
	var giver=hands.slot(rama,true)
	var keeper=hands.slot(hanuman,false)
	var from:=(Vector3.LEFT+Vector3.BACK*.134).normalized()
	var toward:=(Vector3.RIGHT+Vector3.BACK*.092).normalized()
	if take<.65:p+=giver.correction(p+give,Vector3.UP,from)
	if take>.48:p+=keeper.correction(p+receive,Vector3.UP,toward)
	hands.touch(rama,true,p+give,Vector3.UP,from,1.-smoothstep(.66,1.,take),.108)
	hands.touch(hanuman,false,p+receive,Vector3.UP,toward,smoothstep(.014,.432,take),.142)
	ring.pass_to(rama,hanuman,smoothstep(.397,.612,take))
	ring.visible=index<3
	if index==0:
		var centre:Vector3=giver.position+Vector3(.003,.039,-.028)
		frame(centre+Vector3(-.111,.252,.209),centre+Vector3(.005,-.014,.0),34.,dt)
	elif index==1:
		if take<.999:
			frame(base+Vector3(-.103,1.508,1.713),p+Vector3.UP*.173,43.,dt)
		else:
			# Let the handoff finish in the two-shot before following his question.
			cut=not kept_close
			kept_close=true
			var face:Vector3=hanuman.eye_position()
			frame(face+Vector3(1.113,-.104,.706),face+Vector3(.044,-.142,.008),31.,dt)
	else:dialogue(dt)

func select_party(i:int) -> void:
	selection=i
	note=""

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if mode=="peace":selection=0 if p.x<w.size.x*.5 else 1
	elif mode=="parties":
		var d:Vector2=p-w.size*.5
		select_party(wrapi(roundi(atan2(d.x,-d.y)/(PI*.5)),0,4))
	act()

func scout_call() -> void:
	if issued>=CALL.size():return
	var side:int=CALL[issued]
	w.director.audio.event_line(PARTY[side],SIGNS[side],.0)

func decide() -> void:
	if mode=="peace":
		w.chosen.v_enter="angada" if selection else "tara"
		finish()
	if mode!="parties" or issued>=4:return
	if selection!=CALL[issued]:
		note="That road is covered. Check the landmark." if selection in completed else "Read the scouts’ report and choose another direction."
		lock_time=1.693
		return
	completed.append(selection)
	issued+=1
	scout_call()
	w.impact("march",-16.,.852)
	if issued==4:
		w.chosen.v_roads=completed.duplicate()
		finish()
	else:select_party((selection+2)%4)

func result() -> void:
	if mode=="token":w.chosen.v_ring=true

func advice() -> String:
	if directed:return ""
	if mode=="peace":return "Listen to Tara or Angada at the gate."
	if not note.is_empty() and lock_time>.0:return note
	return "Choose the road that matches the scouts’ report."

func prompt() -> String:
	if directed:return super.prompt()
	if mode=="peace":return "Hear Angada" if selection else "Hear Tara"
	return "Send "+NAMES[selection].to_lower()

func command_at(p:Vector2) -> Rect2:
	if directed:return Rect2()
	for i in 4:
		var box:=command_rect(i)
		if box.has_point(p):return box
	return Rect2()

func command_rect(i:int) -> Rect2:
	var center:Vector2
	var span:=Vector2(182.,88. if w.touch else 56.)
	if w.tasks.mode=="rains_peace" and i<2:
		center=Vector2(w.size.x*(.31 if i==0 else .69),w.size.y*.71)
	elif w.tasks.mode=="rains_parties":
		center=w.size*.5+Vector2(DIR[i].x*211.,DIR[i].z*152.)
	else:return Rect2()
	return Rect2(center-span*.5,span)

func draw(g) -> void:
	if directed:
		super.draw(g)
		return
	if mode=="peace":
		for i in 2:
			var box:=command_rect(i)
			if w.touch:g.draw_rect(box,Color("151512d4"))
			g.text_ink("Tara" if i==0 else "Angada",box.get_center()+Vector2.DOWN*7.,24,g.GOLD if selection==i else g.CREAM,173.,true)
	else:
		for i in 4:
			var box:=command_rect(i)
			var p:=box.get_center()
			var tone:Color=g.GOLD if i==selection else Color("96cfa9") if i in completed else g.CREAM
			g.draw_rect(box,Color("151512d4"))
			if selection==i:g.draw_rect(box,tone,false,2.)
			g.text_ink(PARTY[i] if i in completed else NAMES[i],p+Vector2(0.,8.),21,tone,172.,true)
		if issued<4:g.speech(PARTY[CALL[issued]],SIGNS[CALL[issued]])

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.selection=selection
	data.sent=issued

func end() -> void:
	hands.restore()
	if mode=="clouds":
		rain.sky(false)
		rain.shower.queue_free()
