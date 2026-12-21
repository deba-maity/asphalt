extends SceneTree

# Run as a headless script in a staged Mithila player project. No display,
# game save, playback device or frame timing assumptions are needed.
const ACTOR=preload("res://mithila/space/performer.gd")
const FILES=preload("res://mithila/space/assets.gd")
const STORY=preload("res://scripts/story.gd")
const DIRECTION=preload("res://mithila/space/kosala/direction.gd")
const EXCHANGE=preload("res://mithila/space/kosala/conversation.gd")
const TRIAL=preload("res://scripts/ceremonial_bow.gd")
const BOUNDS:=Rect2(-100.,-100.,200.,200.)
const PORTAL:=Rect2(-1.,-1.,2.,2.)
const ROLES:={"kaikeyi":"malini","bharata":"ketu"}
const DIALOGUE:={
	"rama":[["road",0],["road",2],["wedding",2],["word",4],["wife",4],["meeting",2]],
	"lakshmana":[["road",0],["standard",2]],
	"vishvamitra":[["road",1],["road",3]],
	"janaka":[["janaka",0],["janaka",1]],
	"sita":[["janaka",1],["wedding",2],["wife",1],["wife",4]],
	"dasharatha":[["king",2],["boons",3],["boons",5]],
	"kaikeyi":[["boons",5],["word",4]],
	"bharata":[["plea",0],["meeting",2]]
}
var cache:Dictionary={}
var voices:Dictionary
var kosala:Dictionary
var errors:=0
var issues:Dictionary={}
var checked:=0
var wrist_step:=.0
var expression_delta:=.0
var reaction_strength:=.0
var maximum_turn:=.0
var companion_cadence:=.0
var garment_swing:=.0
var worst_plant:=.0
var maximum_error:=.0

# The walking exchange between Sita and Lakshmana polls both the clip
# ID and the player. The headless player stays silent for the whole take.
class Playback:
	var performances:Dictionary
	var speech:=AudioStreamPlayer.new()
	var current_line:=""
	func speak(value:String)->void:current_line=value
	func finish_line()->void:current_line=""

func _initialize()->void:
	call_deferred("run")

func verify(ok:bool,reason:String)->void:
	if ok:return
	if not issues.has(reason):issues[reason]=0
	issues[reason]+=1
	errors+=1

func cast(id:String,scene:="")->ACTOR:
	var role:String=ROLES.get(id,id)
	var cloth:=FILES.costume(role) if scene.is_empty() else scene
	for path:String in FILES.files(role,cloth):
		if not cache.has(path):cache[path]=load(path)
	var body:=ACTOR.new()
	root.add_child(body)
	body.assemble(role,cloth,cache)
	body.name=id.capitalize()
	if id=="bharata":
		body.player.add_animation_library("agile",preload("res://mithila/space/agility.res"))
		body.player.add_animation_library("road",cache[FILES.ROAD_STRIDE])
		body.jog_clip="road/Jog"
	if id in ["rama","lakshmana","bharata"]:
		body.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
		body.controlled=true
	return body

func eye_contact(body:ACTOR,id:String)->void:
	body.stop()
	body.position=Vector3.ZERO
	body.rotation.y=.22
	body.pose(body.rest_clip,.0,.0)
	var face=body.face_acting
	var dt:=1./60.
	for side in [-.48,.43]:
		var place:=body.to_global(Vector3(.0,1.67,1.46).rotated(Vector3.UP,side))
		for i in 168:
			var t:=i*dt
			body.response.cue(id,"arms",1,"vasishtha","ask",t,{"seconds":3.})
			body.acting(body.rest_clip,dt,t,t,{},t,"warm",place,true)
			# The listener initially checks the speaker's mouth and
			# returns to their eyes after the first phrase.
			if i>127 and face.last[face.slots.Blink]<.1:
				var yaw:float=.33*(face.last[face.slots.LookLeft]-face.last[face.slots.LookRight])
				var pitch:float=.22*face.last[face.slots.LookUp]-.23*face.last[face.slots.LookDown]
				var error:float=face.eye_line(place).distance_to(Vector2(yaw,pitch))
				maximum_error=maxf(maximum_error,error)
				verify(error<.087,"Eye contact missed target on "+id)
			checked+=1

func hold(fps:int)->void:
	var group:={"rama":cast("rama","lift"),"janaka":cast("janaka","lift"),"sita":cast("sita","lift")}
	var hero:ACTOR=group.rama
	group.sita.position=Vector3(2.38,.0,3.)
	group.janaka.position=Vector3(1.86,.0,1.88)
	for id in ["sita","janaka"]:group[id].rotation.y=.76-PI
	var dt:=1./fps
	var first:Dictionary={}
	var span:Dictionary={}
	var shock:Dictionary={}
	for i in 8*fps:
		var t:=i*dt
		var at:=minf(TRIAL.LATCH,t)
		if t>4.65:at=minf(TRIAL.END,TRIAL.LATCH+t-4.65)
		var phase:="alarm" if at>=TRIAL.BREAK else "resolve"
		hero.pose("chapter/CeremonialLift",at)
		hero.take_weight(TRIAL.tension(at),t)
		hero.finish_pose(dt,t,{},.0,phase,Vector3(.0,1.5,4.))
		for id in group:
			var body:ACTOR=group[id]
			if body!=hero:
				body.combat.trial.witness(hero.palm(true,true))
				body.acting("chapter/Witness"+String(id).capitalize(),dt,at,t,{},.0,phase,hero.eye_position())
			var point:=body.rig.get_bone_global_pose(body.head_index).origin
			if t>=2.25 and t<=4.61:
				if not first.has(id):first[id]=point
				span[id]=maxf(span.get(id,.0),point.distance_to(first[id]))
			if body.combat.trial.lids>.64 and not shock.has(id):shock[id]=t
			checked+=1
	for id in group:
		verify(span[id]>.009 and span[id]<.079,"Frozen or unstable bow hold on "+id)
		group[id].free()
	verify(shock.size()==3 and shock.sita<shock.janaka,"Bow break lost staggered reaction")

func movement(body:ACTOR,fps:int)->void:
	var dt:=1./fps
	var reversed:=false
	var upright:=body.rig.get_bone_global_pose(body.head_index).origin.y
	for i in fps*3:
		var t:=i*dt
		var direction:=Vector3.BACK if t<1.34 else Vector3.FORWARD
		body.walk(direction*body.SPRINT if t<2.38 else Vector3.ZERO,dt,BOUNDS,t)
		var head:=body.rig.get_bone_global_pose(body.head_index).origin
		verify(head.is_finite() and head.y>upright-.39,"Invalid running pose")
		if body.cloth_motion:
			for bend in body.cloth_motion.bends:garment_swing=maxf(garment_swing,bend.length())
		if body.feet.cut_weight>.94:reversed=true
		checked+=1
	verify(reversed and body.velocity.is_zero_approx(),"Failed reversal or brake")
	body.stop()
	body.position=Vector3.ZERO
	body.rotation.y=.0
	for axis:Vector3 in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var t:=5.+float(checked)
		verify(body.start_roll(axis,PORTAL,t) and body.short_step,"Short evade was unavailable")
		verify(not body.start_roll(axis,PORTAL,t+.05),"Evade accepted twice")
		var goal:=body.position+body.roll_vector
		var lowest:=upright
		for i in fps:
			body.walk(Vector3.ZERO,dt,PORTAL,t+dt*i)
			lowest=minf(lowest,body.rig.get_bone_global_pose(body.head_index).origin.y)
			verify(PORTAL.has_point(Vector2(body.position.x,body.position.z)),"Evasion left bounds")
			checked+=1
		verify(body.position.distance_to(goal)<.001 and not body.rolling,"Evasion missed landing")
		verify(absf(body.rotation.y)<.001 and lowest<upright-.13,"Evasion lost heading or brace")
	var now:=5.+float(checked)
	body.cautious=true
	verify(not body.start_roll(Vector3.RIGHT,BOUNDS,now),"Cautious dodge crossed unsafe ground")
	body.cautious=false
	verify(body.start_roll(Vector3.RIGHT,BOUNDS,now+1.) and not body.short_step,"Full roll failed")
	var start:=body.position
	for i in fps:body.walk(Vector3.ZERO,dt,BOUNDS,now+1.+dt*i)
	verify(is_equal_approx(body.position.distance_to(start),3.36),"Roll distance changed")

func pivots(body:ACTOR,fps:int)->void:
	body.stop()
	body.position=Vector3.ZERO
	body.rotation.y=.0
	var dt:=1./fps
	var anchor:=Vector3.INF
	var landings:=0
	for i in 3*fps:
		var t:=i*dt
		var axis:=Vector3.ZERO if t<.74 else (Vector3.FORWARD if t<1.66 else Vector3.RIGHT)
		body.walk(axis*1.62,dt,BOUNDS,t)
		var feet=body.feet
		if feet.cut_weight>.01:
			var low:=minf(feet.midpoint(0).y,feet.midpoint(1).y)
			verify(low<.015 and low>-.006,"Both feet off the ground in walking pivot")
		if feet.cut_weight>.999:
			var sole:Vector3=feet.midpoint(feet.lead)
			if anchor.is_finite():
				worst_plant=maxf(worst_plant,anchor.distance_to(sole))
			else:
				landings+=1
				anchor=sole
		else:
			anchor=Vector3.INF
		checked+=1
	verify(landings==2 and body.global_basis.z.dot(Vector3.RIGHT)>.97,"Pivot missed heading or landing")
	verify(worst_plant<.136,"Heel slipped on pivot")

func pursuit(body:ACTOR,fps:int)->void:
	body.stop()
	body.position=Vector3.ZERO
	body.rotation.y=.0
	var distance:=.0
	var cycles:=.0
	for i in 4*fps:
		var phase:=body.gait_phase
		var old:=body.position
		body.walk(Vector3.BACK*5.65,1./fps,BOUNDS,float(i)/fps)
		if i>=fps:
			cycles+=fposmod(body.gait_phase-phase,1.)
			distance+=old.distance_to(body.position)
		checked+=1
		companion_cadence=maxf(companion_cadence,cycles*2./3.)
	verify(distance>16.8 and cycles<6. and cycles>4.45,"Short stride on pursuit")
	body.stop()

func shots(body:ACTOR,fps:int)->void:
	body.stop()
	body.position=Vector3.ZERO
	body.rotation.y=.0
	var previous:=Vector3.ZERO
	for i in fps*5:
		var t:=float(i)/fps
		var u:=fposmod(t,2.5)
		var draw:=1.04+.67*clampf((u-.62)/.52,.0,1.)
		if u>=1.48:draw=minf(2.57,1.76+(u-1.48)*1.52)
		if u>=2.03:draw=1.04
		body.acting("range/Shoot",1./fps,draw,t,{},.0,"warm",Vector3(.04,1.48,10.))
		var wrist:=body.rig.get_bone_global_pose(body.wrist_r).origin
		verify(wrist.is_finite(),"Nonfinite archery pose")
		if u>=2.03 and u<2.4:
			var speed:=wrist.distance_to(previous)*fps
			verify(speed<5.9,"Reload snapped to ready")
			if fps==60:wrist_step=maxf(wrist_step,speed/fps)
		previous=wrist
		checked+=1

func companions(fps:int)->void:
	var group:={"rama":cast("rama"),"lakshmana":cast("lakshmana"),"sita":cast("sita")}
	var party:=["lakshmana","sita"]
	group.rama.position.z=-1.4
	group.lakshmana.position.x=-1.
	group.sita.position.x=1.
	var first:=INF
	var reply:=INF
	var highest:=.0
	var dt:=1./fps
	for i in 4*fps:
		var t:=i*dt
		for id in party:
			var body:ACTOR=group[id]
			var look=body.response.companion
			look.notice(body,id,group.rama,group,party,[],"vatsa",dt)
			body.walk(Vector3.ZERO if t<2.32 else Vector3.BACK*1.62,dt,BOUNDS,t)
			if id=="lakshmana" and look.target=="sita":first=minf(first,t)
			if id=="sita" and look.answer:reply=minf(reply,t)
			if t<2.32:highest=maxf(highest,body.rig.get_bone_global_pose(body.wrist_r).origin.y)
			if t>3.7:verify(look.gesture<.02,"Gesture held into walking stride")
			checked+=1
	verify(reply-first>.31 and reply-first<.54 and highest>1.31,"Missing or simultaneous companion gestures")
	var audio:=Playback.new()
	audio.performances=voices
	var exchange:=EXCHANGE.new()
	exchange.walk={"view":{"actors":group},"director":{"audio":audio}}
	exchange.key="walk_forest"
	exchange.rows=kosala[exchange.key]
	exchange.speakers=[group.sita,group.lakshmana]
	var turn:=.0
	var smile:=.0
	for row:Array in exchange.rows:
		exchange.next()
		for i in floori(float(row[3])*fps):
			exchange.tick(dt)
			for body:ACTOR in exchange.speakers:
				body.walk(Vector3.BACK*1.62,dt,BOUNDS,i*dt)
				if body!=exchange.speaker:
					verify(not body.response.subject and not body.face_acting.speaking,"Walking listener mouthed a line")
					verify(body.response.accents==exchange.speaker.response.accents and not body.response.accents.is_empty(),"Missing line timing for listener")
					turn=maxf(turn,absf(body.response.neck_pose.y))
					smile=maxf(smile,body.response.face_pose.z)
				checked+=1
	verify(turn>.16 and smile>.23,"Missing exchange on forest walk")
	audio.speech.free()
	for body:ACTOR in group.values():body.free()

func conversation(body:ACTOR,id:String,scene:String,line:int,fps:int)->Array:
	var early:=scene in ["road","wedding","janaka"]
	var row:Array=STORY.SCENES[scene][4][line] if early else kosala[scene][line]
	var clip:String=STORY.voice_key(scene,line) if early else row[2]
	var voice:Dictionary=voices[clip]
	var speaker:String=row[0].to_lower()
	var intent:String="" if early else row[4]
	var mood:="vow" if scene=="wedding" else ("loss" if intent=="grief" else "warm")
	var fallback:String=DIRECTION.GESTURES.get(intent,body.rest_clip)
	var frames:=[]
	var duration:=float(voice.seconds)
	body.stop()
	body.pose(body.rest_clip,.03,.0)
	body.face_acting.cue()
	for i in ceili((duration+.23)*fps):
		var t:=float(i)/fps
		var dt:=1./fps
		body.response.cue(id,scene,line,speaker,intent,t,voice)
		var take:=body.rest_clip
		if not early:
			take=body.response.delivery(fallback) if id==speaker else body.response.listen(take,true)
		verify(body.player.has_animation(take),"Missing gesture "+take)
		var length:=body.player.get_animation(take).length
		var at:=t
		if take!=body.rest_clip:
			at=length*body.response.delivery_phase(t/duration) if id==speaker else body.response.listen_time(length)
		body.acting(take,dt,at,t,voice if id==speaker else {},t,mood,Vector3(.39,1.53,1.64),take==body.rest_clip)
		var face=body.face_acting
		var mouth:=.0
		for j in range(1,15):
			var slot:int=face.mouth_slots[j]
			if slot>=0:mouth+=face.last[slot]
		if id!=speaker:
			verify(mouth<.002,"Listener spoke in "+scene)
			reaction_strength=maxf(reaction_strength,body.response.face_pose.length())
		var pose:=body.rig.get_bone_global_pose(body.head_index)
		verify(pose.is_finite() and is_finite(mouth),"Invalid pose in "+scene)
		maximum_turn=maxf(maximum_turn,body.response.neck_pose.length())
		if fps==30 or i%2==0:frames.append(body.response.face_pose)
		checked+=1
	return frames

func run()->void:
	voices=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	kosala=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala.json"))
	for path in [FILES.MOTION,FILES.DIALOGUE,FILES.ROAD_STRIDE,FILES.ROAD_QUESTION]:cache[path]=load(path)
	for fps in [30,60]:
		companions(fps)
		hold(fps)
	for id:String in DIALOGUE:
		var body:=cast(id)
		eye_contact(body,id)
		if id=="sita":
			for fps in [30,60]:pursuit(body,fps)
		if body.controlled:
			for fps in [30,60]:
				pivots(body,fps)
				movement(body,fps)
				shots(body,fps)
		for entry:Array in DIALOGUE[id]:
			var low:=conversation(body,id,entry[0],entry[1],30)
			var high:=conversation(body,id,entry[0],entry[1],60)
			for i in mini(low.size(),high.size()):
				expression_delta=maxf(expression_delta,low[i].distance_to(high[i]))
		body.free()
	verify(reaction_strength>.29 and maximum_turn>.157,"Missing listener reaction")
	verify(expression_delta<.08,"Frame rate changed facial accents")
	verify(garment_swing>.08 and garment_swing<.46,"Missing or unstable silk motion")
	if errors:printerr(issues)
	print("Samples ",checked,", failures ",errors,", max reload step at 60 Hz ",wrist_step,
		" m, 30/60 accent delta ",expression_delta,", max listening response ",reaction_strength,
		", companion steps/s ",companion_cadence,", silk peak in radians ",garment_swing,
		", max pivot foot drift ",worst_plant,", eye error in degrees ",rad_to_deg(maximum_error))
	quit(1 if errors else 0)
