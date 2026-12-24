extends "res://mithila/space/dandaka/crossfire.gd"

# A final tracking flight after the old bow breaks. The standard marks
# the spare bow. Draw Khara away from it, then cross after he commits.
const STAND:=Vector3(-2.674,.0,-1.43)
const GRIP:=STAND+Vector3(-.144,.892,-.424)
const PASS:=4.844
var gift:MeshInstance3D
var kneel:=Vector3.ZERO
var facing:=.0
var reach_error:=.0
var hand_error:=.0
var collected:=false
var assist:=false
var rack:=Basis.IDENTITY
var committed:=Vector3.INF

func setup(a) -> void:
	super.setup(a)
	gift=w.props.heirloom.gift
	var flag:MeshInstance3D=w.props.part("dhvaja",a.enemy.stage,STAND+Vector3(-.623,.357,-.609),1.026,false)
	flag.rotation.z=.36
	rack=Basis(Vector3.UP,PI)*Basis(Vector3.BACK,-.349)
	var support=preload("res://mithila/space/dandaka/carving.gd").new()
	for side:float in [-1.,1.]:
		var foot:=GRIP+Vector3(side*.198,-GRIP.y,.0)
		var shoulder:=GRIP+Vector3(side*.092,-.037,.0)
		support.rod(foot,shoulder,.04,.033,Color("80472c"))
		support.rod(shoulder,shoulder+Vector3(.0,.061,.054),.031,.017,Color("b27844"))
	support.rod(GRIP+Vector3(-.124,-.057,.0),GRIP+Vector3(.124,-.057,.0),.037,.036,Color("ba7643"))
	support.finish(a.enemy.stage)

func reset(a) -> void:
	w.props.plate.discard()
	var relic=w.props.heirloom
	relic.old.hide()
	relic.arrow.hide()
	relic.carried.hide()
	gift.show()
	gift.global_transform=Transform3D(rack,base+GRIP)
	w.hero.position=base+Vector3(1.186,.0,.297)
	w.hero.rotation.y=PI
	committed=Vector3.INF
	assist=false
	super.reset(a)

func begin(a) -> void:
	if a.count==1:
		phase="open"
		age=.0
		a.cycle=.0
		attack=.0
		return
	if bank>=6:bank=0
	super.begin(a)
	step=3
	track()
	committed=Vector3.INF

func gap() -> Vector3:
	return base+STAND-w.hero.position

func near_bow() -> bool:
	return gap().length()<.906

func input_target() -> Vector2:
	if phase=="grasp":return Vector2.ZERO
	if phase=="windup":
		if not released or close_enough():return Vector2.ZERO
		return Vector2.LEFT if aim_x>-2.11 else Vector2.RIGHT
	var mark:=gap()
	return Vector2(mark.x,mark.z).limit_length(1.) if not near_bow() else Vector2.ZERO

func opening() -> bool:
	if phase=="open":return near_bow()
	return super.opening()

func prompt() -> String:
	if phase=="open":return "Take bow" if near_bow() else "Reach bow"
	if phase=="grasp":return "Rising"
	return super.prompt()

func advice(_a) -> String:
	if phase=="grasp":return "Agastya’s bow."
	if phase=="open":
		if near_bow():return "Take the bow before Khara comes round."
		return "Reach the bow by the broken standard."
	if not released:return "He’s tracking you. Let him aim away from the bow."
	if landed:return "The standard on the left!" if scored else "Avoid the next flight."
	if close_enough():return "Clear. Go for the standard."
	return "Get off the line!"

func act(a) -> void:
	if phase=="windup":
		super.act(a)
	elif phase=="open":
		if not near_bow():
			assist=true
			return
		phase="grasp"
		age=.0
		kneel=w.hero.position
		facing=w.hero.rotation.y
		w.hero.stop()
		w.impact("drum",-16.,.813)

func hold(a,dt:float) -> void:
	var person=w.hero
	var settle:=smoothstep(.0,.683,age)
	var lift:=smoothstep(1.11,2.128,age)
	var reach:=smoothstep(.316,1.043,age)
	var bend:=smoothstep(.103,.981,age)*(1.-lift)
	person.position=kneel.lerp(base+STAND,settle)
	person.rotation.y=lerp_angle(facing,PI,settle)
	var moving:=settle<.944
	var clip:String=person.pace_clip if moving else person.rest_clip
	person.acting(clip,dt,age,w.clock,{},.0,"resolve",gift.global_position,true)
	var body=w.props.family.body(person)
	body.lower(bend*.583,.554,true,false)
	if bend>.001:
		for j in 2:body.plant(person,j,person.to_global(Vector3(.19 if j==0 else -.19,.011,.064-.111*j)),.0)
	var x:Vector3=person.global_basis.x.normalized()
	var end:Vector3=person.to_global(Vector3(.101,1.167,.492))
	var grip:Vector3=(base+GRIP).lerp(end,lift)
	var up:=rack.slerp(Basis(Vector3.UP,PI),lift)
	var h=w.props.hands.slot(person,true)
	var correction:Vector3=h.correction(grip,-x,up.y)
	if reach>.999 and lift<.01:reach_error=maxf(reach_error,correction.length())
	grip+=correction*smoothstep(.0,.186,lift)
	gift.global_transform=Transform3D(up,grip)
	var err:float=w.props.hands.touch(person,true,grip,-x,up.y,reach,.928)
	if reach>.999:hand_error=maxf(hand_error,err)
	person.bends.sample()
	w.view.sync_shadow("rama")
	var focus:Vector3=person.eye_position().lerp(grip,.56)
	w.view.frame(focus+Vector3(2.337,.512,1.69),focus,38.,dt,age<=dt*1.01)
	if age>2.317:
		collected=true
		a.count=2
		a.finish()

func tick(a,dt:float) -> void:
	w.props.heirloom.carried.hide()
	if phase=="windup":
		super.tick(a,dt)
		if released and not committed.is_finite():committed=Vector3(aim_x,.0,start_z)
		return
	age+=dt
	if phase=="open":
		if assist:a.input=input_target()
		a.motion(dt)
		a.focus=base+GRIP
		a.enemy.animate(dt,a.age,.123,3,aim_x)
		if not w.hero.rolling and a.move_time<=.0:
			var person=w.hero
			person.rotation.y=lerp_angle(person.rotation.y,atan2(gap().x,gap().z),1.-exp(-11.*dt))
			person.acting(person.rest_clip,dt,a.age,w.clock,{},.0,"resolve",a.focus,true)
		var focus:Vector3=w.hero.position.lerp(a.focus,.41)+Vector3.UP*.701
		w.view.frame(focus+Vector3(.37,3.192,6.491),focus,47.,dt,false)
		a.cycle=age/(PASS+minf(1.664,a.attempts*.522))
		if a.cycle>=1.:
			a.count=0
			assist=false
			begin(a)
	else:hold(a,dt)

func overlay(g,a) -> void:
	if phase=="grasp":return
	if phase=="windup":super.overlay(g,a)
	var spot:Vector2=g.projected(gift.global_position+Vector3.UP*1.089)
	g.diamond(spot,13.,g.GOLD,true)
	if phase=="open":
		if not near_bow():g.arrow(input_target(),31.,Vector2(78,203),g.GOLD)
		g.draw_arc(spot,25.,-PI*.5,-PI*.5+TAU*(1.-a.cycle),42,g.INK,7.,true)
		g.draw_arc(spot,25.,-PI*.5,-PI*.5+TAU*(1.-a.cycle),42,g.MINT,3.2,true)
		if w.touch:g.piloting()
