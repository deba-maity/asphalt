extends RefCounted
# Two different moments of restraint. Bharata can reach his brother
# or send the guard to Manthara. Later he decides when to put the
# sandals down. The family conversation keeps its original line order.
const HAND:=Vector2(-.624,-.546)
const CAPTAIN:=Vector2(.281,-1.089)
var w
var task:=""
var state:=""
var lead:=""
var age:=.0
var at:=Vector2(-1.291,-1.439)
var last:=at
var turn:=.0
var path:=""
var marker:=.261
var response:=.0
var a:Dictionary
var entry:=true

func begin(journey,which:String) -> void:
	w=journey
	task=which
	lead=w.view.lead
	a=w.view.actors
	w.hero.controlled=false
	w.hero=a.bharata
	w.view.lead="bharata"
	w.hero.controlled=true
	w.hero.stop()
	state="approach" if task=="mercy" else "lower"
	w.view.has_shown=false

func verb() -> String:
	if state=="lower" and marker>.643:return "Set down"
	if state=="approach":
		if at.distance_to(HAND)<.373:return "Stay his hand"
		if at.distance_to(CAPTAIN)<.406:return "Call the guard"
	return ""

func act() -> void:
	if verb()=="":return
	if state=="lower":
		state="offer"
	else:
		path="brother" if at.distance_to(HAND)<.373 else "guard"
		state="stay"
	response=.0

func play(actor,who:String,dt:float,look:Vector3,moving:=false) -> void:
	var clip:String=actor.pace_clip if moving else actor.rest_clip
	var mood:="alarm" if who=="manthara" else "tender" if task=="offer" else "resolve"
	if state=="stay" and path=="guard" and who=="bharata":clip="promise/Indicate"
	var stamp:=age*.769
	if moving:stamp=actor.directed_stride(dt,actor.player.get_animation(clip).length)
	actor.acting(clip,dt,stamp,w.clock,{},.0,mood,look,true)

func tick(dt:float,raw:Vector2) -> bool:
	age+=dt
	w.acting_clock+=dt
	if raw.length()>.08:w.director.played_seconds+=dt
	if state in ["stay","offer"]:response+=dt
	var arrived:=stop_hand(dt,raw) if task=="mercy" else offer(dt,raw)
	entry=false
	if not arrived:return false
	w.hero.controlled=false
	w.view.lead=lead
	w.hero=a[lead]
	w.hero.controlled=true
	return true

func offer(dt:float,raw:Vector2) -> bool:
	var trust=w.props.trust
	if state=="lower":
		marker=clampf(marker+dt*raw.y*.259,.261,.653)
		turn=clampf(turn+raw.x*1.31*dt,-1.,1.)
	else:
		marker=lerpf(.653,1.,smoothstep(.0,1.382,response))
		turn=move_toward(turn,.0,dt*1.07)
	for id in trust.PEOPLE:
		var focus:Vector3=a.bharata.eye_position() if id!="bharata" else a.rama.eye_position()
		if id=="bharata" and marker>.36:focus=trust.MARK
		play(a[id],id,dt,focus)
	trust.pose("sandals",0,marker)
	var at_shoes:Vector3=trust.shoes.position+Vector3.UP*.302
	var face:Vector3=a.rama.eye_position().lerp(a.bharata.eye_position(),.329)
	var target:=at_shoes.lerp(face,smoothstep(-.19,.9,turn))
	var eye:=target+Vector3(2.279,.583,.443+.52*turn)
	w.view.frame(eye,target,33.,dt,entry)
	if marker<1.:return false
	w.chosen.sandals_offered=true
	return true

func stop_hand(dt:float,raw:Vector2) -> bool:
	var centre:Vector3=w.acting.take.anchor
	var player=w.hero
	last=at
	if state=="approach":
		at+=raw.limit_length(1.)*dt*1.638
		at.x=clampf(at.x,-1.476,.388)
		at.y=clampf(at.y,-1.806,-.516-.176*smoothstep(-.194,.326,at.x))
	var moving:=at.distance_to(last)>.001
	for id in ["bharata","shatrughna","warden","manthara"]:
		var other:=a.shatrughna.eye_position() as Vector3
		if id in ["shatrughna","warden"]:other=a.manthara.eye_position()
		if state=="stay" and id=="shatrughna":other=player.eye_position()
		play(a[id],id,dt,other,id=="bharata" and moving)
	var approach:=smoothstep(.0,1.246,response)
	w.props.returning.protect(2,.52*approach)
	var gap:=centre+Vector3(at.x,.0,at.y)
	player.position=gap.lerp(player.position,approach)
	var aim:Vector3=a.warden.position if at.distance_to(CAPTAIN)<.476 and path!="brother" else a.shatrughna.position
	if moving:aim=gap+Vector3(at.x-last.x,.0,at.y-last.y)
	var yaw:=atan2(aim.x-gap.x,aim.z-gap.z)
	player.rotation.y=lerp_angle(yaw,player.rotation.y,approach)
	if path=="guard":
		a.warden.position+=Vector3(.08,.0,.302*approach)
		a.manthara.position.x+=.612*approach
		a.manthara.position.z+=.409*approach
	for id in ["bharata","shatrughna","warden","manthara"]:
		a[id].bends.sample()
		w.view.sync_shadow(id)
	var focus:=centre+Vector3(-.06,1.027,-.481)
	w.view.frame(focus+Vector3(-.13,2.413-1.814*approach,4.046-.926*approach),focus,39.,dt,entry)
	if response<1.287:return false
	w.chosen.restraint=path
	return true

func sample() -> Dictionary:
	return {"mode":state,"age":age,"verb":verb(),"offered":marker,"hand":[HAND.x-at.x,HAND.y-at.y],
		"guard":[CAPTAIN.x-at.x,CAPTAIN.y-at.y]}

func draw(ui) -> void:
	if task=="mercy":
		ui.header("Bharata   ·   Stay your brother’s hand","Stand by Shatrughna or go right to call the guard.")
		if state=="approach" and verb()=="":
			ui.arrow(HAND-at,39.,ui.size*.5,ui.GOLD)
			ui.arrow(CAPTAIN-at,39.,ui.size*.5,ui.CREAM)
	else:
		ui.header("Bharata   ·   In trust","Move down to offer the sandals. Look right at Rama.")
		if state=="lower" and verb()=="":ui.arrow(Vector2.DOWN,31.,ui.size*.5,ui.GOLD)
	if w.touch and state in ["approach","lower"]:ui.piloting()
