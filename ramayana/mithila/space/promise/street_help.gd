extends RefCounted

# Malini offers directions, not a quest lock. Both street jobs are done on
# the way to the existing gate. Walking past either one remains a valid choice.
const CRAFT=preload("res://mithila/space/promise/street_craft.gd")
const POTS:=CRAFT.LAMPS
const SILK:=CRAFT.SILK
const Z:=[40.1,36.2,32.27,28.35,24.29,20.36,16.4,12.3]
const LANES:=[[-1,1],[-1],[0],[1],[-1,0],[-1],[1],[0]]
const TILT:=[-1,1,0,1,0,-1,1,-1]
const START:=44.4
const STOP:=8.11
const LEFT:=-22.
const PICKUP:=[
	{"title":"The potter’s cart","task":POTS,"x":.0,"z":45.82},
	{"title":"The silk roll","task":SILK,"x":LEFT,"z":45.08}]
var lanes:=LANES.duplicate(true)
var lifts:=TILT.duplicate()
var craft:=CRAFT.new()
var grip:=preload("res://mithila/space/kosala/grip.gd").new()
var enabled:=false
var way:=""
var line:=0
var lane:=0
var next:=0
var side:=.0
var run:=START
var speed:=.0
var waiting:=true
var stopped:=false
var rest:=false
var active:=false
var abrupt:=false
var best:=0
var missed:=0
var first_frame:=false
var axis_locked:=false
var driving:=false

func build(w) -> void:
	if w.area=="vigil":
		craft.at_dusk(w.district.root,w.chosen.get("street",""))
		return
	if w.area!="city" or float(w.rows[-1].z)<.0:return
	var outcome:String=w.chosen.get("street","")
	if outcome in [POTS,SILK,"walked"]:return
	enabled=true
	if w.chosen.get("crossing_party")=="together":
		if w.chosen.get("ford")=="bridge":
			lanes[1]=[-1,0,1]
			lanes[5]=[-1,0,1]
		else:
			lifts[2]=2
			lifts[4]=2
	craft.build(w.district.root,Z,lanes,lifts)
	craft.street.visible=w.step_id()==8

func offer(w) -> String:
	if not enabled or w.phase!="roam" or w.step_id()!=8:return ""
	for p in PICKUP:
		if w.at().distance_to(Vector2(p.x,p.z))<2.39:return p.task
	return ""

func advertise(w) -> void:
	if not enabled:return
	craft.street.show()
	w.message_for("Help the potter or weavers, or walk straight to the blue silk.",6.5)

func ready(w) -> void:
	if not enabled or w.step_id()!=8:return
	var state:Dictionary=w.chosen.get("on_street",{})
	if state.get("way","") in [SILK,POTS]:start(w,state.way,state)

func save(w) -> void:
	w.chosen["on_street"]={"way":way,"line":line,"lane":lane,"next":next,"side":side,"run":run,"missed":missed,"best":best}
	w.checkpoint_pos=w.at()
	w.return_heading=PI
	w.checkpoint()

func start(w,chosen:String,state:Dictionary={}) -> void:
	way=chosen
	driving=way==POTS
	line=clampi(int(state.get("line",0)),0,Z.size())
	run=clampf(state.get("run",START),STOP,START)
	lane=clampi(int(state.get("lane",0)),-1,1)
	next=clampi(int(state.get("next",0)),-1,1)
	side=clampf(state.get("side",.0),-1.,1.)
	best=int(state.get("best",0))
	missed=int(state.get("missed",0))
	active=true
	first_frame=true
	w.phase="street"
	w.interact_lock=.27
	w.steer_to.clear()
	w.view.hold()
	w.view.manual_camera=false
	w.view.resume_render()
	craft.carts.visible=driving
	craft.silks.visible=not driving
	for person in [w.hero,w.view.actors.lakshmana]:
		person.stop()
		person.rotation.y=PI
		person.position=location(w,person)
	w.district.crowd.direct(true)
	pose(w,.0,.0)
	if state.is_empty():save(w)
	w.guide.refresh()

func request(where:int) -> void:
	if not active or rest:return
	next=clampi(where,-1,1)

func handle(w,e:InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1,KEY_LEFT,KEY_A:request(-1)
			KEY_2,KEY_UP,KEY_W:request(0)
			KEY_3,KEY_RIGHT,KEY_D:request(1)
			_:return false
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT:request(-1)
			JOY_BUTTON_DPAD_UP:request(0)
			JOY_BUTTON_DPAD_RIGHT:request(1)
			_:return false
	elif e is InputEventJoypadMotion:
		if e.axis==JOY_AXIS_LEFT_X:
			if absf(e.axis_value)>.64 and not axis_locked:
				request(1 if e.axis_value>.0 else -1)
				axis_locked=true
			elif absf(e.axis_value)<.38:axis_locked=false
		elif e.axis==JOY_AXIS_LEFT_Y and e.axis_value<-.64:request(0)
		else:return false
	else:return false
	w.get_viewport().set_input_as_handled()
	return true

func verb() -> String:
	if rest:return "Leave lamps" if driving else "Set down silk"
	if waiting:return "Push the cart" if driving else "Walk together"
	return "Brake" if driving else "Wait"

func action(w) -> void:
	if not active:return
	if rest:
		finish(w,true)
		return
	waiting=not waiting
	w.interact_lock=.163

func location(w,person) -> Vector3:
	var main:bool=person==w.hero
	if driving:return Vector3(side*CRAFT.GAP,.0,run+1.478) if main else Vector3(side*CRAFT.GAP*.718,.0,run+2.822)
	return Vector3(LEFT+(-.817 if main else .817),CRAFT.LOOM_Y,run+.384)

func clear() -> bool:
	if line>=Z.size():return true
	if driving:
		for opening in lanes[line]:
			if absf(side-float(opening))<.151:return true
		return false
	return lifts[line]==2 or absf(side-float(lifts[line]))<.125

func pose(w,dt:float,advance:float) -> void:
	grip.restore()
	var bodies:=[w.hero,w.view.actors.lakshmana]
	for person in bodies:
		var dest:=location(w,person)
		var v:Vector3=(dest-person.position)/dt if dt>.00001 else Vector3.ZERO
		# The crossing is authored between the pedestrian paths. Sample actual
		# strides here. The leading handles, not the chase AI, set foot travel.
		person.walk(Vector3.FORWARD*minf(v.length(),2.42),dt,w.paths.LIMITS,w.clock)
		person.position=dest
		person.rotation.y=PI
	if driving:
		craft.cart.position=Vector3(side*CRAFT.GAP,0,run)
		craft.wheel.rotation.x-=advance/CRAFT.AXLE
		var near:=craft.cart.position+Vector3(.0,1.026,CRAFT.BAR)
		grip.carry(w.hero,near,.269,1.,.723)
	else:
		var beam:=craft.bundle
		beam.position=Vector3(LEFT,CRAFT.LOOM_Y+1.026+.317*absf(side),run)
		beam.rotation.z=.25*side
		for i in 2:
			var x:float=-.817 if i==0 else .817
			for sign_x:float in [-1.,1.]:
				var local:=Vector3(x+.20*sign_x,.0,.062)
				var point:=beam.to_global(local)
				grip.touch(bodies[i],sign_x<.0,point,Vector3.RIGHT*sign_x+Vector3.UP*.24,Vector3.FORWARD+Vector3.UP*.236,1.,.593)
	for person in bodies:
		w.view.sync_shadow(person.actor)

func advance_street(w,dt:float) -> void:
	var previous:=run
	var guard:float=1.118 if driving else .698
	var locked:bool=line>0 and run>float(Z[line-1])-(1.02 if driving else .53)
	if line<Z.size() and run<=float(Z[line])+guard and clear():locked=true
	if not locked:lane=next
	side=move_toward(side,float(lane),dt*(1.863 if driving else 2.251))
	var wall:float=STOP
	if not clear():wall=float(Z[line])+guard
	var to_stop:=maxf(.0,run-wall)
	var desired:=minf(2.126 if driving else 1.819,sqrt(to_stop*6.48)) if not waiting else .0
	speed=move_toward(speed,desired,dt*(3.934 if desired<speed else 2.261))
	run=maxf(wall,run-dt*speed) if run>=wall else run
	var caught:=not waiting and wall>STOP and run<=wall+.018
	if caught and not stopped and not abrupt:
		abrupt=true
		missed+=1
	stopped=caught
	if run<=STOP+.011:
		rest=true
		speed=.0
		run=STOP
	pose(w,dt,previous-run)
	if not waiting and not rest and not stopped:w.director.played_seconds+=dt
	if line<Z.size() and run<=float(Z[line]):
		line+=1
		if not abrupt:best+=1
		abrupt=false
		if line%2==0:save(w)

func frame(w,dt:float) -> void:
	if not active:return
	advance_street(w,dt)
	var row:=.0 if driving else LEFT
	var pitch:=.0 if driving else .47
	var follow:=side*.52 if driving else .0
	var focus:=Vector3(row+follow,.68+pitch,run-.498)
	w.view.frame(Vector3(row+follow,4.846-pitch,run+5.471),focus,53.,dt,first_frame)
	first_frame=false
	w.district.effects(dt,w.crossing,w.step_id())
	w.guide.refresh()
	w.view.render(dt)

func finish(w,delivered:bool) -> void:
	if not active:return
	active=false
	enabled=false
	grip.restore()
	var outcome:=way if delivered else "walked"
	if delivered:
		w.chosen["street_flow"]=best
		w.chosen["street_brakes"]=missed
		if driving:
			craft.cart.position.x=1.886
			craft.cart.rotation.y=.384
		else:
			craft.bundle.position.y=CRAFT.LOOM_Y+.103
	else:craft.street.hide()
	w.chosen.erase("on_street")
	w.chosen["street"]=outcome
	w.district.crowd.direct(false)
	w.hero.stop()
	w.view.actors.lakshmana.stop()
	w.hero.rotation.y=PI
	w.view.recenter()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.footpath.clear()
	w.phase="roam"
	w.interact_lock=.292
	w.last_position=Vector2.INF
	w.plan_time=.0
	w.update_target()
	w.checkpoint_pos=w.at()
	w.return_heading=PI
	w.checkpoint()
	w.guide.refresh()
	if delivered:
		var praise:="These lamps will light the way tonight." if driving else "They’ll hang the blue silk for the procession."
		w.message_for(praise,5.)
	else:w.message_for("The blue silk marks the entrance to the garden.",4.)

func advice() -> String:
	if rest:return "The potter has your place ready." if driving else "The weavers can take it from here."
	if waiting:
		return "Steer the lamps through the gaps between the pots." if driving else "Lift the end that passes over each rack. Stay low under poles."
	if line>=Z.size():return "Bring the lamps to the end of the lane." if driving else "Carry the silk together to the garden."
	if not driving:
		match lifts[line]:
			2:return "The weavers raised the bar. Walk straight through."
			-1:return "Raise Rama’s end over the cloth on the left."
			1:return "Raise Lakshmana’s end over the cloth on the right."
			_:return "Both lower the roll under the wooden bars."
	if lanes[line].size()==3:return "The family moved the pots. The whole lane is clear."
	if lanes[line].size()>1:
		return "The middle is blocked. Take either side." if line==0 else "Keep to the left or the centre."
	match lanes[line][0]:
		-1:return "Take the cart to the left of the pots."
		0:return "Thread the gap through the middle."
		_:return "Pass the pots on the right."

func hud(g) -> void:
	var w:float=g.size.x
	var height:float=g.size.y
	var span:float=minf(w-374.,716.)
	var label:="THE POTTER’S LAMPS" if driving else "THE WEAVERS’ SILK"
	g.draw_rect(Rect2(0.,.0,w,118.),Color("101c21c8"))
	g.text_ink(label+"      /      %d   OF   %d"%[line,Z.size()],Vector2(32,38),17,g.GOLD,span)
	g.text_ink(advice(),Vector2(32,81),22,g.CREAM,w-371.)
	if stopped or waiting and line>0:
		var mark:="Braced. Find the opening." if stopped else "At rest"
		g.draw_rect(Rect2(w*.5-196.,height-177.,392.,42.),Color("111a20e2"))
		g.text_ink(mark,Vector2(w*.5,height-148.),19,g.GOLD,388.,true)
	if not rest:
		var y:=height-123.
		g.draw_line(Vector2(26.,y),Vector2(593.,y),Color("201311b8"),7.)
		g.draw_circle(Vector2(308.+side*195.,y),8.,g.MINT)
