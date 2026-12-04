extends Node

const ART:=preload("res://mithila/catalog.gd")
const VIEW:=preload("res://mithila/view.gd")
const BOW:=preload("res://mithila/bow.gd")
const PERFORMANCE:=preload("res://mithila/painted_performance.gd")
const DRAWINGS:=preload("res://mithila/oath_data.gd").TRACK
const REST_GRIP:=Vector2(127.2,-55.5)
const STANCE:=Vector2(674.,611.)
var director
var stage_id:="lift"
var entry_mark:=0
var prepared:=false
var build_phase:=0
var use_qa_move:=false
var qa_move:=Vector2.ZERO
var touch_move:=Vector2.ZERO
var view
var hero
var bow
var performance
var quiver: Sprite2D
var part:=0
var clock:=0.
var held:=false
var ready_for_press:=true
var thunder:=false
var braced:=false
var velocity:=0.
var elapsed:=0.
var suspended:=false

func prepare_next() -> void:
	match build_phase:
		0:
			view=VIEW.new()
			add_child(view)
			view.make(director,"lift",load(ART.plate("lift",director.profile.quality)))
		1:
			hero=view.performer("rama",Vector2(469.,STANCE.y),1.,17)
		2: view.performer("janaka",Vector2(933.,552.),.79,1)
		3: view.performer("sita",Vector2(1055.,548.),.74,0)
		4:
			var rest: Sprite2D=view.prop("bow-rest",Vector2(STANCE.x+REST_GRIP.x,STANCE.y),360.,Vector2(.5,1.),10)
			rest.scale.y*=.53
			bow=BOW.new()
			bow.resting_on_side=true
			view.world.add_child(bow)
			bow.z_index=16
			bow.make()
			bow.pose(0.,STANCE)
			bow.position=STANCE+REST_GRIP
		5:
			quiver=Sprite2D.new()
			quiver.texture=ART.texture("quiver")
			quiver.centered=false
			quiver.offset=-quiver.texture.get_size()*Vector2(.46,.89)
			quiver.scale=Vector2.ONE*(152./quiver.texture.get_height())
			hero.add_child(quiver)
			quiver.hide()
			performance=PERFORMANCE.new()
			hero.add_child(performance)
			performance.make("oath",DRAWINGS)
			performance.hide()
		_:
			prepared=true
			return
	build_phase+=1

func preparation_progress() -> float:
	return minf(1.,float(build_phase)/6.)

func begin_play() -> void:
	suspended=false
	stage_pose(0.,true)
	show_hint()

func apply_quality(tier: int) -> void:
	if is_instance_valid(view): view.apply_quality(tier)

func step(delta: float) -> void:
	if suspended: return
	elapsed+=delta
	if part<2 and not braced: approach(delta)
	if braced:
		var target:=BOW.LATCH if part==0 else BOW.BREAK
		if part<2 and held:
			clock=move_toward(clock,target,delta)
			if clock>=target-.00001:
				if part==0:
					part=1
					held=false
					ready_for_press=false
					director.audio.effect("stone-step",-14.,.68)
				else:
					part=2
					thunder=true
					director.audio.effect("bow-thunder",-2.)
		elif part<2 and ready_for_press:
			clock=move_toward(clock,0. if part==0 else BOW.LATCH,delta*.72)
		elif part==2:
			clock+=delta
			if clock>=BOW.END:
				director.stage_complete()
				return
		if part==0 and clock<=.00001 and not held and absf(axis())>.15:
			braced=false
	stage_pose(delta)
	show_hint()

func axis() -> float:
	if use_qa_move: return qa_move.x
	var left:=Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right:=Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var pad:=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
	return clampf(float(right)-float(left)+touch_move.x+(pad if absf(pad)>.18 else 0.),-1.,1.)

func approach(delta: float) -> void:
	var old: float=hero.position.x
	var requested:=axis()*141.
	if held:
		var distance:=STANCE.x-old
		requested=signf(distance)*minf(154.,sqrt(2.*460.*absf(distance)))
	velocity=move_toward(velocity,requested,delta*(505. if absf(requested)>1. else 680.))
	var next:=clampf(old+velocity*delta,292.,895.)
	if held and ((old-STANCE.x)*(next-STANCE.x)<=0. or absf(next-STANCE.x)<1.2):
		next=STANCE.x
		velocity=0.
	hero.position.x=next
	hero.walk(delta,next-old,velocity,.075,0.)
	if held and next==STANCE.x:
		hero.brace()
		braced=true

func stage_pose(delta: float, immediate:=false) -> void:
	view.size=director.hud.root.size
	bow.pose(clock,STANCE)
	var breathing:=sin(elapsed*2.11)*.67
	if braced:
		var blend:=smoothstep(0.,.19,clock)
		performance.visible=blend>.002
		hero.rig.visible=blend<.998
		hero.rig.modulate.a=1.-blend
		if blend<1.: hero.walk(delta,0.,0.,.075,0.)
		performance.pose(clock,breathing,blend)
		var spine: Vector2=performance.sockets[PERFORMANCE.NECK]-performance.sockets[PERFORMANCE.WAIST]
		quiver.visible=blend>.002
		quiver.modulate.a=blend
		quiver.position=performance.sockets[PERFORMANCE.WAIST]+Vector2(4.,4.)
		quiver.rotation=spine.angle()+PI*.5-.35
		hero.rig.modulate.a=1.-blend
		hero.hand_near=performance.sockets[PERFORMANCE.NEAR_HAND]
		hero.hand_far=performance.sockets[PERFORMANCE.FAR_HAND]
		hero.elbow_near=performance.sockets[PERFORMANCE.NEAR_ELBOW]
		hero.elbow_far=performance.sockets[PERFORMANCE.FAR_ELBOW]
		hero.ankle_near=performance.sockets[PERFORMANCE.NEAR_ANKLE]
		hero.ankle_far=performance.sockets[PERFORMANCE.FAR_ANKLE]
		hero.near_sole=performance.sockets[PERFORMANCE.NEAR_TOE]
		hero.far_sole=performance.sockets[PERFORMANCE.FAR_TOE]
		bow.position=STANCE+REST_GRIP.lerp(hero.hand_far,smoothstep(.78,.84,clock))
		if clock>1.30 and clock<BOW.BREAK:
			var near_hand: Vector2=bow.transform.affine_inverse()*(STANCE+hero.hand_near)
			bow.taut_center=bow.taut_center.lerp(near_hand,smoothstep(1.30,1.77,clock))
			bow.queue_redraw()
	else:
		quiver.hide()
		performance.hide()
		hero.rig.show()
		bow.position=STANCE+REST_GRIP
	view.sync_feet("rama")
	var shock:=smoothstep(BOW.BREAK,BOW.BREAK+.09,clock)*(1.-smoothstep(BOW.BREAK+.15,BOW.BREAK+.72,clock))
	var attention:=smoothstep(.49,1.48,clock)
	view.actors.janaka.act(delta,-.06+.14*shock,.12+.27*attention-.45*shock,0.)
	view.actors.sita.act(delta,-.04+.10*shock,.05+.14*attention,0.)
	var push:=smoothstep(.12,2.35,clock)
	var recover:=smoothstep(3.45,BOW.END,clock)
	var target:=Vector2(lerpf(hero.position.x+136.,STANCE.x+65.,push),401.-push*35.+recover*8.)
	var t:=maxf(0.,clock-BOW.BREAK)
	var tremor:=Vector2(sin(t*43.),sin(t*32.))*(4.1*exp(-9.*t) if t>0. else 0.)
	view.present(delta,target,1.11+.19*push-.065*recover,immediate,tremor)

func show_hint() -> void:
	if part==0:
		var note:="Hold to take the bow’s weight." if braced or absf(hero.position.x-STANCE.x)<30. else "Walk to the bow, or hold Lift to approach."
		director.hud.game_hint("Shiva’s bow",note,"Lift",clock/BOW.LATCH if braced else -1.,false)
	elif part==1:
		director.hud.game_hint("The court falls silent","Release, then hold again." if not ready_for_press else "Hold the draw until the bow answers.","Draw",(clock-BOW.LATCH)/(BOW.BREAK-BOW.LATCH),false)
	else: director.hud.game_hint("","[A crack rolls through the hall.]","",-1.,false)

func action(pressed: bool) -> void:
	if not pressed:
		held=false
		ready_for_press=true
	elif ready_for_press and part<2:
		held=true
		if braced: director.audio.effect("bow-creak",-16.,.76)

func clear_input() -> void:
	held=false
	ready_for_press=true
	touch_move=Vector2.ZERO
	velocity=0.

func suspend_stage(flag: bool) -> void:
	suspended=flag
	if flag: view.hold()
	else: stage_pose(0.,true)

func stop_audio() -> void:
	suspended=true

func takes_pointer_aim() -> bool:
	return false

func look(_delta: Vector2) -> void:
	pass

func listen() -> void:
	pass

func state_description() -> String:
	return "Mithila · "+(["lift","draw","break"][part] if braced else "approach")
