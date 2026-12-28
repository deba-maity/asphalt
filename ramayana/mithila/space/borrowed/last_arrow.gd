extends "res://mithila/space/borrowed/kings.gd"

# Rama only has one arrow. Breaking concentration lets the player draw
# again. The weapon itself never leaves the string on an unsafe line.
const SETTLE:=.29
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var hand:=Vector2.ZERO
var movement:=Vector2.ZERO
var held:=.0
var settled:=.0
var patient:=false
var drawn:=false
var corrections:=0
var easing:=.0
var marker:=Vector3.ZERO
var gap:=.0

func setup() -> void:
	super.setup()
	rows=w.book[passage]
	hand=Vector2(1.42*lane,-.43)
	aim=theirs.mount_point(0)+Vector3.UP*1.29
	marker=aim
	light.hide()

func in_play() -> bool:return drawn and not directed

func tick(dt:float,axis:Vector2) -> void:
	if directed:
		super.tick(dt,axis)
		return
	elapsed+=dt
	lock-=dt
	easing=maxf(.0,easing-dt)
	if axis.length()>.12:
		patient=false
		hand+=Vector2(axis.x,-axis.y)*dt*(1.64 if hand.length()>.61 else .84)
		hand=hand.limit_length(2.46)
	if drawn:
		held+=dt
		if CHALLENGE.guided(w):patient=true
		if patient:hand=hand.move_toward(Vector2.ZERO,dt*1.62)
		var drift:=.034 if patient else .124
		if CHALLENGE.pro(w):drift=.14
		movement=Vector2(sin(held*1.64)*.71,cos(held*2.22))*drift
		var radius:=clampf(.246*float(w.director.profile.aim_assist),.204,.359)*CHALLENGE.target(w)
		gap=(hand+movement).length()
		if held>=1.12 and gap<=radius:settled=minf(SETTLE,settled+dt)
		else:settled=.0
	line_age=minf(2.611,held*2.34)
	aim=theirs.mount_point(0)+Vector3.UP*1.29
	marker=aim+Vector3(hand.x+movement.x,hand.y+movement.y,.0)
	pose(dt,axis)
	cut=false

func sight_line() -> Vector3:
	return aim if directed else marker

func framing(dt:float) -> void:
	if directed:
		super.framing(dt)
		return
	var shoulder:Vector3=standing.rama.position+Vector3(.647,1.723,1.671)
	frame(shoulder,aim.lerp(shoulder,.074)-Vector3.UP*.129,28.8,dt)

func decide() -> void:
	if not drawn:
		drawn=true
		change_line()
		return
	if settled<SETTLE:
		if easing<=.0:
			easing=1.12
			corrections+=1
		return
	# Keep Rama's hands, the nock, both teams and the live target in
	# place. Advance only the existing release and return of the arrow.
	directed=true
	w.tasks.freeze=true
	w.tasks.release()
	# Release advances the pose clock. Preserve the remaining speech time.
	line_age=2.814
	duration=maxf(float(rows[0][3]),line_age+duration-held)
	lock=.88
	cut=true

func alternate() -> void:
	if directed or lock>.0:return
	if not drawn:decide()
	patient=not CHALLENGE.pro(w)
	easing=.0

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	var view=w.view
	var screen:Vector2=p*Vector2(view.viewport.size)/w.size
	var origin:Vector3=view.camera.project_ray_origin(screen)
	var ray:Vector3=view.camera.project_ray_normal(screen)
	if ray.z>-.001:return
	var delta:Vector3=origin+ray*((aim.z-origin.z)/ray.z)-aim
	if drawn and settled>=SETTLE and delta.length()<.43:
		act()
		return
	patient=false
	hand=Vector2(delta.x,delta.y).limit_length(2.46)
	if not drawn:act()

func prompt() -> String:
	if directed:return "Skip scene"
	return "Release" if drawn else "Draw"

func secondary() -> String:
	return "" if directed or patient or CHALLENGE.pro(w) else "Steady aim"

func advice() -> String:
	if directed:return ""
	if easing>.0:return "Rama held his shot. Wait for the ring to close."
	if not drawn:return "Draw the bow. Aim at Ravana, clear of his driver."
	if settled>=SETTLE:return "The line is clear. Release the arrow."
	if patient:return "Steady the bow. Wait for the ring to close."
	return "Tap the mark or move the stick to aim." if w.touch else "Move the sight onto Ravana. Hold it there."

func draw(g) -> void:
	if directed:
		super.draw(g)
		return
	if drawn and held<duration:g.speech(actor,words)
	var centre:Vector2=g.projected(aim)
	var cursor:Vector2=g.projected(marker)
	var size:float=clampf(g.size.y/720.,.88,1.43)
	var ink:Color=g.GOLD if settled>=SETTLE else g.CREAM
	var dark:=Color("16100bec")
	g.draw_arc(centre,29.*size,.0,TAU,56,dark,4.,true)
	g.draw_arc(centre,29.*size,.0,TAU,56,Color("e0b96cbf"),1.65,true)
	if settled>.0:g.draw_arc(centre,29.*size,-PI*.5,TAU*settled/SETTLE-PI*.5,56,ink,4.,true)
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var edge:Vector2=cursor+axis*(18.+6.*(1.-minf(1.,held/1.12)))*size
		g.draw_line(cursor+axis*6.,edge,dark,5.,true)
		g.draw_line(cursor+axis*6.,edge,ink,2.,true)
	g.draw_circle(cursor,3.4,ink)

func result() -> void:
	super.result()
	w.chosen.x_final_aim={"steady":patient,"corrections":corrections,"seconds":held}

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.drawn=drawn
	data.gap=gap
	data.clear=settled>=SETTLE
	data.released=fired
	data.corrections=corrections
	data.steady=patient
