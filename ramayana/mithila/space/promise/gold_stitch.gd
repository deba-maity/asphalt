extends RefCounted

# First the stitch and the upward glance, without dialogue. The remaining
# motion follows the three recordings, which have different lengths per dub.
const PRELUDE:=4.4
const MARKS:=[3.16,4.319,6.716,10.8]
var introducing:=false
var return_music:=""
const FRAME=preload("res://mithila/space/promise/silk_frame.gd")
const SPOT:=FRAME.ORIGIN
const FRIEND:=SPOT+Vector3(-1.615,.0,.665)
const DAD:=SPOT+Vector3(1.342,.0,-.211)
const START:=SPOT+Vector3(.175,.0,-.241)
const CHILD:=SPOT+Vector3(-.867,.0,.772)
var set_piece:=FRAME.new()
var hands:=preload("res://mithila/space/kosala/grip.gd").new()
var family:=preload("res://mithila/space/kosala/family.gd").new()
var daughter
var king
var gardener
var visitor
var setup:=false
var saved:=false
var active:=false
var elapsed:=.0
var hold_gap:=.0
var grip_gap:=.0
var thumb_gap:=.0
var lifted:=.0
var gardener_gap:=.0
var contact_time:=-1.
var secured:=.0
var fold:=.0
var track:=-1
var nearby:=false
var sample_in:=.0
var still_time:=.0
var stopped_early:=false
var tip:=Vector3.ZERO
var breeze:=.0
var notched:=false

func build(w) -> void:
	daughter=w.view.actors.sita
	king=w.view.actors.janaka
	gardener=w.view.actors.vishvamitra
	gardener.pilgrim.walking_stick.hide()
	visitor=w.district.crowd.people[3].back()
	visitor.carrier=true
	visitor.height=.741
	visitor.width=.716
	visitor.dye=Color(.063,.0,.0,1.217)
	visitor.ground.a=visitor.height
	visitor.ground.b=visitor.dye.a
	visitor.plant(Vector2(CHILD.x,CHILD.z),PI)
	var mat:ShaderMaterial=gardener.facial_hair.fibre
	mat.set_shader_parameter("grey",.261)
	mat.set_shader_parameter("beard_cut",Vector3(-.073,-.293,.07))
	for fabric:ShaderMaterial in gardener.shadows.fabrics:
		if fabric.shader.resource_path.ends_with("brocade.gdshader"):
			fabric.set_shader_parameter("hermit_dye",Vector3(.526,.99,1.347))
	set_piece.make(w)
	saved=w.step_id()>1
	if saved:
		set_piece.cloth(.0,1.,.14,1.)
		set_piece.garland(FRAME.HOOK,.0)
	place_guests()
	setup=true

func place_guests() -> void:
	daughter.position=START
	daughter.rotation.y=-.165
	king.position=DAD
	king.rotation.y=-1.25
	gardener.position=FRIEND
	gardener.rotation.y=1.01

func show_cast(acting,visible:bool) -> void:
	for id in ["sita","janaka","vishvamitra"]:acting.showing(id,visible)
	set_piece.stitch.visible=visible

func open(acting) -> void:
	restore()
	introducing=true
	var audio=acting.walk.director.audio
	return_music=audio.cue
	audio.request_music("promise-garden")
	nearby=false
	active=true
	saved=false
	track=-1
	contact_time=-1.
	elapsed=.0
	set_piece.petals(-1.)
	place_guests()
	show_cast(acting,true)
	acting.arrival=.0
	acting.lens_axis=Vector3.RIGHT
	acting.view.has_shown=false

func restore() -> void:
	hands.restore()
	family.restore()

func finish(acting) -> void:
	restore()
	introducing=false
	acting.walk.director.audio.request_music(return_music)
	saved=true
	active=false
	track=-1
	show_cast(acting,false)
	set_piece.cloth(elapsed,1.,.13,1.)
	set_piece.garland(FRAME.HOOK,elapsed)
	set_piece.petals(2.83)
	visitor.plant(Vector2(CHILD.x,CHILD.z),PI-.31)

func tip_at(rig:Skeleton3D,name:String,size_y:float) -> Vector3:
	var part:=rig.find_bone(name)
	if part<0:return Vector3.ZERO
	return rig.get_bone_global_pose(part)*(Vector3.UP*size_y)

func pinch(hand_pose,amount:float) -> Vector3:
	var rig:Skeleton3D=daughter.rig
	var index:=tip_at(rig,"index_03_l",.0186)
	var thumb:=tip_at(rig,"thumb_03_l",.0231)
	if index==Vector3.ZERO or thumb==Vector3.ZERO:return daughter.palm(true)
	# Keep some daylight under the thumb pad for the needle.
	var goal:=index+(thumb-index).normalized()*.008
	for name:String in ["thumb_01_l","thumb_02_l","thumb_03_l"]:
		var joint:=rig.find_bone(name)
		if joint<0:continue
		var current:=rig.get_bone_global_pose(joint)
		var direction:=(goal-current.origin).normalized()
		var turn:=Quaternion((thumb-current.origin).normalized(),direction)
		hand_pose.rotation(name,Basis(turn)*current.basis,.88*amount)
		thumb=tip_at(rig,"thumb_03_l",.0231)
	if amount>.0:
		var arm=hands.slot(daughter,true)
		var pivot:=rig.find_bone("index_01_l")
		var root:=rig.get_bone_global_pose(pivot)
		var pad:=thumb+(index-thumb).normalized()*.0091
		var curl:=Quaternion((index-root.origin).normalized(),(pad-root.origin).normalized())
		arm.pose(pivot,Basis(curl)*root.basis,.78*amount)
		index=tip_at(rig,"index_03_l",.0186)
	if amount>=.999:thumb_gap=maxf(thumb_gap,thumb.distance_to(index))
	return rig.to_global((thumb+index)*.5)

func sew(t:float) -> void:
	var row:=set_piece.anchor
	var pass_through:=smoothstep(.024,.578,t)
	var pull:=smoothstep(.449,1.744,t)
	var tie:=smoothstep(1.793,2.341,t)
	var lay:=smoothstep(2.489,3.821,t)
	var release:=smoothstep(3.784,4.162,t)
	var relax:=smoothstep(2.459,3.071,t)
	var direction:=Vector3(.64,.067,.92).normalized()
	var from:=row+direction*lerpf(-.045,.051,pass_through)
	var drawn:=row+Vector3(.321,.127,.019)
	var needle_at:=from.lerp(drawn,pull).lerp(row+Vector3(.057,.034,.051),tie)
	needle_at=needle_at.lerp(FRAME.NEEDLE_PAD+Vector3.UP*.01,lay)
	needle_at.y+=.079*sin(PI*lay)
	var aim:=direction.lerp(Vector3(.917,.324,-.14),pull).lerp(Vector3(.88,.0,.47),lay)
	var left:=1.-release
	var right:=1.-relax
	# The trailing hand steadies the reverse of the panel below the entry.
	var brace:=SPOT+row+Vector3(-.048,-.048,-.067)
	var hand_gap:float=hands.touch(daughter,false,brace,Vector3.UP,Vector3(.31,.07,1.),right,.51)
	if right>=.999:hold_gap=maxf(hold_gap,hand_gap)
	var grasp:=SPOT+needle_at
	var normal:=Vector3(-.245,.949,-.193)
	var reach:=Vector3(-.77,.083,1.).lerp(Vector3(.418,-.679,.615),lay)
	var target:=grasp-reach.normalized()*.069
	var pose=family.body(daughter)
	if left>.001:
		hands.touch(daughter,true,target,normal,reach,left,.721)
		var offset:=grasp-pinch(pose,left)
		hands.touch(daughter,true,target+offset,normal,reach,left,.721)
		tip=pinch(pose,left)
		if left>.999 and t>.523:grip_gap=maxf(grip_gap,tip.distance_to(grasp))
	else:tip=grasp
	var attachment:=smoothstep(.214,.577,t)*(1.-release)
	set_piece.angle_needle(needle_at.lerp(tip-SPOT,attachment),aim)
	set_piece.needle.visible=true
	for span in set_piece.thread:span.visible=t<2.581
	secured=tie
	notched=notched or pass_through>.993 and pull<.25

func draw_aside(t:float) -> void:
	var hold:=smoothstep(6.889,7.611,t)*(1.-smoothstep(9.67,10.302,t))
	var grip:=SPOT+set_piece.edge(.374)+Vector3(-.014,.0,-.023)
	var gap:float=hands.touch(daughter,false,grip,Vector3(.149,.97,-.107),Vector3(-.463,.055,1.),hold,.729)
	if hold>.999:hold_gap=maxf(hold_gap,gap)
	visitor.plant(Vector2(CHILD.x,CHILD.z),PI-.624*fold)
	visitor.welcome=fold*.53

func lift(t:float) -> void:
	var pick:=smoothstep(2.19,4.17,t)
	var weight:=1.-smoothstep(4.129,5.16,t)
	# The fingers carry the loop above the lip before letting it settle.
	# The wrist stays on the garden side of the projecting brass arm.
	var at:=FRAME.HOOK+Vector3(-.088,-.471,.136).lerp(Vector3(.0,.017,.058),pick)
	at.y+=.037*sin(pick*PI)+.049*sin(PI*smoothstep(3.47,4.19,t))
	hands.touch(gardener,true,SPOT+at,Vector3.UP,Vector3(.87,.53,.4),weight,.653)
	var palm:Vector3=gardener.palm(true)-SPOT
	if t>3.912 and t<4.129:gardener_gap=maxf(gardener_gap,palm.distance_to(at))
	var pinch:=palm+Vector3(.0,.023,-.024)
	set_piece.garland(pinch.lerp(FRAME.HOOK,smoothstep(3.81,4.17,t)),t)
	lifted=pick

func act(acting,dt:float) -> void:
	restore()
	var w=acting.walk
	var line:int=w.line
	var data:Array=w.lines[line]
	var voice:Dictionary={} if introducing else w.director.audio.take(data[2])
	var sample:float=.0 if introducing else w.director.audio.dialogue_seconds(w.line_clock)
	var progress:=clampf(w.line_clock/maxf(.01,w.line_time),.0,1.)
	var t:=lerpf(MARKS[line],MARKS[line+1]-.001,progress)
	if introducing:
		t=w.acting_clock/PRELUDE*MARKS[0]
		if elapsed<.54 and t>=.54:w.director.audio.effect("promise-straw",-26.,1.16)
		if elapsed<2.12 and t>=2.12:w.director.audio.effect("promise-peg",-24.,1.28)
	elapsed=t
	fold=smoothstep(7.786,9.413,t)
	breeze=smoothstep(2.498,3.404,t)*(1.-smoothstep(4.348,5.37,t))+.94*smoothstep(7.36,8.915,t)
	set_piece.cloth(t,fold,breeze,smoothstep(1.793,2.341,t))
	var needle_target:=SPOT+set_piece.anchor
	var see_child:=smoothstep(7.51,8.16,t)
	var look_up:=smoothstep(2.543,3.756,t)
	var gaze:=needle_target.lerp(king.eye_position(),look_up).lerp(CHILD+Vector3.UP*1.12,see_child)
	daughter.rotation.y=lerpf(-.165,.96,look_up)-1.262*see_child
	daughter.position=START+Vector3(-.678*fold,.0,.124*see_child+.195*fold)
	king.rotation.y=-1.24+.18*sin(t*1.317)
	daughter.spoken_line=-1
	king.spoken_line=-1
	if not introducing:
		daughter.response.cue("sita","blue",line,acting.speech,"",sample,voice)
		daughter.phrases.cue("blue",line,w.line_clock)
		king.response.cue("janaka","blue",line,acting.speech,"",sample,voice)
	daughter.acting(daughter.rest_clip,dt,t,w.clock,voice if line!=1 else {},sample,"warm",gaze,true)
	king.acting("promise/Father" if line==1 else king.rest_clip,dt,w.line_clock if line==1 else t,w.clock,voice if line==1 else {},sample,"warm",daughter.eye_position(),line!=1)
	gardener.acting(gardener.rest_clip,dt,t,w.clock,{},.0,"warm",SPOT+FRAME.HOOK,true)
	gardener.pilgrim.walking_stick.hide()
	family.body(daughter).bow(.147*(1.-look_up)+.117*see_child)
	if t<4.22:sew(t)
	else:
		set_piece.angle_needle(FRAME.NEEDLE_PAD+Vector3.UP*.01,Vector3(.88,.0,.47))
		for span in set_piece.thread:span.hide()
	lift(t)
	if line==2:draw_aside(t)
	# Open from the embroidered border. Release the jasmine when the
	# gathered cloth reaches it, without a second free-running timer.
	if fold>.779 and contact_time<.0:contact_time=t
	set_piece.petals(t-contact_time if contact_time>=.0 else -1.)
	for id in ["sita","janaka","vishvamitra"]:w.view.sync_shadow(id)

func frame(acting,dt:float) -> void:
	var view=acting.view
	var w=acting.walk
	var t:=elapsed
	var camera:=SPOT
	var focus:=SPOT
	var lens:=32.2
	var blur:=.0
	var cut:=0
	if t<1.923:
		var u:=smoothstep(.13,1.921,t)
		var p:=SPOT+set_piece.anchor
		camera=p+Vector3(.183+.191*u,.15+.035*u,.654+.231*u)
		focus=p+Vector3(.031+.112*u,.018+.015*u,.0)
		lens=24.+u*2.89
		blur=.213
	elif t<4.04:
		cut=1
		var u:=smoothstep(1.923,4.21,t)
		camera=SPOT+Vector3(.882+.37*u,1.367+.176*u,1.16)
		focus=daughter.eye_position()+Vector3(.0,-.133+.073*u,.0)
		lens=29.31-3.19*u
		blur=.787
	elif t<4.319:
		cut=5
		camera=SPOT+Vector3(-.461,1.807,1.731)
		focus=SPOT+Vector3(-1.251,1.574,.549)
		lens=32.14
		blur=.42
	elif t<6.716:
		cut=2
		camera=SPOT+Vector3(.27,1.59,1.279)
		focus=king.eye_position()+Vector3(.0,-.097,.0)
		lens=28.74
		blur=.813
	elif t<8.114:
		cut=3
		camera=SPOT+Vector3(1.31,1.525,.914)
		focus=daughter.eye_position()+Vector3(.0,-.041,.0)
		lens=24.361
		blur=.788
	else:
		cut=4
		var u:=smoothstep(8.114,10.47,t)
		camera=SPOT+Vector3(.623-.133*u,1.373-.288*u,2.251+.381*u)
		focus=SPOT+Vector3(-.587,1.267-.162*u,.234)
		lens=30.156+u*7.221
		blur=.19
	view.frame(camera,focus,lens,dt,cut!=track)
	acting.portrait.rack(view,focus,blur if view.quality>0 else .0)
	var close:bool=cut in [1,3]
	if view.picture.material is ShaderMaterial:
		view.picture.material.set_shader_parameter("sita_portrait",3 if close else 0)
	if acting.portrait.glass:acting.portrait.glass.set_shader_parameter("palace_portrait",close)
	acting.camera_change=false
	track=cut

func on_bank(acting,dt:float) -> void:
	var w=acting.walk
	var at:Vector3=w.hero.position
	var distance:=at.distance_to(SPOT)
	var visible:bool=distance<34. and w.step_id()>0
	if not visible:
		if nearby:
			restore()
			show_cast(acting,false)
			nearby=false
		return
	var first:bool=not nearby or not daughter.visible
	if first:
		show_cast(acting,true)
		nearby=true
		place_guests()
		sample_in=.0
	sample_in-=dt
	if sample_in>.0:return
	var interval:=.0 if distance<7. else .068 if distance<16. else .131
	var advance:=dt if first else interval-sample_in
	sample_in=interval
	restore()
	var approach:=smoothstep(20.57,25.63,distance)
	stopped_early=approach<.05 and not saved
	still_time+=advance*approach
	var rest:=.37+.21*sin(still_time*3.23)
	var gaze:Vector3=SPOT+set_piece.anchor
	if saved:
		daughter.position=START+Vector3(-.678,.0,.319)
		daughter.rotation.y=-.302
		gaze=CHILD+Vector3.UP*1.129
	else:
		set_piece.cloth(rest,.0,.0,.0)
		if distance<6.:gaze=w.hero.eye_position()
	daughter.acting(daughter.rest_clip,advance,w.clock,w.clock,{},.0,"warm",gaze,true)
	king.acting(king.rest_clip,advance,w.clock,w.clock,{},.0,"warm",daughter.eye_position(),true)
	gardener.acting(gardener.rest_clip,advance,w.clock,w.clock,{},.0,"warm",SPOT+FRAME.HOOK,true)
	gardener.pilgrim.walking_stick.hide()
	if not saved:
		family.body(daughter).bow(.147)
		sew(rest)
		lift(rest)
	else:
		set_piece.stitch.hide()
		set_piece.cloth(w.clock,1.,.26,1.)
		set_piece.garland(FRAME.HOOK,w.clock)
	for id in ["sita","janaka","vishvamitra"]:w.view.sync_shadow(id)

func across(w,dt:float) -> void:
	# Once control returns, look over Rama's shoulder at the same cloth
	# and the reflected opening. Movement or a manual look ends the cut.
	var axis:Vector3=SPOT-w.hero.position
	if axis.length_squared()<.01:return
	w.view.yaw=atan2(-axis.x,-axis.z)-.229
	w.view.pitch=.121
	w.view.frame_orbit(w.hero.position,dt,true)
