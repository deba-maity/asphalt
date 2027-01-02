extends RefCounted

const PAIR=preload("res://mithila/space/promise/pair.gd")
const SPARK=preload("res://mithila/space/promise/offering.gdshader")
const GLOW=preload("res://mithila/space/promise/glow.gdshader")
const TINT=preload("res://mithila/space/promise/grade.gdshader")
const FLAME:=Vector3(0.,.713,-1.25)
const CENTRE:=Vector3(0.,0.,-1.25)
var surface: ShaderMaterial
var ceremony:=preload("res://mithila/space/promise/ceremony.gd").new()
var glass:=preload("res://mithila/space/promise/focus.gd").new()

func setup(view) -> void:
	glass.fit(view.camera)
	glass.glass.set_shader_parameter("altar",true)
	glass.glass.set_shader_parameter("plume",view.warm_air)
	ceremony.mount(view.world,view.quality)
	surface=ShaderMaterial.new()
	surface.shader=TINT
	surface.set_shader_parameter("dusk",.24)
	surface.set_shader_parameter("gold",.43)
	view.picture.material=surface
	var glow:=QuadMesh.new()
	glow.size=Vector2(1.74,1.41)
	var veil:=ShaderMaterial.new()
	veil.shader=GLOW
	ceremony.batch(view.world,glow,veil,[[FLAME,1.,Color.WHITE]])
	# The whole plume travels in one batch. Keep the existing distribution
	# of phases and give the culling box room for the rising embers.
	var ember:=QuadMesh.new()
	ember.size=Vector2(.026,.042)
	var spark:=ShaderMaterial.new()
	spark.shader=SPARK
	var sparks:Array=[]
	for i in range(1,22):
		sparks.append([FLAME,1.,Color.WHITE,Color(i/21.,.8+.28*cos(i),.0,1.)])
	var plume:=ceremony.batch(view.world,ember,spark,sparks)
	plume.extra_cull_margin=1.59
	# The brother and the visiting king follow the couple with their eyes.
	view.actors.dasharatha.rest_clip="promise/WitnessElder"
	view.actors.janaka.rest_clip="promise/WitnessElder"

const TURN = preload("res://scripts/trail_turn.gd")
const STRIDE = preload("res://scripts/road_blocking.gd")
# Phase and grip chosen from the measured foot contacts at 20, 24, 30 and 60 Hz.
var grip:=1.
var left_entry:=.21875
var right_entry:=.90625
const STEP_IN:=.98
const STEP_OUT:=9.95
const RATE_TIME:=.48

func phase_curve(seconds: float) -> float:
	# Integrate a trapezoidal speed profile. Both ends are stationary.
	var span:=STEP_OUT-STEP_IN
	var time:=clampf(seconds-STEP_IN,0.,span)
	var extent:=span-RATE_TIME
	if time<RATE_TIME:return .5*time*time/(RATE_TIME*extent)
	if time>span-RATE_TIME:return 1.-.5*pow(span-time,2.)/(RATE_TIME*extent)
	return (time-.5*RATE_TIME)/extent

func plant_for_turn(feet,t:float) -> void:
	# Shorten her last stride while the left foot is still in the air.
	# This heel will support the first step of the return pivot.
	var weight:=smoothstep(9.30,9.568,t)*(1.-smoothstep(10.154,10.242,t))
	if weight<=.0:return
	var target:=PAIR.mark("sita",true).origin+Vector3(-.03,.0,.171)
	var point:Vector3=feet.mark(0,true)
	var delta:=target-point
	delta.y=.0
	feet.translate_sole(0,delta*weight)

func steady_stride(actor,t:float,phase:float) -> void:
	# On the circle Rama matches a slower ceremonial pace. Carry the
	# pelvis smoothly over the supporting leg and let the knees absorb
	# the difference from his longer step on the open road.
	var weight:=smoothstep(STEP_IN,1.42,t)*(1.-smoothstep(9.44,STEP_OUT,t))
	if weight<=.0:return
	var feet=actor.feet
	var rig:Skeleton3D=actor.rig
	var hip:int=feet.hip_joint
	var raw:Vector3=rig.to_global(rig.get_bone_global_pose(hip).origin)
	var goal:=.893-.0165*cos(2.*TAU*(phase-.019))
	var shift:=Vector3.UP*(goal-raw.y)*weight
	var parent:=rig.global_basis*rig.get_bone_global_pose(feet.hip_parent).basis
	rig.set_bone_pose_position(hip,rig.get_bone_pose_position(hip)+parent.inverse()*shift)
	for i in 2:feet.translate_sole(i,-shift)

func walk_round(actor,id: String,dt: float,t: float,total: float) -> void:
	var start:=PAIR.mark(id,true)
	var offset:=start.origin-CENTRE
	var lead:=id=="sita"
	var initial:=atan2(offset.x,offset.z)
	var first_yaw:=atan2(start.basis.z.x,start.basis.z.z)
	var turn:=angle_difference(first_yaw,initial-PI*.5)
	var p:=phase_curve(t)
	# Use a single winding angle through the entire revolution, including
	# the passage through +/- PI. Each foot travels its own arc length.
	var phase:=TAU*p+(.101 if lead else -.101)*pow(sin(PI*p),2.)
	var theta:=initial-phase
	actor.position=CENTRE+Vector3(sin(theta)*offset.length(),0.,cos(theta)*offset.length())
	if t<STEP_IN or t>=STEP_OUT:
		var entering:=t<STEP_IN
		var fraction:=clampf((t-.093)/.84 if entering else (t-STEP_OUT-.09)/.815,0.,1.)
		var ease:=TURN.progress(fraction)
		actor.rotation.y=first_yaw+turn*(ease if entering else 1.-ease)
		actor.feet.reset()
		var facing:=Vector3(sin(initial-PI*.5),0,cos(initial-PI*.5))
		var look: Vector3=actor.position+facing*1.46+Vector3.UP*1.39
		if not entering:look=PAIR.mark("rama" if lead else "sita",true).origin+Vector3.UP*(1.62 if lead else 1.5)
		if lead:
			var clip:=TURN.take(180,turn if entering else -turn)
			actor.acting(clip,dt,fraction*TURN.seconds(180),total,{},t,"tender",look)
		else:
			actor.acting(actor.rest_clip,dt,total,total,{},t,"tender",look,true)
		if lead and not entering:plant_for_turn(actor.feet,t)
		actor.feet.keep_contact(actor,true)
		return
	actor.rotation.y=theta-PI*.5
	var path:=phase*offset.length()
	var stride_length: float=(.985 if lead else STRIDE.CYCLE_METRES)*actor.scale.x
	var strike:=fposmod(path/stride_length+(left_entry if lead else right_entry),1.)
	var clip: String=actor.pace_clip if lead else "chapter/PaceRama"
	var sample:=fposmod(strike-(.37 if lead else .63),1.)
	actor.delay_sari=lead
	actor.acting(clip,dt,sample*actor.player.get_animation(clip).length,total,{},t,"tender",Vector3.INF,true)
	actor.delay_sari=false
	var base:Vector3=actor.rig.get_bone_pose_position(actor.feet.hip_joint)
	if not lead:steady_stride(actor,t,strike)
	actor.feet.stride(strike,false,grip)
	if lead:plant_for_turn(actor.feet,t)
	actor.feet.keep_contact(actor,true)
	if not lead:
		actor.feet.lowered=true
		actor.feet.pelvis_base=base
	if actor.sari:actor.sari.tick(dt)

func ground(view) -> void:
	var marks: Array[Vector4]=[]
	var intensity:=Vector4.ZERO
	var n:=0
	for id in ["rama","sita"]:
		var one: Vector4
		for foot in 2:
			var heel: Vector3=view.actors[id].feet.mark(foot,true)
			var toe: Vector3=view.actors[id].feet.mark(foot,false)
			var p:=heel.lerp(toe,.56)
			one[foot*2]=p.x
			one[foot*2+1]=p.z
			intensity[n]=1.-.84*smoothstep(.012,.16,minf(heel.y,toe.y))
			n+=1
		marks.push_back(one)
	for mat: ShaderMaterial in view.silhouette.receivers:
		mat.set_shader_parameter("rama_feet",marks[0])
		mat.set_shader_parameter("sita_feet",marks[1])
		mat.set_shader_parameter("contact",intensity)

func play(film,dt: float,total: float,speaker: String,voice: Dictionary,speech_time: float,first: bool) -> void:
	var view=film.view
	if not surface: setup(view)
	var actors: Dictionary=film.actors
	var beat: int=film.line_index
	var t: float=film.clock
	ceremony.quality(view.quality)
	ceremony.perform(beat,t)
	var advance:=smoothstep(.1,4.09,t)
	var pair: bool=beat==8
	var fire: bool=beat==9
	for id: String in actors:
		var actor=actors[id]
		var couple:=id in ["rama","sita"]
		if couple: actor.gaze_weight=.87 if beat in [2,3,4,6,7] else .57
		var lead:=speaker==id
		var sample: float=view.performance_delta(id,dt,couple or lead)
		if sample<0.: continue
		if couple and beat==5:
			walk_round(actor,id,sample,t,total)
			view.sync_shadow(id)
			continue
		if couple: actor.transform=PAIR.mark(id,true)
		var partner=actors["sita" if id=="rama" else "rama"]
		var clip: String=actor.rest_clip
		var look: Vector3=partner.eye_position()
		var pose_t:=t
		if beat==1:
			if lead:
				clip="promise/Blessing"
				if id=="janaka":
					var turn:=smoothstep(1.67,2.04,speech_time)-.52*smoothstep(4.93,5.36,speech_time)
					look=actors.sita.eye_position().lerp(actors.rama.eye_position(),turn)
					actor.gaze_weight=.87
			else:
				look=actors.janaka.eye_position()
				if id=="sita":
					var turn:=smoothstep(1.96,2.36,t)*(1.-smoothstep(4.12,4.65,t))
					look=look.lerp(actors.rama.eye_position(),turn)
					actor.gaze_weight=.77
		if beat in [2,3,4] and lead: clip="promise/Promise" if id=="sita" else "promise/Word"
		if beat==4 and id=="sita":clip="promise/VowSita"
		if beat==4 and id=="lakshmana": clip="promise/Salute"
		if beat==8 and id=="dasharatha":clip="promise/GatherHands"
		if beat==7 and lead: clip="promise/Answer"
		if not couple and beat==5:
			look=actors.sita.eye_position().lerp(actors.rama.eye_position(),.31)
		if couple and (pair or fire):
			if fire:pose_t=5.45+t
			clip="chapter/GiveHand" if id=="sita" else "chapter/TakeHand"
			var regard:=smoothstep(.11,.97,t)*(1.-smoothstep(2.50,4.35,t))
			look=look.lerp((actor.palm(false)+partner.palm(false))*.5,regard)
		if beat in [2,3] and id=="sita":
			# Lower her eyes briefly to the hand over her heart. When he
			# answers she takes in the words and nods once, without talking.
			actor.gaze_weight=.93
			if beat==2:
				var glance:=smoothstep(2.31,2.65,t)*(1.-smoothstep(2.78,3.29,t))
				look=look.lerp(actor.palm(false),glance*.79)
			else:
				var assent:=smoothstep(1.28,1.72,t)*(1.-smoothstep(1.81,2.39,t))
				look.y-=.168*assent
		if beat==6 and id=="sita":
			look=look.lerp(FLAME,smoothstep(.0,.69,t)*(1.-smoothstep(.92,1.48,t)))
		if fire: look=look.lerp(FLAME,smoothstep(0.,1.7,t))
		if not couple and speaker in actors and not lead: look=actors[speaker].eye_position()
		if clip.begins_with("promise/") and clip!=actor.rest_clip and lead:
			var span: float=actor.player.get_animation(clip).length
			pose_t=clampf(t/maxf(1.,film.director.line_duration(beat)),0.,1.)*span
		if clip==actor.rest_clip: pose_t=total+float(id.hash()%43)*.119
		if id=="sita":actor.phrases.cue("wedding",beat,t)
		actor.acting(clip,sample,pose_t,total,voice if lead else {},speech_time,"vow" if pair or beat in [2,3,4] else "tender",look,clip==actor.rest_clip)
		view.sync_shadow(id)
	if actors.rama.shadows:actors.rama.shadows.touch(actors.sita.rig if pair or fire else null)
	if actors.sita.shadows:actors.sita.shadows.touch(actors.rama.rig if pair or fire else null)
	ground(view)
	if view.manual_camera:
		glass.plane.hide()
		view.frame_orbit(Vector3.ZERO,dt,first)
		return
	view.orbit_input(dt)
	var eye:=Vector3(-1.78,1.69,5.72).lerp(Vector3(-1.05,1.52,5.23),advance)
	var focus:=Vector3(0.,1.03,-.45)
	var lens:=41.
	var listening:=beat==3 and t>=1.27
	surface.set_shader_parameter("sita_portrait",1 if listening else (2 if beat==4 else 0))
	var meeting:=pair and t>=.78 and t<3.61
	var take:=beat*2
	match beat:
		1:
			var king=actors.janaka
			# Stay on the open side of his blessing hand as it comes up.
			eye=king.position+Vector3(1.836-.136*advance,1.608,.956-.117*advance)
			focus=king.position+Vector3(-.049,1.424,.076)
			lens=30.9
		2:
			eye=Vector3(1.12,1.59,1.77).lerp(Vector3(.98,1.57,1.59),advance)
			focus=actors.sita.position+Vector3(.068,1.34,0)
			lens=34.
			# The first half of her promise belongs to the pair. Hold
			# on Sita as she names sorrow and lets the smile recede.
			# The camera follows the line clock. A buffered audio cursor
			# can stall or advance in jumps on the single-threaded web build.
			if t>=3.09:
				take+=1
				var turn:=smoothstep(3.10,6.15,t)
				eye=Vector3(.517,1.584,1.139).lerp(Vector3(.426,1.573,1.031),turn)
				focus=actors.sita.position+Vector3(.035,1.498,.018)
				lens=lerpf(24.3,23.3,turn)
		3:
			eye=Vector3(-1.29,1.59,1.92).lerp(Vector3(-1.11,1.58,1.66),advance)
			focus=actors.rama.position+Vector3(-.08,1.43,.013)
			lens=31.
			# Stay on her until the invitation. Use the same side of
			# the line as her promise and let Rama finish off camera.
			if listening:
				take+=1
				var assent:=smoothstep(1.27,3.75,t)
				eye=Vector3(1.166,1.563,1.211).lerp(Vector3(.998,1.526,1.113),assent)
				focus=actors.sita.position+Vector3(.102,1.466,.026)
				lens=14.093
		4:
			var lead:=smoothstep(.0,2.6,t)
			# Move along Rama's side of the line. In profile the fire can
			# swallow her fingertips as she turns her palm towards him.
			# Keep the gilt back of the throne below the groom's profile.
			eye=Vector3(.315,1.296,2.288).lerp(Vector3(.071,1.254,2.188),lead)
			focus=Vector3(-.021,1.416,.102).lerp(Vector3(.014,1.361,.095),lead)
			lens=25.29
		5:
			var u:=smoothstep(0.,10.78,t)
			eye=Vector3(-1.12+2.26*u,2.06+.32*sin(u*PI),3.92-.52*u)
			focus=CENTRE+Vector3(0,.96,0)
			lens=42.
		6:
			eye=Vector3(.58,1.57,1.34).lerp(Vector3(.43,1.56,1.15),advance)
			focus=actors.sita.position+Vector3(.113,1.426,.03)
			lens=25.3
		7:
			eye=Vector3(-.69,1.605,1.37).lerp(Vector3(-.50,1.59,1.18),advance)
			focus=actors.rama.position+Vector3(-.131,1.572,.036)
			lens=26.7
		8:
			eye=Vector3(.21,1.46,2.40).lerp(Vector3(.38,1.42,2.19),advance)
			focus=Vector3(0.,1.28,.08)
			lens=37.
			# Follow the shared lift, beginning before their fingers
			# touch. Return to their faces as their eyes meet again.
			if meeting:
				take+=1
				var reach:=smoothstep(.78,3.61,t)
				focus=PAIR.ORIGINAL.vow(t)+Vector3(.009,.005,.013)
				eye=focus+Vector3(-.194,.25,.887).lerp(Vector3(.077,.147,.816),reach)
				lens=21.7
			elif t>=3.61:
				focus=Vector3(.0,1.395,.087)
				eye=Vector3(.218,1.502,1.874)
				lens=31.2
		9:
			eye=FLAME+Vector3(-.19,.292,-1.94).lerp(Vector3(-.304,.087,-1.34),advance)
			focus=FLAME+Vector3.UP*lerpf(.254,.063,advance)
			lens=lerpf(31.,31.5,advance)
			surface.set_shader_parameter("cut",smoothstep(4.11,5.4,t))
	film.frame_performance(take,eye,focus,lens,dt,first)
	var target: Vector3=focus
	var width:=.0
	if listening:
		target=actors.sita.eye_position()
		width=1.19
	elif beat in [1,2,3,4,6,7]:
		target=actors[speaker].eye_position() if actors.has(speaker) else focus
		width=1.19
	elif meeting:
		target=focus
		width=1.4
	elif pair:
		target=actors.sita.eye_position().lerp(actors.rama.eye_position(),.5)
		width=1.03
	elif fire:
		var settle:=smoothstep(.63,2.56,t)
		target=Vector3(0.,1.182,.196).lerp(FLAME,settle)
		width=1.28
	glass.glass.set_shader_parameter("wedding_portrait",2 if listening else (1 if beat==4 else 0))
	glass.rack(view,target,width)
	if first and view.quality>=1 and beat==0:
		# Submit the focus pass under the establishing image so its first
		# visible close-up will not wait for a new program.
		glass.plane.show()
		glass.glass.set_shader_parameter("stop",.0)
