extends "res://scripts/chapter_stage.gd"

const HALL := preload("res://sets/janaka-hall.glb")
const MATTE := preload("res://art/court-distant.webp")
const MOTION:=preload("res://scripts/ceremonial_bow.gd")
var part := 0
var clock := 0.
var held := false
var ready_for_press := true
var thunder := false

func _init() -> void:
	actor_type=preload("res://scripts/archer.gd")
	stage_id="lift"
	set_resource=HALL
	backdrop=MATTE
	is_court=true

func prepare_entry() -> void:
	hero.rotation.y=.25
	hero.pose_at("chapter/CeremonialLift",0.)
	var stands:=preload("res://scripts/bow_rest.gd").new()
	add_child(stands)
	stands.build(hero.bow,hero.rig)

func step(delta: float) -> void:
	super.step(delta)
	var target:=MOTION.LATCH if part==0 else MOTION.BREAK
	if part<2 and held:
		clock=move_toward(clock,target,delta)
		if clock>=target-.001:
			if part==0:
				part=1
				held=false
				ready_for_press=false
				director.audio.effect("stone-step",-12.,.66)
			else:
				part=2
				thunder=true
				hero.bow.broken=true
				director.audio.effect("bow-thunder",-2.)
	elif part<2 and ready_for_press:
		clock=move_toward(clock,0. if part==0 else MOTION.LATCH,delta*.61)
	elif part==2:
		clock+=delta
		if clock>=MOTION.END:
			director.stage_complete()
			return
	hero.pose_at("chapter/CeremonialLift",clock)
	hero.move_pose(0.,delta)
	figure_shadow.sample(hero.global_position)
	var rise:=smoothstep(.82,2.15,clock)
	var load:=smoothstep(2.04,3.19,clock)
	var ring:=maxf(0.,clock-MOTION.BREAK)
	var jolt:=sin(26.*ring)*exp(-7.9*ring)
	var rest:=smoothstep(3.50,4.87,clock)
	camera.fov=40.-3.*rise-1.8*load+2.7*rest
	var eye:=Vector3(-2.95,1.18,2.33).lerp(Vector3(-2.72,1.47,1.63),rise)
	eye+=Vector3(.23,.05,.05)*load+Vector3(-.28,.04,.38)*rest
	eye.y+=.038*jolt
	var focus:=Vector3(.04,.86+rise*.28-rest*.13,.15)
	camera_to(eye,focus,delta,7.4)
	if part==0: hint("Shiva’s bow","Hold to take its weight.","Lift",clock/1.92)
	elif part==1:
		hint("The court falls silent","Release, then hold again to draw." if not ready_for_press else "Hold the draw until the bow answers.","Draw",(clock-1.92)/1.30)
	else: hint("","[A crack rolls through the hall.]")

func action(pressed: bool) -> void:
	if not pressed:
		held=false
		ready_for_press=true
	elif ready_for_press and part<2:
		held=true
		if clock<.02 or (part==1 and clock<1.96): director.audio.effect("bow-creak",-14.,.78)

func clear_input() -> void:
	super.clear_input()
	held=false
	ready_for_press=true

func state_description() -> String:
	return "Mithila · "+["lift","draw","break"][part]
