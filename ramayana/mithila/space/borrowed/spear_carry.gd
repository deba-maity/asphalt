extends "res://mithila/space/borrowed/giant_stage.gd"
# The marks are wide turning points for the whole litter. Both carriers
# have to face the new road before the patient can move through the gap.
const SPEAR=preload("res://mithila/space/borrowed/spear_chariot.gd")
const WOUND:=Vector3(.0,.0,-19.467)
const STOP:=Vector3(.0,.0,-12.)
const LAMP:=Color("fdbf63")
var brother
var porter
var healer
var hero
var weapon:Node3D
var frame:Node3D
var lamps:=[]
var route:=[]
var heading:=Vector3.RIGHT
var center:=WOUND
var side:=1.
var path_made:=false
var road:=""
var approach:=.0
var braced:=.0
var volley:=false
var load_height:=.0
var face_gate:=0.
var tilt:=.0
var posture:=""
var treat:=false

func setup() -> void:
	line_prefix="spear_"
	field()
	brothers()
	listener="rama"
	hero=actors.rama
	brother=actors.lakshmana
	porter=friend("sugriva",WOUND+Vector3(-1.687,.0,.316),1.444)
	actor("vibhishana","pilot",STOP+Vector3.FORWARD*1.78,.0)
	lead.position=WOUND+Vector3(1.182,.0,1.849)
	brother.position=WOUND
	brother.rotation.y=PI
	fallen(.0)
	road=w.chosen.get("x_road","west")
	side=-1. if road=="west" else 1.
	path_made=(w.chosen.get("viii_support","")=="litters" if side<.0 else w.chosen.get("viii_support","")=="water")
	match mode:
		"spear_lift":
			var source:=SPEAR.new()
			source.stage=stage
			weapon=source.lance(true)
			weapon.position=WOUND+Vector3(.0,.373,.281)
			weapon.rotation.x=2.646
			sovereign(ENTRY)
			bow("ravana")
			archers.ravana.hide()
			tell("hands","reach")
		"spear_path":
			hero.position=WOUND+Vector3(-1.617,.0,-.88)
			hero.rotation.y=1.281
			barricades()
			tell("carry","route")
		"spear_carry":
			barricades()
			waypoints()
			make_frame()
			hero.position=WOUND+Vector3(-1.114,.0,-1.687)
			center=WOUND
			heading=Vector3.RIGHT*side
			tell("road","raise")
		"spear_pulse":
			healer=friend("sushena",Vector3(5.187,.0,-8.261),-2.111)
			hero.position=STOP+Vector3(-1.38,.0,.0)
			porter.position=STOP+Vector3(-2.513,.0,1.314)
			lead.position=STOP+Vector3(2.091,.0,1.141)
			brother.position=STOP
			enter("medic")

func barricades() -> void:
	for j in [-1,1]:
		for k in 3:
			var p:=Vector3(j*(1.26+.984*k),.069,-15.693+.131*k)
			block(p,.918+.143*k)
		var colour:="west" if j<0 else "east"
		flag(Vector3(6.741*j,.0,-17.134),colour,.781)
		var pole:=G.new()
		pole.rod(Vector3(.0,.0,-.0),Vector3(j*.209,.0,1.937),.085,.083,SET.TIMBER,8)
		pole.finish(stage,Vector3(3.916*j,.271,-14.568))

func waypoints() -> void:
	route=[WOUND+Vector3(4.807*side,.0,.0),Vector3(5.873*side,.0,-16.071),Vector3(4.641*side,.0,-12.491),STOP]
	for p:Vector3 in route:
		var g:=G.new()
		g.rod(Vector3.ZERO,Vector3.UP*.741,.047,.037,SET.TIMBER,7)
		g.rod(Vector3.UP*.71,Vector3.UP*.843,.051,.136,GOLD,7)
		g.oval(Vector3.UP*.918,Vector3(.076,.106,.076),LAMP,6)
		var lamp:=g.finish(stage,p+Vector3.RIGHT*side*.411)
		lamps.append(lamp)
		if mode=="spear_path":lamp.hide()

func make_frame() -> void:
	var g:=G.new()
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.378,.0,.0)
		g.rod(p-Vector3.BACK*1.626,p+Vector3.BACK*1.626,.046,.046,SET.TIMBER,8)
		for k in [-1,1]:
			var dx:Vector3=Vector3.BACK*(k*1.374)
			g.rod(p+dx,p+dx+Vector3.BACK*.111,.053,.053,SET.BRASS,6)
	for k in 10:
		var p:=Vector3(-.383,.0,k*.197-.987)
		g.section(p,p+Vector3.RIGHT*.766,p+Vector3(.766,.0,.187),p+Vector3.BACK*.187,Color("c0a67c"),Color("dac695"))
	frame=g.finish(stage,center)

func fallen(dt:float) -> void:
	brother.acting(brother.rest_clip,dt,time,w.clock,{},.0,"loss",Vector3.INF,true)
	w.props.family.body(brother).recline(1.,.0,.336,1.)
	w.view.sync_shadow("lakshmana")

func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if id=="lakshmana":
		fallen(dt)
		return
	super.face(id,focus,dt,gesture,weight,mood)

func arrive(phase:String) -> void:
	match phase:
		"reach":
			mark=WOUND+Vector3(.667,.0,-.061)
			archers.ravana.show()
		"extract":
			origin=weapon.position
			tempo=.0
		"route":options=["Western lane","Eastern lane"]
		"post":seek(route[number])
		"raise":
			load_height=.011
			mark=route[0]
		"turn":
			mark=route[number]
			destination=Vector3.INF
		"march":
			mark=route[number]
			destination=mark
		"lower":
			mark=STOP
			destination=Vector3.INF
		"medic":mark=STOP+Vector3.RIGHT*1.38
		"pulse":
			treat=true
			listener="sushena"
		"speak":
			mark=STOP+Vector3(2.093,.0,1.133)
			lead.rotation.y=-2.728

func human_motion(dt:float,axis:Vector2) -> void:
	var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if wish.length()>.11:destination=Vector3.INF
	elif destination.is_finite():wish=((destination-hero.position)*1.742).limit_length(1.)
	hero.walk(wish*4.921,dt,FIELD,w.clock)
	playing=wish.length()>.117
	distance=hero.position.distance_to(mark)
	w.view.sync_shadow("rama")

func reach(dt:float,axis:Vector2) -> void:
	var cycle:=fmod(age,1.541)
	aim_bow("ravana",hero.eye_position(),dt,minf(1.,cycle/.763))
	if cycle>.769 and not volley:
		volley=true
		shoot(archers.ravana.global_position,hero.position+Vector3.UP*1.118,.692)
	if cycle<.613:volley=false
	face("hanuman",lord.eye_position(),dt,"guard")
	face("sugriva",lord.eye_position(),dt,"guard")
	if state=="reach":
		human_motion(dt,axis)
		if distance<.669:enter("extract",false)
	else:
		face("rama",weapon.position,dt,"strike",.674)
		w.props.family.body(hero).lower(.511,.243,true,false)
		var v:Vector3=weapon.basis.y
		var hold:Vector3=weapon.position-v*.426
		hands.touch(hero,false,hold,Vector3.RIGHT,v,.973,.926)
		hands.touch(hero,true,hold-v*.23,Vector3.RIGHT,v,.974,.937)
		if state=="extract":
			ready=cycle<.857
			weapon.position=origin-v*(.261*success+.046*sin(age*4.84))
		else:
			var t:=smoothstep(.0,.69,time)
			weapon.position=origin.lerp(WOUND+Vector3(.391,1.236,.0),t)
			if t>.634 and weapon.visible:
				weapon.hide()
				scatter(weapon.position,.619,GOLD,13)
			if t>=1.:
				w.chosen.x_weapon_free=true
				w.tasks.complete()
	var p:Vector3=hero.position.lerp(WOUND,.283)
	lens(p+Vector3(2.961,2.241,3.571),p+Vector3.UP*.741,46.,dt)

func survey(dt:float,axis:Vector2) -> void:
	if state=="route":
		lead.play(time,dt,"idle",hero.eye_position())
		lens(WOUND+Vector3(.0,3.481,4.713),WOUND+Vector3.UP*.871,47.,dt)
		return
	run(axis,dt,FIELD,5.837)
	face("sugriva",lead.eye_position(),dt)
	if distance<.849:
		lamps[number].show()
		number+=1
		if number>=route.size():
			w.chosen.x_marked_lamps=number
			w.tasks.complete()
			return
		enter("post",false)
	var p:Vector3=lead.position
	lens(p+Vector3(.0,5.441,4.761),p.lerp(mark,.387)+Vector3.UP*.133,47.,dt)

func hold_frame(dt:float) -> void:
	frame.position=center+Vector3.UP*load_height
	var across:=Vector3.UP.cross(heading).normalized()
	frame.global_basis=Basis(across,Vector3.UP,heading)
	brother.position=frame.position+Vector3.UP*.021
	brother.rotation.y=atan2(heading.x,heading.z)
	fallen(dt)
	for i in 2:
		var body=lead if i==0 else porter
		var delta:=1. if i==0 else -1.
		body.position=center+heading*delta*1.381
		body.rotation.y=brother.rotation.y
		body.play(age,dt,"run" if playing else "crouch",center+heading*2.81,.327 if playing else .263)
		for sign_x:float in [-1.,1.]:
			var p:=frame.to_global(Vector3(.378*sign_x,.0,delta*1.373))
			body.hands.touch(body,sign_x>.0,p,Vector3.UP,heading,.92,.91)

func carry(dt:float,axis:Vector2) -> void:
	playing=false
	match state:
		"raise":
			load_height=.029+.842*smoothstep(.0,.831,time)
			if time>.857:enter("turn")
		"turn","march":
			var vector:=center.direction_to(mark)
			var yaw:=atan2(heading.x,heading.z)
			var target:=atan2(vector.x,vector.z)
			tilt=angle_difference(yaw,target)
			var desired:=clampf(axis.x,-1.,1.)
			if absf(desired)>.176:yaw+=desired*dt*1.932
			elif destination.is_finite() or state=="turn":yaw=rotate_toward(yaw,target,dt*(2.116 if path_made else 1.414))
			heading=Vector3(sin(yaw),.0,cos(yaw))
			distance=center.distance_to(mark)
			ready=absf(tilt)<.206
			if state=="march":
				playing=ready
				if ready:
					center=center.move_toward(mark,dt*(2.134 if path_made else 1.748))
					load_height=.871+.023*sin(age*9.24)
				if distance<.146:
					center=mark
					lamps[number].hide()
					number+=1
					if number==route.size():enter("lower")
					else:enter("turn",false)
		"lower":
			load_height=.87-.839*smoothstep(.0,.841,time)
			if time>=.847:
				w.chosen.x_at_camp=true
				w.tasks.complete()
	hold_frame(dt)
	lens(center+Vector3(.0,6.746,4.139),center+Vector3.UP*.741,56.,dt)

func physician(dt:float,axis:Vector2) -> void:
	if state=="medic":
		var wish:=Vector3(axis.x,.0,axis.y).limit_length(1.)
		if wish.length()>.147:destination=Vector3.INF
		elif destination.is_finite():wish=((destination-healer.position)*1.56).limit_length(1.)
		healer.position+=wish*dt*4.311
		healer.position.x=clampf(healer.position.x,-6.,7.)
		healer.position.z=clampf(healer.position.z,-17.426,-6.951)
		healer.face_direction(wish if wish.length()>.0 else mark-healer.position,dt,9.715)
		healer.play(time,dt,"run" if wish.length()>.0 else "idle",mark,.777)
		distance=healer.position.distance_to(mark)
		if distance<.561:
			healer.position=mark
			enter("pulse")
	elif state=="pulse":
		face("sushena",brother.position,dt,"crouch",1.)
		face("rama",brother.position,dt,"idle",1.,"grief")
		w.props.family.body(hero).lower(.519,.211,true,false)
		var touch:Vector3=brother.palm(true)
		healer.hands.touch(healer,false,touch,Vector3.UP,Vector3.FORWARD,.977,.38)
		if time>1.86:
			poses.sushena="crouch"
			tell("breath","speak")
	else:
		face("hanuman",healer.eye_position(),dt,"bow",.661)
		face("sushena",lead.eye_position(),dt,"talk")
	lens(STOP+Vector3(.691,2.493,4.641),STOP+Vector3.UP*.821,47.,dt)

func step(dt:float,axis:Vector2) -> void:
	if mode!="spear_carry":fallen(dt)
	match mode:
		"spear_lift":reach(dt,axis)
		"spear_path":survey(dt,axis)
		"spear_carry":carry(dt,axis)
		"spear_pulse":physician(dt,axis)

func press() -> void:
	match state:
		"reach","post","medic":destination=mark
		"extract":
			if ready:
				success+=1
				ready=false
				if success>=2:
					origin=weapon.position
					enter("break",false)
			else:say("Rama","Between volleys.",1.117)
		"route":
			road="west" if selected==0 else "east"
			side=-1. if selected==0 else 1.
			w.chosen.x_road=road
			waypoints()
			var support:String=w.chosen.get("viii_support","")
			var known:=(support=="water" and selected==1) or (support=="litters" and selected==0)
			if known:tell(road,"post")
			else:enter("post")
		"turn":
			if ready:enter("march",false)
			else:destination=mark
		"speak":
			w.chosen.x_relief="sushena"
			tell("herbs","finish")

func hint() -> String:
	match state:
		"reach":return "As Rama, reach your brother."
		"extract":return "Draw the weapon clear between volleys."
		"route":
			var priority:String=w.chosen.get("viii_support","")
			if priority=="water":return "Water carriers have cleared the eastern lane."
			if priority=="litters":return "Your litter crews left a path to the west."
			return "Choose a lane around the broken road."
		"post":return "Guide the carriers by lighting a path to Sushena.  %d / 4" % number
		"turn":return "Turn together and move on the gold mark.  %d / 4" % number
		"medic":return "Bring Sushena to the brothers."
		"speak":return "Listen to Sushena’s directions."
	return ""

func verb() -> String:
	match state:
		"reach","medic":return "Go"
		"extract":return "Lift" if ready else "Wait"
		"route":return "Choose"
		"post":return "Light path"
		"turn":return "Carry" if ready else "Turn"
		"speak":return "Hear him"
	return ""

func overlay(g) -> void:
	if state in ["extract","turn"]:
		var p:=Vector2(g.size.x*.5,g.size.y*.694)
		g.draw_arc(p,23.,.0,TAU,29,g.CREAM,2.838,true)
		g.diamond(p,17. if ready else 8.,g.GOLD if ready else g.CREAM,ready)

func report(data:Dictionary) -> void:
	data.carriers=[center.x,center.z]
	data.road=road
	data.faster=path_made
