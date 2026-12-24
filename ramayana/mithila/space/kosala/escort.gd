extends RefCounted
# Lead the water bearers and slip quietly past the camp on the Tamasa.
var w
var mode:=""
var path:=PackedVector2Array()
var index:=1
var route:=PackedVector2Array()
var original_distance:=3.16
var original_pitch:=.2
var cooldown:=.0
var distance:=.0
var exposed:=.0
var hurried:=false
var behind:=.0
var wait_for_others:=false
var toll:=.0
var elapsed:=.0
var vessels:Dictionary={}
var arriving:=false

func setup(journey) -> void:
	w=journey
	if w.area=="ayodhya":
		for id in ["dipika","warden"]:
			var urn:MeshInstance3D=w.props.part("kalasha",w.props.root)
			urn.hide()
			vessels[id]=urn

func start(which:String) -> void:
	mode=which
	index=1
	path.clear()
	arriving=false
	elapsed=.0
	exposed=.0
	cooldown=.0
	toll=.0
	hurried=false
	wait_for_others=false
	behind=.0
	original_distance=w.view.distance
	original_pitch=w.view.pitch
	var marks:Array
	match mode:
		"guide":
			w.view.distance=4.791
			w.view.pitch=.321
			marks=w.tracks.guide
			w.props.memory.join()
		"procession":
			w.view.distance=5.62
			w.view.pitch=.367
			marks=w.tracks[w.chosen.get("road","quay")]
			for id:String in vessels:
				var who=w.view.actors[id]
				w.acting.companions.append(id)
				w.acting.showing(id,true)
				who.position=w.place(w.at()+Vector2(1.22 if id=="dipika" else -1.22,1.67))
				who.rotation.y=PI
				who.stop()
				who.walk_clearance=w.paths
				vessels[id].show()
		"quiet":
			marks=[[-23,14],[-13,9],[11,16],[24,11]]
			w.props.camp.leave_camp()
	for mark in marks:
		var p:=Vector2(mark[0],mark[1])
		path.append(p)
	update_mark()

func update_mark() -> void:
	if mode=="quiet":route=w.paths.route(w.at(),path[-1])
	else:route=w.paths.route(w.at(),path[index])
	distance=w.at().distance_to(path[index])
	cooldown=.32

func procession(dt:float) -> void:
	w.acting.update(dt)
	w.props.street.procession()
	behind=.0
	for id in vessels:
		var who=w.view.actors[id]
		var jar:MeshInstance3D=vessels[id]
		w.props.street.carry_jar(who,jar)
		behind=maxf(behind,w.hero.position.distance_to(who.position))
	# Give stragglers time to close up once. A single late carrier must
	# never restart the wait every time the grace period expires.
	if behind>7.7:toll+=dt
	elif behind<6.:toll=.0
	wait_for_others=behind>7.7 and toll<4.

func on_foot(dt:float,hero,velocity:Vector3) -> bool:
	if w.footpath.is_empty() or hero.position.distance_squared_to(w.footpath[-1])>.095:
		w.footpath.append(hero.position)
		if w.footpath.size()>52:w.footpath.remove_at(0)
	if mode=="guide":
		w.props.memory.bring(dt)
		return false
	if mode=="procession":
		procession(dt)
		return false
	# Sumantra has an independent journey around the campers and stays
	# visible in the moving chariot even when Rama is walking on foot.
	w.view.actors.sumantra.hide()
	w.acting.update(dt)
	var camp=w.props.camp
	camp.outer_road(dt)
	var nearest:float=camp.nearest()
	var fast:=nearest<3.43 and velocity.length()>3.6
	var moving_close:bool=nearest<2.04 and velocity.length()>1.34 and hero.mobility.low<.416
	exposed=clampf(exposed+dt*(1.12 if fast else .681 if moving_close else -.416),.0,1.)
	if exposed>=.858 and not hurried:
		hurried=true
		w.message_for("The sleepers are stirring. Give them room.",2.4)
	arriving=w.at().distance_to(path[-1])<2.53
	if arriving and camp.ready:
		w.chosen.quiet=not hurried
		return true
	return false

func tick(dt:float,raw:Vector2) -> bool:
	elapsed+=dt
	cooldown-=dt
	var moving:bool=raw.length()>.065
	var run:bool=w.view.sprinting(raw)
	var velocity:Vector3=w.view.axes(raw)*(w.hero.SPRINT if run else 1.62)
	if moving:w.steer_to.clear()
	elif not w.steer_to.is_empty():velocity=w.destination_velocity(dt)
	if mode=="guide":velocity=velocity.limit_length(2.36 if run else 1.386)
	if mode=="quiet" and w.hero.mobility.crouched:
		velocity=velocity.limit_length(1.142)
		run=false
	var who=w.hero
	who.step_side=""
	who.walk(velocity,dt,w.PATHS.LIMITS,w.clock)
	if moving or who.travelling:w.director.played_seconds+=dt
	if who.step_side!="":
		w.director.audio.effect("stone-step" if mode=="procession" else "leaf-step",-31. if who.mobility.crouched else -21. if run else -24.,.98)
	if on_foot(dt,who,velocity):return true
	if cooldown<=.0:update_mark()
	distance=w.at().distance_to(path[index])
	if not wait_for_others and distance<3.4:
		if index<path.size()-1:
			index+=1
			update_mark()
		elif mode in ["procession","guide"]:return true
	w.view.frame_orbit(w.hero.position,dt)
	return false

func end() -> void:
	if mode=="guide":w.props.memory.arrive()
	if mode=="quiet":
		w.hero.mobility.reset()
		w.hero.mobility.lower(w.hero,.0)
	w.view.distance=original_distance
	w.view.pitch=original_pitch
	w.hero.walk_clearance=w.paths
	w.hero.stop()
	w.footpath.clear()
	for id in vessels:vessels[id].hide()
	for id in w.acting.companions:w.view.actors[id].walk_clearance=w.paths
