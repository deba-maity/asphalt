extends RefCounted

# Drive hoof sounds from touchdown rather than a fixed-rate sample loop.
# Paired steps share one voice so the foreground audio mix stays bounded.
const SURFACES:=["oak","sand","road","earth"]
var w
var grain:=0
var hit:=[0,0]
var next_step:=.0
var next_axle:=.0
var next_water:=.0
var next_wood:=.0
var prev_mode:=""
var prior:=.0
var rng:=RandomNumberGenerator.new()
var call:AudioStreamPlayer2D
var queued_call:=false
var source:Node3D
var delay:=1.9
var animal_calls:=0
var level_db:=-20.
var last_call:=""

func attach(journey) -> void:
	w=journey
	rng.seed=335375
	if w.area in ["sarayu","ganga","tamasa","nandigrama","bereft","departure"]:
		call=AudioStreamPlayer2D.new()
		call.name="AnimalCalls"
		call.max_distance=1960.
		w.add_child(call)

func play(key:String,db:float) -> void:
	w.director.audio.effect("kosala-"+key,db,rng.randf_range(.907,1.087))

func hold(paused:bool) -> void:
	if not call:return
	if queued_call:
		if not paused:
			queued_call=false
			call.play()
		return
	call.stream_paused=paused
	# A positional voice queued this frame doesn't start until physics.
	# Cancel that enqueue if the map opened before it could be paused.
	if paused and call.playing and not call.stream_paused:
		queued_call=true
		call.stop()

func animal(key:String,who:Node3D,db:float) -> void:
	animal_calls+=1
	last_call=key
	source=who
	level_db=db
	call.stream=load("res://audio/kosala-"+key+".ogg")
	call.pitch_scale=rng.randf_range(.926,1.048)
	project_call()
	call.play()

func project_call() -> void:
	# The 3D stage renders to a texture. Project its sound into the
	# listener's viewport so orbiting past an animal pans it correctly.
	var camera:Camera3D=w.view.camera
	var vector:=source.global_position-camera.position
	var pan:=vector.normalized().dot(camera.basis.x)
	call.position=w.size*Vector2(.5+.306*pan,.5)
	call.volume_db=level_db-.66*maxf(.0,vector.length()-5.)-(6. if w.director.audio.speech.playing else .0)

func pasture(dt:float,mode:String) -> void:
	if call.playing:project_call()
	delay-=dt
	if delay>.0 or w.phase=="scene" or w.show_map or w.exchange.speaking:return
	delay=.32
	var stock=w.props.herd
	if w.props.village:stock=w.props.village.herd
	if stock and (w.phase=="roam" or mode=="herd"):
		var nearest:=17.
		var cow
		for member in stock.herd:
			var d:float=w.at().distance_to(member.at)
			if d<nearest:
				cow=member
				nearest=d
		if cow:
			var clip:="low" if cow.adult else "calf"
			if last_call==clip:clip="herd"
			cow.call_length=4.81 if clip=="herd" else 2.45
			cow.call_time=.0
			animal(clip,cow.head,-19.8 if clip=="low" else -17.4)
			delay=rng.randf_range(14.,22.)
			return
	if mode not in ["","rest","quiet","drive","ford","decoy","wagon"]:return
	var coach=w.props.coach
	if not coach or not coach.cart.is_visible_in_tree():return
	if mode in ["drive","decoy","wagon"] and absf(w.tasks.ride.speed)>2.1:return
	var mare=coach.horses[animal_calls%2]
	if w.hero.position.distance_to(mare.horse.global_position)>12.:return
	mare.snort=.0
	animal("breath" if last_call=="snort" else "snort",mare.neck,-13.8)
	delay=rng.randf_range(18.4,31.)

func carriage(dt:float) -> void:
	var coach=w.props.coach
	var eye:Vector3=w.view.camera.position
	var trail:=eye.distance_to(coach.cart.position)
	var level:=-13.-.667*maxf(.0,trail-8.)
	next_step-=dt
	next_axle-=dt
	for j in 2:
		var mare=coach.horses[j]
		if mare.strikes==hit[j]:continue
		hit[j]=mare.strikes
		if level< -41. or next_step>.0:continue
		var here:Vector3=mare.soles[mare.footfall].global_position
		if absf(here.z)<4.62:
			play("wade",level-.9)
			next_step=.143
		else:
			grain=(grain+rng.randi_range(1,3))%SURFACES.size()
			play("hoof-"+SURFACES[grain],level-1.247*j)
			next_step=.066
		if next_axle<=.0:
			play("axle",level-5.8)
			next_axle=rng.randf_range(.52,1.33)

func tick(dt:float) -> void:
	var mode:String=w.tasks.mode if w.phase=="activity" else ""
	if call:pasture(dt,mode)
	var work=w.tasks.work
	var elapsed:float=work.elapsed
	if prev_mode!=mode:
		prior=.0
		prev_mode=mode
	if mode in ["drive","quiet","decoy","ford","rejoin","wagon"]:carriage(dt)
	var cue:float=work.length*(.38 if mode in ["frame","roof","raft"] else .57)
	if w.tasks.preparing or mode not in w.tasks.RIDES:
		if elapsed>=cue and prior<cue:
			if mode in ["cover","fodder","fruit","rest","vine"]:play("leaves",-14.4)
			if mode in ["haul","frame","roof","posts","equip","raft"]:play("timber",-12.)
		if mode=="rejoin" and prior<1.17 and elapsed>=1.17:play("timber",-18.4)
	prior=elapsed
	next_water-=dt
	next_wood-=dt

func stroke(power:float) -> void:
	if next_water>.0 or power<.13:return
	play("eddy" if grain%2==0 else "oar",-21.9+power*6.4)
	if next_wood<.0:
		play("axle",-24.)
		next_wood=rng.randf_range(3.7,7.18)
	grain+=1
	next_water=.462
