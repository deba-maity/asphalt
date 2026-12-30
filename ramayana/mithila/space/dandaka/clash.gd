extends RefCounted
# Grounded counters. The opponent pursues until in reach, commits to a
# world-space impact, then exposes a side after a parry or successful roll.
# Viradha's hide repels both swords. Dushana's weight carries his bar past
# Rama, leaving a short line from the bow to the unprotected arms.
const HAND=preload("res://mithila/space/dandaka/combatant.gd")
const CLASP=preload("res://scripts/chapter_hand.gd")
const ARROW=preload("res://scripts/arrow.gd")
const GLOW=preload("res://mithila/space/dandaka/ash.gdshader")
var w
var giant:=false
var actor
var brother
var weapons:Array=[]
var phase:="closing"
var timer:=.0
var side:=-1.
var span:=.0
var attack:=.0
var hero_pos:=Vector3.ZERO
var enemy_pos:=Vector3.ZERO
var aim:=Vector3.ZERO
var touch:=Vector3.ZERO
var target:=Vector3.ZERO
var shot_start:=Vector3.ZERO
var dashing:=false
var parry:=false
var hits:=0
var reach:=2.3
var risk:=1.47
var edge:=.536
var steps:=.0
var flash:MultiMeshInstance3D
var timer_flash:=-1.
var bolt
var cue:=false
var cycle_start:=Vector3.ZERO
var follows:=false
var saved_guard:=Vector3.ZERO
var rim:MeshInstance3D
var lane:=1.
var passed:=false

func setup(a) -> void:
	w=a.w
	giant=a.mode=="steel"
	actor=a.enemy.enemy
	actor.walk_clearance=null
	w.hero.walk_clearance=null
	if giant:
		brother=w.view.actors.lakshmana
		w.acting.showing("lakshmana",true)
		w.acting.showing("sita",true)
		brother.walk_clearance=null
		for who in [w.hero,brother]:
			var hand:=HAND.new()
			hand.build(w,who,"blade",a.enemy.stage)
			weapons.append(hand)
	else:
		# The rim rolls into the lane from which the chariot was stopped.
		# Old checkpoints without this choice keep their original approach.
		if w.chosen.has("wheel_line"):
			lane=1. if w.chosen.wheel_line=="right" else -1.
			rim=w.props.part("wheel",a.enemy.stage,Vector3(1.109*lane,.759,-3.991),1.596,false)
			rim.material_override=preload("res://mithila/space/kosala/coach.gd").new().finish(w.props,2)
			rim.rotation.z=.327
		bolt=ARROW.new()
		w.district.root.add_child(bolt)
		bolt.get_child(0).material_override=w.props.shafts
		bolt.hide()
	var sprite:=ShaderMaterial.new()
	sprite.shader=GLOW
	flash=MultiMeshInstance3D.new()
	a.enemy.stage.add_child(flash)
	flash.material_override=sprite
	flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=21
	flash.multimesh=mm
	flash.hide()

func reset(a) -> void:
	steps=.0
	phase="closing"
	timer=.0
	attack=.0
	hits=0
	side=-1.
	edge=maxf(.349,.538-.044*a.attempts)
	span=1.97 if giant else 1.74
	reach=2.648 if giant else 2.036
	risk=1.52 if giant else 1.256
	timer_flash=-1.
	flash.hide()
	actor.position=a.base+Vector3(1.471*lane,.0,-7.123)
	passed=false
	actor.rotation=Vector3.ZERO
	aim=w.hero.position
	target=actor.position+Vector3.UP*1.28
	if giant:
		brother.position=a.base+Vector3(3.386,.0,-1.36)
		w.view.actors.sita.position=a.base+Vector3(-4.53,.0,-5.67)
		w.view.actors.sita.rotation.y=1.234
	else:bolt.hide()
	render(a,.0,true)

func guard() -> bool:return phase=="windup" and attack>=edge and attack<.856

func close_enough() -> bool:
	return w.hero.position.distance_to(actor.position)<(3.52 if giant else 4.78)

func opening() -> bool:return guard() or (phase=="open" and close_enough())

func prompt() -> String:
	if phase=="open":return "Strike" if giant else "Shoot"
	return "Parry" if giant else "Slip inside"

func advice(a) -> String:
	if phase=="closing":
		if rim and not passed:return "He must pass the wheel. Watch his left." if lane<.0 else "He must pass the wheel. Watch his right."
		return "Face his charge. Keep space to roll or parry." if giant else "Watch the iron bar. Get under the swing or roll away."
	if phase=="windup":
		if guard():return "Parry now or roll past his hand." if giant else "Slip inside the swing now or roll clear."
		return "Watch his right hand." if giant and side<.0 else "Watch his left hand." if giant else "Wait for the heavy swing."
	if phase=="open":
		if not close_enough():return "Move in. His guard is down."
		return "Strike together before he recovers." if giant else "Shoot at the exposed arm."
	if phase=="deflect":return "His guard is open."
	if phase=="recover":return "His next attack will come from the other side."
	if phase=="finish":return "The swords cannot pierce him." if giant else "Dushana falls."
	if a.count==0 and giant:return "The steel turned aside."
	return ""

func input_target() -> Vector2:
	var to:Vector3=actor.position-w.hero.position
	if phase=="open" and not close_enough():return Vector2(to.x,to.z).normalized()
	return Vector2.ZERO

func act(a) -> void:
	if guard():
		parry=true
		hero_pos=w.hero.position
		enemy_pos=actor.position
		phase="deflect"
		timer=.0
		a.cooldown=.287
		w.foley.play("breath",-13.)
	elif phase=="open":
		if not close_enough():
			a.note("Move closer before he recovers.",.413)
			return
		timer=.0
		phase="answer"
		hero_pos=w.hero.position
		enemy_pos=actor.position
		dashing=true
		cue=false
		a.cooldown=.631
		a.show_for=.0
		if not giant:
			shot_start=w.hero.position+Vector3.UP*1.36
			w.director.audio.effect("bow-creak",-14.,1.31)
	elif phase in ["closing","windup"]:a.note("Wait for him to commit.",.373)

func spark(at:Vector3) -> void:
	timer_flash=.0
	flash.global_position=at
	flash.show()
	w.impact("iron",-6.,.81 if giant else 1.12)

func sparks(dt:float) -> void:
	if timer_flash<.0:return
	timer_flash+=dt
	var t:=minf(1.,timer_flash/.493)
	if t>=1.:
		timer_flash=-1.
		flash.hide()
		return
	var mm:=flash.multimesh
	for j in mm.instance_count:
		var n:=Vector3(sin(j*2.434),cos(j*2.434)+.37,sin(j*5.37)*.69)
		var p:Vector3=n*t*(.389+.183*(j%5))-Vector3.UP*.59*t*t
		if j==0:p=Vector3.ZERO
		mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,p))
		mm.set_instance_custom_data(j,Color(.88 if j==0 else .127,j*2.397,(1.-t)*.976,.0))

func avoid(body:Node3D) -> void:
	if not rim:return
	var center:=rim.global_position
	center.y=body.position.y
	var d:=body.position-center
	if d.length()>=1.011:return
	if d.length()<.001:d=Vector3.RIGHT*-lane
	body.position=center+d.normalized()*1.011

func movement(a,dt:float) -> void:
	var hero=w.hero
	var free:=phase in ["closing","windup","open","recover"]
	var desired:=Vector3(a.input.x,.0,a.input.y)*4.03
	if not free or hero.rolling:desired=Vector3.ZERO
	if hero.rolling or free:hero.walk(desired,dt,w.paths.LIMITS,w.clock)
	a.keep_ground()
	avoid(hero)
	if hero.rolling:return
	# Prevent either actor's feet crossing into the other's torso.
	var gap:Vector3=hero.position-actor.position
	var size:=1.113 if giant else .798
	if gap.length()<size:
		if gap.length()<.1:gap=Vector3.BACK
		hero.position=actor.position+gap.normalized()*size
		a.keep_ground()

func advance(a,dt:float) -> void:
	timer+=a.warning(dt,attack) if phase=="windup" else dt
	var who=w.hero
	var diff:Vector3=who.position-actor.position
	if phase=="closing":
		var pace:=2.117 if giant else 2.71
		var travel:=maxf(.0,diff.length()-reach)
		var step:=diff
		if rim and not passed:
			var bend:Vector3=a.base+Vector3(-.411*lane,.0,-4.319)
			if actor.position.distance_to(bend)<.12 or actor.position.z>=bend.z or travel<=.21:
				passed=true
			else:
				step=bend-actor.position
				travel=step.length()
		actor.position+=step.normalized()*minf(travel,dt*pace)
		avoid(actor)
		if travel<.11:
			phase="windup"
			cycle_start=actor.position
			saved_guard=who.position
			attack=.0
			timer=.0
			cue=false
			follows=false
	elif phase=="windup":
		attack=minf(1.,timer/(span+.298*minf(a.attempts,3.)))
		if attack<.46:saved_guard=who.position
		aim=saved_guard
		var closing:Vector3=aim-cycle_start
		var charge:float=maxf(.0,closing.length()-reach*.584)
		actor.position=cycle_start+closing.normalized()*charge*smoothstep(.44,.821,attack)
		avoid(actor)
		if attack>.443 and not cue:
			w.impact("swing",-8.,.68 if giant else .873)
			cue=true
		if attack>=.851:
			var distance:float=who.position.distance_to(aim)
			hero_pos=who.position
			enemy_pos=actor.position
			if who.rolling or distance>risk:
				parry=false
				phase="open"
				a.show_for=.0
				hits+=1
			else:
				a.hurt()
				phase="recover"
			timer=.0
	elif phase=="deflect":
		var f:=smoothstep(.0,.349,timer)
		who.position=hero_pos.lerp(enemy_pos+(hero_pos-enemy_pos).normalized()*(1.526 if giant else 1.043),f)
		actor.position=enemy_pos+(enemy_pos-hero_pos).normalized()*.193*f
		if timer>.134 and not follows:
			follows=true
			spark(who.position.lerp(actor.position,.471)+Vector3.UP*1.313)
		if timer>=.379:
			timer=.0
			phase="open"
			a.show_for=.0
			hits+=1
	elif phase=="open":
		if timer>3.11+.37*a.attempts:
			timer=.0
			phase="recover"
	elif phase=="recover":
		attack=1.-smoothstep(.0,.674,timer)
		if timer>.661:
			timer=.0
			attack=.0
			side=-side
			phase="closing"
	elif phase=="answer":
		var strike:=smoothstep(.061,.436,timer)
		if giant:
			var gate:Vector3=enemy_pos+(hero_pos-enemy_pos).normalized()*1.269
			who.position=hero_pos.lerp(gate,strike)
		else:
			var release:=clampf((timer-.25)/.154,.0,1.)
			var delta:=target-shot_start
			if timer<.251:shot_start=w.archery.bow.to_global(w.archery.bow.nock)
			bolt.visible=release>.0 and release<1.
			if bolt.visible:bolt.align_from(shot_start.lerp(target,release)-delta.normalized()*ARROW.LENGTH,delta.normalized())
		if timer>.341 and not cue:
			cue=true
			spark(target)
			w.director.audio.effect("loose",-7.,1.31 if giant else .943)
		var shove:=smoothstep(.353,.821,timer)
		actor.position=enemy_pos+(enemy_pos-hero_pos).normalized()*.593*shove
		if timer>.897:
			a.count+=1
			a.hit_count+=1
			if a.count>=a.total():
				phase="finish"
				enemy_pos=actor.position
				w.foley.play("wade",-9.)
			else:
				actor.position+=Vector3.FORWARD*.771
				a.note("Steel cannot cut him." if giant else "One arm left. Watch the iron.",.947)
				phase="closing"
				side=-side
				attack=.0
			timer=.0
			dashing=false
	elif phase=="finish":
		if giant:
			var gap:Vector3=who.position-enemy_pos
			actor.position=enemy_pos.lerp(who.position-gap.normalized()*1.281,smoothstep(.0,.63,timer))
		else:
			actor.rotation.x=-1.43*smoothstep(.026,.884,timer)
		if timer>1.04:
			if bolt:bolt.queue_free()
			a.finish()

func turn(who,point:Vector3) -> void:
	var look:Vector3=point-who.position
	who.rotation.y=atan2(look.x,look.z)

func protect(who,dt:float,look:Vector3,step:bool) -> void:
	var clip:String=who.pace_clip if step else "promise/Protect"
	if not who.player.has_animation(clip):clip=who.rest_clip
	who.acting(clip,dt,steps*1.387 if step else steps,w.clock,{},.0,"resolve",look,true)

func sword(weapon,who,delay:float) -> void:
	var charge:=smoothstep(.096,.554,timer-delay) if phase=="answer" else .0
	var active:=sin(charge*PI)
	var high:=1.-smoothstep(.0,.43,timer) if phase=="deflect" else .0
	var axis:Vector3=who.global_basis.z.normalized()
	var across:Vector3=who.global_basis.x.normalized()
	var grip:Vector3=who.position+Vector3.UP*(1.187+.198*active+.238*high)+axis*(.296+.273*active+.213*high)-across*(.341-.448*charge)
	var dir:Vector3=(Vector3.UP*(.79-.874*charge)+axis*(.41+.63*active)+across*(-.35+.859*charge+.612*high)).normalized()
	weapon.grip(weapon.weapon,false,grip,axis,dir)

func render(a,dt:float,instant:=false) -> void:
	var hero=w.hero
	var step:=phase=="closing"
	var heavy:=.0
	if phase=="windup":heavy=attack
	elif phase in ["deflect","open","recover"]:heavy=.814
	elif phase=="answer":heavy=.439+sin(timer*3.05)*.5
	if giant:
		if phase=="deflect":
			# The player can parry early in the wind-up. Carry the raised
			# arm into the block instead of snapping to the impact pose.
			heavy=lerpf(attack,.814,smoothstep(.0,.229,timer))
		elif phase=="answer":
			heavy=lerpf(.814,heavy,smoothstep(.0,.294,timer))
		elif phase=="finish":heavy=.62*(1.-smoothstep(.0,.437,timer))
	if phase!="finish":
		var look:Vector3=aim if phase=="windup" and attack>.46 else hero.position
		turn(actor,look)
		protect(actor,dt,hero.eye_position(),step)
		actor.rotation.x=.057*heavy+(.116 if phase=="open" else .0)-(.169*sin(timer*PI) if phase=="answer" else .0)
	if giant:
		var along:Vector3=actor.global_basis.z.normalized()
		var right:Vector3=actor.global_basis.x.normalized()*side
		var lift:=smoothstep(.0,.34,heavy)
		var strike:=smoothstep(.49,.82,heavy)
		var fist:Vector3=actor.position+Vector3.UP*(1.93+1.31*lift-1.714*strike)+along*(.524+.603*strike)+right*(.87-.805*strike)
		var arm=w.props.hands.slot(actor,side>.0)
		fist+=arm.correction(fist,-right,along)
		var force:=1.
		if phase=="closing":force=smoothstep(.0,.393,timer)
		if phase=="answer" and a.count+1<a.total():force=1.-smoothstep(.558,.897,timer)
		if phase=="recover":force=1.-smoothstep(.182,.65,timer)
		w.props.hands.touch(actor,side>.0,fist,-right,along,force,.86)
		touch=fist
		target=actor.position+Vector3.UP*1.37+along*.396+right*.317
		var place:Vector3=actor.position-right*1.619+along*.873
		var wander:Vector3=(place-brother.position)
		if instant:brother.position=place
		else:brother.position+=wander.limit_length(dt*3.672)
		turn(brother,actor.position)
		protect(brother,dt,actor.eye_position(),wander.length()>.321)
		sword(weapons[1],brother,.083)
		var sita=w.view.actors.sita
		sita.acting("promise/HearCall",dt,steps,w.clock,{},.0,"alarm",hero.eye_position(),true)
		w.view.sync_shadow("sita")
		w.view.sync_shadow("lakshmana")
	else:
		var shield=a.enemy.fighters[0]
		shield.arm(dt,steps,heavy,true)
		touch=shield.weapon_tip
		target=actor.palm(side>.0)
		if phase=="finish":shield.weapon.hide()
	w.view.sync_shadow("guha")
	var over:=phase in ["open","answer","finish"]
	if not hero.rolling:
		turn(hero,actor.position)
		if giant:
			if a.input.length()<.13 or phase in ["deflect","answer"]:protect(hero,dt,actor.eye_position(),false)
			sword(weapons[0],hero,.0)
		elif over:
			w.archery.bow.show()
			w.props.armoury.carried[0].hide()
			var time:=1.708
			if phase=="answer":time=minf(2.5,1.51+timer)
			hero.acting("range/Shoot",dt,time,w.clock,{},.0,"resolve",target,true)
			var bow=w.archery.bow
			var wrist:Transform3D=hero.rig.get_bone_global_pose(hero.wrist_l)
			var left:=wrist*CLASP.marker(CLASP.FIELD_RADIUS)
			var hand:Vector3=hero.rig.get_bone_global_pose(hero.wrist_r)*Vector3(.0,.084,.018)
			var cant:=wrist.basis.orthonormalized()*CLASP.on_handle(Basis.IDENTITY).transposed()
			bow.pose(left,hand,cant,1.,smoothstep(1.74,1.79,time),hand,time,Vector3.BACK)
		else:
			w.archery.bow.hide()
			w.props.armoury.carried[0].show()
			if a.input.length()<.13:protect(hero,dt,actor.eye_position(),false)
	if giant:
		weapons[0].weapon.visible=not hero.rolling
	elif hero.rolling:w.archery.bow.hide()
	w.view.sync_shadow("rama")
	var center:Vector3=hero.position.lerp(actor.position,.44)+Vector3.UP*(1.592 if giant else 1.091)
	var offset:=Vector3(.471,1.086,5.842) if giant else Vector3(.364,1.37,4.93)
	if phase in ["deflect","answer"]:offset+=Vector3(-1.436*side,-.643,-1.201)
	if phase=="closing":offset.z+=clampf(hero.position.distance_to(actor.position)-4.,.0,2.6)
	w.view.frame(center+offset,center,49.,dt,instant)
	a.focus=target if over else touch
	a.cycle=attack

func tick(a,dt:float) -> void:
	steps+=dt
	movement(a,dt)
	advance(a,dt)
	if phase=="finish" and timer>1.04:return
	render(a,dt)
	sparks(dt)

func overlay(g,a) -> void:
	if phase not in ["windup","open","closing"]:return
	if phase=="windup":
		var line:=PackedVector2Array()
		var alert:=Color("ef9067")
		for i in 49:
			var angle:=TAU*i/48.
			var p:=aim+Vector3(cos(angle),.14,sin(angle))*risk
			line.append(g.projected(p))
		g.draw_polyline(line,Color(.137,.047,.033,.83),7.,true)
		g.draw_polyline(line,alert,3.,true)
		var center:Vector2=g.projected(touch)
		var tint:Color=g.MINT if guard() else g.GOLD
		var arc:=29.+maxf(.0,edge-attack)*87.
		g.draw_arc(center,30.,.0,TAU,36,g.INK,5.,true)
		g.draw_arc(center,arc,.0,TAU,44,tint,3.,true)
		g.diamond(center,8.,tint,guard())
	elif phase=="open":
		var point:Vector2=g.projected(target)
		g.draw_arc(point,31.,.0,TAU,36,g.INK,6.,true)
		g.draw_arc(point,31.,.0,TAU,36,g.MINT if close_enough() else g.GOLD,2.7,true)
		g.diamond(point,8.,g.MINT,close_enough())
		if not close_enough():g.arrow(input_target(),34.,Vector2(86.,207.),g.GOLD)
	if w.touch:g.piloting()
