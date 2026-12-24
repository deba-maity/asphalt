extends "res://mithila/space/borrowed/giant_stage.gd"
const LANES:=[1,3,4,2]
const CHASSIS:=Vector3(.0,1.157,-28.736)
var captain
var flank:=-1.
var guard:=[]
var path:=[]
var approach:=.0
var broken:=false
var side:=1.

func leader() -> String:return "nila" if mode=="giant_advance" else "hanuman"

func setup() -> void:
	field("east" if mode=="giant_advance" else "north")
	brothers()
	listener="rama"
	match mode:
		"giant_advance":
			lead.position=COUNCIL+Vector3(2.051,.0,-1.407)
			captain=actor("prahasta","sumantra",ENTRY)
			company=COMPANY.new()
			company.build(w,stage,Vector3(.0,.0,-26.74),6,2)
			for j in 6:
				var plank:=kit.bead(stage,company.aim(j),Vector3(.762,1.067,.173),"823f31")
				kit.bead(plank,Vector3(.0,.0,.594),Vector3(.274,.313,.821),"f4c363")
				guard.append(plank)
			tell("advance","screen")
		"giant_challenge":
			lead.position=COUNCIL
			friend("nila",COUNCIL+Vector3(2.748,.0,-2.185),PI)
			actors.rama.position+=Vector3.RIGHT*1.212
			chariot(CHASSIS)
			sovereign(CHASSIS)
			bow("ravana")
			archers.ravana.hide()
			tell("chariot","mount")
		"giant_mercy":
			sovereign(ENTRY)
			king.crown.hide()
			chariot(CHASSIS+Vector3(-3.887,-.944,.0))
			cart.rotation.z=.873
			lead.position=COUNCIL+Vector3(2.433,.0,-2.111)
			tell("release","makeway")

func arrive(phase:String) -> void:
	match phase:
		"screen":
			draw_bow("rama")
			w.chosen.ix_prahasta=false
		"breach":
			origin=lead.position
			landing=captain.position+Vector3.BACK*.784
		"mount":
			origin=actors.rama.position
		"wheel":
			draw_bow("rama")
			archers.ravana.show()
		"makeway":
			options=["Open the left","Open the right"]
		"withdraw":
			origin=lord.position
			landing=Vector3(side*3.592,.0,-30.27)

func opening(dt:float,axis:Vector2) -> void:
	var shooter=actors.rama
	if state=="breach":
		var done:=leap(origin,landing,time,1.51,dt,12.92)
		face("prahasta",lead.eye_position(),dt)
		if time>1.231:lead.play(time,dt,"strike",captain.eye_position(),smoothstep(1.21,1.51,time))
		lens(lead.position+Vector3(3.421,1.584,2.463),lead.position+Vector3.UP*1.101,50.,dt)
		if done:
			w.chosen.ix_prahasta=true
			w.impact("swing",-14.,.793)
			w.tasks.complete()
		return
	var row:int=LANES[target_id]
	var retreat:=smoothstep(.0,.57,tempo)
	var shield:float=.5+.5*sin(tempo*2.951+.67*row)
	var lower:=smoothstep(.31,.688,shield)
	company.power[row]=1.-lower
	company.refresh(dt,.0)
	face("prahasta",shooter.eye_position(),dt,"strike",.519)
	for i in guard.size():
		var loss:float=1.128 if company.fallen_time[i]>=.0 else .993*lower if i==row else .0
		guard[i].position=company.aim(i)+Vector3(.0,-.197-loss,.231)
		guard[i].rotation.x=-loss*.741
	face("lakshmana",captain.position,dt)
	lead.play(time,dt,"ready",captain.position)
	var p:Vector3=shooter.position
	var dx:=flank*.731
	lens(p+Vector3(dx,1.81,1.441),p+Vector3(.0,1.153,-12.278),47.,dt)
	var selected_side:=-1. if row<3 else 1.
	target_bow(dt,axis,company.aim(row),lower>.534 and flank==selected_side)

func harness(dt:float,axis:Vector2) -> void:
	var p:Vector3=lead.position+Vector3.UP*1.416
	lead.play(time,dt,"crouch",lord.position,.378)
	face("lakshmana",lord.position,dt)
	if state=="mount":
		var u:=smoothstep(.0,.751,time)
		actors.rama.position=origin.lerp(p,u)+Vector3.UP*1.436*4.*u*(1.-u)
		face("rama",lord.position,dt)
		lens(lead.position+Vector3(3.583,2.473,3.191),lead.position+Vector3.UP*1.736,43.,dt)
		if u>=1.:enter("wheel")
		return
	if broken:
		var u:=smoothstep(.0,.743,charge)
		cart.position=CHASSIS+Vector3(1.337*u,-1.126*u,.0)
		cart.rotation.z=-.516*u
		charge+=dt
		lord.position=CHASSIS+Vector3(-.563*u,-1.157*u,1.021*u)
	else:
		cart.position=CHASSIS+Vector3(1.293*sin(tempo*1.161),.0,.719)
		lord.position=cart.position
		for wheel in wheels:wheel.rotation.x=w.clock*2.111
	actors.rama.position=p
	var visible:=true
	var focus:=Vector3.ZERO
	match target_id:
		0,1:
			aim_bow("ravana",actors.rama.eye_position(),dt,.571)
			focus=wheels[target_id].global_position
		2:
			aim_bow("ravana",actors.rama.eye_position(),dt,.5+.5*sin(time*2.713))
			focus=archers.ravana.global_position
			visible=charge>.671
		3:
			face("ravana",actors.rama.eye_position(),dt)
			focus=eye("ravana")+Vector3.UP*.236
	lens(p+Vector3(.617,1.823,1.548),Vector3(.0,1.125,-26.043),34.,dt)
	target_bow(dt,axis,focus,visible)

func impact(at:Vector3) -> void:
	scatter(at,.62,SET.TIMBER,7)
	success+=1
	if state=="screen":
		company.retreat(LANES[target_id])
		target_id+=1
		if target_id==LANES.size():
			stop_bow()
			enter("breach")
			return
		tempo=.0
	else:
		match target_id:
			0,1:
				wheels[target_id].hide()
				broken=target_id==1
			2:archers.ravana.hide()
			3:
				king.crown.hide()
				stop_bow()
				w.chosen.ix_disarmed=quiver.fired
				w.tasks.complete()
		target_id+=1
	quiver.focus()

func step(dt:float,axis:Vector2) -> void:
	tempo+=dt
	match state:
		"screen","breach":opening(dt,axis)
		"mount","wheel":harness(dt,axis)
		"makeway":
			face("hanuman",lord.eye_position(),dt)
			lens(Vector3(4.253,2.916,-24.942),lord.position+Vector3.UP*1.332,39.,dt)
		"withdraw":
			travel("ravana",landing,2.792,dt,.377)
			var p:Vector3=lord.position
			lens(p+Vector3(2.671,2.171,4.732),p+Vector3.UP*.933,39.,dt)
			if p.distance_to(landing)<.487:
				w.chosen.ix_mercy="east" if side>0 else "west"
				w.tasks.complete()

func alternate() -> void:
	if state=="screen":
		flank*=-1.
		quiver.focus()
		return
	super.alternate()

func secondary() -> String:return "Swap side" if state=="screen" else super.secondary()

func press() -> void:
	if state=="makeway":
		side=-1. if selected==0 else 1.
		enter("withdraw",false)

func verb() -> String:return "Make way" if state=="makeway" else ""

func hint() -> String:
	if state=="screen":
		var correct:=-1. if LANES[target_id]<3 else 1.
		if flank!=correct:return "Swap to the %s side to see past the shield." % ("right" if correct>0 else "left")
		return "Shoot above the lowered shield.  %d / 4" % target_id
	if state=="wheel":
		if target_id<2:return "From Hanuman’s shoulders, take the wheels."
		return "Break Ravana’s bow." if target_id==2 else "Strike the crown. Spare the king."
	if state=="makeway":return "Call the company back from one road to Lanka."
	return ""

func report(data:Dictionary) -> void:
	data.swap=state=="screen" and flank!=(-1. if LANES[target_id]<3 else 1.)
