extends "res://mithila/space/borrowed/court_stage.gd"
# All possible routes leave the shelter intact. A fall is committed only
# after the player has pointed it away from the tree and the women below.
const HOST=preload("res://mithila/space/dandaka/formation.gd")
const GROUPS:=[[0,8],[2,3,5],[6,9]]
const SAFE:=3.38
# Three files face the gate on the far side of Sita's tree. Keep
# the staff, touch targets and diamond on the same transverse line.
const SWEEP_Z:=-16.54
const FRONT_Z:=SWEEP_Z-2.62
const FILES:=[-1.92,1.92,.0]
const BAR=preload("res://mithila/space/company/bar_mount.gd")
var order:=[]
var fallen:=[]
var column:=0
var selected_base:=Vector3.ZERO
var launch:=Vector3.ZERO
var landing:=Vector3.ZERO
var focus:=Vector3.ZERO
var push:=.0
var staff:Node3D
var guard
var commander
var company
var wait:=.0
var lane:=1
var broadside:=0
var struck:=false
var flung:=false
var raised:=.0
var barrier:=Vector3.ZERO
var ring:=.0

func setup() -> void:
	var broken:=mode in ["court_gate","court_guard"]
	courtyard=GROVE.courtyard(w,stage,true,broken)
	actor("sita","sita",GROVE.SPOT,.59)
	match mode:
		"court_tree":
			lead.position=GROVE.LAND
			lead.scale=Vector3.ONE*.714
			tell("resolve","shelter")
		"court_orchard":
			order=[0,1,2] if w.chosen.get("vii_approach","west")=="west" else [1,0,2]
			lead.position=GROVE.LAND+Vector3.BACK*1.891
			lead.scale=Vector3.ONE*1.326
			enter("pick")
		"court_gate":
			lead.position=Vector3(.0,.0,-3.629)
			guard=actor("guard","ferryman",Vector3(-2.344,.0,-1.397),2.29)
			commander=actor("captain","pilot",Vector3(2.371,.0,-1.259),-2.501)
			staff=bar()
			staff.position=Vector3(.0,.691,.451)
			tell("challenge","take")
		"court_guard":
			lead.position=Vector3(.0,.0,-2.274)
			commander=actor("jambumali","guha",Vector3(-.81,.0,-7.887))
			bow("jambumali")
			staff=bar()
			company=HOST.new()
			company.form(w,stage,3,4,"PalaceGuard")
			company.group="orchard"
			for j in company.total:
				company.stations[j]=Vector3(FILES[j%3],.0,-floori(j/3.)*1.59)
			company.root.position=Vector3(.0,.0,FRONT_Z)
			# Broken trees fall away from the staff and the back rank.
			courtyard.get_node("Sal0").rotation.z=1.34
			courtyard.get_node("Sal8").position.x=3.49
			tell("archer","volleys")

func bar() -> Node3D:
	var iron:=G.new()
	var finish:=Color("576576")
	iron.rod(Vector3.LEFT*1.39,Vector3.RIGHT*1.39,.057,.057,finish,9)
	for side:float in [-1.,1.]:
		var end:=Vector3.RIGHT*side*1.156
		iron.rod(end,end+Vector3.RIGHT*side*.176,.097,.096,GOLD,9)
		iron.oval(end+Vector3.RIGHT*side*.244,Vector3(.153,.111,.111),finish,7)
	var beam:=iron.finish(stage)
	BAR.mount(beam,BAR)
	return beam

func grip(dt:float,sweep:float) -> void:
	var t:=smoothstep(.01,.71,sweep)
	# During the leap Hanuman pitches his head and shoulders forward.
	# Keep the sweep at rib height, clear of his face on the return.
	var v:=Vector3(.0,1.061+sin(PI*t)*.422,.493)
	if state=="break":v=Vector3(.0,1.045+sin(PI*t)*.116,.682)
	var p:Vector3=lead.to_global(v)
	var wind:=smoothstep(.0,.168,sweep)
	var settle:=smoothstep(.584,.8,sweep)
	var theta:=PI*lerpf(-.29,.333,smoothstep(.161,.581,sweep))*wind*(1.-settle)
	if state=="break":theta*=.659
	staff.set("holder",lead)
	staff.global_position=p
	staff.global_basis=lead.global_basis.orthonormalized()*Basis(Vector3.UP,theta)*Basis(Vector3.BACK,.17)
	for s:float in [-1.,1.]:
		lead.hands.touch(lead,s>0.,p+staff.global_basis.x*s*.256,Vector3.UP,staff.global_basis.z,.98,.91)

func arrive(phase:String) -> void:
	match phase:
		"shelter":
			var m:=GROVE.SPOT+Vector3(1.221,.0,2.436)
			seek(m)
		"choose":options=["The west wall","The east wall"]
		"pick":
			var group:Array=GROUPS[order[column]]
			selected_base=GROVE.ORCHARD[group[0]]
			var side:=signf(selected_base.x-GROVE.TREE.x)
			landing=selected_base+Vector3(-.91*side,.0,.21)
			launch=lead.position
			focus=launch.lerp(selected_base,.54)
			mark=selected_base
		"push":
			options=["Cast left","Cast right"]
			selected=1 if selected_base.x<GROVE.TREE.x else 0
		"take":seek(Vector3(.0,.0,-.332))
		"brace":
			lane=0 if success==0 else 1
			struck=false
			raised=.0
		"volleys":
			struck=false
			raised=.0
			flung=false
		"break":
			launch=lead.position
			landing=commander.position+Vector3.BACK*1.174
		"line":
			archers.jambumali.hide()
			show("jambumali",false)
			if column==0:lead.position=Vector3(.0,.0,SWEEP_Z)

func clear_path(p:Vector3) -> Vector3:
	if state!="shelter":return p
	var v:=p-GROVE.SPOT
	var gap:=v.length()
	if gap<1.432:return GROVE.SPOT+v.normalized()*1.432
	return p

func outwards() -> int:return 0 if selected_base.x<GROVE.TREE.x else 1

func step(dt:float,axis:Vector2) -> void:
	face("sita",lead.eye_position(),dt,"idle",1.,"look")
	match state:
		"shelter","choose":shelter(dt,axis)
		"pick","bound","push","fall":orchard(dt)
		"take","brace","swing":gate(dt,axis)
		"volleys","break","line","rush":defend(dt,axis)

func shelter(dt:float,axis:Vector2) -> void:
	if state=="shelter":
		run(axis,dt,Rect2(-5.,-16.,11.,11.),2.816)
		ring=smoothstep(.0,1.,time)
		if distance<.47:
			w.chosen.vii_protect=true
			enter("choose",false)
	else:
		var at:=GROVE.TREE+Vector3(-6. if selected==0 else 6.,.0,.0)
		lead.face_direction(at-lead.position,dt,5.34)
		lead.play(time,dt,"ready",at)
	lens(GROVE.SPOT+Vector3(3.293,3.18,5.016),GROVE.SPOT+Vector3(.0,1.02,.249),51.,dt)

func orchard(dt:float) -> void:
	if state=="pick":
		lead.play(time,dt,"crouch",selected_base,.42)
		lead.face_direction(selected_base-lead.position,dt,8.)
		var look_down:=focus+Vector3(.0,10.48,8.386)
		look_down.z=minf(look_down.z,.122)
		lens(look_down,focus,55.,dt)
		return
	if state=="bound":
		if leap(launch,landing,time,1.453,dt,18.122):
			w.foley.play("leaves",-14.)
			enter("push")
	elif state=="push":
		lead.face_direction(selected_base-lead.position,dt,11.)
		lead.play(time,dt,"ready",selected_base)
	elif state=="fall":
		var stroke:=smoothstep(.0,.293,time)*(1.-smoothstep(.379,.709,time))
		lead.play(time,dt,"strike",selected_base+Vector3.UP,stroke)
		var group:Array=GROUPS[order[column]]
		for i in group.size():
			var index:int=group[i]
			var limb:Node3D=courtyard.get_node("Sal"+str(index))
			var u:=clampf((time-.224-.169*i)/.915,.0,1.)
			var side:=signf(GROVE.ORCHARD[index].x-GROVE.TREE.x)
			limb.rotation=Vector3(.0,.0,-side*u*u*1.452)
		if time>.283 and not struck:
			struck=true
			w.foley.play("timber",-9.)
		if time>1.477:
			fallen.append_array(group)
			column+=1
			if column==3:
				w.chosen.vii_boughs=fallen.duplicate()
				w.tasks.complete()
			else:enter("pick")
			return
	# Keep the lens inside the south wall as he lands beside the gate.
	var sweep:float=smoothstep(-6.42,-1.79,lead.position.z)
	var eye_at:Vector3=lead.position+Vector3(-3.79*sweep,3.54,4.361-2.836*sweep)
	# Aiming halfway to the next trunk can lose him entirely on a long leap.
	var lead_in:=smoothstep(.947,1.453,time) if state=="bound" else 1.
	var toward:Vector3=lead.position.lerp(selected_base,lerpf(.062,.519,lead_in))+Vector3.UP*1.217
	lens(eye_at,toward,49.,dt)

func gate(dt:float,axis:Vector2) -> void:
	var source:Vector3=guard.position if lane==0 else commander.position
	if state=="take":
		run(-axis,dt,Rect2(-1.54,-5.68,3.14,6.22),3.337)
		lens(Vector3(.0,2.874,-6.483),Vector3(.0,1.128,-.543),55.,dt)
		return
	for i in 2:
		var foe=guard if i==0 else commander
		var id:="guard" if i==0 else "captain"
		if i<success:continue
		var ready:=i==lane
		var force:=smoothstep(.548,1.328,time) if state=="brace" and ready else 1. if ready else .0
		foe.position=Vector3(-1. if i==0 else 1.,.0,.0)*(2.443-1.431*force)+Vector3.FORWARD*(1.373-.556*force)
		face(id,lead.eye_position(),dt,"strike" if ready else "idle",force,"firm")
	lead.face_direction(source-lead.position,dt,11.)
	if state=="brace":
		raised=move_toward(raised,.0,dt)
		if time>1.13 and (raised>.0 or axis.x*(1. if lane==0 else -1.)>.49):
			enter("swing",false)
			w.foley.play("timber",-11.)
		elif time>1.432:
			misses+=1
			time=.0
			say("Hanuman","Catch the blow on the iron.",1.038)
		lead.play(time,dt,"guard",source,1. if raised>.0 else .16)
	else:
		lead.play(time,dt,"strike",source,sin(PI*clampf(time/.751,.0,1.)))
		var opponent=guard if lane==0 else commander
		# Follow the iron away from Hanuman. Falling forward drove the
		# helmet into his chest while his hands were still on the bar.
		var fall:=smoothstep(.288,.768,time)
		var away:Vector3=lead.position.direction_to(opponent.position).slide(Vector3.UP).normalized()
		opponent.position+=away*.387*fall
		opponent.position.y=.131*fall
		opponent.rotation.x=-1.463*fall
		if time>.805:
			show("guard" if lane==0 else "captain",false)
			success+=1
			if success==2:
				w.chosen.vii_bar=true
				w.tasks.complete()
				return
			enter("brace",false)
	grip(dt,time if state=="swing" else .0)
	lens(Vector3(.0,2.68,-5.374),Vector3(.0,1.142,-.552),46.,dt)

func defend(dt:float,axis:Vector2) -> void:
	if state=="volleys":
		raised=maxf(.0,raised-dt)
		run(Vector2(axis.x,.0),dt,Rect2(-2.79,-2.29,5.58,.031),3.824)
		var aim_at:Vector3=lead.position+Vector3.UP*1.203
		aim_bow("jambumali",aim_at,dt,smoothstep(.0,.681,time))
		if not flung and time>.716:
			barrier=aim_at
			flung=true
			shoot(archers.jambumali.loose_arrow(),aim_at,.548)
		if time>1.226:
			if raised>.0 or absf(barrier.x-lead.position.x)>.813:
				success+=1
				w.foley.play("timber",-15.)
			else:
				misses+=1
				say("Hanuman","Turn his arrow or leave its path.",1.26)
			time=.0
			flung=false
			if success>=2:
				enter("break",false)
				return
		if raised>.0:lead.play(time,dt,"guard",commander.position)
		grip(dt,raised)
		lens(Vector3(.0,2.236,.436),Vector3(.0,1.256,-5.751),54.,dt)
		return
	if state=="break":
		var done:=leap(launch,landing,time,1.024,dt)
		# Let the archer track the leap, then recoil with his bow.
		var recoil:=smoothstep(.822,1.063,time)
		commander.position=landing-Vector3.BACK*1.174+Vector3(.243,.0,-.225)*recoil
		aim_bow("jambumali",lead.position+Vector3.UP*(1.11-.71*recoil),dt,1.)
		grip(dt,clampf(time-.471,.0,.793))
		var p:Vector3=lead.position.lerp(landing,.36)
		lens(p+Vector3(3.131,2.16,2.469),p+Vector3.UP*.921,54.,dt)
		if done:
			w.foley.play("timber",-11.)
			enter("line")
		return
	var elapsed:=time if state=="rush" else .0
	company.index=column
	company.pose=smoothstep(.07,.695,elapsed)
	company.advance(dt,.0)
	company.root.position=Vector3(.0,.0,FRONT_Z)
	var desired:float=FILES[column]
	if state=="line":
		run(Vector2(axis.x,.0),dt,Rect2(-3.,SWEEP_Z-.011,6.,.022),4.261)
		lead.face_direction(Vector3.FORWARD,dt,9.46)
		if absf(desired-lead.position.x)<.58 and destination.is_finite():destination=Vector3.INF
	else:
		lead.play(time,dt,"strike",lead.position+Vector3.FORWARD*3.,sin(PI*minf(1.,time/.718)))
		if time>.731:
			column+=1
			if column>=3:
				w.chosen.vii_generals=true
				w.tasks.complete()
				return
			enter("line",false)
	grip(dt,elapsed)
	lens(Vector3(.89,3.69,SWEEP_Z+2.29),Vector3(.0,.964,FRONT_Z+.92),58.,dt)

func press() -> void:
	match state:
		"shelter","take":
			if distance>.8:destination=mark
			elif state=="take":
				w.foley.play("timber",-13.)
				enter("brace")
			else:
				w.chosen.vii_protect=true
				enter("choose",false)
		"choose":
			w.chosen.vii_approach="west" if selected==0 else "east"
			w.tasks.complete()
		"pick":enter("bound",false)
		"push":
			if selected!=outwards():
				misses+=1
				say("Hanuman","That turns the branches towards Sita. Push outwards.")
			else:
				struck=false
				enter("fall",false)
		"brace","volleys":raised=.438
		"line":
			var side:float=FILES[column]
			if absf(side-lead.position.x)>.667:destination=Vector3(side,.0,SWEEP_Z)
			else:
				w.foley.play("timber",-11.)
				enter("rush",false)

func verb() -> String:
	match state:
		"shelter":return "Spare tree"
		"choose":return "Draw them out"
		"pick":return "Leap"
		"push":return "Push"
		"take":return "Take bar"
		"brace":return "Block"
		"volleys":return "Deflect"
		"line":return "Sweep"
	return ""

func hint() -> String:
	match state:
		"shelter":return "Step outside the roots. Keep Sita’s tree standing."
		"choose":return "Which wall will you challenge first?"
		"pick":return "Leap to the next group of trees."
		"push":return "Push the trunks away from Sita’s shelter."
		"take":return "Lift the iron bar from the gate."
		"brace":return "Catch the blow when the ring closes."
		"volleys":return "Step aside or deflect each arrow as it arrives."
		"line":return "Reach the marked flank and swing the bar."
	return ""

func overlay(g) -> void:
	if state in ["shelter","push"]:
		var line:=PackedVector2Array()
		for j in 45:
			var p:=GROVE.SPOT+Vector3(cos(TAU*j/44.)*2.214,.038,sin(TAU*j/44.)*2.214)
			if not w.view.camera.is_position_behind(p):line.append(g.projected(p))
		if line.size()>1:g.draw_polyline(line,g.GOLD,2.319,true)
	if state=="brace" or state=="volleys":
		var point:Vector3=eye("guard" if lane==0 else "captain") if state=="brace" else eye("jambumali")
		var radius:=29.+48.*(1.-smoothstep(.0,1.123,time))
		var p:Vector2=g.projected(point)
		g.draw_arc(p,radius,.0,TAU,38,g.INK,5.799,true)
		g.draw_arc(p,radius,.0,TAU,38,g.GOLD if time>.784 else g.CREAM,2.537,true)
	if state=="line":
		var p:=Vector3(FILES[column],1.934,FRONT_Z)
		g.diamond(g.projected(p),16.,g.GOLD)

func report(data:Dictionary) -> void:
	data.outwards=outwards()
	data.fallen=fallen
	data.column=column
	data.block=raised
	data.incoming=flung
