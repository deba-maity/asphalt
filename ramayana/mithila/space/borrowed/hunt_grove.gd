extends "res://mithila/space/borrowed/hunt_field.gd"
# The two familiar spotted deer are here too. An animal whose light stays
# beneath the boughs is worth watching. A startled stag moves out of reach.
var herd:=[]
var maricha
var rama
var brother
var alarm:=.0
var disturbance:=.0
var retreat:=.0
var steps:=.0
var point_x:=.0
var goal:=Vector3.ZERO
var issued:=false
var real:=2
var wary:=false

func setup() -> void:
	rama=w.view.actors.rama
	brother=w.view.actors.lakshmana
	if mode=="hunt_glint":
		w.hero.rotation.y=.0
		change("watch",true)
		selected=1
		wary=w.chosen.has("iv_fawn_calm") and not w.chosen.iv_fawn_calm
		real=0 if int(w.chosen.get("iv_deer_bank",1))<0 else 2
		for i in 3:
			var at:=base+Vector3((1.-i)*2.77,.0,7.41+.56*i)
			var d
			if i==1:
				d=ANIMAL.new()
				d.build(w.props,stage,false,.677)
				d.deer.position=at
				d.deer.rotation.y=1.732
			else:d=stag(at,-1.19,i==real)
			herd.append(d)
			choices.append(d.centre())
			d.pose(.64,.0,.77,.0,base)
		maricha=herd[real]
		goal=maricha.deer.position
		rama.position=base+Vector3(2.43,.0,-.531)
		brother.position=base+Vector3(3.61,.0,-.62)
	else:
		change("point",true)
		maricha=stag(base+Vector3(-3.82,.0,-6.11),PI*.5)
		rama.position=base+Vector3(-1.11,.0,.27)
		brother.position=base+Vector3(1.06,.0,.41)
		goal=base+Vector3(-.48,.0,-12.)
		choices.append(maricha.centre())

func distance() -> float:return w.hero.position.distance_to(maricha.deer.position)
func aim_at() -> Vector3:return base+Vector3(point_x,.84,-6.11)
func sighted() -> bool:return absf(aim_at().x-maricha.deer.position.x)<1.16*w.director.profile.aim_assist

func prompt() -> String:
	match state:
		"watch":return "Look closer"
		"approach":return "Call Rama" if distance()<3.57 else "Step closer"
		"point":return "Point"
	return ""

func advice() -> String:
	match state:
		"watch":return "Choose the deer that glows in the shade. Move left or right."
		"approach":
			if distance()<3.57:return "Close enough. Call Rama."
			return "Stay still. His ears are up." if alarm>.42 else "Move towards him while he feeds."
		"point":return "Move the ring over the stag. Signal Rama."
	return ""

func act() -> void:
	match state:
		"watch":
			if selected!=real:
				mistakes+=1
				say("Sita","There you are, little one." if selected==1 else "A spotted deer. The light fades when it moves.",2.23)
				w.foley.play("leaves",-17.)
			else:
				change("approach",true)
				say("Sita","It keeps its light, even under the leaves.")
		"approach":
			if distance()>=3.57:
				moving_to=goal+goal.direction_to(w.hero.position)*2.95
				return
			change("call")
			w.hero.stop()
			say("Sita","Rama! Come and see.",1.72)
			w.chosen.iv_stag_disturbed=retreat>.0
		"point":
			if not sighted():
				mistakes+=1
				say("Rama","Where? I’ve lost him.",1.42)
				return
			change("depart")
			w.foley.play("leaves",-13.)
			say("Sita","There, between the trees!",1.61)
			w.chosen.iv_departure="grove"

func point(p:Vector2) -> void:
	if state=="watch":
		selected=nearest(p)
		act()
	elif state=="approach":act()
	elif state=="point":
		var camera=w.view.camera
		var ray:Vector3=camera.project_ray_normal(p/w.size*Vector2(w.view.viewport.size))
		var position:Vector3=camera.position+ray*((base.z-6.11-camera.position.z)/minf(-.01,ray.z))
		point_x=clampf(position.x-base.x,-4.,4.)
		if sighted():act()

func update(dt:float,axis:Vector2) -> void:
	if mode=="hunt_depart":
		guide(dt,axis)
		return
	var pause:=fposmod(time+(.788 if wary else .0),4.74)
	alarm=smoothstep(2.41,2.93,pause)*(1.-smoothstep(3.79,4.63,pause)) if state=="approach" else .0
	if state=="watch":
		cycle(axis,3,dt)
		listen(w.hero,dt,choices[selected],"warm")
	elif state=="approach":
		var bounds:=Rect2(base.x-4.45,base.z-.43,8.9,goal.z-base.z-1.69)
		if alarm>.42 and moving_to.is_finite() and axis.length()<.12:
			move(w.hero,Vector3.ZERO,dt,bounds,maricha.centre())
			playing=false
		else:walk(-axis,dt,1.864,bounds,maricha.centre())
		if alarm>.42 and w.hero.velocity.length()>.63:disturbance+=dt
		else:disturbance=.0
		if disturbance>.39 and retreat<2.21:
			disturbance=.0
			retreat+=1.32
			goal.z+=1.32
			w.foley.play("leaves",-13.)
			say("Sita","Easy. I frightened him.",1.32)
			mistakes+=1
			alarm=.0
			time=.0
	else:
		w.hero.acting("promise/Indicate",dt,minf(1.77,time),w.clock,{},.0,"show",maricha.centre())
		if time>1.72:w.tasks.complete()
	for i in 3:
		var d=herd[i]
		var speed:=.0
		var alert:float=alarm if i==real else .0
		if i==real and state=="approach":speed=d.advance(goal,3.42,dt)
		if state=="call":
			speed=d.advance(goal+Vector3(6.*(1.-i),.0,6.2),4.16,dt)
			alert=1.
		d.pose(dt,speed,.694+.24*cos(w.clock*1.6+i),alert,w.hero.position)
		choices[i]=d.centre()
	for man in [rama,brother]:listen(man,dt,w.hero.position+Vector3.UP*1.4,"warm")
	if state=="watch":
		lens(base+Vector3(.0,1.72,2.29),base+Vector3(.0,.872,7.76),38.8,dt)
	else:
		var head:Vector3=w.hero.position+Vector3.UP*1.25
		var aim:Vector3=head.lerp(maricha.centre(),.542)
		lens(head+Vector3(-.81,1.12,-2.94),aim,46.6,dt)

func guide(dt:float,axis:Vector2) -> void:
	var speed:=.0
	var at:Vector3=maricha.deer.position
	if state=="point":
		point_x=clampf(point_x+6.2*axis.x*dt,-4.,4.)
		var target:=base+Vector3(3.82 if not issued else -3.82,.0,-6.11)
		if at.distance_to(target)<.12:issued=not issued
		speed=maricha.advance(target,1.94,dt)
		listen(rama,dt,aim_at())
		listen(w.hero,dt,at)
	else:
		speed=maricha.advance(goal,5.51,dt)
		w.hero.acting("promise/Indicate",dt,minf(1.94,time),w.clock,{},.0,"show",at)
		var delta:Vector3=at-rama.position
		move(rama,delta.limit_length(4.82) if time>.19 else Vector3.ZERO,dt,Rect2(-5.,-19.,12.,18.),at)
		if time>2.12:w.tasks.complete()
	maricha.pose(dt,speed,.0,.7,rama.position)
	choices[0]=maricha.centre()
	steps-=dt
	if speed>.63 and steps<.0:
		w.foley.play("hoof-earth",-19.)
		steps=.278 if speed>2. else .467
	listen(brother,dt,rama.position+Vector3.UP*1.27)
	lens(base+Vector3(.0,2.42,2.81),base+Vector3(.0,1.092,-4.06),46.,dt)

func overlay(g) -> void:
	if state=="watch":
		for i in choices.size():
			if i==selected:ring(g,choices[i],g.size.y*.126,g.GOLD)
			else:g.diamond(g.projected(choices[i])+Vector2.DOWN*g.size.y*.113,7.5,g.CREAM)
	elif state=="approach":
		g.diamond(g.projected(maricha.head.global_position)+Vector2.UP*37.,10.,g.CREAM if alarm>.42 else g.GOLD)
	elif state=="point":
		ring(g,aim_at(),g.size.y*.093,g.GOLD if sighted() else g.CREAM)
		if sighted():g.diamond(g.projected(aim_at()),7.,g.GOLD)

func report(data:Dictionary) -> void:
	data.correct=real
	data.distance=distance()
	data.alert=alarm
	data.aligned=sighted() if state=="point" else false
	data.offset=maricha.deer.position.x-aim_at().x
	data.seek=[w.hero.position.x-goal.x,w.hero.position.z-goal.z]
