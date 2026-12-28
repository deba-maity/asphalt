extends RefCounted

const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
const QUARRY=preload("res://mithila/space/borrowed/warband.gd")
const BOW=preload("res://mithila/space/borrowed/quiver.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const TROOP=preload("res://mithila/space/borrowed/vanara.gd")
const SIGN=preload("res://mithila/space/borrowed/signwork.gd")
const BARRAGE:={"field_lances":[3,1,5,2,4],"field_wall":[0,6,3],"field_shadow":[2,3,5,1,4,2]}
var w
var stage:Node3D
var company:=QUARRY.new()
var kit:=SIGN.new()
var quiver:=BOW.new()
var hero
var brother
var guard
var mode:=""
var time:=.0
var beat:=.0
var cut:=true
var focus:=Vector3.ZERO
var point_of_view:=Vector3.ZERO
var course:=0
var win:=false
var target:=-1
var misses:=0
var misses_here:=0
var intercepted:=0
var states:=[]
var flash:=.0
var notice:=.0
var base:=Vector3.ZERO
var recipient:=Vector3.ZERO
var lift:=.0
var running:=false
var duck:=.0
var aim_at:=Vector3.ZERO
var speed:=Vector3.ZERO
var held:=false
var hold_to_fire:=false
var shout:=false
var window:=.0
var light:MeshInstance3D
var splinters:=[]
var fragments:=[]
var shields:=[]
var left_side:=-1.
var turn_time:=.0
var hint:=""
var plans:=[]

func begin(journey,which:String) -> void:
	w=journey
	stage=w.tasks.stage
	mode=which
	base=w.tasks.base
	for id in w.view.actors:w.view.actors[id].hide()
	hero=w.view.actors.rama
	brother=w.view.actors.lakshmana
	hero.position=base
	hero.rotation.y=PI
	brother.show()
	brother.walk_clearance=null
	brother.rotation.y=PI
	brother.position=base+Vector3(-2.471,.0,-3.766)
	guard=TROOP.spawn(stage,"nila" if mode=="field_wall" else "mainda")
	guard.position=base+Vector3(2.632,.0,-3.243)
	guard.rotation.y=PI
	YARD.rampart(stage,Vector3(.0,.0,-35.),"west" if mode=="field_wall" else "north")
	company.build(w,stage,Vector3(.0,.0,-30.69),7,3)
	light=kit.bead(stage,Vector3.ZERO,Vector3(.119,.119,.119),"ffc176")
	for i in 7:
		var shield:=kit.bead(stage,Vector3.ZERO,Vector3(1.171,1.292,.193),"7d4439")
		shields.append(shield)
		shield.visible=mode=="field_wall"
		var band:=kit.bead(shield,Vector3(0,0,.383),Vector3(.291,.291,.571),"db8c36")
		band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 10:
		var wood:=kit.bar(stage,Vector3(0,-.061,.0),Vector3(0,.084,.0),.014,"de9a41")
		wood.hide()
		splinters.append(wood)
	if mode=="field_shadow":
		company.root.hide()
		for i in 6:
			var shaft:=kit.bar(stage,Vector3.ZERO,Vector3(.0,.0,.819),.021,"cc7951")
			kit.bead(shaft,Vector3(.0,.0,.502),Vector3(.053,.073,.188),"f5cf79")
			fragments.append(shaft)
			shaft.hide()
	quiver.mount(w,hero,w.archery)
	plans=BARRAGE[mode]
	reset_throw()
	tick(.0,Vector2.ZERO)

func reset_throw() -> void:
	beat=.0
	target=plans[course]
	# Lock the interval at the warning, including after a missed shot.
	# A mid-flight difficulty change only affects aiming and the next attack.
	var extra:=0 if CHALLENGE.pro(w) else misses_here
	window=1.81*CHALLENGE.reaction(w)+minf(1.1,extra*.264)
	if mode=="field_shadow":window=1.46*CHALLENGE.reaction(w)+minf(1.621,.39*extra)
	stream_duration=1.304*sqrt(CHALLENGE.reaction(w))+minf(3,extra)*.36
	shout=false
	running=false
	duck=.0
	company.power[target]=.0
	company.age[target]=-1.
	company.deflected[target]=false
	company.active_count=0
	quiver.focus()
	if mode=="field_wall":
		var open:bool=course==0 and "west" in w.chosen.get("viii_gates",[])
		left_side=-1. if open else 1. if course==0 else left_side
	if mode=="field_shadow":
		recipient=brother.position if course%2 else guard.position
		recipient+=Vector3.UP*1.011
		fragments[course].show()
	else:recipient=brother.position+Vector3.UP*1.063

func snapshot(overshoot:float) -> Vector3:
	if mode=="field_shadow":return shaft_at(-overshoot)
	if not running:return aim_at
	return company.spears[target]

func tick(dt:float,axis:Vector2) -> void:
	time+=dt
	flash=maxf(.0,flash-dt)
	notice=maxf(.0,notice-dt)
	turn_time=maxf(.0,turn_time-dt)
	duck=maxf(.0,duck-dt)
	if win:
		beat+=dt
		if beat>.581:
			w.chosen["ix_"+mode]=intercepted
			w.tasks.complete()
		return
	if quiver.lifting or course>0 or running:beat+=dt
	company.refresh(dt,.0)
	match mode:
		"field_wall":shield_wall(dt)
		"field_lances":spears(dt)
		"field_shadow":hidden_shot(dt)
	var eyes:Vector3=aim_at
	var ally_look:=Vector3(0.,1.541,-32.)
	brother.acting(brother.rest_clip,dt,time,w.clock,{},.0,"resolve",ally_look,true)
	w.props.family.restore()
	if duck>.0:w.props.family.body(brother).lower(.73*minf(1.,duck*4.),.381,false,false)
	guard.play(time,dt,"guard" if mode=="field_shadow" else "ready",eyes,.851)
	var offset:=.618 if mode!="field_wall" else left_side*.631
	point_of_view=hero.position+Vector3(offset,1.636,1.519)
	focus=base+Vector3(.0,1.874,-11.491)
	w.view.frame(point_of_view,focus,42.,dt,cut)
	cut=false
	quiver.draw_time=.584/sqrt(CHALLENGE.outgoing(w))
	quiver.update(dt,axis,aim_at,.073 if mode=="field_shadow" else .086)
	var correct:bool=mode!="field_wall" or open_line()
	quiver.step(dt)
	for hit in quiver.hits:
		if hit.id!=course:continue
		if hit.near and correct and (mode=="field_wall" or (running and hit.to.distance_to(snapshot(hit.overshoot))<1.853) or not running):
			success()
			break
		else:
			hint="Move across the shield line." if mode=="field_wall" else "Lead the shaft. Draw again."
			misses_here+=1
			CHALLENGE.setback(w)
			notice=1.56
	if (hold_to_fire or CHALLENGE.guided(w)) and quiver.ready() and valid():
		loose()
	light.visible=not win and (not running or mode!="field_shadow")
	light.position=aim_at
	if flash>.0:
		var t:=.618-flash
		for i in splinters.size():
			splinters[i].position=fragments_start+Vector3(2.841*sin(i*2.38),2.333*cos(i*1.151)-4.914*t,-1.841)*t
			splinters[i].rotation=Vector3(1.446*t,i*.083,t*i)
	else:
		for bit in splinters:bit.hide()

func spears(_dt:float) -> void:
	var lift_time:=smoothstep(.0,window*.74,beat)
	company.power[target]=lift_time
	aim_at=company.spears[target]+Vector3.UP*.26
	speed=Vector3.ZERO
	if beat>window and not running:
		running=true
		company.release_spear(target,recipient,1.374*sqrt(CHALLENGE.reaction(w))+(.0 if CHALLENGE.pro(w) else .271*minf(misses_here,3.)))
		w.impact("swing",-12.,.828)
	if running:
		var t:float=company.age[target]
		aim_at=company.spears[target]
		speed=company.velocity[target]-Vector3.UP*(4.42*t)
		if t>=company.flight_time[target]:miss()

func shaft_at(after:float) -> Vector3:
	var age:=beat+after-window
	var angle:=(time+after-maxf(age,.0))*2.137+course*.764
	var start:=Vector3(-4.441+1.476*target,3.613+.37*sin(angle),-30.418)
	var u:=clampf(age/stream_duration,.0,1.)
	return start.lerp(recipient,u)+Vector3.UP*(1.041*sin(u*PI))

func hidden_shot(_dt:float) -> void:
	aim_at=shaft_at(.0)
	speed=Vector3.ZERO
	if beat>=window*.316 and not shout:
		shout=true
		w.impact("shafts",-14.,.765)
	running=beat>=window
	if beat>=window+stream_duration:miss()
	if not win:fragments[course].position=aim_at

var stream_duration:=1.304
var fragments_start:=Vector3.ZERO
func open_line() -> bool:
	# A valid release commits this guard to the opening until impact.
	# Keep the visible shield and collision result in the same state.
	for arrow in quiver.flights:
		if arrow.id==course:return true
	if course==0:return left_side<.0
	if course==1:return left_side>.0
	return lift>.481 or (misses_here>=2 and not CHALLENGE.pro(w))

func shield_wall(dt:float) -> void:
	if CHALLENGE.guided(w) and course<2 and not open_line():
		left_side=-1. if course==0 else 1.
	var shift:float=hero.position.x
	hero.position.x=move_toward(shift,base.x+left_side*2.176,dt*5.086)
	lift=.5+.5*sin(2.581*time)
	if CHALLENGE.guided(w) and course==2:lift=1.
	for i in 7:
		shields[i].position=company.positions[i]+Vector3(0,1.276,.471)
		if i in states:shields[i].rotation.x=1.476
		if i==target:shields[i].position.y-=.616 if open_line() else .0
		elif i not in states:shields[i].position.y+=.181*cos(i+time*1.29)
	aim_at=company.aim(target)+Vector3.UP*.289
	speed=Vector3.ZERO
	if not open_line() and course<2:
		hint="Take the left flank." if course==0 else "Take the right flank."

func miss() -> void:
	if win:return
	hint="Lakshmana ducked. Use the next opening." if mode=="field_lances" else "The sentries took cover. Try the next shaft."
	misses+=1
	CHALLENGE.setback(w)
	misses_here+=1
	notice=1.87
	w.impact("splinter",-14.,.872)
	reset_throw()
	duck=.569

func success() -> void:
	intercepted+=1
	w.impact("iron",-11.,1.173)
	flash=.618
	fragments_start=aim_at
	for piece in splinters:piece.show()
	if mode=="field_shadow":fragments[course].hide()
	elif mode=="field_wall":
		company.retreat(target)
		states.append(target)
		shields[target].position.y=.17
	else:
		company.intercept(target,1. if target%2 else -1.)
		company.power[target]=.0
	misses_here=0
	course+=1
	notice=.0
	beat=.0
	hold_to_fire=false
	if course>=plans.size():
		win=true
		return
	reset_throw()

func valid() -> bool:
	return not win and (mode!="field_wall" or open_line()) and (mode!="field_shadow" or shout)
func act() -> void:
	if win or quiver.recoil>=.0:return
	if not quiver.lifting:
		quiver.raise()
		return
	if not quiver.ready():
		hold_to_fire=true
		return
	loose()

func loose() -> void:
	if not valid():
		notice=.923
		if mode=="field_wall" and course==2:hint="Release as the shield drops."
		elif mode=="field_shadow":hint="Listen and watch for the glint."
		return
	var path:=shaft_at if mode=="field_shadow" else Callable()
	if quiver.loose(course,speed,Vector3.ZERO,path):hold_to_fire=false

func alternate() -> void:
	if mode=="field_wall":
		if turn_time>.0:return
		turn_time=.354
		left_side*=-1.
		quiver.focus()
	else:
		quiver.lower()
		quiver.focus()
		hold_to_fire=false
		duck=.692
		if running:miss()

func secondary() -> String:
	if win:return ""
	if mode=="field_wall":return "Change flank"
	return "Take cover" if running else "Lower bow" if quiver.lifting else ""

func event(e:InputEvent) -> bool:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.pressed:
			if w.guide.hits_button(e.position):return false
			held=true
			quiver.pin(e.position)
			if not quiver.lifting:quiver.raise()
		elif held:
			held=false
			act()
		return true
	if e is InputEventMouseMotion and held:
		quiver.pin(e.position)
		return true
	return false

func release() -> void:
	held=false
	hold_to_fire=false

func point(p:Vector2) -> void:
	if win:return
	quiver.pin(p)
	if quiver.lifting and quiver.ready():loose()
	elif not quiver.lifting:quiver.raise()

func prompt() -> String:
	if win or quiver.recoil>=.0:return ""
	if not quiver.lifting:return "Draw"
	if CHALLENGE.guided(w):return "Drawing"
	if mode=="field_wall" and not open_line():return "Hold"
	return "Release" if quiver.ready() and valid() else "Drawing"

func advice() -> String:
	if notice>.0:return hint
	if CHALLENGE.guided(w):return "Draw once. Rama will aim and release."
	if mode=="field_wall":
		if course==0:return "Shoot from the left. Wait for an opening."
		if course==1:return "Change to the right flank. Break the second guard."
		return "Strike above the shield when it drops."
	return "Watch for the glint. Cut the incoming shaft." if mode=="field_shadow" else "Shoot the raised spear before it reaches Lakshmana."

func draw(g) -> void:
	if win:return
	quiver.reticle(g,mode!="field_shadow" or shout,valid())
	var x:float=g.size.x*.5
	var y:float=g.size.y-139.
	for i in plans.size():
		var p:=Vector2(x+(float(i)-(plans.size()-1)*.5)*32.,y)
		g.diamond(p,9.,g.GOLD if i<course else g.CREAM,i<=course)
	if mode!="field_wall" and not running:
		g.draw_line(Vector2(x-92.,y-28.),Vector2(x+92.,y-28.),Color("21211ecc"),6.)
		g.draw_line(Vector2(x-92.,y-28.),Vector2(x-92.+184.*clampf(beat/window,.0,1.),y-28.),Color("eca85a"),5.)

func sample(data:Dictionary) -> void:
	data.wave=course
	data.attacks=plans.size()
	data.draw=quiver.draw
	data.armed=quiver.lifting
	data.clear=valid()
	data.hit=intercepted
	data.missed=misses
	data.flank=left_side
	data.shots=quiver.fired

func in_play() -> bool:return (beat>.0 and not win) or quiver.lifting or quiver.recoil>=.0

func end() -> void:
	quiver.clear()
	w.props.family.restore()
