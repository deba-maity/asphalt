extends "res://scripts/stage.gd"

const HALL := preload("res://sets/janaka-hall.glb")
const MATTE := preload("res://art/court-distant.webp")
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
	hero.pose_at("ShivaLift",0.)

func step(delta: float) -> void:
	super.step(delta)
	var target:=1.92 if part==0 else 3.22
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
	elif part==2:
		clock+=delta
		if clock>=3.51:
			director.stage_complete()
			return
	hero.pose_at("ShivaLift",clock)
	hero.move_pose(0.,delta)
	var mix_t:=smoothstep(0.,2.9,clock)
	camera.fov=lerpf(35.,32.,mix_t)
	var eye:=Vector3(-3.61,1.26,1.32).lerp(Vector3(-2.70,1.49,1.31),mix_t)
	camera_to(eye,Vector3(.04,lerpf(.91,1.18,mix_t),.18),delta,4.8)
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
