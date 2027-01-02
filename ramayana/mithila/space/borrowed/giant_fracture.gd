extends "res://mithila/space/borrowed/giant_stage.gd"
# Every blow leaves a physical change. The route through that damage
# is carried into the next checkpoint and changes the rescue.
const CREW:=["nila","mainda","hanuman"]
const ROUTES:=[Vector3(-5.263,.0,-17.748),Vector3(4.177,.0,-18.103),Vector3(1.158,.0,-14.036)]
const HITS:=[Vector3(-4.686,.0,-19.181),Vector3(4.629,.0,-16.47),Vector3(-1.035,.0,-15.811),Vector3(2.053,.0,-21.841)]
const LEDGES:=[Vector3(-6.873,.0,-20.851),Vector3(6.241,.0,-19.543)]
var troops:=[]
var followed:=[]
var blocks:=[]
var damage:=[]
var opened:=[]
var warning:=Vector3.ZERO
var radius:=2.561
var foe
var drop:Node3D
var at_risk:=0
var high:=false
var guard:=.0
var support:=""
var trail:=[]
var gap:=.0
var rescues:=0
var priority:=0
var relayed:=false
var active_threat:=false

func leader() -> String:return "hanuman" if mode=="giant_recover" else "angada"

func shot(id:String,other:String,dt:float) -> bool:
	if mode=="giant_rally" and id=="angada":
		# The banner rises from his right fist. Cut to the other side
		# so the pole cannot cross his eyes as he turns to the ranks.
		var p:=eye(id)
		var offset:Vector3=lead.global_basis.orthonormalized()*Vector3(1.073,.114,2.014)
		lens(p+offset,p-Vector3.UP*.193,37.,dt)
		return true
	return super.shot(id,other,dt)

func setup() -> void:
	field()
	chief()
	spike=spear()
	match mode:
		"giant_rally":
			brothers(COUNCIL+Vector3(.0,.0,2.836))
			actor("vibhishana","pilot",COUNCIL+Vector3(1.877,.0,2.432),PI)
			carry_standard("south")
			for i in CREW.size():troops.append(friend(CREW[i],ROUTES[i],.0))
			listener="rama"
			tell("huge","gather")
		"giant_fault":
			for i in CREW.size():
				var post:Vector3=COUNCIL+Vector3((i-1)*2.701,.0,-1.053)
				troops.append(friend(CREW[i],post,PI))
			listener="angada"
			tell("stride","danger")
		"giant_recover":
			restore_field()
			for i in 2:
				var person=friend(CREW[i],LEDGES[i],.0)
				troops.append(person)
				person.play(.0,.0,"down")
				var rubble:=block(LEDGES[i]+Vector3(.0,.271,.478),.681)
				blocks.append(rubble)
			priority=1 if w.chosen.get("ix_first","")=="nila" else 0
			listener="hanuman"
			tell("lost","pick")
		"giant_stand":
			restore_field()
			lead.position=COUNCIL+Vector3.BACK*.533
			listener="angada"
			tell("charge","line")

func cut(at:Vector3,active:bool) -> void:
	stage.get_meta("location_scenery").prop(stage,"FaultGap",at,.172*sin(at.x*1.28))
	var rock:=block(at+Vector3(.0,.101,.0),1.117 if active else .632)
	if active:cuts.append(rock)
	field_scar+=1

func restore_field() -> void:
	var broken:Array=w.chosen.get("ix_faults",[0,1,2,3])
	for index in broken:cut(HITS[int(index)],true)

func clear_path(p:Vector3) -> Vector3:
	for rock in cuts:
		var v:Vector3=p-rock.position
		v.y=.0
		if v.length()<1.308 and v.length()>.001:
			p=rock.position+v.normalized()*1.308
			p.y=.0
	return p

func arrive(phase:String) -> void:
	match phase:
		"gather":seek(troops[number].position)
		"danger":
			at_risk=number%3
			warning=HITS[number]
			if circle:circle.queue_free()
			circle=mark_floor(warning,radius,Color("ff9a56"))
			if drop:drop.queue_free()
			drop=block(warning+Vector3.UP*10.156,1.074)
			troops[at_risk].position=warning
			seek(warning+Vector3.BACK*.732)
		"dodge":
			side_options()
		"pick":
			options=["Find Nila first","Find Mainda first"]
			selected=priority
		"jump":
			origin=lead.position
			landing=LEDGES[priority]+Vector3(.0,.0,1.466)
			mark=landing
		"land":
			seek(blocks[priority].position)
		"heave":options=["Lift the near edge","Roll it sideways"]
		"unpin":
			origin=blocks[priority].position
			landing=origin+Vector3(-1.817 if priority==0 else 1.817,-.443,.0)
		"line":
			var side:=-1. if w.chosen.get("ix_first","nila")=="nila" else 1.
			seek(Vector3(7.931*side,.0,-22.331))
			trail=[Vector3(7.844*side,.0,-12.234),mark]
		"surge":
			origin=lead.position
			landing=giant.to_global(Vector3(.0,1.267,.513))
		"repel":
			origin=lead.position
			landing=Vector3(2.717,.0,-19.901)

func side_options() -> void:
	options=["Pull left","Pull right"]
	selected=1 if warning.x>.0 else 0
	high=warning.x>.0
	origin=lead.position

func move_group(dt:float) -> void:
	for i in followed:
		# Nila and Mainda fall in on opposite sides of Angada.
		var off:=Vector3(-1.294 if i==0 else 1.294,.0,1.051)
		travel(CREW[i],lead.position+off,5.418,dt,.513)

func gather(dt:float,axis:Vector2) -> void:
	run(axis,dt,FIELD,5.718)
	move_group(dt)
	for i in CREW.size():
		if i in followed:continue
		var who=troops[i]
		if who.position.z< -11.79:
			who.position.z+=dt*1.314
			who.play(time,dt,"run",COUNCIL,.454)
		else:who.play(time,dt,"stagger",giant.position,.521)
	mark=troops[number].position
	distance=lead.position.distance_to(mark)
	if destination.is_finite():destination=mark
	var q:Vector3=lead.position.lerp(mark,.37)
	lens(q+Vector3(.0,7.913,7.162),q+Vector3.UP*.943,54.,dt)

func danger(dt:float,axis:Vector2) -> void:
	var body=troops[at_risk]
	if state=="danger":
		run(axis,dt,FIELD,6.041)
		body.play(time,dt,"stagger",giant.position,.673)
		tempo=minf(.833,time*.197)
		if distance<1.43:enter("dodge",false)
	if state=="dodge":
		var limit:=2.041+minf(2.271,misses*.471)
		tempo=.678+.24*clampf(time/limit,.0,1.)
		if time>=limit:
			misses+=1
			time=.0
			say("Angada","Move towards the centre. The outside ledge is going.",1.417)
		lead.play(time,dt,"guard",body.position)
	if state=="save":
		var u:=smoothstep(.0,.871,time)
		var shift:=Vector3.LEFT*3.361*(1. if high else -1.)
		body.position=warning+u*shift
		lead.position=origin+u*shift
		body.play(time,dt,"run",lead.position,.812)
		lead.play(time,dt,"run",body.position,.812)
		tempo=.917+.083*clampf(time/1.013,.0,1.)
		if time>1.017:
			cut(warning,true)
			damage.append(number)
			scatter(warning+Vector3.UP*.54)
			success+=1
			number+=1
			if number==HITS.size():
				w.chosen.ix_faults=damage.duplicate()
				w.chosen.ix_rallied=success
				w.tasks.complete()
				return
			enter("danger",false)
	drop.position=warning+Vector3.UP*(.499+11.17*(1.-tempo*tempo))
	drop.rotation.x=tempo*2.11
	circle.scale=Vector3.ONE*(1.32-.816*tempo)
	var q:Vector3=lead.position.lerp(warning,.413)
	lens(q+Vector3(.0,8.024,7.912),q+Vector3.UP*1.741,52.,dt)

func rescue(dt:float,axis:Vector2) -> void:
	for i in troops.size():
		if i in followed:travel(CREW[i],lead.position+Vector3.BACK*1.48,4.916,dt,.99)
		else:troops[i].play(time,dt,"down",lead.position,1.-smoothstep(.0,.931,time) if state=="unpin" and i==priority else 1.)
	match state:
		"pick":lead.play(time,dt,"ready",giant.position)
		"jump":
			ready=sin(time*2.047)>.233-minf(1.,misses*.227)
			lead.play(time,dt,"crouch",landing,.742)
		"over":
			if leap(origin,landing,time,1.244,dt,14.734):enter("land")
		"land":
			run(axis,dt,FIELD,4.886)
			if distance<1.137:enter("heave",false)
		"heave":
			lead.play(time,dt,"crouch",blocks[priority].position,.985)
		"unpin":
			var u:=smoothstep(.0,.939,time)
			blocks[priority].position=origin.lerp(landing,u)+Vector3.UP*1.813*u*(1.-u)
			blocks[priority].rotation.z=u*2.781
			lead.play(time,dt,"strike",landing,1.-absf(u*2.-1.))
			if u>=1.:
				followed.append(priority)
				if followed.size()>=2:
					w.chosen.ix_flank=misses
					tell("rescued","finish")
					return
				priority=1-priority
				enter("jump")
	var p:Vector3=lead.position
	var view:=p.lerp(landing,.37) if state in ["jump","over"] else p
	lens(view+Vector3(.0,5.262,5.91),view+Vector3.UP*.571,52.,dt)

func stand(dt:float,axis:Vector2) -> void:
	var p:Vector3=lead.position
	match state:
		"line":
			if destination.is_finite() and not trail.is_empty():
				destination=trail[0]
				if destination.distance_to(p)<1.188:trail.pop_front()
			run(axis,dt,FIELD,6.114)
			if distance<1.019:enter("reach")
			pace_camera(dt,5.381,4.517,2.417,55.)
			return
		"reach":
			lead.play(time,dt,"ready",giant.position)
			ready=sin(time*2.511)>.319-minf(1.,misses*.213)
		"surge":
			if leap(origin,landing,time,1.363,dt,12.314):
				scatter(lead.position,.671,GOLD,6)
				enter("repel",false)
		"repel":
			if leap(origin,landing,time,1.327,dt,12.016):
				w.chosen.ix_angada=true
				w.tasks.complete()
			lead.play(time,dt,"down",giant.position,smoothstep(.0,1.322,time))
	lens(p+Vector3(3.241,3.838,5.618),p+Vector3.UP*1.437,54.,dt)

func step(dt:float,axis:Vector2) -> void:
	face("kumbhakarna",lead.eye_position(),dt,"strike",.54+.277*sin(age*2.16),"firm")
	wield(spike,lead.position,.43+.351*sin(age*1.562))
	match state:
		"gather":gather(dt,axis)
		"danger","dodge","save":danger(dt,axis)
		"pick","jump","over","land","heave","unpin":rescue(dt,axis)
		"line","reach","surge","repel":stand(dt,axis)

func press() -> void:
	match state:
		"gather":
			if toward(mark,1.741):
				followed.append(number)
				number+=1
				w.foley.play("timber",-17.)
				if number==CREW.size():w.tasks.complete()
				else:enter("gather",false)
		"danger","line","land":destination=mark
		"dodge":
			if selected==(0 if high else 1):enter("save",false)
			else:
				misses+=1
				say("Angada","Pull inwards. The outer edge will fall.",1.217)
		"pick":
			priority=selected
			w.chosen.ix_first=CREW[priority]
			enter("jump")
		"jump","reach":
			if ready:enter("over" if state=="jump" else "surge",false)
			else:misses+=1
		"heave":
			if selected==priority:enter("unpin",false)
			else:
				misses+=1
				say("Hanuman","Lift under this side." if priority==0 else "There is space to roll it clear.",1.561)

func hint() -> String:
	match state:
		"gather":return "Reach %s and raise the standard." % CREW[number].capitalize()
		"danger":return "Reach %s before the stone hits." % CREW[at_risk].capitalize()
		"dodge":return "Pull towards the centre of the road."
		"pick":return "Who do you reach first?"
		"jump":return "Leap through the dust as the mark turns gold."
		"land":return "Reach the fallen fighter."
		"heave":return "Find leverage beneath the stone."
		"line":return "Take the unbroken edge of the road."
		"reach":return "Leap past the spear while the mark is gold."
	return ""

func verb() -> String:
	match state:
		"gather":return "Rally" if distance<=1.741 else "Catch up"
		"danger","line","land":return "Run"
		"dodge":return "Pull"
		"pick":return "Choose"
		"heave":return "Free"
		"jump","reach":return "Leap"
	return ""

func overlay(g) -> void:
	if state in ["reach","jump"]:
		var p:=Vector2(g.size.x*.5,g.size.y*.636)
		g.draw_arc(p,26.,.0,TAU,38,g.CREAM,3.21,true)
		g.diamond(p,18. if ready else 9.,g.GOLD if ready else g.CREAM,ready)

func report(data:Dictionary) -> void:
	if state=="dodge":data.correct=0 if high else 1
	elif state=="heave":data.correct=priority
	data.saved=followed
