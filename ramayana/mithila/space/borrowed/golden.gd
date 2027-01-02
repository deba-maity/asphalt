extends "res://mithila/space/borrowed/arena.gd"

const TEAM=preload("res://mithila/space/borrowed/yoked.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const WAR=preload("res://mithila/space/borrowed/warcourt.gd")
const COILS=preload("res://mithila/space/borrowed/night.gd")
const ROUNDS:={"ridge":6,"feet":6,"coils":6,"driver":5,"flank":6,"guard":6,"charge":5,"standard":6,"banner":5,"dark":7,"crown":5,"many":6,"wind":7,"last":6}
const MESSAGE:={
	"ridge":"Break the approaching shafts before the bearers cross.",
	"feet":"Ravana is on wheels. Evade his shot on foot and answer.",
	"coils":"Cut through the heads of the rising coils.",
	"driver":"Guard Matali as the king changes his line of attack.",
	"flank":"Give Matali room to turn. Strike the rail and harness.",
	"guard":"Answer from the side the king cannot cover.",
	"charge":"Stop Ravana’s approach before he draws alongside.",
	"standard":"Defend the standard at the rear of Indra’s car.",
	"banner":"Aim at the knots as the wind lifts the banner.",
	"dark":"Watch the points of light. Loose when a shaft is clear.",
	"crown":"Disarm the king and strike his crown.",
	"many":"Look for the living king among the returning crowns.",
	"wind":"Allow for the wind as the marks sway.",
	"last":"Break his last defence. Watch both the bow and the rail."}
const FITTINGS:=["rail","left","rail","right","flag","rail"]
const FINAL:=["rail","left","hand","right","hand","bow"]
const GUSTS:=[-1.,1.,-1.,-1.,1.,1.,-1.]
const SHADE:=[Color("da9d43"),Color("ffe18a"),Color("9d492d")]
const AMBER:=Color("fcba51")
const NEEDLE:=Color("e8d097")
const PROMPT_A:=["Watch his draw","Dodge now","Strike while the string is slack"]
var our:=TEAM.new()
var theirs:=TEAM.new()
var king:=KING.new()
var matali
var ravana
var driver
var bearers:=[]
var crown_echoes:=[]
var serpent:=[]
var motes:=[]
var lanterns:=[]
var records:=[]
var guards:=[]
var low:=[]
var shield:MeshInstance3D
var mirrored:=[]
var flanked:=false
var mounted:=false
var shield_arc:=.0
var clip:=""
var main_hit:={}
var counter:={}
var twin:={}
var speed:=.0
var rise:=.0
var slot:=0
var pitch:=.0
var rock:=.0
var answer:=false
var twin_ready:=false
var head_age:=.0
var heading:=.0
var volley:=false
var cycle:=0
var start_at:=.0
var arrow_time:=.0
var span_time:=.0
var vantage:=.0
var attack_at:=Vector3.ZERO
var path_predict:=Vector3.ZERO
var point_at:=Vector3.ZERO
var last_focus:=Vector3.ZERO
var focus_dir:=Vector3.ZERO
var scale_down:=.0
var curve:=.0
var roll_dir:=1.
var lane:=-1
var moving:=-1
var location:=Vector3.ZERO
var from_air:=Vector3.ZERO
var near_target:=Vector3.ZERO
var drawn:=.0
var field_speed:=.0
var ease_time:=.0
var action_clock:=.0
var pass_width:=.0
var actual:=-1
var flags_down:=false
var stagger_time:=.0
var waiting:=""
var summon:=.0
var back:=false
var gain:=.0
var time_left:=.0
var old_direction:=.0
var aim_lead:=Vector3.ZERO
var recovery:=.0
var tracer:MeshInstance3D
var wheel_stops:=0

func equip() -> void:
	mounted=mode not in ["ridge","feet"]
	rounds=ROUNDS[mode]
	flanked=mode=="last" and w.chosen.get("x_drive_final",{}).get("overtake",false)
	YARD.rampart(stage,Vector3(.0,.0,-35.))
	WAR.lines(stage,WAR.Layout.TEAMS)
	for i in 6:
		var x:=(-1. if i%2 else 1.)*(10.938+cos(i))
		var p:=base+Vector3(x,.0,-4.138*i+2.372)
		WAR.standard(stage,p,YARD.SIDE[i%4])
		WAR.stone(stage,p+Vector3(.342,.0,-1.43),i)
	if mounted:
		our.hitch(w,base+Vector3.UP*.21,.0,true)
		our.staff.visible=mode=="standard"
		matali=human("prince",base,"aksha")
		span=Vector2(-4.181,4.181)
		roll_time=.592
		guard_time=.846
		roll_length=3.013
		run_speed=4.67
	else:
		for i in 3:
			var p:=base+Vector3((i-1)*4.837,.0,-2.39)
			WAR.stone(stage,p,i)
		if mode=="ridge":
			for i in 3:
				bearers.append(ally(["angada","nila","mainda"][i],base+Vector3(-7.+i*3.741,.0,-5.771)))
	ravana=human("warden",base+Vector3(.0,.0,-15.82))
	driver=human("sumantra",base+Vector3(.0,.0,-15.727))
	theirs.hitch(w,base+Vector3(.0,.2,-15.61),PI,false)
	king.build(ravana)
	rival.fit(w,ravana)
	if mode in ["crown","many","dark","wind","last"]:
		theirs.damage("flag")
		flags_down=true
	if mode=="coils":
		for i in 3:
			var mesh:=COILS.snake(stage,false)
			mesh.scale=Vector3.ONE*.77
			serpent.append(mesh)
	if mode in ["many","crown"]:
		for i in 5:
			var copy:=MeshInstance3D.new()
			stage.add_child(copy)
			copy.mesh=king.crown.mesh
			copy.material_override=king.crown.material_override
			copy.visible=false
			crown_echoes.append(copy)
	if mode in ["guard","charge","last"]:
		shield=kit.bead(stage,ravana.position,Vector3(.6,.76,.134),"a17c45")
	if mode=="banner":
		for i in 5:
			var dot:=kit.bead(stage,theirs.staff_top.global_position,Vector3(.108,.144,.127),"edd88d")
			motes.append(dot)
	if mode=="wind":
		for i in 29:
			var leaf:=kit.bead(stage,base,Vector3(.19,.041,.093),"bf9042" if i%2 else "71834c")
			motes.append(leaf)
	if mode in ["dark","standard","ridge","driver","charge"]:
		for i in 3:
			var arrowhead:=kit.bead(stage,base,Vector3(.127,.127,.163),"f4ae59")
			var edge:=StandardMaterial3D.new()
			edge.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			edge.albedo_color=Color("ffe097") if i==0 else Color("be7243")
			arrowhead.material_override=edge
			arrowhead.hide()
			lanterns.append(arrowhead)
	tracer=kit.bead(stage,base,Vector3(.066,.066,.143),"fbdb86")
	tracer.hide()

func begin_pass() -> void:
	rival.clear()
	cycle=0
	volley=false
	answer=false
	main_hit={}
	record_clear()
	ready=false
	roll_dir=GUSTS[course]
	if w.chosen.get("x_shield")=="right":roll_dir*=-1.
	start_at=1.776+.137*(course%3)
	arrow_time=1.571+.149*(course%2)
	if mode in ["driver","ridge","standard","dark"]:arrow_time+=.534
	start_at*=CHALLENGE.reaction(w)
	arrow_time*=CHALLENGE.reaction(w)
	span_time=start_at+arrow_time+1.817*CHALLENGE.reaction(w)
	near_target=Vector3.ZERO
	last_focus=Vector3.ZERO
	actual=(course*3+1)%5
	slot=course%3
	if mode=="flank":clip=FITTINGS[course]
	if mode=="last":clip=FINAL[course]
	if mode=="dark":slot=(course+1)%3
	intent=MESSAGE[mode]
	if flanked and course<2:intent="Matali has passed him. Take the first two shots inside the guard."
	if mode in ["many","crown"]:king.crown.show()
	if shield:shield.show()
	if mode=="coils":
		for v in serpent:v.show()
	if mode=="banner":
		for j in motes.size():motes[j].visible=j>=course

func record_clear() -> void:
	records.clear()
	for marker in lanterns:marker.hide()

func next_pass() -> void:
	turn=.0
	cycle+=1
	answer=false
	volley=false
	if not CHALLENGE.pro(w):
		start_at+=.21
		span_time+=.53
		arrow_time=minf(2.93*CHALLENGE.reaction(w),arrow_time+.227)
	main_hit={}
	rival.clear()
	record_clear()

func relieve() -> bool:
	return CHALLENGE.guided(w) or not CHALLENGE.pro(w) and failures>=2

func counter_attack() -> void:
	if CHALLENGE.level(w)<=CHALLENGE.MEDIUM or good:return
	if exchange.suffer(w):
		# Restart just this exchange. No chapter or inventory progress is lost.
		course=0
		saved=0
		quiver.lower()
		set_pass()
		give_tip("Ravana broke your guard. Read the next volley.",2.2)
	else:
		give_tip("Guard hit. Another mistake can cost the exchange.",1.75)

func action(dt:float) -> void:
	if turn>span_time and not good and not shot_pending:
		if mode not in ["feet","ridge","driver","standard","dark"]:counter_attack()
		if turn>span_time:next_pass()
	king.restore()
	height_and_turn(dt)
	pair(dt)
	brace_bows(dt)
	if good:
		wind_down(dt)
		return
	ready=false
	var old:=focus
	match mode:
		"ridge","driver","standard","dark":interception()
		"feet":on_foot()
		"coils":snakes()
		"guard","charge","flank","last":chariot_guard()
		"banner":standard()
		"crown","many":crowns()
		"wind":gale()
	if CHALLENGE.guided(w) and turn>.53:ready=true
	if last_focus!=Vector3.ZERO and dt>.0:
		aim_lead=((focus-old)/dt).limit_length(5.181)
		lead=aim_lead if mode not in ["ridge","driver","standard","dark"] else Vector3.ZERO
	else:lead=Vector3.ZERO
	last_focus=focus

func height_and_turn(dt:float) -> void:
	var fresh:=elapsed*.588
	if mounted:
		var p:=base+Vector3(side,.219,.783*sin(fresh))
		var yaw:=clampf(-.062*(p.x-our.node.position.x)/maxf(.001,dt),-.381,.381)
		our.drive(p,yaw,elapsed,dt)
		current=our.mount_point(0)
		hero.position=current
		matali.position=our.mount_point(1)
		matali.rotation.y=PI+yaw
		matali.acting(matali.rest_clip,dt,elapsed,w.clock,{},.0,"warn",ravana.position+Vector3.UP,true)
		our.driver=matali.palm(true)
	else:
		for i in bearers.size():
			var ally_here=bearers[i]
			var progress:=clampf((saved*1.1+smoothstep(.0,span_time,turn))/(rounds*1.1),.0,1.)
			var p:=base+Vector3(-7.61+13.472*progress+i*.861,.0,-6.39-.718*i)
			ally_here.position=ally_here.position.move_toward(p,dt*3.91)
			ally_here.rotation.y=PI*.5
			ally_here.play(elapsed+i*.494,dt,"run" if ally_here.position.distance_to(p)>.143 else "crouch",ravana.position+Vector3.UP)
	var p:=base+Vector3(sin(fresh)*5.547,.199,-14.74-2.036*cos(fresh*.914))
	if mode=="charge":
		p.z+=6.136*smoothstep(.0,start_at+arrow_time,turn)
		p.x*=.671
	elif mode in ["wind","many"]:p.z-=1.134
	elif mode=="feet":p.x=6.127*sin(elapsed*.951)
	var angle:=PI+.561*cos(fresh)
	theirs.drive(p,angle,elapsed,dt)
	ravana.position=theirs.mount_point(0)
	driver.position=theirs.mount_point(1)
	driver.rotation.y=angle+PI
	driver.acting(driver.rest_clip,dt,elapsed,w.clock,{},.0,"warn",current+Vector3.UP,true)
	theirs.driver=driver.palm(true)
	location=ravana.position

func pair(_dt:float) -> void:
	if volley:return
	attack_at=current+Vector3.UP*1.236
	if mode=="ridge":attack_at=bearers[slot].eye_position()
	if mode=="standard":attack_at=our.aim("flag")
	if mode=="driver":attack_at=matali.position+Vector3.UP*1.331
	if mode=="charge":attack_at=our.aim("rail")
	if mode=="dark":attack_at=our.node.position+Vector3(1.03*(slot-1),1.14,-2.36)

func brace_bows(dt:float) -> void:
	drawn=smoothstep(.164,start_at*.867,turn) if not volley else 1.-smoothstep(start_at,start_at+.517,turn)
	var since:=maxf(.0,turn-start_at)
	rival.pose(dt,attack_at,drawn,since if since<.67 else .0)
	king.pose(elapsed)
	if not volley and turn>=start_at and not good:send()
	for i in lanterns.size():
		var light:MeshInstance3D=lanterns[i]
		light.visible=i<records.size() and not good and is_instance_valid(records[i].shaft)
		if light.visible:light.position=records[i].point

func send() -> void:
	volley=true
	var special:=mode in ["ridge","driver","standard","dark"]
	var type:="guard" if special else "hero" if mode=="feet" else "warning"
	main_hit=rival.fire(attack_at,arrow_time,type)
	records.append(main_hit)
	if (mode=="dark" or course>1) and mode!="coils":
		for s in [-1.,1.]:
			var to:=attack_at+Vector3(s*(1.207+.432*(course%3)),.536*s,.0)
			var arrow:=rival.fire(to,arrow_time+.216,"miss",Vector3(1.127*s,.347,.0))
			records.append(arrow)
	w.impact("shafts",-10.,1.093)

func on_incoming(item:Dictionary) -> void:
	if good or shot_pending and recent_shot.get("open",false):return
	if CHALLENGE.guided(w):
		answer=true
		return
	if item.kind=="guard":
		retry("Draw early. Release when the bright point comes clear.")
		counter_attack()
	elif item.kind=="hero":
		if dodging>.0 or absf(current.x-item.to.x)>1.:
			count+=1
			answer=true
		elif not answer:
			retry("Dodge as he releases. Loose when his arm comes down.")
			answer=relieve()
			counter_attack()

func interception() -> void:
	var call:String={"ridge":"The bearers","driver":"Matali","standard":"The standard","dark":"The bright point"}[mode]
	if not volley:
		focus=rival.origin
		tip=call+("   ·   Hold" if quiver.lifting else "   ·   Draw")
		return
	var t:=turn-start_at
	ready=t>.111 and t<arrow_time*.851
	if mode=="dark" and course>1:ready=t>.521 and t<arrow_time*.847
	if not main_hit.is_empty():
		focus=rival.future(main_hit,.239)
		if focus.z>current.z-2.:focus.z=current.z-2.111
	radius=.138
	tip="Intercept" if ready else "Keep your bow up"
	if relieve() and turn>.617:
		ready=true
		focus=rival.origin

func on_foot() -> void:
	focus=rival.origin
	radius=.113
	ready=answer or relieve() and volley
	var stage_id:=2 if ready else 1 if volley and turn<start_at+arrow_time else 0
	tip=PROMPT_A[stage_id]
	if stage_id==1:
		notice=.0
		warning=.19

func snakes() -> void:
	var t:=clampf(turn/(start_at+arrow_time+.741),.0,.926)
	for i in serpent.size():
		var body:Node3D=serpent[i]
		COILS.sway(body,elapsed+.62*i)
		var a:=elapsed*3.881+i*2.218
		var b:=location+Vector3(1.61*(i-1),1.828+sin(a)*.59,.447)
		var dest:=current+Vector3((i-1)*2.31,.541+.263*cos(a),-1.61)
		body.position=b.lerp(dest,t)+Vector3.UP*sin(PI*t)*1.62
		body.rotation=Vector3(.419*sin(a),.643*cos(a),.43*sin(a*.617))
	focus=serpent[slot].to_global(Vector3(.0,.331,.81))
	radius=.134
	ready=t>.286 and t<.817 or relieve()
	tip=["Left coil","Middle coil","Right coil"][slot] if ready else "Watch for the head above the coils"

func chariot_guard() -> void:
	var visible:=true
	var open:=.0
	if shield:
		open=smoothstep(.431,1.63,turn)
		if mode=="guard":open=1.-smoothstep(.31,1.94,turn)
		if mode=="last":
			open=sin(PI*fposmod(turn,span_time)/span_time)
			if flanked and course<2:open=.63+.37*open
		shield.position=location+Vector3(-.493*roll_dir*open,1.149-.38*open,.594)
		shield.rotation.y=.794*open*roll_dir
	match mode:
		"flank":
			focus=theirs.aim(clip)
			ready=turn>.691 and (absf(sin(elapsed*.733))>.448 or clip=="rail")
			tip={"left":"Left harness","right":"Right harness","flag":"Banner clasp","rail":"The front rail"}[clip] if ready else "Wait for the chariot to turn"
		"charge":
			focus=shield.position+Vector3(.418*roll_dir,.63,.111)
			ready=open>.61 and turn<start_at+arrow_time-.214
			tip="Break the charge" if ready else "Hold until he is close"
		"guard":
			focus=rival.origin+Vector3.RIGHT*(.221*roll_dir)
			visible=side*roll_dir>1.031
			ready=visible and turn>start_at
			tip="Watch for his shot" if visible else "Take the left side" if roll_dir<.0 else "Take the right side"
			if ready:tip="Strike the bow hand"
		"last":
			focus=rival.origin if clip in ["hand","bow"] else theirs.aim(clip)
			visible=side*roll_dir>.81 or (flanked and course<2)
			ready=open>.457 and visible
			tip="Strike the "+({"rail":"rail","left":"left wheel","right":"right wheel","hand":"bow hand","bow":"bow"}[clip]) if ready else "Move left" if not visible and roll_dir<.0 else "Move right" if not visible else "Wait for him to turn"
	if relieve() or cycle>=2 and not CHALLENGE.pro(w):
		ready=true
		tip="A clear opening"
	radius=.114

func standard() -> void:
	var lift:=sin(elapsed*1.617)
	theirs.staff_top.rotation.z=lift*.33
	for i in motes.size():
		motes[i].position=theirs.staff.to_global(Vector3(.0,3.274-.476*i,.0))
	focus=motes[course].position
	radius=.089
	ready=lift>.163 or relieve() or cycle>=1 and not CHALLENGE.pro(w)
	tip="Break the tie" if ready else "Let the wind lift the banner"

func crowns() -> void:
	var t:=turn/span_time
	var n:Vector3=king.crown.global_position
	n.y=location.y+1.956
	for i in crown_echoes.size():
		var image:MeshInstance3D=crown_echoes[i]
		image.visible=mode=="many" and i!=actual and t<.76
		var angle:=elapsed*.791+TAU*i*.2
		image.global_position=n+Vector3(sin(angle)*2.653,.541+.774*sin(angle*3.13),cos(angle)*.688)
		image.rotation.y=angle+.427
	focus=n
	if mode=="many":
		ready=turn>1.36 and turn<span_time*.71
		tip="Follow the crown above the bow" if ready else "Wait for the crowns to separate"
	else:
		focus=rival.origin if course in [1,2,3] else n
		ready=turn>1.117 and turn<span_time*.811
		tip=("Loose" if quiver.ready() else "Draw") if ready else "Follow the crown" if course in [0,4] else "Find the bow"
	if relieve():ready=true
	radius=.097

func gale() -> void:
	var strength:=sin(1.713*elapsed+course*.713)
	for i in motes.size():
		var t:=fposmod(elapsed*.473+i*.237,1.)
		motes[i].position=base+Vector3((t-.5)*17.231*roll_dir,1.45+.418*sin(i+elapsed),-.94-fposmod(i*3.41,11.1))
		motes[i].rotation=Vector3(t*4.313,i*.417,t*6.341)
	wind=Vector3.RIGHT*absf(strength)*roll_dir
	focus=rival.origin
	var offset:=wind.x*.826
	predicted=Vector3.RIGHT*offset
	ready=absf(strength)<.523 or signf(side)==-roll_dir and absf(side)>.913
	if relieve() or cycle>1 and not CHALLENGE.pro(w):ready=true
	tip="The wind has eased" if absf(strength)<.523 else "Shoot from upwind" if ready else "Wait for a lull or shift upwind"
	radius=.117

func connect_hit(hit:Dictionary) -> void:
	if not main_hit.is_empty() and main_hit in rival.flight:
		rival.deflect(main_hit,Vector3(3.71,3.14,-1.81))
	hit_sparks(hit.aim,"ffd071",17)
	if not exchange.strike(w):
		# A successful parry cancels the incoming shot even before the guard breaks.
		next_pass()
		give_tip("His guard cracked. Follow through on the next opening.",2.1)
		return
	stagger_time=.0
	if mode=="banner":
		motes[course].hide()
		if course==rounds-1:theirs.damage("flag")
	elif mode=="last" and clip in ["left","right"]:theirs.damage(clip)
	elif mode=="coils":serpent[slot].hide()
	elif mode in ["many","crown"]:
		king.crown.hide()
		crown_echoes[actual].show()
		crown_echoes[actual].global_position=location+Vector3.UP*1.961
		stored_crown=location+Vector3.UP*1.961
	elif mode=="last" and course==rounds-1:rival.bow.hide()
	w.impact("splinter" if mode in ["banner","last","flank"] else "iron",-11.,.836+.09*course)
	advance(1.248 if mode in ["many","crown","banner"] else .826)

var stored_crown:=Vector3.ZERO
func wind_down(dt:float) -> void:
	stagger_time+=dt
	if mode in ["many","crown"]:
		var image:MeshInstance3D=crown_echoes[actual]
		image.global_position=stored_crown+Vector3(2.788*stagger_time,2.42*stagger_time-4.163*stagger_time*stagger_time,1.343*stagger_time)
		image.rotation.x=stagger_time*6.492
		if stagger_time>.736:
			king.crown.show()
			image.hide()
		for i in crown_echoes.size():
			if i!=actual:crown_echoes[i].hide()
	if shield and mode!="last":shield.position.y-=dt*.74

func roll_sign() -> float:
	if mode in ["guard","last"]:return roll_dir
	if mode=="wind":return -roll_dir
	if mode=="feet" and volley:return -1. if side>.0 else 1.
	return super.roll_sign()

func rolled() -> void:
	if mode=="feet" and volley:
		answer=true
		count+=1

func after_update(_dt:float) -> void:
	if mode=="feet" or mounted and dodging>.0:after_bow()
	if mode=="wind":
		tracer.visible=absf(wind.x)>.4
		tracer.position=focus-predicted

func camera(dt:float) -> void:
	var draw:=smoothstep(.0,.817,quiver.draw)
	var eye:=current+Vector3(.733,lerpf(2.641,1.953,draw),lerpf(3.193,1.487,draw))
	if mode=="coils":eye.y+=.437
	var to:=focus.lerp(location+Vector3.UP*1.361,.269)
	to.z=minf(current.z-3.177,to.z)
	w.view.frame(eye,to,lerpf(54.,39.,draw),dt,cut)

func draw_more(g) -> void:
	if good:return
	var left:=Vector2(g.size.x*.5-156.,g.size.y*.654)
	var fill:=clampf(turn/start_at,.0,1.) if not volley else 1.-clampf((turn-start_at)/arrow_time,.0,1.)
	g.draw_rect(Rect2(left,Vector2(312.,6.)),Color("161817be"))
	g.draw_rect(Rect2(left,Vector2(312.*fill,6.)),g.GOLD if not volley else Color("eb854a"))
	if mode=="wind":
		var show:=left+Vector2(156.,-32.)
		g.draw_line(show,show+Vector2(wind.x*117.,.0),g.GOLD,4.)
		g.diamond(show+Vector2(wind.x*117.,.0),6.,g.CREAM)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.volley=volley
	data.flanked=flanked
	data.roll_dir=roll_dir
	data.answer=answer
	data.cycle=cycle
	data.clip=clip
	data.incoming=start_at+arrow_time-turn

func leave() -> void:king.end()
