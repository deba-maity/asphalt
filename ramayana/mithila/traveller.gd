extends Node2D

signal footfall(point: Vector2, strength: float)

const PAINT:=preload("res://mithila/painted_performance.gd")
const STRIDE:=215.
const PHASES:=[0.,.245,.385,.5,.745,.885]
const ENTER_EDGES:=[0,8,10,12,14,16]
const SETTLE_EDGES:=[7,9,11,13,15,17]
const TURN_EDGE:=18
enum Motion { REST, ENTER, WALK, LAND, SETTLE, TURN_OUT, TURN_IN }

var identity:="rama"
var rig:=Node2D.new()
var paint
var state:=Motion.REST
var facing:=1
var next_facing:=1
var phase:=0.
var key:=0
var progress:=0.
var landing_from:=0.
var landing_to:=0.
var seconds:=0.
var voice:=0.
var eye:=0.
var hand_near:=Vector2.ZERO
var hand_far:=Vector2.ZERO
var elbow_near:=Vector2.ZERO
var elbow_far:=Vector2.ZERO
var ankle_near:=Vector2.ZERO
var ankle_far:=Vector2.ZERO
var near_sole:=Vector2.ZERO
var far_sole:=Vector2.ZERO

func make(_travelling: bool, name_: String) -> void:
	identity=name_
	add_child(rig)
	paint=PAINT.new()
	rig.add_child(paint)
	var track: Dictionary=preload("res://mithila/walk_rama_data.gd").TRACK if identity=="rama" else preload("res://mithila/walk_lakshmana_data.gd").TRACK
	paint.make("walk-"+identity,track)
	walk(0.,0.,0.,0.,0.)

func walk(delta: float, distance: float, speed: float, gaze: float, speech: float) -> void:
	seconds+=delta
	var previous_phase:=phase
	var was_walking:=state==Motion.WALK
	if absf(speed)>5.: next_facing=int(signf(speed))
	var travelling:=absf(speed)>4.5
	var reversing:=next_facing!=facing
	match state:
		Motion.REST:
			if reversing:
				state=Motion.TURN_OUT
				progress=0.
			elif travelling:
				state=Motion.ENTER
				progress=0.
		Motion.ENTER:
			progress=move_toward(progress,0. if reversing or not travelling else 1.,delta*5.2)
			if progress>=1.:
				state=Motion.WALK
				phase=float(PHASES[key])
			elif progress<=0.: state=Motion.REST
		Motion.WALK:
			if travelling and not reversing:
				phase=fposmod(phase+absf(distance)/STRIDE,1.)
			else:
				landing_from=phase
				key=PHASES.bsearch(phase+.0001)
				landing_to=float(PHASES[key]) if key<PHASES.size() else 1.
				key%=PHASES.size()
				state=Motion.LAND
				progress=0.
		Motion.LAND:
			if travelling and not reversing:
				state=Motion.WALK
			else:
				progress=minf(1.,progress+delta/maxf(.055,(landing_to-landing_from)*.71))
				phase=fposmod(lerpf(landing_from,landing_to,smoothstep(0.,1.,progress)),1.)
				if progress>=1.:
					state=Motion.SETTLE
					progress=0.
		Motion.SETTLE:
			progress=move_toward(progress,0. if travelling and not reversing else 1.,delta*(8.4 if reversing else 4.5))
			if progress>=1.: state=Motion.REST
			elif progress<=0.: state=Motion.WALK
		Motion.TURN_OUT:
			progress=move_toward(progress,1. if reversing else 0.,delta*7.7)
			if progress>=1.:
				facing=next_facing
				rig.scale.x=float(facing)
				state=Motion.TURN_IN
			elif progress<=0.: state=Motion.REST
		Motion.TURN_IN:
			progress=move_toward(progress,0.,delta*8.2)
			if progress<=0.: state=Motion.REST
	var breathing:=sin(seconds*2.12+(1.8 if identity=="lakshmana" else .0))*.72
	var u:=smoothstep(0.,1.,progress)
	match state:
		Motion.WALK,Motion.LAND: paint.pose(1.+phase,breathing*.36)
		Motion.ENTER: paint.pose_span(ENTER_EDGES[key],u,breathing)
		Motion.SETTLE: paint.pose_span(SETTLE_EDGES[key],u,breathing)
		Motion.TURN_OUT,Motion.TURN_IN: paint.pose_span(TURN_EDGE,u,breathing*.65)
		_: paint.pose_span(0,0.,breathing)
	update_sockets()
	if was_walking and state==Motion.WALK:
		if phase<previous_phase or (previous_phase<.5 and phase>=.5):
			var sole:=near_sole if phase<.5 else far_sole
			footfall.emit(Vector2(sole.x*facing,sole.y),clampf(absf(speed)/155.,.25,1.2))
	voice=lerpf(voice,smoothstep(.09,.64,speech),1.-exp(-delta*27.))
	var blink_at:=fposmod(seconds+(2.12 if identity=="rama" else .65),3.87 if identity=="rama" else 4.31)
	eye=smoothstep(0.,.047,blink_at)*(1.-smoothstep(.064,.16,blink_at))
	paint.face(eye,voice,gaze)

func update_sockets() -> void:
	hand_near=paint.sockets[PAINT.NEAR_HAND]
	hand_far=paint.sockets[PAINT.FAR_HAND]
	elbow_near=paint.sockets[PAINT.NEAR_ELBOW]
	elbow_far=paint.sockets[PAINT.FAR_ELBOW]
	ankle_near=paint.sockets[PAINT.NEAR_ANKLE]
	ankle_far=paint.sockets[PAINT.FAR_ANKLE]
	var n: Vector2=paint.sockets[PAINT.NEAR_TOE]
	var f: Vector2=paint.sockets[PAINT.FAR_TOE]
	near_sole=n if n.y>paint.sockets[PAINT.NEAR_HEEL].y else paint.sockets[PAINT.NEAR_HEEL]
	far_sole=f if f.y>paint.sockets[PAINT.FAR_HEEL].y else paint.sockets[PAINT.FAR_HEEL]

func brace() -> void:
	state=Motion.REST
	progress=0.
	facing=1
	next_facing=1
	rig.scale.x=1.
