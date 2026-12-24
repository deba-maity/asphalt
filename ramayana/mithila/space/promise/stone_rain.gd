extends RefCounted

# The three passages across the clearing are local to the second story
# checkpoint. Each stone can independently hit a brother, the split tree,
# an arrow or the ground. All motion uses the existing 120 Hz combat clock.
const ARROW=preload("res://scripts/arrow.gd")
const COUNT:=4
const START:=0
const LIFT:=1
const AIR:=2
const STEP:=3
const STAGES:=[
	["shoulder","high","low","friend","fan","pair"],
	["high","fan","cross","friend","fork","skimmer"],
	["pair","fork","hail","cross","skimmer","curtain"]]
# Two optional formations. The story keeps its original three crossings.
const TRIALS:={
	"partners":["friend","shoulder","fan","friend","high","fork","pair","curtain"],
	"downpour":["cross","fan","pair","fork","skimmer","hail","cross","curtain"]}
const SPOTS:=[Vector3(.0,.0,45.11),Vector3(4.79,.0,47.47),Vector3(-4.98,.0,48.31)]
const NAMES:=["At the ridge","Above the pool","The open flank"]
const DIRT:=Color("282017")
class Incoming:
	var node:MeshInstance3D
	var shadow:MeshInstance3D
	var active:=false
	var to_friend:=false
	var decoy:=false
	var low:=false
	var start:=Vector3.ZERO
	var contact:=Vector3.ZERO
	var pos:=Vector3.ZERO
	var t:=.0
	var duration:=.0
	var stop:=INF
	var size:=.232
	var serial:=0

	func arc(time:float) -> Vector3:
		var u:=clampf(time/duration,.0,1.)
		var gravity:float=4.905*duration*duration
		return start.lerp(contact,u)+Vector3.UP*(gravity*u*(1.-u))

	func ready_at(point:Vector3) -> float:
		var hi:=minf(duration,stop)-t
		if hi<=.0:return -1.
		var lo:=.0
		for i in 13:
			var mid:float=(hi+lo)*.5
			var gap:=arc(t+mid)-point+Vector3.UP*(4.905*mid*mid)
			if gap.length()>43.*mid:lo=mid
			else:hi=mid
		var d:=arc(t+hi)-point+Vector3.UP*(4.905*hi*hi)
		return hi if d.length()<=43.*hi+.211 else -1.

	func show_at(p:Vector3,dt:float) -> void:
		pos=p
		node.visible=true
		node.rotate_x(-4.173*dt)
		node.rotate_z(1.348*dt)
		node.position=p-node.basis*node.get_aabb().get_center()
		shadow.visible=true
		shadow.position=Vector3(p.x+.177*p.y,.032,p.z-.37*p.y)
		shadow.scale=Vector3.ONE*clampf(.522+.138*p.y,.52,1.25)

	func remove() -> void:
		active=false
		node.hide()
		shadow.hide()

var trial:=""
var rescued:=0
var support:=true
var enabled:=false
var active:=false
var stage:=0
var wave:=0
var path:=0
var kind:=""
var relay:=START
var age:=.0
var tell:=.0
var duration:=.0
var delay:=.0
var stones:Array[Incoming]=[]
var player_target:Incoming
var helper_target:Incoming
var helper:Node3D
var helper_origin:=Vector3.ZERO
var helper_end:=Vector3.ZERO
var helper_time:=.0
var helper_flight:=-1.
var helper_spent:=false
var rank:=0
var strikes:=0
var companions:=0
var moving:=0
var chipped:=0
var hit:=false
var last_hit:=""
var token:=0
var row_broken:=0
var target_hit:=-1
var aim_latched:=false
var from:=Vector3.ZERO
var next_point:=Vector3.ZERO
var partner:=Vector3.ZERO
var partner_to:=Vector3.ZERO
var rain_state:Dictionary={}

func configure(save:Dictionary,current_leg:int,goal:String) -> void:
	trial=goal if TRIALS.has(goal) else ""
	enabled=not trial.is_empty() or (goal=="" and (current_leg<2 or current_leg==2 and save.has("showers")))
	if not enabled or current_leg!=2:return
	rain_state=save.get("showers",{}).duplicate(true)
	stage=clampi(int(rain_state.get("stage",0)),0,STAGES.size())
	path=clampi(int(rain_state.get("side",0)),-1,1)
	strikes=int(rain_state.get("caught",0))
	companions=int(rain_state.get("together",0))
	moving=int(rain_state.get("evaded",0))
	chipped=int(rain_state.get("sheltered",0))
	token=clampi(int(rain_state.get("arrow",0)),0,1)

func formation() -> Array:
	return STAGES[stage] if trial.is_empty() else TRIALS[trial]

func call_partner(w) -> void:
	if not active or relay==START or token<=0 or helper_flight>=.0:return
	support=not support
	w.toast("Lakshmana will cover you." if support else "Lakshmana will hold his arrow.",.92)

func data() -> Dictionary:
	return {"stage":stage,"side":path,"caught":strikes,"together":companions,"evaded":moving,"sheltered":chipped,"arrow":token}

func create(w) -> void:
	if not stones.is_empty():return
	var disc:=CylinderMesh.new()
	disc.height=.002
	disc.bottom_radius=.457
	disc.top_radius=.457
	disc.radial_segments=12
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(DIRT,.446)
	for i in COUNT:
		var p:=Incoming.new()
		p.node=w.district.object("Rock",Vector3.ZERO)
		p.node.scale=Vector3(.343,.346,.323)
		p.shadow=MeshInstance3D.new()
		p.shadow.mesh=disc
		p.shadow.material_override=mat
		p.shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.district.root.add_child(p.shadow)
		p.remove()
		stones.append(p)
	helper=ARROW.new()
	w.district.root.add_child(helper)
	helper.get_child(0).material_override=w.archery.shaft_ink
	helper.hide()

func clear() -> void:
	for p in stones:p.remove()
	if helper:helper.hide()
	helper_flight=-1.
	helper_target=null
	player_target=null
	target_hit=-1
	aim_latched=false
	active=false

func enter(w) -> bool:
	clear()
	if w.leg!=2 or not enabled or stage>=STAGES.size():return false
	create(w)
	var anchor:Dictionary=w.current_checkpoint.get("showers",data())
	stage=int(anchor.stage)
	path=int(anchor.side)
	support=trial!="partners"
	rescued=0
	strikes=int(anchor.caught)
	companions=int(anchor.together)
	moving=int(anchor.evaded)
	chipped=int(anchor.sheltered)
	token=int(anchor.arrow)
	wave=0
	rank=0
	active=true
	hit=false
	age=.0
	relay=START
	w.battle.set_phase("flank")
	w.battle.hp=3
	w.battle.protect=false
	w.foe.position=location(w,stage)
	partner=Vector3(-4.61,.0,63.38) if stage==0 else hold_position(stage-1,1.)
	partner_to=partner
	w.brother.position=partner
	match stage:
		0:w.say("Lakshmana","Give me a side. I can reach her if you keep the stones off me.",4.17)
		1:w.say("Lakshmana","She’s moving along the water. Shall I stay on this bank?",3.29)
		2:w.say("Lakshmana","One more crossing. I’ll watch the space above you.",3.46)
	w.focus_locked=true
	return true

func location(w,index:int) -> Vector3:
	var p:Vector3=SPOTS[index]
	p.x*=w.battle.first_side
	return p

func hold_position(index:int,portion:float) -> Vector3:
	var z:float=[62.38,59.287,56.403][index]
	var x:float=4.88*path
	return Vector3(x,.0,z-1.191*portion)

func choose(which:int) -> void:
	if relay!=START:return
	path=clampi(which,-1,1)

func deploy(w) -> void:
	if path==0:path=-1 if w.at().x>=.0 else 1
	w.text_time=.0
	w.toast_clock=.0
	w.steer_to.clear()
	w.interact_lock=.13
	w.battle.set_phase("barrage")
	w.focus_locked=true
	# Lakshmana can help most on the short bank. From the longer bank
	# he has a view of both sides of the pool and calls the warning early.
	var same_bank:bool=w.foe.position.x*path>0.
	if same_bank and stage>0:token=1
	partner_to=hold_position(stage,.0)
	prepare_wave(w)

func timing(w) -> float:
	var longer:=1.527 if w.battle.patient else 1.
	return longer*(1.162 if w.touch else 1.)

func prepare_wave(w) -> void:
	age=.0
	relay=LIFT
	hit=false
	helper_spent=false
	row_broken=0
	kind=formation()[wave]
	var cautioned:bool=w.foe.position.x*path<=.0
	tell=(1.143+.198*float(cautioned)+(.254 if wave==0 else .0))*timing(w)
	duration=(1.26-.077*stage)*timing(w)
	if kind in ["fork","cross","pair","curtain"]:duration*=1.147
	if kind=="skimmer":duration*=.817
	w.battle.protect=kind in ["friend","fork","curtain"]
	if wave==0 or kind in ["friend","pair","curtain","fork"]:w.clearing.sound_step(path)
	if kind=="friend":w.say("Lakshmana","Over here!",1.174)
	if kind=="low" or kind=="skimmer":w.clearing.disturb(w.foe.position,.0,1.45)

func pose(w) -> void:
	if not active or relay!=LIFT:return
	w.flight.put_stone(w.clearing.hand())

func pitch(w,p:Incoming,point:Vector3,time:float,friend:=false,decoy:=false) -> void:
	p.serial+=1
	p.to_friend=friend
	p.decoy=decoy
	p.start=w.clearing.hand()
	p.contact=point
	p.duration=maxf(.58,time)
	p.stop=w.field.reach_cover(p.start,p.contact)*p.duration
	p.active=true
	p.t=.0
	p.low=point.y<.68
	p.size=.192 if decoy else .262
	p.node.scale=Vector3(1.39,1.37,1.231)*p.size
	p.show_at(p.start,.0)

func cast_shower(w) -> void:
	relay=AIR
	age=.0
	w.flight.end_stone()
	w.fx("promise-flight",-8.,.714+wave*.044)
	var origin:Vector3=w.hero.position
	origin.y=.0
	var centre:=origin+Vector3.UP*1.151
	var high:=origin+Vector3.UP*1.852
	var low:=origin+Vector3.UP*.238
	var companion:Vector3=w.brother.position+Vector3.UP*1.15
	match kind:
		"high":pitch(w,stones[0],high,duration)
		"low":pitch(w,stones[0],low,duration)
		"friend":pitch(w,stones[0],companion,duration,true)
		"fan","hail":
			pitch(w,stones[0],centre,duration)
			pitch(w,stones[1],centre+Vector3.LEFT*1.783,duration*.95,false,true)
			pitch(w,stones[2],centre+Vector3.RIGHT*1.851,duration*1.069,false,true)
			if kind=="hail":pitch(w,stones[3],origin+Vector3(.0,1.906,-1.691),duration*.76,false,true)
		"cross":
			pitch(w,stones[0],high,duration*.798)
			pitch(w,stones[1],low,duration*1.186)
		"fork":
			pitch(w,stones[0],companion,duration*.841,true)
			pitch(w,stones[1],centre,duration*1.226)
		"pair":
			pitch(w,stones[0],centre,duration*.816)
			pitch(w,stones[1],centre,duration*1.231)
		"skimmer":
			pitch(w,stones[0],low,duration)
			pitch(w,stones[1],low+Vector3.LEFT*1.231,duration*.921,false,true)
			pitch(w,stones[2],low+Vector3.RIGHT*1.38,duration*1.103,false,true)
		"curtain":
			pitch(w,stones[0],companion,duration*.847,true)
			pitch(w,stones[1],centre,duration*1.271)
			pitch(w,stones[2],centre+Vector3.LEFT*1.723,duration*1.311,false,true)
			pitch(w,stones[3],centre+Vector3.RIGHT*1.723,duration*1.311,false,true)
		_:pitch(w,stones[0],centre,duration)
	if aim_latched:
		aim_latched=false
		w.cancel_draw()
		loose(w,Vector2.INF,true)

func danger(w,p:Incoming) -> bool:
	if not p.active or p.stop<p.duration:return false
	if p.to_friend:return true
	var here:Vector3=w.hero.position
	here.y=.0
	return p.contact.distance_squared_to(here+Vector3.UP*p.contact.y)<1.622

func lock_on(w,point:=Vector2.INF) -> Incoming:
	var picked:Incoming
	var best:=INF
	for p in stones:
		if not p.active:continue
		var cost:=p.duration-p.t
		if point.is_finite():
			if not w.facing(p.pos):continue
			cost=w.project(p.pos).distance_to(point)
		else:
			if p.to_friend:cost-=2.2
			if p.decoy:cost+=1.132
			if p.stop<p.duration:cost+=1.658
			if not danger(w,p):cost+=.651
			if helper_target==p:cost+=1.52
		if cost<best:
			best=cost
			picked=p
	return picked

func look(w) -> Vector3:
	var picked:Incoming=lock_on(w) if relay==AIR else null
	if picked:return picked.pos
	return w.clearing.hand() if relay==LIFT else w.foe.position+Vector3.UP*2.06

func loose(w,point:Vector2,full:bool) -> void:
	if relay==LIFT:
		if tell-age<=.274:
			aim_latched=true
			w.draw_start=w.clock-.42
			w.drawing=true
		else:w.toast("Wait for the stones to leave her hand.",.762)
		return
	if relay!=AIR:return
	var p:=lock_on(w,point)
	if p==null:return
	var mark:Vector3=p.pos
	if not w.facing(mark):
		w.face_threat()
		w.toast("Turn towards the stones.",.86)
		return
	var radius:float=maxf(39.,w.size.y*(.104 if w.touch else .073))*w.director.profile.aim_assist
	var aligned:bool=not point.is_finite() or w.project(mark).distance_to(point)<radius*(1.247 if full else 1.)
	w.pose_release(mark)
	var origin:Vector3=w.archery.bow.to_global(w.archery.bow.nock)
	var until:=p.ready_at(origin) if aligned else -1.
	if until>.0:
		mark=p.arc(p.t+until)
		player_target=p
		target_hit=p.serial
	elif point.is_finite():
		mark=w.view.camera.global_position+w.view.camera.project_ray_normal(point*Vector2(w.view.viewport.size)/w.size)*21.
	w.flight.release(origin,mark,"rain" if until>.0 else "miss",full)
	if until>.0 and w.flight.purpose=="rain":
		w.flight.lifetime=until
		w.flight.set_arrow(.0)
	w.battle.counters.shots+=1
	w.fx("loose",-7.81)

func burst(w,p:Incoming,charged:bool,ally:bool) -> void:
	if not p.active:return
	var contact:=p.pos
	p.remove()
	w.clearing.scatter(contact)
	w.fx("promise-peg",-8.3,1.12)
	if not ally and p.to_friend:rescued+=1
	if ally:companions+=1
	else:strikes+=1
	if charged:
		for pebble in stones:
			if pebble.active and pebble.pos.distance_squared_to(contact)<4.315:
				if pebble.to_friend:rescued+=1
				pebble.remove()
				strikes+=1
				row_broken+=1
	if not ally and p.to_friend:
		token=1
		w.toast("Lakshmana has your back on the next throw." if support else "Call Lakshmana when you need cover.",1.732)
	elif row_broken>0:w.toast("Your shot broke through the cluster.",1.32)

func answer(w,mark:Vector3) -> void:
	if player_target and player_target.active and player_target.serial==target_hit and player_target.pos.distance_squared_to(mark)<.481:
		burst(w,player_target,w.flight.charged,false)
	player_target=null

func brother_shot(w,dt:float) -> void:
	if helper_flight<.0:
		if not support or token==0 or age<.24 or helper_spent:return
		for p in stones:
			if not danger(w,p) or p.to_friend or (p==player_target and w.flight.lifetime>.0):continue
			helper_origin=w.brother.palm(false)
			var travel:=p.ready_at(helper_origin)
			if travel<=.0:continue
			var aim:=p.arc(p.t+travel)
			if w.field.blocked_by_tree(helper_origin,aim):continue
			helper_end=aim
			helper_flight=travel
			helper_time=.0
			helper_target=p
			helper_spent=true
			token=0
			support=trial!="partners"
			helper.show()
			w.fx("loose",-12.,1.29)
			break
	if helper_flight<.0:return
	helper_time+=dt
	var t:=clampf(helper_time/helper_flight,.0,1.)
	var lift:=Vector3.UP*(4.905*helper_flight*helper_flight)
	var tip:Vector3=helper_origin.lerp(helper_end,t)+lift*(t*(1.-t))
	var axis:Vector3=(helper_end-helper_origin+lift*(1.-2.*t)).normalized()
	helper.align_from(tip-axis*ARROW.LENGTH,axis)
	if t>=1.:
		helper.hide()
		helper_flight=-1.
		if helper_target and helper_target.active and helper_target.pos.distance_squared_to(helper_end)<.51:
			burst(w,helper_target,false,true)
		helper_target=null

func impact(w,p:Incoming,cause:String) -> void:
	var spot:=p.pos
	p.remove()
	w.clearing.scatter(spot)
	w.flight.marks.leave_rock(spot,p.contact-p.start)
	if cause=="cover":
		chipped+=1
		if w.field.remaining>0:w.clearing.chop(false)
		return
	if cause=="":
		if not p.decoy:moving+=1
		w.fx("stone-step",-14.,.88)
		return
	# Only one wound per handful. The other trajectories keep flying.
	if hit:return
	hit=true
	w.battle.hp-=1
	w.battle.counters.hits+=1
	w.hurt_at=w.clock
	w.cancel_draw()
	w.fx("promise-tumble",-8.,.9)
	last_hit=cause
	w.toast(cause,1.82)
	if w.battle.hp<=0:
		w.battle.retries+=1
		w.battle.cause=cause
		w.flight.clear()
		w.hero.stop()
		clear()
		w.battle.set_phase("down")

func advance_rock(w,p:Incoming,dt:float) -> void:
	var prior:=p.pos
	p.t=minf(p.duration,p.t+dt)
	var here:=p.arc(minf(p.stop,p.t))
	p.show_at(here,dt)
	if p.t>=p.stop:
		impact(w,p,"cover")
		return
	var man=w.brother if p.to_friend else w.hero
	var low:float=.0 if p.to_friend else man.mobility.low
	var feet:Vector3=man.position+Vector3.UP*.213
	var head:Vector3=man.position+Vector3.UP*(1.762-.558*low)
	var near:PackedVector3Array=Geometry3D.get_closest_points_between_segments(feet,head,prior,here)
	var safe:bool=not p.to_friend and man.rolling and not man.short_step and man.roll_age>.124 and man.roll_age<.56
	if not safe and near[0].distance_squared_to(near[1])<pow(.188+p.size,2.):
		var report:="Step clear after the throw or intercept it."
		if p.to_friend:report="A stone got through to Lakshmana. Break his first."
		elif p.low:report="The low stone caught your ankle. Jump just before it arrives."
		elif p.contact.y>1.7:report="Duck under the high stone or shoot it."
		impact(w,p,report)
	elif p.t>=p.duration:
		p.show_at(Vector3(here.x,.147,here.z),.0)
		impact(w,p,"")

func wave_done(w) -> void:
	if not hit:rank+=1
	else:rank=0
	wave+=1
	if wave>=formation().size():
		if not trial.is_empty():
			clear()
			w.cancel_draw()
			w.flight.clear()
			w.battle.set_phase("trial_end")
			return
		stage+=1
		w.checkpoint_pos=w.at() if w.field.clear_floor(w.at()) else Vector2(.0,66.)
		w.checkpoint()
		clear()
		w.cancel_draw()
		w.flight.clear()
		if stage==STAGES.size():
			w.battle.reset()
			w.say("Lakshmana","I’m through. The next stone is coming your way.",2.83)
		else:enter(w)
		return
	from=w.foe.position
	var sign_x:=1. if (wave+stage)%2==0 else -1.
	next_point=location(w,stage)+Vector3(sign_x*1.931,.0,.415*sin(wave*1.371))
	partner_to=hold_position(stage,float(wave)/formation().size())
	delay=.57 if not hit else 1.23
	age=.0
	relay=STEP

func tick(w,dt:float) -> void:
	if not active or relay==START:return
	age+=dt
	if relay==LIFT:
		if age>=tell:cast_shower(w)
	elif relay==STEP:
		w.foe.position=from.lerp(next_point,smoothstep(.0,delay,age))
		if age>=delay:prepare_wave(w)
	elif relay==AIR:
		brother_shot(w,dt)
		var alive:=false
		for p:Incoming in stones:
			if not p.active:continue
			advance_rock(w,p,dt)
			if not active:return
			alive=alive or p.active
		if not alive and w.flight.lifetime<.0 and helper_flight<.0:wave_done(w)

func hint() -> String:
	if relay==START and trial=="partners":return "Pick a bank. Protect Lakshmana, then call him to cover you."
	if relay==START and trial=="downpour":return "Pick a bank. Protect both brothers for eight throws."
	if relay==START:return "Send Lakshmana left or right. The nearer bank gives him a covering shot."
	if relay==STEP and not support and token>0:return "Call for cover to let Lakshmana take the next shot."
	if relay==STEP:return "Change position before the next throw."
	match kind:
		"low","skimmer":return "Ankle height. Jump or shoot the low stone."
		"high":return "High throw. Duck or intercept."
		"friend":return "Shoot the one aimed at Lakshmana."
		"pair":return "Two on one line. Move sideways after release."
		"fork","curtain":return "Protect Lakshmana first, then clear your own line."
		"cross":return "High, then low. Move aside or counter both."
		"fan","hail":return "A spreading volley. Draw fully to break the cluster."
		_:return "Step clear, take cover or intercept the stone."

func cues(w,g) -> void:
	var x:float=w.size.x*.5
	var wide:=minf(w.size.x-686.,387.)
	if wide>110.:
		g.strip(Rect2(x-wide*.5,25.,wide,74.))
		var total:=formation().size()
		var title:String=NAMES[stage]+"    ·    %d / %d"%[mini(wave+1,total),total]
		if not trial.is_empty():title=w.director.mithila_goal.tally(w)
		g.text_ink(title,Vector2(x,55.),19,g.CREAM,wide-12.,true)
		var y:=78.
		var step:=216./total
		for i in total:
			var start:=Vector2(x-106.+i*step,y)
			g.draw_line(start,start+Vector2(step-7.,.0),g.MINT if i<wave else g.MUTED,4.)
		if token>0:g.diamond(Vector2(x+126.,y),7.,g.GOLD)
	if relay==START:
		for i in [-1,1]:
			var mark:=Vector3(i*4.88,.924,62.38-stage*3.)
			if w.facing(mark):g.diamond(w.project(mark),14. if i==path else 9.,g.GOLD)
	elif relay==LIFT:
		g.reticle(look(w),35.,g.COPPER,clampf(age/tell,.0,1.))
	elif relay==AIR:
		var lead:=lock_on(w)
		for p:Incoming in stones:
			if not p.active:continue
			var danger_colour:Color=g.GOLD if p.to_friend else g.MINT if p==lead else g.CREAM
			g.reticle(p.pos,26. if p==lead else 16.,danger_colour,1.-p.t/p.duration)
			if w.facing(p.pos) and p.to_friend:
				g.text_ink("Lakshmana",w.project(p.pos)+Vector2(.0,-33.),16,g.GOLD,138.,true)
