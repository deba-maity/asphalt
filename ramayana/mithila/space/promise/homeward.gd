extends "res://mithila/space/promise/woodland_scene.gd"

# Bala 75–76. There is no opponent to hit. The first hold strings the bow,
# the two voices decide what the arrow may take, then the player turns away.
const BOW_OF_VISHNU=preload("res://mithila/space/promise/challenge_bow.gd")
const WIND=preload("res://mithila/space/promise/coda_wind.gd")
const HAND=preload("res://scripts/chapter_hand.gd")
const CROSSING:=Vector3(.0,.0,63.10)
const GUEST:=CROSSING+Vector3(-.449,.0,-1.012)
const OUTSIDE:=CROSSING+Vector3(2.617,.0,-3.42)
const OFFER:=CROSSING+Vector3(-.218,1.138,-.492)
const HOME:=CROSSING+Vector3(-2.87,.0,1.46)
const STAND:=CROSSING+Vector3(2.92,.0,2.317)
const TEACHER:=CROSSING+Vector3(2.11,.0,1.68)
const BRIDE:=CROSSING+Vector3(-1.445,.0,2.04)
const READY_MARK:=.97
const MIN_DRAW:=.414
var cover:=preload("res://mithila/space/promise/storm_cover.gd").new()
var wind:=WIND.new()
var challenger
var father
var sita
var start:=Vector3.ZERO
var give_gap:=.0
var firm:=.0
var pull:=.0
var selected:=0
var gust_clock:=.0
var heard:=false
var released:=false
var laid_down:=false
var shot_safe:=.0
var path_end:=Vector3.ZERO

func cast_list() -> Dictionary:
	end_leg=4
	return {"rama":"rama","lakshmana":"lakshmana","sita":"sita","dasharatha":"dasharatha","vasishtha":"vishvamitra","parashurama":"vishvamitra"}

func page_name() -> String:return "The road home"
func focus_at() -> Vector3:return GUEST+Vector3.UP*1.51
func can_draw() -> bool:return phase in ["brace","aim_away"]
func press_anywhere() -> bool:return false
func can_point_walk() -> bool:return is_walking()
func visible_threat() -> bool:return false

func checkpoint() -> void:
	# The ford choices and saved times on the chapter card are still valid.
	current_checkpoint={"area":area,"leg":leg}
	director.route_data.area=area
	director.route_data.leg=leg
	director.save_checkpoint()

func dress() -> void:
	challenger=view.actors.parashurama
	sage=view.actors.vasishtha
	father=view.actors.dasharatha
	sita=view.actors.sita
	if not hero.player.has_animation_library("range"):
		hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
	challenger.scale*=1.047
	for mat in [challenger.portrait.material_override,challenger.facial_hair.fibre]:
		mat.set_shader_parameter("face_shape",Vector4(.098,-.06,.009,-.012))
		mat.set_shader_parameter("expression_lines",Vector4(.282,.019,-.005,2))
	challenger.portrait.material_override.set_shader_parameter("maturity",.284)
	challenger.facial_hair.fibre.set_shader_parameter("beard_cut",Vector3(-.071,-.316,.05))
	challenger.facial_hair.fibre.set_shader_parameter("grey",.121)
	for fabric:ShaderMaterial in challenger.shadows.fabrics:
		if fabric.shader.resource_path.ends_with("brocade.gdshader"):
			fabric.set_shader_parameter("hermit_dye",Vector3(.741,.368,.484))
	wind.build(stage,CROSSING)
	archery.bow=BOW_OF_VISHNU.new()
	hero.rig.add_child(archery.bow)
	archery.bow.arrow.get_child(0).material_override=archery.shaft_ink
	flight.build(self)

func restart_phase() -> void:
	reset_scene()
	flight.clear()
	heard=leg>=3
	released=leg==4
	laid_down=false
	selected=0
	give_gap=.0
	shot_safe=.0
	firm=.0
	pull=.0
	gust_clock=.0
	wind.settle=2.2 if leg==4 else .0
	wind.strength=.0 if leg==4 else .32 if leg==0 else 1.
	destination=Vector2(CROSSING.x,CROSSING.z)
	place_at(hero,Vector3(.0,.0,72.8) if leg==0 else CROSSING,PI)
	place_at(challenger,GUEST if leg==0 else OUTSIDE,.14 if leg==0 else -.65)
	place_at(brother,HOME,2.44)
	place_at(father,STAND,-2.42)
	place_at(sage,TEACHER,-2.99)
	place_at(sita,BRIDE,2.96)
	paths.bodies=PackedVector2Array()
	for p:Vector3 in [HOME,STAND,TEACHER,BRIDE,GUEST]:paths.bodies.append(Vector2(p.x,p.z))
	archery.bow.show()
	view.pitch=.138
	view.recenter()
	match leg:
		0:
			if cover.begin(self):return
			set_part("approach")
			say("Dasharatha","Why have the birds gone quiet?",3.47)
		1:brace()
		2:question()
		3:turn_away()
		4:peace()

func verb() -> String:
	if phase=="shelter":return cover.prompt()
	if interact_lock>.0 and phase not in ["approach","welcome"]:return ""
	if director.profile.tap_draw:
		if phase=="brace" and not drawing:return "String bow"
		if phase=="aim_away" and selected!=0:return "Loose" if drawing else "Draw"
	match phase:
		"approach":return "Meet him" if distance<1.41 else "Approach"
		"challenge":return "Accept"
		"question":return "Listen"
		"answer":return "" if age<1.32 else "Turn away"
		"peace":return "Yield bow"
		"farewell":return "Go home"
	return ""

func note() -> String:
	if phase=="shelter":return cover.instruction()
	var pad:bool=guide.pad_hints
	match phase:
		"approach":return "Step out in front of the wedding party."
		"brace":
			if director.profile.tap_draw:return "Keep the bow steady through the gust." if drawing else "Tap once to string the bow."
			if not drawing:return "Touch and hold to string the bow." if touch else "Hold RT to string the bow." if pad else "Hold %s or the left mouse button to string the bow."%guide.keyboard(KEY_SPACE)
			return "Hold steady through the gust."
		"aim_away":
			if selected==0:return "Choose open sky to the left or right, clear of Parashurama."
			if director.profile.tap_draw:
				if not drawing:return "Tap to draw towards the open sky."
				return "Tap again to release." if clock-draw_start>=MIN_DRAW else "Wait for the ring to close."
			if drawing:return "Release into the clear sky." if clock-draw_start>=MIN_DRAW else "Draw until the ring closes."
			return "Hold on the light, then release." if touch else "Hold RT and release." if pad else "Hold %s or the left mouse button, then release."%guide.keyboard(KEY_SPACE)
	return ""

func action() -> void:
	if not ready_to_play or director.mode!="travel" or interact_lock>.0 or hero.rolling:return
	if phase=="shelter":
		cover.act(self)
		return
	if director.profile.tap_draw and can_draw():
		if phase=="aim_away" and selected==0:return
		press_draw()
		return
	match phase:
		"approach":
			if distance>=1.41:
				walk_to_mark()
				return
			hero.stop()
			start=hero.position
			set_part("advance")
		"challenge":
			set_part("receive")
			say("Rama","Let me take it.",2.34)
		"question":
			set_part("answer")
			say("Parashurama","Let my feet go free. Take the worlds I earned through penance.",6.19)
		"answer":
			if age<1.32:return
			heard=true
			turn_away()
		"peace":
			set_part("relinquish")
			say("Rama","I have no more need of this bow.",3.46)
		"farewell":finish()

func brace() -> void:
	change("brace",1)
	say("Parashurama","String it, if you can.",2.8)

func question() -> void:
	change("question",2)
	say("Rama","What shall the arrow take? Your power to travel, or the worlds you won?",7.46)

func turn_away() -> void:
	change("aim_away",3)
	heard=true
	selected=0
	pull=.0
	cancel_draw()
	say("Rama","Go where you will.",2.81)

func peace() -> void:
	change("peace",4)
	say("Parashurama","The road is yours. I shall return to Mahendra.",5.07)

func finish() -> void:
	if skipped or director.mode!="travel":return
	skipped=true
	var game=director
	game.close_walk()
	game.finish_mithila()

func choose_lane(which:int) -> void:
	if phase=="shelter":
		cover.choose(self,which)
		return
	if phase!="aim_away" or not heard:return
	selected=signi(which)
	toast_clock=.0
	if selected!=0:fx("promise-peg",-22.,1.09)

func cancel_draw() -> void:
	super.cancel_draw()
	firm=.0

func start_draw(point:=Vector2.INF) -> void:
	if phase=="aim_away" and point.is_finite():
		if not heard:return
		if point.distance_to(project(open_sky(-1)))<size.y*.123:choose_lane(-1)
		elif point.distance_to(project(open_sky(1)))<size.y*.123:choose_lane(1)
		elif point.x<size.x*.39:choose_lane(-1)
		elif point.x>size.x*.61:choose_lane(1)
		elif selected==0:
			toast("Guide the arrow away from him.",1.39)
			return
	super.start_draw(point)

func open_sky(side:int) -> Vector3:
	return CROSSING+Vector3(10.26*side,18.64,-32.41)

func shoot(point:Vector2) -> void:
	var full:=drawing and clock-draw_start>=MIN_DRAW
	cancel_draw()
	if phase=="brace":
		toast("Hold until the string catches.",1.31)
		return
	if phase!="aim_away" or not heard:return
	if selected==0:
		toast("Choose the left or right opening.",1.36)
		return
	if not full:
		toast("Draw the string a little further.",1.26)
		return
	if point.is_finite() and point.distance_to(project(challenger.eye_position()))<size.y*.151:
		toast("Leave him his freedom. Aim high.",1.44)
		return
	path_end=open_sky(selected)
	set_part("release")
	released=true
	firing(.0,path_end,.0)
	flight.from=archery.bow.to_global(archery.bow.nock)
	flight.to=path_end
	flight.age=.0
	flight.lifetime=flight.from.distance_to(path_end)/flight.SPEED
	flight.arrow.show()
	flight.set_arrow(.0)
	flight.nocked_at=clock
	shot_safe=Geometry3D.get_closest_point_to_segment(challenger.eye_position(),flight.from,flight.to).distance_to(challenger.eye_position())
	fx("promise-flight",-6.3,.711)

func perform(dt:float) -> void:
	if phase=="shelter":
		cover.step(self,dt)
		return
	if phase in ["advance","receive","release","relinquish"]:director.directed_seconds+=dt
	elif phase in ["brace","aim_away"] and drawing:director.played_seconds+=dt
	gust_clock+=dt
	var gust:=sin(gust_clock*3.72)+.51*sin(gust_clock*7.18)
	var force:=.324 if phase=="approach" else 1.04+.164*gust
	if released:force=.0
	wind.weather(dt,force,released)
	match phase:
		"advance":
			if age>=1.23:
				set_part("challenge")
				say("Parashurama","I heard Shiva’s bow break. Will you try the bow of Vishnu?",6.09)
		"receive":
			if age>=3.54:brace()
		"brace":
			pull=smoothstep(.0,1.12,clock-draw_start) if drawing else .0
			if drawing:
				firm+=dt*(.83-.19*gust)
				if firm>=READY_MARK:
					cancel_draw()
					fx("promise-timbers",-9.,.62)
					question()
		"aim_away":
			pull=smoothstep(.0,MIN_DRAW,clock-draw_start) if drawing else .0
			if drawing and aim.is_finite():
				if aim.x<size.x*.337:selected=-1
				elif aim.x>size.x*.663:selected=1
		"release":
			flight.age+=dt
			flight.set_arrow(minf(1.,flight.age/flight.lifetime))
			if flight.age>=flight.lifetime:flight.arrow.hide()
			if age>=2.91:peace()
		"relinquish":
			if age>=3.19:
				laid_down=true
				set_part("farewell")
				say("Sita","Come. The way is clear.",3.37)

func cues(canvas) -> void:
	if phase=="shelter":cover.hud(self,canvas)
	if phase=="brace":
		var p:=Vector2(size.x*.5,size.y*.57)
		canvas.draw_arc(p,35.,.0,TAU,50,Color("162220bb"),8.,true)
		var u:=clampf(firm/READY_MARK,.0,1.)
		if u>.0:canvas.draw_arc(p,35.,-PI*.5,TAU*u-PI*.5,60,canvas.GOLD,4.,true)
		canvas.diamond(p,7.,canvas.CREAM)
	elif phase=="aim_away":
		for i:int in [-1,1]:
			var p:=project(open_sky(i))
			var lit:=selected==i
			if not lit and selected!=0:continue
			var r:=29. if lit else 19.
			canvas.draw_circle(p,r+6.,Color("0a181d77"))
			canvas.draw_arc(p,r,.0,TAU,42,Color(canvas.CREAM,.65),2.,true)
			canvas.diamond(p,7.,canvas.GOLD if lit else canvas.CREAM)
			if lit and drawing and pull>.0:canvas.draw_arc(p,r,-PI*.5,pull*TAU-PI*.5,55,canvas.GOLD,5.,true)

func walk_mark(body,from:Vector3,to:Vector3,face:Vector3,amount:float,dt:float) -> void:
	var at_mark:=from.lerp(to,amount)
	var step:Vector3=at_mark-body.position
	body.walk(step.normalized()*minf(2.08,step.length()/maxf(dt,.00001)),dt,FIELD.EDGE,clock,{},.0,face)
	body.position=at_mark

func bow_at(centre:Vector3,cant:Basis,slack:float) -> void:
	var palm:Vector3=hero.rig.to_local(centre)
	var turn:Basis=hero.rig.global_basis.orthonormalized().transposed()*cant
	archery.bow.pose(palm,palm,turn,.0,.0,palm,-1.,Vector3.BACK)
	if slack>.0:archery.bow.slack(slack)

func exchange(dt:float) -> void:
	var u:=smoothstep(.0,1.144,age) if phase=="advance" else 1.
	if phase=="advance":
		walk_mark(hero,start,CROSSING,focus_at(),u,dt)
		hero.rotation.y=lerp_angle(hero.rotation.y,PI,1.-exp(-dt*7.))
	elif not is_walking():
		hero.rotation.y=PI
		gaze(hero,focus_at(),dt)
	var receiving:=phase=="receive"
	var take:=smoothstep(.04,1.136,age) if receiving else .0
	archery.bow.hand_weight=take
	archery.bow.hand_turn=.0
	var yield_at:=smoothstep(1.314,1.88,age) if receiving else .0
	var away:=smoothstep(1.687,3.54,age) if receiving else .0
	var lower:=smoothstep(1.77,2.66,age) if receiving else .0
	var stay:=1.-yield_at
	if receiving and away>.0:
		walk_mark(challenger,GUEST,OUTSIDE,hero.eye_position(),away,dt)
		challenger.rotation.y=lerp_angle(.14,-.65,away)
	else:
		place_at(challenger,GUEST,.14)
		gaze(challenger,hero.eye_position(),dt)
	var here:=OFFER.lerp(CROSSING+Vector3(-.307,1.102,-.355),lower)
	var socket:Vector3=Basis(Vector3.UP,PI)*archery.bow.curve(.187/.917,1.,.0)
	var point:=here+socket
	var offered:Vector3=hands.handle(challenger,true,point,Basis(Vector3.UP,.14),stay)
	var give:float=offered.distance_to(point)
	if take>.0:
		var grip:float=hands.touch(hero,true,here,Vector3.UP,Vector3.FORWARD,take,.921)
		if take>.999 and stay>.999:give_gap=maxf(give_gap,maxf(give,grip))
	var grip_point:Vector3=offered-socket
	if take>=.99:grip_point=grip_point.lerp(hero.palm(true),yield_at)
	bow_at(grip_point,Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-.183*lower)*Basis(Vector3.UP,.463*lower),1.)

func firing(dt:float,to:Vector3,release:float) -> void:
	var ray:Vector3=to-(hero.position+Vector3.UP*1.5)
	var yaw:=atan2(ray.x,ray.z)
	hero.rotation.y=yaw
	var at_time:=.96+pull*.759 if release<.0 else minf(2.57,1.76+release*1.52)
	hero.acting("range/Shoot",dt,at_time,clock,{},.0,"warm",to)
	var pitch:=atan2(ray.y,Vector2(ray.x,ray.z).length())
	family.body(hero).bow(-pitch*.887)
	var wrist:Transform3D=hero.rig.get_bone_global_pose(hero.wrist_l)
	var left:=wrist*HAND.marker(HAND.FIELD_RADIUS)
	var right:Vector3=hero.rig.get_bone_global_pose(hero.wrist_r)*Vector3(.0,.084,.018)
	var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	archery.bow.pose(left,right,cant,smoothstep(.62,1.62,at_time),smoothstep(1.76,1.812,at_time),right,at_time,Vector3.BACK)
	if release>=.0:archery.bow.arrow.hide()

func kneel(amount:float) -> void:
	if amount<.0001:return
	# Hinge at the hips as both shins come to rest. Folding the spine
	# alone would drive the raised knee into the face at full reach.
	var body=family.body(hero)
	var rig:Skeleton3D=hero.rig
	var joint:int=body.preserve("pelvis")
	var hip:=rig.get_bone_global_pose(joint)
	var feet:=[rig.get_bone_global_pose(rig.find_bone("foot_l")).origin,
		rig.get_bone_global_pose(rig.find_bone("foot_r")).origin]
	var drop:=smoothstep(.0,.79,amount)
	var lean:=smoothstep(.214,1.,amount)
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(joint))
	var mark:=Vector3(.0,.557,-.048-.032*lean)
	rig.set_bone_pose_position(joint,parent.affine_inverse()*hip.origin.lerp(mark,drop))
	body.rotation("pelvis",Basis(Vector3.RIGHT,1.16*lean)*body.rest.pelvis.basis,drop)
	# Tuck the toes under during the descent, then extend both feet
	# behind him. The ankle follows the toe arc through the middle.
	var pitch:=lerpf(-.208,2.116,drop)
	# The toe pad and tip are the two lowest points through the roll.
	var lift:=maxf(.120*cos(pitch)+.223*sin(pitch),.114*cos(pitch)+.234*sin(pitch))+.0015
	for side in 2:
		var heel:Vector3=feet[side].lerp(Vector3(.184 if side==0 else -.184,.143,-.506),drop)
		heel.y=lift
		body.leg(side==0,feet[side],pitch,heel,1.)
		if pitch>.1:body.bend("ball_l" if side==0 else "ball_r",.39)
	body.bow(.193*amount+.121*lean)
	body.bend("neck_01",-.263*lean)
	# The free hand supports his weight and stays planted as he releases.
	var hand:Vector3=hero.to_global(Vector3(-.267,.071,.489))
	hands.touch(hero,false,hand,hero.global_basis.x,hero.global_basis.z-Vector3.UP*.49,amount,.081)

func put_aside(dt:float) -> void:
	var u:=smoothstep(.071,1.44,age) if phase=="relinquish" else 1. if laid_down else .0
	var open:=smoothstep(1.53,2.123,age) if phase=="relinquish" else 1. if laid_down else .0
	var stand:=smoothstep(1.93,3.09,age) if phase=="relinquish" else 1. if laid_down else .0
	var lean:=u*(1.-stand)
	var spot:=CROSSING+Vector3(-.444,.057,-.391)
	hero.rotation.y=PI+.43*lean
	gaze(hero,challenger.eye_position().lerp(spot,lean),dt)
	kneel(lean)
	var centre:=CROSSING+Vector3(-.327,1.112,-.41).lerp(spot-CROSSING,u)
	var base:=Basis(Vector3.UP,PI)
	var rot:=base*Basis(Vector3.RIGHT,-.184+1.755*u)*Basis(Vector3.UP,1.07+.463*u)
	var axis:Vector3=rot.y
	archery.bow.hand_weight=1.-open
	archery.bow.hand_turn=lerpf(-.87,-1.22,smoothstep(.15,.55,u))
	hands.touch(hero,true,centre,axis,-rot.x,1.-smoothstep(.184,.872,stand),.94-.72*open)
	bow_at(hero.palm(true).lerp(spot,smoothstep(.912,1.,u)),rot,.0)

func held(dt:float) -> void:
	archery.bow.hand_weight=1.
	archery.bow.hand_turn=.0
	if phase=="aim_away" or phase=="release":
		firing(dt,open_sky(selected),age if phase=="release" else -1.)
		return
	if phase in ["peace","relinquish","farewell"]:
		put_aside(dt)
		return
	hero.rotation.y=PI-.19
	gaze(hero,challenger.eye_position(),dt)
	var stringing:bool=phase=="brace"
	var settling:bool=phase=="question" and age<.96
	var draw:=pull if stringing else (1.-smoothstep(.19,.96,age) if settling else .0)
	var hold:=smoothstep(.0,.412,draw) if stringing else (1.-smoothstep(.0,.61,age) if settling else .0)
	# Tip the upper limb toward the string hand. The elbow can then
	# stay below the shoulder rather than crossing in front of the face.
	var facing:=Basis(Vector3.UP,PI-.19)
	var centre:=CROSSING+facing*Vector3(.234,1.104-.143*draw,.421-.056*draw)
	var carry:float=smoothstep(.31,.96,age) if phase=="question" else (1. if phase=="answer" else .0)
	# Rotate about the grip as well as tilting the stave. Otherwise the
	# taut string bisects the left forearm as the right hand releases it.
	var turn:=facing*Basis(Vector3.BACK,.487*draw-.268*carry)*Basis(Vector3.RIGHT,-.183+.249*draw)*Basis(Vector3.UP,.463)
	hands.touch(hero,true,centre,-facing.x,facing.z,1.,.94)
	var handle:Vector3=hero.palm(true)
	bow_at(handle,turn,.0)
	if hold>.001:
		var top:Vector3=handle+turn*archery.bow.curve(1.,1.,.0)
		var path:=CROSSING+facing*Vector3(-.184,1.059,.229)
		var seat:=path.lerp(top,smoothstep(.23,1.,draw))
		var direction:=facing*Vector3(.17,.069+1.7*draw,.99-.47*draw)
		hands.touch(hero,false,seat,facing.x,direction,hold,.62*hold)
	if stringing and draw<1.:
		archery.bow.slack(1.-draw,hero.palm(false),hold)

func compose(dt:float) -> void:
	if phase=="shelter":
		cover.draw(self,dt)
		return
	var eye:Vector3=challenger.eye_position()
	var homeward:=phase in ["peace","relinquish","farewell"]
	gaze(father,hero.eye_position() if homeward else eye,dt)
	gaze(sage,eye,dt)
	gaze(brother,eye,dt)
	gaze(sita,hero.eye_position(),dt)
	if leg==0:
		exchange(dt)
	else:
		if homeward:
			var relief:=smoothstep(.37,1.22,age)*(1.-smoothstep(1.71,2.67,age)) if phase=="peace" else .0
			gaze(challenger,hero.eye_position(),dt)
			family.body(challenger).bow(.467*relief)
		else:gaze(challenger,hero.eye_position(),dt)
		held(dt)
	challenger.pilgrim.walking_stick.hide()
	wind.in_hand(challenger,hands)
	archery.bow.gleam(.27*pull if drawing else .771*exp(-4.11*age) if phase=="release" else .0)
	if is_walking():
		view.frame_orbit(hero.position,dt)
		return
	var lens:=38.1
	var cut:=false
	var camera:=CROSSING+Vector3(-1.56,1.61,.813)
	var target_at:=GUEST+Vector3(.0,1.476,.129)
	match phase:
		"advance","challenge":
			camera=CROSSING+Vector3(-1.492,1.541,.98)
			lens=33.4
		"receive":
			var from:=smoothstep(.75,3.48,age)
			camera=CROSSING+Vector3(-2.177-.436*from,1.477,-.073+.688*from)
			target_at=(OFFER+Vector3.UP*.179).lerp(CROSSING+Vector3(.384,1.341,-.84),from)
			lens=42.2+from*7.1
		"brace":
			camera=CROSSING+Vector3(-2.594,1.253,-1.71)
			target_at=CROSSING+Vector3(-.0,1.172,-.198)
			lens=43.4
		"question":
			# Stay in profile while the bow crosses his sightline. Cut to
			# the reply when the string hand clears his face.
			if age<.751:
				camera=CROSSING+Vector3(-2.594,1.253,-1.71)
				target_at=CROSSING+Vector3(.0,1.172,-.198)
				lens=43.4
			else:
				camera=CROSSING+Vector3(.879,1.521,-1.831)
				target_at=CROSSING+Vector3(-.081,1.455,.0)
				lens=31.6
				cut=age-dt<.751
		"answer","peace":
			camera=OUTSIDE+Vector3(-1.438,1.571,.928)
			target_at=OUTSIDE+Vector3(.0,1.48,.0)
			lens=32.6
		"aim_away","release":
			var t:=smoothstep(.047,.857,age) if phase=="release" else .0
			camera=CROSSING+Vector3(.736,1.474,2.82).lerp(Vector3(.613,2.206,1.136),t)
			target_at=CROSSING+Vector3(.0,2.981,-4.671).lerp(path_end-CROSSING,t)
			lens=50.9-13.51*t
		"relinquish":
			var low:=smoothstep(.0,1.47,age)*(1.-smoothstep(1.98,3.1,age))
			camera=CROSSING+Vector3(-2.644,1.252-.561*low,-1.277)
			target_at=CROSSING+Vector3(-.264,1.012-.654*low,-.345)
			lens=46.2-7.15*low
		"farewell":
			camera=BRIDE+Vector3(.473,1.512,-1.723)
			target_at=BRIDE+Vector3(.0,1.438,.0)
			lens=29.4
	view.frame(camera,target_at,lens,dt,cut)
