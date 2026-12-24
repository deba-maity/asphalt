extends RefCounted
# A spoke has caught on the wood in the road. The first two shots have
# passed. Give the family time to free the load before they cross again.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const STAND:=Vector2(4.974,-10.463)
const CART:=Vector2(-2.013,-4.374)
const SOCKET:=CART+Vector2(1.006,-1.207)
const SHIELD:=Vector2(.186,-7.193)
const REST:=Vector3(-.539,.474,-.414)
const WALK:=["timber","bring","shield"]
var phase:="timber"
var step:=.0
var feet:=SHIELD
var planted:=Vector2.ZERO
var lift:=.0
var leaning:=false
var lever:MeshInstance3D
var block:MeshInstance3D
var stand:Node3D
var grip_error:=.0
var free:=false
var tip_error:=.0
var facing:=PI

func flat(v:Vector2,y:=.0) -> Vector3:
	return Vector3(v.x,y,v.y)

func build(s,start:String) -> void:
	s.state="wheel"
	s.age=.0
	s.guard=false
	s.guard_weight=.0
	s.volley.hide()
	s.shield.rotation=Vector3(-.195,.0,.0)
	s.shield.position=flat(SHIELD)+REST
	stand=s.w.props.bundle(s.field,flat(STAND)+Vector3.FORWARD*.327)
	var wood:=FORM.new()
	for sign_x:float in [-1.,1.]:
		var stem:=Vector3(sign_x*.587,.0,.0)
		wood.rod(stem,stem+Vector3.UP*.989,.048,.043,Color("664025"))
		for j:float in [-1.,1.]:
			wood.rod(stem+Vector3.UP*.898,stem+Vector3(.0,1.14,j*.146),.058,.022,Color("754b2e"))
	wood.finish(stand)
	lever=s.rod(.041,Color("a06334"),s.field)
	var wraps:=FORM.new()
	for region:float in [-.425,-.164,.082,.41]:
		for j in 5:
			var edge:=Vector3.UP*(region+j*.01)
			wraps.rod(edge,edge+Vector3.UP*.009,.044,.044,Color("724322") if j%2 else Color("ddb069"))
	wraps.finish(lever)
	s.shade(Vector3(.0,.0,.0),Vector2(2.227,.687),stand)
	var knot:=FORM.new()
	knot.rod(Vector3(-.294,.091,.0),Vector3(.071,.078,.0),.119,.084,Color("8b582c"))
	knot.rod(Vector3(-.119,.12,.0),Vector3(-.017,.148,-.323),.064,.053,Color("835537"))
	block=knot.finish(s.field)
	if start in ["timber","bring","press","shield"]:phase=start
	free=phase=="shield"
	feet=SHIELD if phase=="timber" else STAND if phase=="bring" else SOCKET
	planted=feet
	s.w.foley.play("axle",-13.)

func goal() -> Vector2:
	if phase=="timber":return STAND
	if phase=="shield":return SHIELD
	return SOCKET

func ready() -> bool:return phase in WALK and feet.distance_to(goal())<.814

func next(s,key:String) -> void:
	phase=key
	step=.0
	s.w.foley.play("timber",-17.)
	if key in WALK or key=="press":s.save()

func verb() -> String:
	if phase=="press":return "Lean down" if not leaning else ""
	if not ready():return ""
	return "Take lever" if phase=="timber" else "Brace axle" if phase=="bring" else "Lift shield"

func act(s) -> void:
	if phase=="press":
		leaning=true
		return
	if not ready():return
	planted=feet
	if phase=="shield":
		next(s,"take")
	elif phase=="timber":
		next(s,"collect")
	elif phase=="bring":next(s,"slot")

func progress(s,dt:float,raw:Vector2) -> bool:
	step+=dt
	if phase in WALK:
		feet+=raw.limit_length(1.)*dt*(1.846 if phase=="bring" else 2.639)
		feet.x=clampf(feet.x,-5.166,6.811)
		feet.y=clampf(feet.y,-12.61,-5.579)
		if raw.length()>.123:s.w.director.played_seconds+=dt
	elif phase=="collect":
		feet=planted.lerp(STAND,smoothstep(.0,.726,step))
		if step>=1.486:next(s,"bring")
	elif phase=="slot":
		feet=planted.lerp(SOCKET,smoothstep(.0,.812,step))
		if step>=1.716:next(s,"press")
	elif phase=="press":
		var effort:=1. if leaning else clampf(raw.y,.0,1.)
		lift=clampf(lift+dt*(.477*effort-.181*(1.-effort)),.0,1.)
		if effort>.091:s.w.director.played_seconds+=dt
		if lift>=.998:
			free=true
			leaning=false
			s.w.foley.play("axle",-12.)
			next(s,"clear")
	elif phase=="clear":
		lift=1.-smoothstep(2.211,3.589,step)
		if step>4.13:next(s,"shield")
	elif phase=="take":
		feet=planted.lerp(SHIELD,smoothstep(.0,.556,step))
		return step>1.317
	return false

func family(s,dt:float) -> void:
	var w=s.w
	var wagon=s.carts[0]
	var pull:=smoothstep(.911,2.221,step) if phase=="clear" else 1. if free else .0
	wagon.position=flat(CART,.114*lift-.049*(1.-pull))
	wagon.rotation.x=-.144*lift+.059*(1.-pull)
	var mother=w.view.actors.potter
	mother.position=s.ORIGIN+flat(CART)+Vector3(-2.046,.0,.0)
	mother.rotation.y=-PI*.5
	s.perform("potter",dt,w.hero.eye_position(),false,"loss")
	s.handle_cart(mother,0,-1.)
	var girl=w.view.actors.dipika
	var near:=smoothstep(.0,2.183,s.age) if phase!="shield" and phase!="take" else 1.-smoothstep(.0,1.41,step) if phase=="shield" else .0
	var waiting:=Vector3(1.491,.0,.402)
	var reach:=Vector3(-.493,.0,-1.169)
	var sweep:=Vector3(1.134,.0,-1.428)
	var offset:=waiting.lerp(sweep,smoothstep(.0,.458,near)).lerp(reach,smoothstep(.458,1.,near))
	girl.position=s.ORIGIN+flat(CART)+offset
	var wheel:Vector3=s.ORIGIN+flat(CART)+Vector3(-.22,.467,-.627)
	s.turn(girl,wheel)
	s.perform("dipika",dt,wheel,near>.01 and near<.993)
	var bend:=smoothstep(.0,.86,step)*(1.-smoothstep(2.56,3.421,step)) if phase=="clear" else .0
	var arm:=smoothstep(.43,.886,step)*(1.-smoothstep(2.226,2.632,step)) if phase=="clear" else .0
	var remove:=Vector3(-.314*pull,.146*sin(PI*pull),-.382*pull)
	var piece:Vector3=flat(CART)+Vector3(-.217,.049,-.627)+remove
	if bend>.001:
		var helper=w.props.family.body(girl)
		helper.lower(.522*bend,1.04*bend,true,false,.034)
		helper.bow(.568*bend)
		for i in 2:
			var mark:Vector3=girl.to_global(Vector3(.129 if i==0 else -.129,.004,.088-.078*i))
			helper.plant(girl,i,mark,.0)
		var grip:Vector3=piece+s.ORIGIN+Vector3(.0,.098,-.172)
		var along:=Vector3(.183,-.476,.361)
		var help:Vector3=w.props.hands.slot(girl,true).correction(grip,Vector3.RIGHT,along)
		var err:float=w.props.hands.touch(girl,true,grip+help,Vector3.RIGHT,along,arm,.49)
		if arm>.999:grip_error=maxf(grip_error,err)
		piece+=help*arm
		girl.bends.sample()
	block.position=piece
	block.rotation.y=.844*pull
	if girl.sari:girl.sari.tick(.0)
	w.view.sync_shadow("dipika")

func tool(s) -> void:
	var w=s.w
	var hero=w.hero
	var collect:=smoothstep(.378,1.439,step) if phase=="collect" else .0 if phase=="timber" else 1.
	var insert:=smoothstep(.136,1.648,step) if phase=="slot" else 1. if phase in ["press","clear","shield","take"] else .0
	var down:=smoothstep(3.072,4.096,step) if phase=="clear" else 1. if phase in ["shield","take"] else .0
	var wide:Vector3=hero.global_basis.x.normalized()
	var forward:Vector3=hero.global_basis.z.normalized()
	var hands:Vector3=hero.position-s.ORIGIN+forward*.297+Vector3.UP*1.093
	var centre:=flat(STAND,1.056)+Vector3.FORWARD*.327
	var tip:=flat(CART)+Vector3(-.117,.268+.181*lift,-.609)
	var slope:float=.916-.741*lift
	var heading:=lerp_angle(.0,atan2(-wide.z,-wide.x),collect)
	heading=lerp_angle(heading,PI-.221,insert)
	var axis:=Vector3(cos(heading),-slope*insert,sin(heading)).normalized()
	# Centre the carry between the palms. The lower end only swings beneath
	# the axle when Lakshmana reaches the wheel and finishes turning.
	var pivot:=lerpf(.5,.254,insert)
	var span:=lerpf(.146,.095,insert)
	centre=centre.lerp(hands,collect).lerp(tip-axis*(1.-pivot)*1.702,insert)
	var hold:=smoothstep(.185,.853,step) if phase=="collect" else .0 if phase=="timber" else 1.-down
	if hold>.001:
		var direction:=forward-.31*Vector3.UP
		var arms:=[w.props.hands.slot(hero,true),w.props.hands.slot(hero,false)]
		# Both grips belong to one rigid shaft. Translate it into the
		# intersection of the two current arm spans before solving either.
		for pass_index in 3:
			var before:=centre
			for i in 2:
				var point:Vector3=centre+axis*span*1.702*(2*i-1)+s.ORIGIN
				centre+=arms[i].correction(point,wide,direction)
			if centre.distance_squared_to(before)<.0000001:break
		for i in 2:
			var point:Vector3=centre+axis*span*1.702*(2*i-1)+s.ORIGIN
			var err:float=w.props.hands.touch(hero,i==0,point,wide,direction,hold,.873)
			if hold>.999:grip_error=maxf(grip_error,err)
		hero.bends.sample()
	var from:=centre-axis*1.702*pivot
	var to:=from+axis*1.702
	if insert>.999 and hold>.999:tip_error=maxf(tip_error,to.distance_to(tip))
	from=from.lerp(flat(CART)+Vector3(2.176,.057,-.899),down)
	to=to.lerp(flat(CART)+Vector3(.543,.057,-.65),down)
	s.fit(lever,from,to)

func tick(s,dt:float,raw:Vector2) -> void:
	if progress(s,dt,raw):
		s.carts[0].rotation.x=.0
		stand.hide()
		block.hide()
		lever.hide()
		s.previous=SHIELD.x
		s.begin_wave()
		s.save()
		return
	var w=s.w
	var hero=w.hero
	var walking:bool=phase in WALK and raw.length()>.094
	var active:bool=phase in ["slot","press","clear"]
	hero.position=s.ORIGIN+flat(feet)
	var look:=flat(goal(),.926) if phase!="collect" else flat(STAND,.943)+Vector3.FORWARD
	if active:look=flat(SOCKET,.436)+Vector3.BACK*.751
	if phase=="take":look=flat(SHIELD,.744)+Vector3.FORWARD
	if walking:look=flat(feet+raw,1.176)
	s.turn(hero,s.ORIGIN+look)
	if s.age<=dt:facing=hero.rotation.y
	facing=rotate_toward(facing,hero.rotation.y,dt*5.73)
	hero.rotation.y=facing
	s.perform("lakshmana",dt,s.ORIGIN+look,walking)
	s.perform("rama",dt,s.arm(5))
	if active:
		var bend:=smoothstep(.36,1.48,step) if phase=="slot" else 1.-smoothstep(3.256,4.074,step) if phase=="clear" else 1.
		var body=w.props.family.body(hero)
		body.lower(bend*(.16+.619*lift),bend*(.313+.32*lift),true,false,.052)
		for i in 2:
			var mark:Vector3=hero.to_global(Vector3(.188 if i==0 else -.188,.01,.083-.113*i))
			body.plant(hero,i,mark,.0)
	family(s,dt)
	tool(s)
	if phase in WALK:s.ring(flat(goal()),ready(),.784)
	else:s.marker.hide()
	var focus:Vector3=hero.position+Vector3.UP*.983
	var eye:=focus+Vector3(.326,3.274,4.703)
	if phase in WALK:
		var follow:Vector3=s.ORIGIN+flat(goal(),.5)-focus
		focus+=follow.limit_length(1.437)
		eye+=Vector3(.0,.0,maxf(.0,follow.z*.893))
	if active:
		focus=s.ORIGIN+flat(CART,.715)+Vector3(.356,.0,-.913)
		eye=focus+Vector3(1.968,.527,-1.615)
	if phase=="take":
		var raise:=smoothstep(.131,1.169,step)
		var arch:=sin(PI*raise)
		w.props.family.body(hero).lower(.614*arch,.641*arch,true,false,.024)
		var centre:Vector3=s.ORIGIN+flat(SHIELD)+REST.lerp(Vector3(-.397,.931,-.473),raise)
		var hand:=centre+Vector3.BACK*.143
		var correction:Vector3=w.props.hands.slot(hero,true).correction(hand,Vector3.UP,Vector3.FORWARD)
		var grip:=smoothstep(.0,.363,step)
		s.shield.global_position=centre+correction*grip
		w.props.hands.touch(hero,true,hand+correction,Vector3.UP,Vector3.FORWARD,grip,.89)
		hero.bends.sample()
	w.view.frame(eye,focus,38.624 if active else 46.,dt,false,false)

func draw(ui,s) -> void:
	var guide:String={"timber":"Find the wooden lever beyond Rama.","collect":"Hold the middle of the shaft.","bring":"Bring the lever to the wheel.","slot":"Slide the tip under the axle.","press":"Pull back on the stick or press Lean down." if s.w.touch else "Hold %s or press %s to lift the axle."%[s.w.key_label(KEY_S),s.w.key_label(KEY_E)],"clear":"Keep the axle up for Dipika.","shield":"Return to the shield.","take":"The wheel is clear."}.get(phase,"")
	ui.header("Lakshmana   ·   A wheel caught in the rut",guide)
	if phase in WALK:
		if s.w.touch:ui.piloting()
		if not ready():ui.arrow(goal()-feet,36.,Vector2(83.,164.),ui.GOLD)
	elif phase=="press":
		ui.draw_rect(Rect2(26,116,351,8),ui.INK)
		ui.draw_rect(Rect2(26,116,351.*lift,8),ui.MINT)
