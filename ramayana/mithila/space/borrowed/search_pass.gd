extends "res://mithila/space/borrowed/search_field.gd"
# Hanuman can clear a gap the party cannot. On the high route he signals a
# second path below. On the lower route the whole party can use each shelf.
const TOOLS=preload("res://mithila/space/borrowed/signwork.gd")
const HIGH:=[Vector3(0,4.32,0),Vector3(-2.46,5.52,-5.93),Vector3(1.41,6.32,-11.87),Vector3(4.,5.41,-18.)]
const LOW:=[Vector3(0,4.32,0),Vector3(1.4,3.16,-3.83),Vector3(4.39,2.421,-6.96),Vector3(2.57,3.27,-10.86),Vector3(5.392,4.33,-14.02),Vector3(4.,5.41,-18.)]
const RADII:=[1.872,1.483]
const LANDMARKS:=["the red fig","the two pale stones","the long green leaves"]
const CALLS:=["Angada","Jambavan"]
var route:=[]
var perches:=[]
var below:=[]
var stage_index:=0
var jumping_from:=Vector3.ZERO
var jumping_to:=Vector3.ZERO
var crossing_time:=.0
var drift:=.0
var footing:=.0
var allowed:=true
var perching:=false
var heard_call:=false
var safe_left:=false
var order:=[]
var pair:=[]
var guide_to:=[]
var linger:=.0
var source:=Vector3.ZERO
var rim:=Vector3.ZERO
var rope:Node3D
var tool:=TOOLS.new()
var recipient
var saved:=[]
var lift:=.0
var reached:=false

func setup() -> void:
	match mode:
		"search_scout":
			line_up()
			jumping_to=base+Vector3(-.31,4.32,-10.41)
			ground.shelf(jumping_to,2.28,1.76)
			ground.shelf(jumping_to+Vector3(-2.9,-.31,-4.261),1.84,1.629)
			ground.tree(jumping_to+Vector3(-2.9,-.31,-4.26))
			ground.shelf(jumping_to+Vector3(2.741,-1.31,-3.799),2.14,1.782)
			ground.stone_pair(jumping_to+Vector3(2.71,-1.307,-3.785))
			ground.blade(base+Vector3(1.731,.0,-4.771))
			ground.finish()
			tell("south","run")
		"search_crossing":
			route=HIGH if high_path else LOW
			for i in route.size():
				var p:Vector3=base+route[i]
				ground.shelf(p,1.921 if i==0 else 1.707,1.964)
				if i%2:ground.blade(p+Vector3.LEFT*1.21)
			if high_path:
				for i in HIGH.size():
					var p:=base+Vector3(4.586,.682+i*.112,HIGH[i].z)
					# The last high spur rises over the old path. Turn
					# the lower path round it at the same walking distance.
					if i==HIGH.size()-1:
						var run:Vector3=below[i-1]
						p=run+(p-run).rotated(Vector3.UP,-.561)
					below.append(p)
					ground.shelf(p,1.472,2.082,Color("926e51"))
					if i>0:ground.span(p,below[i-1],1.117)
			ground.finish()
			lead.position=base+route[0]
			for i in 2:
				party[i].position=(below[0] if high_path else lead.position)+Vector3(i*1.37-.685,.0,1.216)
			tell("short" if high_path else "long","launch")
		"search_signals":
			# Each of the three pairs is visible from its own overlook.
			order=[2,0,1] if high_path else [1,2,0]
			for i in 4:
				var top:=base+Vector3(-3.71,5.41,-5.13*i)
				perches.append(top)
				ground.shelf(top,1.62,1.88)
				if i>0:ground.span(perches[i-1],top,1.183)
				var p:=base+Vector3(1.737,.493,-5.13*i)
				ground.shelf(p,.97,1.23)
				below.append(p)
			for i in 3:
				var pair_here:=[]
				for j in 2:
					var p:Vector3=below[i]+Vector3((2.*j-1.)*2.421,.0,-2.631)
					pair_here.append(p)
					ground.shelf(p,1.467,1.336)
					var true_lane:=lane_at(i)==j
					var clue:int=order[i] if true_lane else (order[i]+1)%3
					var sign_point:=p+Vector3((2*j-1)*(.99 if clue==0 else .933),.0,-.394)
					match clue:
						0:ground.tree(sign_point,true)
						1:ground.stone_pair(sign_point,true)
						2:
							for n in 5:ground.blade(sign_point+Vector3.RIGHT*.209*(n-2),true)
					ground.span(below[i],p,.567)
					if true_lane:ground.span(p,below[i+1],.791)
				pair.append(pair_here)
			ground.finish()
			lead.position=perches[0]
			for i in 2:party[i].position=below[0]+Vector3((i-.5)*.725,.0,.261)
			tell("split","signal")
		"search_vine":
			rim=base+Vector3(.0,4.318,-4.621)
			ground.shelf(rim,3.472,2.19)
			ground.shelf(base+Vector3(.0,1.572,.0),3.4,1.431)
			ground.blade(rim+Vector3(-2.82,.0,-.6))
			ground.finish()
			lead.position=rim+Vector3.BACK*1.173
			for i in 2:
				party[i].position=base+Vector3((i-.5)*3.2,1.572,.0)
			rope=tool.bar(stage,lead.position,prince.position,.037,"95713c")
			rope.hide()
			tell("call","choose")

func lane_at(i:int) -> int:return (i+int(high_path))%2

func arrive(phase:String) -> void:
	match phase:
		"run":seek(base+Vector3.FORWARD*5.211)
		"survey":options=["The red fig","The pale stones"]
		"launch":
			var p:Vector3=base+route[stage_index]
			var delta:Vector3=route[stage_index+1]-route[stage_index]
			jumping_to=p+delta
			seek(p+delta.slide(Vector3.UP).normalized()*.868)
		"signal":
			options=["Signal left","Signal right"]
			selected=0
		"perch":seek(perches[stage_index])
		"choose":
			if saved.size()==2:
				w.chosen.vi_reunited=true
				set_checkpoint(Vector3(3.,.0,-37.))
				w.tasks.complete()
				return
			options=["Angada","Jambavan"]
			if not saved.is_empty():selected=1-int(saved[0])
		"lift":
			lift=.0
			reached=false
			source=recipient.position
			rally=.0

func launch(span:float) -> void:
	jumping_from=lead.position
	crossing_time=span
	drift=.0
	direction=(jumping_to-jumping_from).slide(Vector3.UP).normalized()
	w.foley.play("leaves",-16.)
	enter("air",false)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"run":
			forward(axis,dt,Rect2(base.x-3.78,base.z-6.518,7.56,7.711))
			follow(dt)
			overview(dt,Vector3.UP*.96)
		"air":fly(dt,axis)
		"catch":
			lead.leap(1.3,"LedgeReach")
			track_camera(dt)
		"climb":
			var u:=smoothstep(.0,.881,time)
			lead.position=source.lerp(jumping_to,u)+Vector3.UP*sin(PI*u)*.29
			lead.leap(1.3+.982*u,"LedgeReach")
			track_camera(dt)
			if u>=1.:arrived()
		"survey":
			lead.play(time,dt,"idle",lead.position+Vector3((selected*2.-1.)*3.,.0,-4.))
			lens(jumping_to+Vector3(.0,2.68,2.898),jumping_to+Vector3(.0,.78,-3.061),43.,dt)
		"launch":
			var p:Vector3=base+route[stage_index]
			forward(axis,dt,Rect2(p.x-1.106,p.z-1.218,2.212,2.436),2.124)
			for member in party:member.play(time,dt,"idle",lead.position)
			track_camera(dt)
		"beckon","cross":bring_over(dt)
		"perch":
			forward(axis,dt,Rect2(base.x-4.686,base.z-16.318,1.974,17.8))
			show_route(dt)
			if distance<.69:enter("signal",false)
		"signal","turn":show_route(dt)
		"choose","cast","lift":rescue(dt,axis)

func track_camera(dt:float) -> void:
	var centre:Vector3=lead.position
	if state in ["air","launch"]:centre=centre.lerp(jumping_to,.286)
	lens(centre+Vector3(.0,3.581,5.47),centre+Vector3.UP*.774,51.63,dt)

func fly(dt:float,axis:Vector2) -> void:
	playing=true
	var u:=minf(1.,time/crossing_time)
	var landed:=leap(lead,jumping_from,jumping_to,time,crossing_time,dt)
	if mode=="search_crossing":
		drift=clampf(drift+axis.x*dt*1.354,-1.914,1.914)
		lead.position+=Vector3.RIGHT*drift*smoothstep(.0,.618,u)
	track_camera(dt)
	if not landed:return
	if absf(drift)>1.356:
		attempts+=1
		lead.rotation.y=-PI*.5*signf(drift)
		source=jumping_to+Vector3.RIGHT*signf(drift)*1.427-lead.global_basis*lead.catch_offset
		lead.position=source
		lead.get_node("Ground").hide()
		enter("catch",false)
	else:arrived()

func arrived() -> void:
	land()
	lead.position=jumping_to
	lead.get_node("Ground").show()
	if mode=="search_scout":
		# The other two remain on the ground at the base of the lookout.
		tell("ridge","survey")
	else:
		stage_index+=1
		enter("beckon",false)

func bring_over(dt:float) -> void:
	var all_here:=true
	for i in 2:
		var member=party[i]
		var offset:=Vector3((i-.5)*1.51,.0,1.04)
		if state=="beckon":
			member.play(time,dt,"idle",lead.position)
			all_here=false
		elif high_path:
			var gap:=plant(member,below[stage_index]+offset,dt,4.917)
			all_here=all_here and gap<.191
		else:
			var a:Vector3=base+route[stage_index-1]+offset
			var b:Vector3=jumping_to+offset
			var arrived_here:=leap(member,a,b,time-.17*i,.944,dt)
			all_here=all_here and arrived_here
	lead.play(time,dt,"talk" if state=="cross" else "idle",prince.eye_position())
	var p:Vector3=lead.position.lerp(prince.position,.43)
	lens(p+Vector3(.0,4.811,8.12),p+Vector3.UP*.81,55.,dt)
	if all_here:
		if stage_index==route.size()-1:
			w.chosen.vi_crossed=stage_index
			set_checkpoint(Vector3(1.,.0,-1.))
			w.tasks.complete()
		else:enter("launch")

func show_route(dt:float) -> void:
	var p:Vector3=perches[stage_index]
	var centre:Vector3=p.lerp(below[stage_index],.56)+Vector3.FORWARD*2.
	if state=="turn":
		var mid:Vector3=pair[stage_index][selected]
		var arrived_here:=true
		for i in 2:
			var offset:=Vector3.RIGHT*(i-.5)*.714
			var delta:=plant(party[i],guide_to[0]+offset,dt,4.086)
			if delta>.176:arrived_here=false
		if arrived_here:
			guide_to.pop_front()
			if guide_to.is_empty():
				stage_index+=1
				if stage_index>=3:
					w.chosen.vi_markers=3
					set_checkpoint(Vector3(.0,.0,-17.))
					w.tasks.complete()
					return
				enter("perch",false)
	if state!="perch":
		lead.face_direction(below[stage_index]-lead.position,dt,8.)
		lead.play(time,dt,"talk" if state=="turn" else "idle",prince.eye_position())
	lens(centre+Vector3(.0,7.5,6.722),centre+Vector3.UP*.67,57.,dt)

func rope_to(tip:Vector3) -> void:
	var a:Vector3=lead.palm("r")
	var delta:=tip-a
	rope.show()
	rope.position=(a+tip)*.5
	if delta.length()>.001:rope.quaternion=Quaternion(Vector3.UP,delta.normalized())
	rope.scale=Vector3(.067,maxf(.001,delta.length()*.5),.067)

func rescue(dt:float,axis:Vector2) -> void:
	var focus:=rim+Vector3(.0,-.322,2.02)
	lens(focus+Vector3(.0,3.7,7.216),focus,45.,dt)
	if state=="choose":
		lead.face_direction(party[selected].position-lead.position,dt,9.)
		lead.play(time,dt,"idle",party[selected].eye_position())
		for i in 2:
			var member=party[i]
			member.face_direction(lead.position-member.position,dt,6.)
			member.play(time,dt,"idle",lead.eye_position())
		return
	lead.play(time,dt,"crouch",recipient.eye_position(),.762+.228*cos(time*6.42))
	if state=="cast":
		recipient.play(time,dt,"ready",lead.eye_position())
		var u:=minf(1.,time/.718)
		rope_to(lead.palm("r").lerp(recipient.palm("l"),u)+Vector3.UP*(2.326*u*(1.-u)))
		if u>=1.:enter("lift",false)
	else:
		var strength:=maxf(-axis.y,1. if rally>.0 else .0)
		rally=maxf(.0,rally-dt)
		lift=minf(1.,lift+dt*.61*maxf(.0,strength))
		playing=strength>.0
		var landing:=rim+Vector3.RIGHT*(1.484 if source.x>rim.x else -1.484)
		var u:=smoothstep(.0,1.,lift)
		var point:=source.lerp(landing,u)+Vector3.UP*.624*sin(PI*u)
		recipient.position=point
		recipient.play(time,dt,"guard",lead.eye_position())
		rope_to(recipient.palm("l"))
		if lift>=1.:
			rope.hide()
			saved.append(party.find(recipient))
			land()
			enter("choose",false)

func press() -> void:
	match state:
		"run":
			if distance<1.142:launch(1.41)
			else:destination=mark
		"survey":
			w.chosen.vi_route="fig" if selected==0 else "stones"
			set_checkpoint(Vector3(-3.,.0,17.))
			w.tasks.complete()
		"launch":
			if distance<.783:launch(1.084 if high_path else .882)
			else:destination=mark
		"beckon":
			w.director.audio.effect("promise-chirp0",-14.,1.164)
			enter("cross",false)
		"catch":enter("climb",false)
		"signal":
			if lane_at(stage_index)==selected:
				guide_to=[pair[stage_index][selected],below[stage_index+1]]
				enter("turn",false)
			else:
				attempts+=1
				say("Angada","There’s a drop here. Which way from "+LANDMARKS[order[stage_index]]+"?",2.71)
		"perch":destination=mark
		"choose":
			if selected in saved:
				selected=1-selected
				return
			recipient=party[selected]
			if saved.is_empty():w.chosen.vi_first_up="angada" if selected==0 else "jambavan"
			enter("cast",false)
		"lift":rally=.752

func verb() -> String:
	match state:
		"run","launch":return "Leap" if distance<(.783 if state=="launch" else 1.142) else "Approach"
		"survey":return "Choose path"
		"catch":return "Climb"
		"beckon":return "Call them"
		"perch":return "Move along"
		"signal":return "Signal"
		"choose":return "Cast vine"
		"lift":return "Pull"
	return ""

func hint() -> String:
	match state:
		"run":return "Reach the foot of the lookout. Leap from the mark."
		"survey":return "The fig is a shortcut. The stones keep you together."
		"launch":return "Go to the rim and leap. Steer gently in the air."
		"air":return "Steer left or right to land on the shelf."
		"catch":return "You caught the edge. Pull yourself up."
		"beckon":return "Signal to the party below." if high_path else "Call the others across."
		"signal":return "Point them towards "+LANDMARKS[order[stage_index]]+"."
		"perch":return "Move to the next lookout."
		"choose":return "Lower the vine. Bring both friends up."
		"lift":return "Push forward or pull in the vine by hand."
	return ""

func overlay(g) -> void:
	if state in ["air","launch"]:glance(jumping_to+Vector3.UP*.041,27.,g,true)
	if state=="signal":
		for j in 2:glance(pair[stage_index][j]+Vector3.UP*.739,g.size.y*.061,g,selected==j)
	if state=="lift":
		var p:Vector2=g.projected(recipient.palm("l"))
		g.draw_arc(p,29.,-PI*.5,-PI*.5+TAU*lift,31,g.GOLD,3.1,true)

func report(data:Dictionary) -> void:
	data.index=stage_index
	data.rescued=saved
	data.lift=lift
	data.drift=drift
	if state=="signal":data.route=lane_at(stage_index)
