extends "res://mithila/space/borrowed/court_stage.gd"
# Aksha fights from a moving chariot. Indrajit closes all but one lane
# each volley. The last weapon is one Hanuman elects to respect.
const CHARIOT=preload("res://actors/panchavati-chariot.glb")
const BANK:=Vector3(.0,2.272,-11.27)
const START:=Vector3(.0,.0,-4.693)
const CAPTAIN:=Vector3(.0,.0,-16.493)
const LANES:=[1,-1,0,1]
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
const WRECK:=CAPTAIN+Vector3(.91,.04,1.268)
var string_line:=-1
var threat_lines:Array[Node3D]=[]
var cart:Node3D
var wheels:=[]
var target:=Vector3.ZERO
var launch:=Vector3.ZERO
var rebound:=Vector3.ZERO
var side:=1.
var volley:=0
var flung:=false
var rings:Node3D
var human
var steps:=0
var trail:=PackedVector3Array()
var trained:=false
var waiting:=.0

func setup() -> void:
	courtyard=GROVE.courtyard(w,stage,true,true)
	lead.position=START
	if mode=="court_aksha":
		cart=CHARIOT.instantiate()
		stage.add_child(cart)
		for item:MeshInstance3D in cart.find_children("*","MeshInstance3D",true,false):
			item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in item.mesh.get_surface_count():
				var mat:=item.mesh.surface_get_material(i) as StandardMaterial3D
				if mat:mat.vertex_color_use_as_albedo=true
		for s in ["L","R"]:
			cart.find_child("Canopy"+s,true,false).hide()
			wheels.append(cart.find_child("Wheel"+s,true,false))
		# Deliver the challenge from the open edge of the chariot lane.
		cart.position=BANK+Vector3(1.34,-.24,3.705)
		cart.rotation.y=PI
		human=actor("aksha","prince",cart.position)
		bow("aksha")
		archers.aksha.hide()
		tell("aksha","bank")
		return
	human=actor("indrajit","guha",CAPTAIN)
	bow("indrajit")
	archers.indrajit.hide()
	match mode:
		"court_indrajit":
			broken_wheel()
			tell("son","evade")
		"court_snare":
			rings=bond()
			rings.hide()
			tell("weapon","decide")
		"court_bonds":
			human.position=Vector3(-2.42,.0,-8.66)
			actor("guard","ferryman",START+Vector3(1.295,.0,-.87),-.94)
			rings=bond()
			rings.position=START
			tied=restraints()
			tied.hide()
			trained=w.chosen.get("vii_capture","")=="escort"
			trail=PackedVector3Array([Vector3(3.82,.0,-9.63),Vector3(4.41,.0,-15.7),Vector3(.0,.0,-21.46)])
			tell("bind","follow")

func broken_wheel() -> void:
	# The broken rim of Aksha's chariot lies at his brother's feet.
	var wheel:=G.new()
	var hub:=Vector3(.0,.085,.0)
	wheel.rod(hub-Vector3.UP*.061,hub+Vector3.UP*.172,.105,.071,GOLD)
	for i in 23:
		var a:=TAU*i/29.
		var b:=TAU*(i+1)/29.
		var rim:=Vector3(cos(a)*.706,.075+.042*cos(a),sin(a)*.706)
		var end:=Vector3(cos(b)*.706,.075+.042*cos(b),sin(b)*.706)
		wheel.rod(rim,end,.071,.071,GOLD if i%7==0 else Color("71341c"),8)
		if i%3==0:wheel.rod(hub,rim,.036,.026,RED)
	wheel.rod(hub,Vector3(.513,.08,-.201),.038,.013,Color("b56c36"))
	wheel.finish(stage,WRECK)
	# The two threatened lanes are readable by shape even with sound off.
	# Make one mesh per file and reuse it for the entire encounter.
	for id in [-1,0,1]:
		var warning:=G.new()
		for depth in 3:
			var tip:=Vector3(.0,.0,-.65-1.02*depth)
			for side_sign in [-1.,1.]:
				warning.rod(tip+Vector3(side_sign*.47,.0,-.39),tip,.045,.035,GOLD,5)
		var strips:=warning.finish(stage,START+Vector3(2.49*id,.04,.0))
		strips.hide()
		threat_lines.append(strips)

func shot(_role:String,_other:String,dt:float) -> bool:
	if mode=="court_aksha":
		# Both eyelines stay on the open side of the lane. The ordinary
		# reverse angle sits in the canopy behind the chariot.
		if _role=="aksha":
			var prince:Vector3=human.eye_position()
			lens(prince+Vector3(-.186,-.257,1.421),prince+Vector3(-.044,-.12,.0),36.3,dt)
		else:
			var envoy:Vector3=lead.eye_position()
			lens(envoy+Vector3(.965,.596,-1.526),envoy+Vector3(-.09,-.159,.0),36.,dt)
		return true
	if mode=="court_snare":
		var close:=eye(_role)
		var angle:=Vector3(-.479,.036,1.66) if _role=="indrajit" else Vector3(-.784,.157,-1.636)
		lens(close+angle,close-Vector3.UP*.14,36.,dt)
		return true
	if mode!="court_indrajit":return false
	var eye_at:Vector3=human.eye_position()
	var u:=smoothstep(.08,w.director.audio.line_seconds(reading[talk_line][2],reading[talk_line][3])*.91,time)
	if string_line!=talk_line:
		string_line=talk_line
		if talk_line==0:w.director.audio.effect("kosala-axle",-17.,.63)
		else:w.director.audio.effect("bow-creak",-14.,.69)
	var steady:bool=w.director.profile.steady_light
	w.district.grade.set_shader_parameter("dread",.46 if steady else .51+.22*u if talk_line==0 else .73-.37*u)
	if talk_line==0:
		var rise:=1. if w.director.profile.reduce_motion else smoothstep(.02,.89,u)
		var at:=WRECK+Vector3(1.295,.52,1.78)
		lens(at.lerp(eye_at+Vector3(1.438,-.28,2.096),rise),WRECK.lerp(eye_at-Vector3.UP*.284,rise),41.,dt)
	else:
		var push:=.75 if w.director.profile.reduce_motion else u
		lens(eye_at+Vector3(-.458,.014,1.754-.455*push),eye_at-Vector3.UP*.106,32.5,dt)
	return true

func leave() -> void:
	if mode=="court_indrajit":w.district.grade.set_shader_parameter("dread",.0)

func bond() -> Node3D:
	var g:=G.new()
	for i in 142:
		var q:=TAU*i/29.
		var r:=TAU*(i+1)/29.
		g.rod(Vector3(.743*cos(q),.21+.0148*i,.743*sin(q)),Vector3(.743*cos(r),.2248+.0148*i,.743*sin(r)),.019,.019,GOLD if i%5 else Color("fff2d0"),6)
	return g.finish(stage)

func arrive(phase:String) -> void:
	match phase:
		"bank":
			flung=false
			archers.aksha.show()
		"ascend":
			launch=lead.position
			target=cart.position
			rebound=Vector3(target.x,.0,target.z+2.214)
		"evade":
			flung=false
			w.district.grade.set_shader_parameter("dread",.0)
			archers.indrajit.show()
			seek(Vector3(2.49*LANES[volley],.0,START.z))
			for i in threat_lines.size():threat_lines[i].visible=i-1!=LANES[volley]
			if CHALLENGE.guided(w):destination=mark
		"decide":options=["Seek an audience","Read the escort"]
		"observe":seek(Vector3(5.172,.0,-8.266))
		"honour":
			rings.show()
			seek(Vector3(.0,.0,-6.96))
			rings.position=mark
		"yield":
			launch=lead.position
			poses.hanuman="bow"
		"follow":
			seek(trail[steps])
			rings.hide()
			tied.show()
			human.position=Vector3(-4.71,.0,-10.868)

func window() -> bool:return state=="bank" and time>=1.047 and time<=2.137

func bank(dt:float,axis:Vector2) -> void:
	run(Vector2(axis.x,.0),dt,Rect2(-4.71,START.z,9.42,.01),4.821)
	lead.face_direction(Vector3.FORWARD,dt,11.)
	var u:=smoothstep(.0,1.291,time)
	var v:=smoothstep(2.017,2.987,time)
	var point:=BANK+Vector3(side*(2.487-6.018*(1.-u)),2.38*(1.-u+v),-4.27*(1.-u+v))
	cart.position=point
	cart.rotation=Vector3(.061*(v-u),PI+side*.225*(1.-u),side*.089*(u-v))
	human.position=point
	aim_bow("aksha",lead.eye_position(),dt,smoothstep(.0,.826,time))
	if not flung and time>=.821:
		flung=true
		aim=lead.position
		shoot(archers.aksha.loose_arrow(),aim+Vector3.UP,.785)
	if time>=1.597 and flung and absf(lead.position.x-aim.x)<.747:
		misses+=1
		CHALLENGE.setback(w)
		say("Hanuman","Move under his wheel as he banks.",1.46)
		aim.x=-99.
	if time>2.987:
		time=.0
		side=-side
		flung=false
		destination=Vector3.INF
	lens(Vector3(.0,2.304,-.162),Vector3(.0,2.207,-8.96),56.,dt)

func assault(dt:float) -> void:
	var p:Vector3=lead.position
	if state=="ascend":
		if leap(launch,target+Vector3(.0,.415,.913),time,1.051,dt,12.971):
			w.foley.play("timber",-10.)
			archers.aksha.hide()
			launch=lead.position
			enter("wheel")
	else:
		var u:=clampf(time/.922,.0,1.)
		cart.global_position=target+Vector3(-side*u*3.41,-4.362*u*u,-u*1.99)
		cart.rotation.z=-side*1.443*u
		human.position=cart.global_position
		human.visible=u<.83
		lead.position=launch.lerp(rebound,u)+Vector3.UP*4.79*u*(1.-u)
		lead.play(.68+time,dt,"leap",target)
		lead.get_node("Ground").visible=u>.948
		if u>=1.:
			w.chosen.vii_aksha=true
			w.tasks.complete()
	lens(p+Vector3(4.377,1.493,3.727),p.lerp(cart.position,.338)+Vector3.UP*.61,55.,dt)

func evade(dt:float,axis:Vector2) -> void:
	if CHALLENGE.guided(w) and absf(axis.x)<.148:destination=mark
	run(Vector2(axis.x,.0),dt,Rect2(-3.69,START.z,7.38,.01),5.71)
	var ready:float=(maxf(1.71,2.118-.102*volley)-.674)*CHALLENGE.reaction(w)+minf(.9,misses*.17)
	aim_bow("indrajit",lead.eye_position(),dt,smoothstep(.0,ready*.85,time))
	if not flung and time>=ready:
		flung=true
		waiting=time+.674
		w.director.audio.effect("loose",-8.,.796)
		for lane in [-1,0,1]:
			if lane==LANES[volley]:continue
			for dx in [-.84,.0,.84]:
				shoot(archers.indrajit.loose_arrow(),START+Vector3(lane*2.49+dx,1.227,.0),.674,false)
	# A difficulty switch in flight must not move the impact frame.
	if flung and time>=waiting:
		if distance<1.07:
			success+=1
			volley+=1
			if volley>=LANES.size():
				w.chosen.vii_volley=misses
				w.tasks.complete()
				return
		else:
			misses+=1
			CHALLENGE.setback(w)
			say("Hanuman","There is always one gap.",1.26)
		enter("evade",false)
	lens(Vector3(.0,3.703,.345),Vector3(.0,1.226,-7.408),52.,dt)

func approach(dt:float,axis:Vector2) -> void:
	face("indrajit",lead.eye_position(),dt,"strike",.682,"firm")
	if state=="yield":
		lead.position=launch.lerp(rings.position,smoothstep(.0,.6,time))
		lead.play(time,dt,"bow",human.position,smoothstep(.0,.937,time))
		rings.rotation.y=time*2.184
		rings.scale=Vector3.ONE.lerp(Vector3(.58,.72,.55),smoothstep(.0,1.,time))
		lens(lead.position+Vector3(2.545,1.79,-3.291),lead.position+Vector3.UP,40.,dt)
		if time>=1.197:w.tasks.complete()
		return
	if state=="decide":lead.play(time,dt,"guard",human.position)
	else:
		run(axis,dt,YARD)
		if rings.visible:rings.rotation.y=time*1.152
		if state=="observe" and distance<.852:
			enter("honour",false)
			say("Hanuman","They look back at every bend. I will match their pace.",3.36)
	var p:Vector3=lead.position
	lens(p+Vector3(.0,3.761,4.18),p.lerp(human.position,.342)+Vector3.UP*.826,52.,dt)

func clear_path(p:Vector3) -> Vector3:
	if state!="follow":return p
	var gap:Vector3=p-actors.guard.position
	gap.y=.0
	if gap.length_squared()>=.87*.87:return p
	var away:=gap.normalized() if gap.length_squared()>.001 else Vector3.LEFT
	return p+away*(.87-gap.length())

func escort(dt:float,axis:Vector2) -> void:
	var guard=actors.guard
	# Following their pace conceals Hanuman's freedom. A wrong burst only
	# pauses the escort for a glance, conserving progress.
	if waiting>.0:
		waiting-=dt
		face("guard",lead.eye_position(),dt)
		lead.play(time,dt,"bow",guard.position,.44)
	else:
		var gap:float=guard.position.distance_to(lead.position)
		# The guard keeps a separate lane around all three bends.
		var vector:Vector3=mark+Vector3(1.384,.0,-.277)-guard.position
		if gap<3.117 and vector.length()>.366:
			guard.walk(vector.normalized()*2.041,dt,YARD,w.clock)
			w.view.sync_shadow("ferryman")
		else:face("guard",lead.eye_position(),dt)
		var pace:=2.036 if trained or destination.is_finite() else 3.688
		if not trained and not destination.is_finite() and axis.length()>.7 and gap<.945 and distance>1.79:
			waiting=.641
			misses+=1
			CHALLENGE.setback(w)
			say("Guard","Slowly, vanara.",1.213)
		run(axis,dt,YARD,pace)
		if distance<1.206 and vector.length()<.827:
			steps+=1
			if steps>=trail.size():
				w.chosen.vii_disguise=misses
				tell("escort","finish")
				return
			enter("follow",false)
	face("indrajit",lead.eye_position(),dt)
	var p:Vector3=lead.position
	lens(p+Vector3(.0,3.431,4.193),p+Vector3(.0,1.046,-1.605),52.,dt)

func step(dt:float,axis:Vector2) -> void:
	for part in wheels:part.rotation.x=-w.clock*3.896
	match state:
		"bank":bank(dt,axis)
		"ascend","wheel":assault(dt)
		"evade":evade(dt,axis)
		"decide","observe","honour","yield":approach(dt,axis)
		"follow":escort(dt,axis)

func press() -> void:
	match state:
		"bank":
			if window() and absf(lead.position.x-side*2.487)<1.29:enter("ascend")
			else:destination=Vector3(side*2.487,.0,START.z)
		"evade","observe","follow":destination=mark
		"decide":
			w.chosen.vii_capture="audience" if selected==0 else "escort"
			enter("honour" if selected==0 else "observe")
		"honour":
			if distance>1.121:destination=mark
			else:enter("yield")

func hint() -> String:
	match state:
		"bank":return "Move under the marked wheel. Leap as Aksha banks."
		"evade":return ("Follow the open lane.  %d / 4" if misses<2 else "Press Dodge to move to the open lane.  %d / 4") % volley
		"decide":return "Let them take you now or learn how the escort moves."
		"observe":return "Look past Indrajit for the route to the palace."
		"honour":return "Enter the coil and honour Brahma’s weapon."
		"follow":return "Pass as a captive. Keep pace behind the guard."
	return ""

func verb() -> String:
	match state:
		"bank":return "Leap" if window() else "Line up"
		"evade":return "Dodge"
		"decide":return "Choose"
		"observe":return "Scout"
		"honour":return "Yield" if distance<=1.121 else "Approach"
		"follow":return "Match pace"
	return ""

func overlay(g) -> void:
	if state=="bank":
		var q:Vector2=g.projected(Vector3(side*2.487,.043,START.z))
		g.diamond(q,17.,g.GOLD)
		g.draw_arc(g.projected(cart.position),35.,.0,TAU,32,g.GOLD if window() else g.CREAM,4.737,true)
	if state=="evade" and volley<LANES.size():
		for id in [-1,0,1]:
			if id==LANES[volley]:continue
			var point:Vector2=g.projected(START+Vector3(2.49*id,.0,.0))
			g.draw_line(point-Vector2(18.,18.),point+Vector2(18.,18.),g.CREAM,3.)
			g.draw_line(point-Vector2(-18.,18.),point+Vector2(-18.,18.),g.CREAM,3.)

func report(data:Dictionary) -> void:
	data.bank=window()
	data.shots=volley
	data.pace=steps
