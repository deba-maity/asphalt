extends "res://mithila/space/borrowed/search_field.gd"
# The party has emerged above the sea. The time allowed for the search ran
# out underground. Whom the player seeks first remains a choice.
var found:=[]
var front:=""
var warning:=.0
var resurface:=1.
var called:=false
var selected_side:=0
var sitting:=false
var reefs:=[]
var circle:=.0

func setup() -> void:
	front=w.chosen.get("search_front","hanuman")
	var cliff:=Vector3(-25.,.0,35.)
	var ledges:Array[Transform3D]=[]
	for i in 8:
		var p:=cliff+Vector3(-17.4+4.39*i,.0,5.962+.531*sin(i*5.121))
		var pose:=Basis(Vector3.UP,PI*(i%2)+.167*sin(i*3.63))
		var size:=Vector3(.973,.841+.312*cos(i*2.17),.922)
		ledges.append(Transform3D(pose.scaled(size),p))
	w.district.scenery.group(stage,"SaltRim",ledges)
	for offset:Vector3 in [Vector3(-8.35,.0,-1.775),Vector3(7.94,.0,-1.933)]:
		w.district.scenery.prop(stage,"WindwardGrass",cliff+offset,sin(offset.x))
	if mode=="search_shore":
		prince.position=cliff+Vector3(-7.176,.0,-1.34)
		elder.position=cliff+Vector3(7.13,.0,.181)
		lead.rotation.y=.0
		tell("sea","find")
	else:
		resurface=.0
		prince.position=base+Vector3(.638,.0,.847)
		elder.position=base+Vector3(-1.396,.0,.33)
		lead.position=base+Vector3(-.174,.0,-1.178)
		tell("angada","support")

func arrive(phase:String) -> void:
	match phase:
		"find":
			options=["Find Angada","Find Jambavan"]
			if not found.is_empty():selected=1-int(found[0])
		"approach":seek(party[selected_side].position+Vector3.FORWARD*1.481)
		"gather":seek(Vector3(-25.,.0,35.))
		"support":options=["Hanuman’s counsel","Jambavan’s counsel"]
		"wait":
			w.chosen.search_front=front
			sitting=true

func step(dt:float,axis:Vector2) -> void:
	resurface=maxf(.0,resurface-dt*1.438)
	if state=="wait":
		for id in ["hanuman","jambavan","angada"]:
			var body=actors[id]
			body.face_direction(Vector3.BACK,dt,5.)
			body.play(time,dt,"crouch",Vector3.INF,smoothstep(.0,.742,time))
		lens(base+Vector3(-2.45,2.366,-4.87),base+Vector3(.0,1.14,2.141),42.,dt)
		if time>1.17:
			set_checkpoint(base)
			w.tasks.complete()
		return
	if state=="support":
		face("angada",lead.eye_position(),dt,"bow")
		face("jambavan",prince.eye_position(),dt)
		face("hanuman",prince.eye_position(),dt)
		lens(base+Vector3(.0,2.044,-5.414),base+Vector3.UP*1.321,41.,dt)
		return
	if state=="find":
		lead.face_direction(party[selected].position-lead.position,dt,6.18)
		lead.play(time,dt,"idle",party[selected].eye_position())
	else:
		var depth:float=lead.position.z
		forward(-axis,dt,Rect2(-35.29,25.72,20.516,12.46),4.232)
		if depth>37.93 and warning<=.0:
			warning=2.7
			say("Jambavan","Careful. There’s a drop here.",1.76)
		warning-=dt
		if distance<=1.23:
			if state=="gather":
				w.chosen.vi_cliff=true
				set_checkpoint(Vector3(-25.,.0,35.))
				w.tasks.complete()
				return
			if called:
				found.append(selected_side)
				lead.play(time,dt,"talk",party[selected_side].eye_position())
				called=false
				if found.size()==2:enter("gather",false)
				else:enter("find",false)
			else:
				mark=party[selected_side].position+Vector3.FORWARD*1.48
				destination=Vector3.INF
				speed=Vector3.ZERO
	for i in 2:
		var member=party[i]
		if i in found:
			var offset:=Vector3(i*2.741-1.372,.0,-1.213)
			plant(member,lead.position+offset,dt,4.86,lead.eye_position())
		else:
			member.face_direction(lead.position-member.position,dt,6.08)
			member.play(time,dt,"talk" if i==selected else "idle",lead.eye_position())
	var centre:Vector3=lead.position.lerp(party[selected].position,.339) if state=="find" else lead.position
	if state=="find":lens(Vector3(-25.,7.932,20.),Vector3(-25.,.972,32.91),48.,dt)
	else:lens(centre+Vector3(.0,4.211,-6.927),centre+Vector3(.0,.873,1.881),51.,dt)

func press() -> void:
	match state:
		"find":
			if selected in found:selected=1-selected
			selected_side=selected
			enter("approach",false)
		"approach":
			if distance>1.23:destination=mark
			else:
				called=true
				w.foley.play("leaves",-18.)
		"gather":destination=mark
		"support":
			w.chosen.vi_counsel="hanuman" if selected==0 else "jambavan"
			tell("hope+kin+fast" if selected==0 else "kin+hope+fast","wait")

func hint() -> String:
	match state:
		"find":return "Choose whom to look for."
		"approach":return "Call when you are close enough to be heard."
		"gather":return "Bring everyone to the headland."
		"support":return "Whose advice should Angada hear first?"
	return ""

func verb() -> String:
	match state:
		"find":return "Find"
		"approach":return "Call" if distance<=1.23 else "Approach"
		"gather":return "Gather"
		"support":return "Listen"
	return ""

func overlay(g) -> void:
	if state=="find":
		for i in 2:
			if not i in found:glance(party[i].eye_position(),29.,g,selected==i)
	if resurface>.0:g.draw_rect(Rect2(Vector2.ZERO,g.size),Color(.0,.0,.0,resurface))

func report(data:Dictionary) -> void:
	data.together=found
	data.front=front
