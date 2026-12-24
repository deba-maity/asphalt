extends "res://mithila/space/borrowed/embassy_stage.gd"
const PEAK:=Vector3(.0,8.347,-21.602)
const CLIFF:=[Vector3(-3.311,2.328,-14.894),Vector3(-3.75,5.443,-18.33),PEAK]
const STEPS:=[Vector3(2.763,1.132,-13.162),Vector3(5.717,2.683,-14.637),Vector3(6.171,4.272,-17.668),Vector3(4.884,5.727,-20.473),Vector3(2.557,7.192,-22.74),PEAK]
const GRAPPLING:=[0,1,1,0]
const WRESTLE:=Vector3(.0,9.,-34.46)
var course:=[]
var easy:=false
var spot:=Vector3.ZERO
var step_span:=1.
var force:=.0
var crown:MeshInstance3D
var band:Node3D
var crown_at:=Vector3.ZERO
var thrown:=false
var caught:=false
var hold:=.0
var danger:=.0
var leap_length:=.0
var circle:Node3D
var friend_king

func leader() -> String:return "angada" if mode=="embassy_errand" else "sugriva"

func setup() -> void:
	wall=SET.rampart(stage)
	if mode=="embassy_errand":
		camp=SET.camp(stage)
		actor("rama","rama",COUNCIL+Vector3(.0,.0,-1.415),.0)
		friend_king=friend("sugriva",COUNCIL+Vector3(-1.462,.0,-.147),2.046)
		actor("vibhishana","pilot",COUNCIL+Vector3(1.597,.0,-.112),-2.389)
		lead.position=COUNCIL+Vector3(.0,.0,5.541)
		listener="sugriva"
		tell("return","errand")
		return
	hill()
	match mode:
		"embassy_ascent":
			actor("rama","rama",COUNCIL+Vector3(-1.609,.0,1.327),2.161)
			tell("night","ridge")
		"embassy_crown":
			lead.position=PEAK
			sovereign(ROOF)
			tell("crest","flight")
		"embassy_wrestle":
			lead.position=WRESTLE+Vector3.BACK*.547
			sovereign(WRESTLE+Vector3.FORWARD*.586)
			king.crown.hide()
			crown=king.crown.duplicate() as MeshInstance3D
			stage.add_child(crown)
			crown.position=ROOF+Vector3(1.871,.091,-.613)
			crown.rotation.z=1.644
			crown.show()
			enter("hold")

func hill() -> void:
	var g:=G.new()
	for pass_index in 2:
		var path:Array=CLIFF if pass_index==0 else STEPS
		for p:Vector3 in path:
			if p==PEAK and pass_index==1:continue
			var span:=2.411 if p==PEAK else 1.841 if pass_index==1 else 1.592
			var foot:=p-Vector3.UP*(p.y+.107)
			g.rod(foot,p,span*1.336,span,SET.SHADE if pass_index==0 else SET.ROCK,9)
			g.rod(p-Vector3.UP*.143,p,span*1.029,span,Color("5e7852"),9)
			if p==PEAK:continue
			var branch:=p+Vector3(span*.763*signf(p.x),.0,.0)
			if pass_index:
				g.rod(branch,branch+Vector3.UP*1.897,.139,.07,SET.TIMBER,7)
				g.oval(branch+Vector3.UP*1.843,Vector3(1.16,.727,.734),Color("366446"),8)
				continue
			for j in 3:g.oval(branch+Vector3.BACK*.25*j,Vector3(.256,.383,.277),SET.SHADE,5)
	g.finish(stage)

func arrive(phase:String) -> void:
	match phase:
		"ridge":options=["The steep face","The fig path"]
		"aim":
			origin=lead.position
			landing=course[number]
			step_span=.964 if easy else 1.143
			mark=landing
			lead.face_direction(landing-origin,1.,9.)
		"flight":
			origin=lead.position
			landing=ROOF+Vector3.BACK*1.154
			step_span=1.936
			mark=landing
		"strike":
			crown_at=king.crown.global_position+Vector3.UP*.234
			mark=crown_at
		"swing":
			crown=king.crown.duplicate() as MeshInstance3D
			stage.add_child(crown)
			crown.visible=false
		"hold":
			options=["Turn left","Turn right"]
			selected=GRAPPLING[number]
			lead.rotation.y=PI
			lord.rotation.y=.0
			caught=false
		"withdraw":
			var g:=G.new()
			for j in 32:
				var u:=TAU*j/32.
				var v:=TAU*(j+1)/32.
				g.rod(Vector3(cos(u),.08,sin(u)),Vector3(cos(v),.08,sin(v)),.033,.033,GOLD,5)
			circle=g.finish(stage,lead.position)
		"back":
			origin=lead.position
			landing=PEAK
			step_span=1.764
		"errand":seek(COUNCIL+Vector3.BACK*.792)
		"recite":options=["Ask for Sita","Challenge the king"]

func breadth() -> float:
	if state=="flight":return .298+minf(.71,.126*misses)
	return (.643 if easy else .348)+minf(.71,.127*misses)

func offset_at() -> float:return sin(time*(1.645 if easy else 2.027)-1.258)

func climbing(dt:float) -> void:
	var far:=state=="flight"
	if state=="ridge":
		lead.play(time,dt,"idle",PEAK)
		face("rama",PEAK,dt)
		lens(COUNCIL+Vector3(.0,4.106,6.016),COUNCIL.lerp(PEAK,.51),55.,dt)
		return
	var crossed:=false
	if state in ["aim","flight"]:
		spot=landing+Vector3.RIGHT*offset_at()*1.468
		lead.play(time,dt,"crouch",landing,.716)
		if far:face("ravana",lead.eye_position(),dt)
	else:
		far=state in ["gate","back"]
		crossed=leap(origin,landing,time,step_span,dt,15.921)
		if state=="gate":face("ravana",lead.eye_position(),dt)
	var point:Vector3=lead.position.lerp(landing,.413)
	if far:
		var back:=state=="back"
		var q:Vector3=lead.position.lerp(landing,.184)
		lens(q+Vector3(6.073,3.529,-4.898 if back else 4.898),q+Vector3.UP*1.337,54.,dt)
	else:
		var p:Vector3=point+Vector3(.0,2.254,6.114)
		lens(p,point+Vector3.UP*.944,49.,dt)
	if not crossed:return
	w.foley.play("timber",-16.)
	if state=="gate":tell("defiance","strike")
	elif state=="back":
		w.chosen.viii_grapples=misses
		w.tasks.complete()
	else:
		number+=1
		if number>=course.size():
			w.chosen.viii_suvela="fig" if easy else "steep"
			w.tasks.complete()
		else:enter("aim",false)

func snatch(dt:float) -> void:
	var fraction:=clampf((time-.137)/.938,.0,1.) if state=="swing" else .0
	var motion:=sin(PI*minf(1.,fraction*1.6))
	lead.position=ROOF+Vector3.BACK*(1.154-.357*motion)
	lead.play(time,dt,"strike" if state=="swing" else "guard",eye("ravana"),motion)
	face("ravana",lead.eye_position(),dt,"strike",.296+.232*sin(time*3.83),"firm")
	if fraction>.247:
		if not thrown:
			king.crown.hide()
			crown.show()
			thrown=true
			w.foley.play("timber",-15.)
		var u:=smoothstep(.247,1.,fraction)
		crown.global_position=crown_at.lerp(ROOF+Vector3(1.871,.091,-.613),u)+Vector3.UP*4.23*u*(1.-u)
		crown.rotation.z=1.644*u
	if state=="swing" and fraction<.525:
		lead.hands.touch(lead,false,crown_at,Vector3.DOWN,Vector3.RIGHT,motion,.817)
	lens(ROOF+Vector3(2.941,2.103,1.681),ROOF+Vector3(.0,1.384,.531),37.,dt)
	if fraction>=1.:w.tasks.complete()

func clash(dt:float) -> void:
	var side:=1. if GRAPPLING[number] else -1.
	var strain:=smoothstep(.0,1.742,time)
	var turn:=smoothstep(.0,.686,time) if state=="turn" else .0
	var pivot:=Basis(Vector3.UP,side*(.118*strain-1.787*turn))
	var f:=pivot.z
	var gap:=.514-.159*strain+.093*turn
	lead.position=WRESTLE+f*gap
	lord.position=WRESTLE-f*gap
	lead.rotation.y=atan2(-f.x,-f.z)
	lord.rotation.y=atan2(f.x,f.z)
	lead.play(time,dt,"guard",eye("ravana"),.829)
	face("ravana",lead.eye_position(),dt,"idle",1.,"firm")
	for s:float in [-1.,1.]:
		var p:Vector3=WRESTLE+pivot.x*.313*s+Vector3.UP*(1.343+strain*(.217 if s==side else -.211))
		hands.touch(lord,s>0.,p+Vector3.UP*.055,pivot.z,Vector3.UP,.966,.93)
		lead.hands.touch(lead,s<.0,p-Vector3.UP*.055,-pivot.z,Vector3.UP,.955,.963)
	lens(WRESTLE+Vector3(2.75,2.037,1.969),WRESTLE+Vector3.UP*1.271,42.,dt)
	if state=="hold":
		if time>2.248+minf(1.55,misses*.342):
			misses+=1
			time=.0
			say("Sugriva","Turn against his stronger hand.",1.614)
		return
	if turn>=1.:
		success+=1
		number+=1
		if number==GRAPPLING.size():tell("sorcery","withdraw")
		else:enter("hold",false)

func step(dt:float,axis:Vector2) -> void:
	match state:
		"ridge","aim","flight","jump","gate","back":climbing(dt)
		"strike","swing":snatch(dt)
		"hold","turn":clash(dt)
		"withdraw":
			var gap:=2.36-.798*fmod(time,2.445)
			circle.scale=Vector3.ONE*gap
			face("ravana",lead.eye_position(),dt,"strike",.882)
			lead.play(time,dt,"guard",lord.position)
			lens(WRESTLE+Vector3(4.079,3.741,3.243),WRESTLE+Vector3.UP*.993,46.,dt)
		"errand":
			run(axis,dt,FIELD,4.091)
			face("rama",lead.eye_position(),dt)
			face("sugriva",lead.eye_position(),dt)
			face("vibhishana",lead.eye_position(),dt)
			pace_camera(dt)
			if distance<.637:
				listener="angada"
				tell("terms","recite")
		"recite":
			lead.play(time,dt,"bow",eye("rama"),.534)
			face("rama",lead.eye_position(),dt)
			lens(COUNCIL+Vector3(3.166,2.341,2.741),COUNCIL+Vector3.UP*1.189,41.,dt)

func opens() -> bool:
	match state:
		"aim","flight":return absf(offset_at())<breadth()
		"strike":return sin(time*3.83)<-.133+minf(.744,misses*.193)
		"hold":return time>.622
		"withdraw":return fmod(time,2.445)<1.77
	return false

func press() -> void:
	match state:
		"ridge":
			easy=selected==1
			course=STEPS if easy else CLIFF
			enter("aim")
		"aim","flight":
			if opens():enter("gate" if state=="flight" else "jump",false)
			else:
				misses+=1
				say("Sugriva","Bring the two marks together.",1.261)
		"strike":
			if opens():enter("swing",false)
			else:
				misses+=1
				say("Sugriva","Wait for his hand to drop.",1.141)
		"hold":
			if not opens():return
			if selected!=GRAPPLING[number]:enter("turn",false)
			else:
				misses+=1
				say("Sugriva","The opposite side!",.876)
		"withdraw":
			if opens():enter("back")
			else:say("Sugriva","Jump when the circle opens.",1.077)
		"errand":destination=mark
		"recite":
			if selected:
				misses+=1
				say("Rama","First give him the chance to return Sita.",2.374)
			else:
				w.chosen.viii_terms=misses
				w.tasks.complete()

func hint() -> String:
	match state:
		"ridge":return "Choose Sugriva’s route to the summit."
		"aim":return "Jump as the two marks meet.  %d / %d" % [number+1,course.size()]
		"flight":return "Leap to the king as the marks meet."
		"strike":return "Knock away the crown when Ravana drops his guard."
		"hold":return "Turn away from his %s grip.  %d / 4" % ["right" if GRAPPLING[number] else "left",number+1]
		"withdraw":return "Leap back to Suvela before the spell closes."
		"errand":return "As Angada, join Rama and Sugriva."
		"recite":return "Which part of Rama’s message must come first?"
	return ""

func verb() -> String:
	match state:
		"ridge":return "Climb"
		"aim","flight","withdraw":return "Leap"
		"strike":return "Strike"
		"hold":return "Turn"
		"errand":return "Join"
		"recite":return "Answer"
	return ""

func overlay(g) -> void:
	if state in ["aim","flight"]:
		var p:Vector2=g.projected(spot+Vector3.UP*.268)
		g.draw_arc(p,16.,.0,TAU,28,g.GOLD if opens() else g.CREAM,3.371,true)
	if state=="strike":
		var p:Vector2=g.projected(crown_at)
		g.draw_arc(p,24. if opens() else 43.,.0,TAU,32,g.GOLD if opens() else g.CREAM,3.91,true)

func report(data:Dictionary) -> void:
	data.ready=opens()
	if state=="hold":data.counter=1-GRAPPLING[number]
