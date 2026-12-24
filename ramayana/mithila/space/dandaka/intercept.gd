extends RefCounted
# Rama first closes the distance to Sita, then walks her clear. The cut
# to Lakshmana belongs to the following scene, after the player's action.
const START:=Vector3(4.19,.0,-2.821)
const WIFE:=Vector3(.863,.0,-.729)
const GUARD:=Vector3(1.48,.0,-.508)
const CLEAR:=Vector3(-1.954,.0,.637)
var w
var sita
var woman
var kin
var base:=Vector3.ZERO
var phase:="close"
var age:=.0
var t:=.0
var attack:=.0
var hits:=0
var contact:=.0
var grasp:=.0
var blocked:=false
var assist:=false
var start:=Vector3.ZERO
var origin:=Vector3.ZERO
var spot:=Vector3.ZERO
var effort:=.0

func setup(a) -> void:
	w=a.w
	base=a.base
	sita=w.view.actors.sita
	woman=a.enemy.enemy
	kin=w.view.actors.lakshmana
	w.acting.showing("lakshmana",true)
	for who in [w.hero,sita,woman,kin]:who.walk_clearance=null

func reset(a) -> void:
	hits=0
	grasp=.0
	contact=.0
	attack=.0
	age=.0
	phase="close"
	assist=false
	blocked=false
	t=.0
	w.hero.position=base+Vector3(-1.484,.0,3.961)
	w.hero.rotation.y=2.491
	sita.position=base+WIFE
	kin.position=base+Vector3(4.083,.0,1.771)
	woman.position=base+START
	start=woman.position
	origin=w.hero.position
	spot=sita.position
	render(a,.0,true)

func seek() -> Vector3:
	if phase=="close":return base+GUARD
	return base+CLEAR

func input_target() -> Vector2:
	if phase not in ["close","guide"]:return Vector2.ZERO
	var step:Vector3=seek()-w.hero.position
	return Vector2(step.x,step.z).limit_length(1.)

func close_enough() -> bool:
	if phase=="close":return seek().distance_to(w.hero.position)<.949
	return phase=="guide" and seek().distance_to(w.hero.position)<.577

func opening() -> bool:return close_enough()
func prompt() -> String:
	if phase=="close":return "Shield Sita"
	if phase=="guide":return "Take cover" if close_enough() else "Lead left"
	return "Guard"

func advice(a) -> String:
	if phase=="close":
		if close_enough():return "Stand between them. Shield Sita."
		return "Hurry to Sita’s right shoulder."
	if phase=="guide":
		if close_enough():return "Shield her until Lakshmana reaches you."
		return "Lead Sita left and away. Keep hold of her shoulder."
	if phase=="recover":return "Come around the front. Stand across her path."
	return "Hold her back."

func act(a) -> void:
	if not close_enough():
		if phase=="guide":
			assist=true
			a.note("Keep her behind your shoulder.",.519)
		elif phase=="close":a.note("Get within arm’s reach first.",.369)
		return
	t=.0
	attack=.0
	a.cycle=.0
	a.count+=1
	a.show_for=.0
	hits+=1
	origin=w.hero.position
	start=woman.position
	w.hero.stop()
	if phase=="close":
		phase="guard"
		w.foley.play("leaves",-9.)
		w.impact("swing",-14.,1.246)
	else:
		phase="safe"
		w.foley.play("breath",-11.)

func stride(a,dt:float) -> void:
	var who=w.hero
	var wish:Vector2=input_target() if assist else a.input
	if phase=="close":
		who.walk(Vector3(wish.x,.0,wish.y)*4.067,dt,Rect2(base.x-4.41,base.z-2.231,8.824,6.337),w.clock)
		attack=clampf(t/(3.187+minf(1.094,a.attempts*.436)),.0,1.)
		if attack>.781 and not blocked:
			blocked=true
			w.impact("swing",-15.,.741)
		var off:=start.lerp(base+Vector3(1.48,.0,-.831),smoothstep(.0,1.,attack))
		woman.position=off+Vector3(.57,.0,.31)*sin(PI*attack)
		if attack>=1.:
			a.hurt()
			phase="recover"
			start=woman.position
			t=.0
	elif phase=="recover":
		woman.position=start.lerp(base+START,smoothstep(.0,1.126,t))
		if t>1.134:
			attack=.0
			blocked=false
			phase="close"
			t=.0
			start=woman.position
	elif phase=="guard":
		var brace:=smoothstep(.0,.763,t)
		who.position=origin.lerp(base+GUARD,brace)
		woman.position=start.lerp(base+GUARD+Vector3(.754,.0,-.064),brace)
		if brace>=1.:
			start=woman.position
			phase="guide"
			t=.0
	elif phase=="guide":
		var step:=Vector3(wish.x,.0,wish.y)*2.194
		var place:Vector3=who.position+step*dt
		place.x=clampf(place.x,base.x+CLEAR.x-.271,base.x+GUARD.x)
		place.z=clampf(place.z,base.z+GUARD.z-.741,base.z+CLEAR.z+.532)
		who.position=place
		woman.position=woman.position.move_toward(place+Vector3(1.539,.0,-.382),dt*1.792)
		effort=move_toward(effort,minf(1.,step.length()),dt*4.931)
	elif phase=="safe":
		var u:=smoothstep(.0,.911,t)
		who.position=origin.lerp(base+Vector3(-.231,.0,.114),u)
		woman.position=start.lerp(base+Vector3(.417,.0,.053),u)
	a.cycle=attack

func standing(who,at:Vector3,clip:String,mood:String,dt:float) -> void:
	who.rotation.y=atan2(at.x-who.position.x,at.z-who.position.z)
	var beat:String=clip if who.player.has_animation(clip) else who.rest_clip
	who.acting(beat,dt,age*1.21,w.clock,{},.0,mood,at+Vector3.UP*1.373,true)

func render(a,dt:float,instant:=false) -> void:
	var shielding:=phase in ["guard","guide","safe"]
	var motion:=smoothstep(.0,.864,t) if phase=="guard" else 1. if shielding else .0
	var hero=w.hero
	var pull:Vector3=hero.position+Vector3(-.514,.0,.083)
	if shielding:sita.position=spot.lerp(pull,motion)
	var guiding:bool=phase=="guide" and effort>.063
	standing(sita,woman.position,sita.pace_clip if guiding else "promise/HearCall","alarm",dt)
	standing(woman,hero.position if shielding else sita.position,woman.pace_clip if phase in ["close","recover"] or guiding else "promise/Indicate","alarm",dt)
	var reach:=smoothstep(.157,.776,attack) if not shielding else 1.-.61*motion
	w.props.family.body(woman).bow(.173*reach)
	for s:float in [-1.,1.]:
		var at:Vector3=woman.position+woman.basis.z*.631+woman.basis.x*s*.19+Vector3.UP*(1.38+s*.136)
		w.props.hands.touch(woman,s>0.,at,Vector3.UP,woman.basis.z,reach,.051)
	if shielding:
		standing(hero,woman.position,hero.pace_clip if guiding else "promise/Protect","resolve",dt)
		var hand=w.props.hands.slot(hero,false)
		var shoulder=w.props.hands.slot(sita,false)
		var patch:Vector3=sita.rig.to_global(sita.rig.get_bone_global_pose(shoulder.upper).origin)+Vector3(.047,.019,.046)
		# Match the live clavicle, moving on the ground only when his
		# animated stride or hers takes the shoulder beyond arm's reach.
		for j in 3:
			var slide:Vector3=hand.correction(patch,Vector3.LEFT,Vector3.UP)
			slide.y=.0
			if slide.length_squared()<.00000013:break
			slide*=motion*1.066
			sita.position+=slide
			patch+=slide
		var p:Vector3=patch+hand.correction(patch,Vector3.LEFT,Vector3.UP)
		var error:float=w.props.hands.touch(hero,false,p,Vector3.LEFT,Vector3.UP,motion,.193)
		if motion>.999:
			contact=maxf(contact,error)
			grasp=maxf(grasp,p.distance_to(patch))
		var guard:Vector3=hero.position+Vector3(.417,1.258,.061)
		w.props.hands.touch(hero,true,guard,Vector3.LEFT,Vector3.UP,motion,.126)
	var approaching:=smoothstep(.0,1.,t) if phase=="safe" else .0
	kin.position=base+Vector3(4.083,.0,1.771).lerp(Vector3(1.96,.0,-.461),approaching)
	standing(kin,woman.position,kin.pace_clip if approaching>.0 else "promise/HearCall","resolve",dt)
	for id in ["sita","kaikeyi","lakshmana"]:w.view.sync_shadow(id)
	a.focus=seek()+Vector3.UP*.064
	var center:Vector3=hero.position.lerp(woman.position,.38) if shielding else base+Vector3(1.19,.0,.811)
	center.y=1.173
	var lens:=Vector3(-.488,2.421,7.416).lerp(Vector3(-.781,.616,4.932),motion)
	w.view.frame(center+lens,center,42.,dt,instant)

func tick(a,dt:float) -> void:
	age+=dt
	t+=a.warning(dt,attack) if phase=="close" else dt
	if phase=="safe" and t>1.017:
		phase="finish"
		a.finish()
		return
	stride(a,dt)
	render(a,dt)

func overlay(g,a) -> void:
	if phase not in ["close","guide"]:return
	var at:Vector2=g.projected(a.focus)
	var ink:Color=g.MINT if opening() else g.GOLD
	var pad:=Rect2(71.,162.,g.size.x-211.,g.size.y-285.)
	var where:=at.clamp(pad.position,pad.end)
	g.diamond(where,18.,ink,opening())
	if phase=="close":
		g.draw_arc(where,29.,.0,TAU,36,g.INK,5.,true)
		g.draw_arc(where,29.,-.5*PI,-.5*PI+TAU*attack,36,Color("eb905f"),3.72,true)
	if not opening():g.arrow(input_target(),34.,Vector2(81.,187.),g.GOLD)
	if w.touch:g.piloting()
