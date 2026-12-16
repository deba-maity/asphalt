extends RefCounted
# Performance sites encountered on foot. Each entry specifies a place and an action.
# The score is Sa, Re, Ga, Pa. A reflected banner has an observation point and an
# emblem on the far bank. Each flame is a wick that remains lit after departure.
const LOW=[
	[-17,54,"ear"],[-28,69,"ear"]]
const HEAR=[
	[12,-39,"song",[0,2,1]],[-6,-27,"song",[2,1,3,0]],[-35,-34,"song",[0,2,1,3]]]
const GARDENS={
	1:[[-4,36,"mirror",[-11,36,3]],[-26,36,"mirror",[-33,36,3]]],
	3:[[40,36,"mirror",[33,36,0]],[19,12,"mirror",[11,12,0]]],
	4:[[-3,-12,"mirror",[-11,-12,2]],[-19,12,"mirror",[-11,12,2]]],
	5:[[-41,-36,"mirror",[-33,-36,1]],[-4,-36,"mirror",[-11,-36,1]]]
}
const TITLES={"ear":"The distant drummer","song":"Footsteps on the river","dance":"A dance for the city","wheel":"The gardeners’ wheels","mirror":"The banners in the pool","light":"Follow the flame","petals":"The wedding flowers","voice":"The homecoming song"}
const ORDERS={"ear":"Trace the drum through the trees","song":"Follow the piper’s call","dance":"Bring the dancers into step","wheel":"Set the channel wheel","mirror":"Read the colours in the water","light":"Pass the flame to the next lamp","petals":"Gather flowers from the shaded urns","voice":"Answer the wedding party"}
const VERBS={"ear":"Listen","song":"Answer","dance":"Join in","wheel":"Turn","mirror":"Read","light":"Light","petals":"Gather","voice":"Play"}
const NOTES=["Sa","Re","Ga","Pa"]
const NAMES=["Sun","Leaf","Lotus","River"]
const DYES=[Color("ffc35f"),Color("94d091"),Color("ff8e9d"),Color("6dcfea")]
const OFFSETS=[Vector2(-1.17,-1.17),Vector2(1.17,-1.17),Vector2(1.17,1.17),Vector2(-1.17,1.17)]
const EMBER=preload("res://mithila/space/promise/glow.gdshader")
const HALO=preload("res://mithila/space/promise/mark.gdshader")
const TRACK=preload("res://mithila/space/promise/markings.gd")
var walk
var quarter
var view
var plan: Array=[]
var stop:=0
var action_type:=""
var origin:=Vector2.ZERO
var group: Node3D
var vase: MeshInstance3D
var wheel: MeshInstance3D
var clocks:=.0
var mode:="off"
var steps:=0
var score: Array=[]
var sample:=-1
var drum:=.0
var beat:=0
var glow:=.0
var cue:=-1
var seen:=-1
var answer:=-1
var tune_clock:=.0
var call_time:=-10.
var call_rate:=1.
var call_number:=0
var last_note:=0
# Audible attacks in the clip recorded by foley.py, twice per movement.
const STROKES:=[.0,.335,.79,1.22]
var emission: Array=[]
var laid: Dictionary={}
var mistakes:=0
var state: Dictionary={}
var visitor
var choice:=-1
var fill:=0.
var ghost:=.0
var approach:=0.
var light_time:=.0
var age:=.0
var look:=Vector2.ZERO
var plus:=0.
var moves:=0
var open_lights: Array=[]
var assistant_time:=0.
var pass_score: Array=[]
var stage_name:=""
var version:=0
var desired:=0.
var wet:=.0
var speed:=1.
var motion:=""
var shout: AudioStreamPlayer2D
var icons:=TRACK.new()
var held:=false
var performance:=preload("res://mithila/space/promise/business.gd").new()

func connect_world(owner,prior: Dictionary) -> void:
	walk=owner
	quarter=walk.district
	view=walk.view
	state=prior.get("rounds",{}).duplicate(true) if prior.get("area","")==walk.area else {}
	shout=AudioStreamPlayer2D.new()
	shout.max_distance=1500.
	shout.panning_strength=1.25
	walk.add_child(shout)
	icons.install(walk)
	performance.setup(walk)

func stops() -> Array:
	match walk.area:
		"ford":
			match walk.leg:
				1:return LOW
				4:
					var west: bool=walk.chosen.get("ford","rope1")=="rope1"
					return [[-42 if west else 43,17,"song",[0,2,1]]]
				6:return [[-33,21,"wheel"],[-17,9,"wheel"],[8,21,"wheel"],[24,12,"wheel"]]
				8:return HEAR
		"city":
			var sign_x:=1 if walk.chosen.get("city","rope3")=="weave1" else -1
			match walk.leg:
				2:return [[sign_x*22,71,"dance",[0,2,1,3]],[0,48,"dance",[2,1,0,3]]]
				4:return [[44,24,"wheel"],[0,24,"wheel"],[-22,0,"wheel"],[-44,24,"wheel"]]
				7:return [[44,-48,"dance",[0,1,2,3,1]],[-22,-48,"dance",[2,0,1,3,2]],[0,-26,"dance",[1,2,0,2,3]]]
		"court":
			if GARDENS.has(walk.leg):return GARDENS[walk.leg]
			if walk.leg==2:return [[-44,23,"wheel"],[-22,24,"wheel"],[0,49,"wheel"]]
			if walk.leg==6:return [[-22,-72,"voice",[3,0,2,1]],[22,-72,"voice",[0,1,3,2,1]]]
		"vigil":
			match walk.leg:
				2:return [[-22,-54,"petals"],[0,-29,"petals"],[22,-48,"petals"],[44,-48,"petals"]]
				3:return [[44,-30,"light"],[22,-30,"light"],[0,-6,"light"],[-22,-6,"light"]]
				5:return [[22,42,"light"],[44,54,"light"],[0,54,"light"]]
				6:return [[-22,72,"voice",[0,2,1,3]],[-44,72,"voice",[1,3,2,1,0]]]
				7:return [[-44,42,"light"],[-22,42,"light"],[-44,18,"light"],[-22,18,"light"]]
				8:return [[0,-6,"light"],[0,18,"light"],[22,18,"light"],[44,18,"light"]]
				11:return [[-44,-72,"petals"],[-22,-48,"petals"],[0,-72,"petals"],[22,-72,"petals"]]
	return []

func refresh() -> bool:
	mode="off"
	if group: group.queue_free()
	group=null
	wheel=null
	emission.clear()
	tune_clock=0.
	sample=-1
	cue=-1
	steps=0
	seen=-1
	clocks=0.
	call_time=-10.
	call_number=0
	last_note=0
	drum=.6
	mistakes=0
	wet=0.
	age=.0
	held=false
	version+=1
	stage_name=str(walk.leg)
	plan=stops()
	stop=clampi(int(state.get(stage_name,0)),0,plan.size())
	icons.restore(state)
	if plan.is_empty() or stop>=plan.size():
		performance.route(self)
		return false
	var site: Array=plan[stop]
	action_type=site[2]
	origin=Vector2(site[0],site[1])
	if action_type=="light":
		var base_x: float=site[0]+(-3. if site[0]>=0 else 3.)
		origin=Vector2(site[0]+(-1.78 if base_x<site[0] else 1.78),site[1])
	var first: Vector2i=walk.paths.nearest(origin)
	if not walk.paths.can_stand(origin): origin=Vector2(first)*.5
	if action_type in ["song","dance","voice"]:
		score=site[3]
		origin=open_aisle(origin)
	if action_type=="mirror":
		var mark: Array=site[3]
		look=Vector2(mark[0],mark[1])
	if action_type=="wheel":
		desired=.56+fmod(float(stop)*1.33+.3*walk.leg,TAU-1.)
		speed=.89+.118*stop
	mode="search"
	group=Node3D.new()
	quarter.root.add_child(group)
	group.position=walk.place(origin)
	icons.setup(self)
	performance.route(self)
	walk.options=[item_at(origin,ORDERS[action_type])]
	return true

func open_aisle(request: Vector2) -> Vector2:
	for r in range(0,18):
		for j in (1 if r==0 else 12):
			var p:=request+Vector2.RIGHT.rotated(float(j)*TAU/12.)*float(r)*.5
			var fits:=true
			for a: Vector2 in OFFSETS:
				for d in [a,a*.5,a*1.27,Vector2(a.x,0),Vector2(0,a.y)]:
					if not walk.paths.can_stand(p+d):fits=false
			if fits:return p
	return request

func item_at(at: Vector2,command: String) -> Dictionary:
	return {"title":TITLES[action_type],"action":command,"scene":"","task":"","person":"","piece":"Ring","x":at.x,"z":at.y}

func label() -> String:
	if mode=="off":return ""
	if mode=="dance":return "Play it again"
	if mode=="offer":return "Continue"
	if mode=="valve":return "Set wheel"
	if mode=="mirror":return "Mark banner"
	return VERBS[action_type]

func dancing() -> bool:return mode=="dance"
func active() -> bool:return mode!="off"
func rooted() -> bool:return mode in ["valve","mirror"]
func music() -> bool:return action_type in ["ear","song","dance","voice"]
func need_compass() -> bool:return mode=="search" and music() and not walk.arrows and walk.distance>7.
func angle() -> float:return fposmod(clocks*speed,TAU)
func margin() -> float:return minf(.86,.44+mistakes*.11)
func aligned() -> bool:
	if mode=="mirror":return absf(mirror_error())<.157 or walk.arrows
	return absf(angle_difference(angle(),desired))<margin() or walk.arrows

func mirror_error() -> float:
	var delta: Vector2=look-walk.at()
	return angle_difference(view.yaw,atan2(-delta.x,-delta.y))

func hear() -> void:
	var offset: Vector2=origin-walk.at()
	var distance: float=offset.length()
	var side:=offset.normalized().rotated(view.yaw).x
	var f: float=clampf(1.-distance/57.,.0,1.)
	var dims: Vector2=walk.size
	shout.position=dims*.5+Vector2.RIGHT*side*minf(503.,dims.x*.41)
	var call: String="promise-drum" if action_type=="ear" or action_type=="dance" else "promise-reed"
	shout.stream=load("res://audio/"+call+".ogg")
	shout.pitch_scale=.995+.09*f
	shout.volume_db=-21.+12.*f
	shout.play()
	if call_time>=.0:call_number=(call_number+1)%6
	call_time=clocks
	call_rate=shout.pitch_scale
	glow=.92
	drum=4.02-1.77*f

func music_time(id:String)->float:
	if mode=="search":
		# The instrument cue speeds up as the traveller gets nearer.
		# Hold the rebound through a long silence, then prepare the hand
		# for the next attack without adding strokes in the gap.
		var elapsed:=maxf(.0,(clocks-call_time)*call_rate)
		if id in ["ketu","malini"]:
			# A call is three notes. Ketu sways over two calls, Malini
			# over three. Return to zero only where both loops meet.
			var lead:=clampf(drum*call_rate,.0,.188)
			if call_time<.0:return 7.32-lead
			var begin:=1.22*call_number
			if elapsed<1.032:return begin+elapsed
			return begin+1.22-lead
		return elapsed
	if mode=="dance" and id in ["ketu","malini"]:
		var k:=last_note%3
		var begin:=1.22*floorf(float(last_note%18)/3.)
		var amount:=clampf((clocks-tune_clock)/.55,.0,1.)
		if sample<0:amount=minf(amount,.81)
		return begin+lerpf(STROKES[k],STROKES[k+1],amount)
	return clocks

func interact() -> void:
	if mode=="off":return
	if mode=="offer":
		performance.ready(self)
		return
	if mode=="dance":
		listen()
		return
	if mode in ["mirror","valve"]:
		if aligned():
			steps+=1
			walk.tone(steps%4)
			if mode=="mirror" or steps>=2:complete()
			else:
				desired=fposmod(desired+2.74,TAU)
				speed+=.04
				walk.interact_lock=.2
		else:
			mistakes+=1
			walk.interact_lock=.19
			walk.message_for("Use Guide for a steady hand." if mistakes>1 else "Watch the gold mark, then try again.",2.8)
		return
	if walk.distance>walk.REACH:return
	approach=0.
	walk.interact_lock=.26
	walk.hero.stop()
	view.hold()
	view.resume_render()
	if action_type in ["ear","light","petals","wheel"]:
		if action_type=="ear":hear()
		performance.arrive(self)
	elif action_type=="mirror":
		mode="mirror"
		view.pitch=.22
		walk.target.action="Turn the view until the banner is centred"
		walk.toast_clock=0.
	else:
		mode="dance"
		icons.notes(self)
		listen()
		advance_note()
		walk.toast_clock=0.

func listen() -> void:
	sample=0
	tune_clock=.0
	cue=-1
	drum=.0
	beat=0

func advance_note() -> void:
	var index: int=score[steps]
	var place: Vector2=origin+OFFSETS[index]
	walk.options=[item_at(place,"Step on the notes in order")]
	walk.target_index=-1
	walk.update_target()
	version+=1

func answer_note(id: int) -> void:
	last_note+=1
	tune_clock=clocks
	sample=-1
	cue=id
	drum=.42
	walk.tone(id)
	if id==score[steps]:
		moves+=1
		steps+=1
		if steps>=score.size():
			complete()
		else:
			advance_note()
	else:
		mistakes+=1
		ghost=.89

func complete() -> void:
	var save: String=stage_name
	var s:=stop
	var cue_name:=action_type
	if cue_name=="light":
		var key: String=str(walk.leg)+"."+str(stop)
		var set_lamps: Dictionary=state.get("lights",{})
		set_lamps[key]=plan[stop].slice(0,2)
		state["lights"]=set_lamps
		walk.director.audio.effect("promise-kindle",-7.)
	elif cue_name=="wheel":
		walk.director.audio.effect("promise-stream",-11.)
	elif cue_name!="ear":walk.director.audio.effect("promise-arrival",-18.)
	state[save]=s+1
	walk.checkpoint_pos=walk.at()
	walk.choose_objective()
	walk.return_heading=atan2(walk.target_point.x-walk.at().x,walk.target_point.y-walk.at().y)
	walk.checkpoint()
	walk.interact_lock=.39
	if cue_name=="ear":walk.message_for("The drummer is closer. Listen for his call.",3.3)
	elif cue_name=="petals":walk.message_for("Flowers gathered   ·   "+str(s+1)+" of "+str(plan.size()))
	elif cue_name=="light":walk.message_for("The light passes on.",2.)
	else:walk.message_for("The "+TITLES[cue_name].to_lower().trim_prefix("the ")+"   ·   "+str(s+1)+" of "+str(plan.size()),2.8)
	walk.guide.refresh()

func tick(dt: float) -> void:
	performance.attach()
	if mode=="off":return
	age+=dt
	approach+=dt
	clocks+=dt
	drum-=dt
	glow=maxf(.0,glow-dt)
	ghost=maxf(.0,ghost-dt)
	if mode=="search" and music() and drum<=0.:hear()
	if mode=="dance":
		var at: Vector2=walk.at()-origin
		if at.length()>4.6:
			back_out()
			return
		var touch:=-1
		for i in 4:
			if at.distance_to(OFFSETS[i])<.813:touch=i
		if touch<0:seen=-1
		elif touch!=seen and walk.hero.travelling:
			seen=touch
			answer_note(touch)
			if mode!="dance":return
		if sample>=0 and drum<=0.:
			cue=score[sample]
			last_note=sample
			tune_clock=clocks
			walk.tone(cue,-12.)
			sample+=1
			drum=.55
			if sample>=score.size():sample=-1
		if drum<=0.:cue=-1
	if action_type=="wheel" and wheel:
		wheel.rotation.z=-angle() if mode=="valve" else -.1*clocks
	icons.tick(self,dt)

func back_out() -> void:
	if mode not in ["valve","dance","mirror"]:return
	walk.choose_objective()
	walk.interact_lock=.23
	walk.message_for("Return to finish this part whenever you’re ready.")

func camera(dt: float) -> bool:
	if mode=="dance":
		var axis:=Vector3(sin(view.yaw),0.,cos(view.yaw))
		var point: Vector3=walk.place(origin)+Vector3.UP*.31+axis*.43
		var eye: Vector3=point+axis*3.12+Vector3.UP*7.81
		view.frame(eye,point,46.,dt,false,false)
		return true
	if mode=="mirror":
		view.orbit_input(dt)
		var point: Vector3=walk.hero.position+Vector3.UP*1.53
		var fwd:=Vector3(-sin(view.yaw),-.160,-cos(view.yaw))
		view.frame(point+fwd*.47,point+fwd*5.0,53.,dt,false,false)
		return true
	if mode in ["valve","offer"]:
		performance.camera(dt,mode=="valve")
		return true
	return false

func overlay(g: Control) -> void:
	var size: Vector2=g.size
	var middle:=size.x*.5
	var panel_color:=Color("0c211ff0")
	if mode=="search":
		if need_compass():
			var relative: Vector2=(origin-walk.at()).normalized().rotated(view.yaw)
			# Keep the sight line clear when control returns to the player.
			# Match the group of Guide, Map and Pause buttons in guide.gd.
			var dock:=Vector2(size.x-376.,107. if walk.touch else 84.)
			g.strip(Rect2(dock,Vector2(352.,108.)))
			var center:=dock+Vector2(55.,54.)
			var angle_t:=atan2(relative.y,relative.x)
			var strength: float=.14+.86*(1.-minf(1.,walk.distance/57.))
			g.draw_circle(center,43.,panel_color)
			g.draw_arc(center,40.,0.,TAU,46,Color("966845"),1.6,true)
			for k in 3:
				var r:=14.+float(k)*8.
				g.draw_arc(center,r,angle_t-.88,angle_t+.88,14,Color(g.GOLD,.41+strength*.30+glow*.27),3.,true)
			var pointer:=center+relative*39.
			g.diamond(pointer,7.+glow*3.,g.GOLD)
			g.draw_circle(center,4.,g.MINT)
			var label_text: String=("Drum" if action_type in ["ear","dance"] else "Reed pipe")
			g.draw_line(dock+Vector2(110.,21.),dock+Vector2(110.,87.),Color("b2996263"),1.)
			g.text_ink(label_text+"  ·  "+("near" if strength>.69 else "distant"),dock+Vector2(129.,46.),19,g.GOLD,213.)
			g.text_ink("Follow the pulse",dock+Vector2(129.,75.),18,g.CREAM,213.)
		if action_type=="mirror" and walk.distance<=10.:
			g.text_ink("Look across the water",Vector2(middle,161),19,g.GOLD,350,true)
		return
	if mode=="dance":
		for k in 4:
			var p: Vector3=walk.place(origin+OFFSETS[k])+Vector3.UP*.25
			if view.camera.is_position_behind(p):continue
			var pos: Vector2=g.projected(p)
			var hot: bool=k==cue
			var target: bool=k==score[steps] and (walk.arrows or mistakes>1)
			if hot or target:g.draw_arc(pos,38.,0,TAU,30,DYES[k],3.8,true)
			g.draw_circle(pos,22.,panel_color)
			g.text_ink(NOTES[k],pos+Vector2(0.,7),19,DYES[k],45,true)
		var width:=score.size()*63.+40.
		var mid:=size.y-96.
		g.draw_rect(Rect2(middle-width*.5,mid-27,width,86.),panel_color)
		for i in score.size():
			var id: int=score[i]
			var x: float=middle-width*.5+51.+i*63.
			var colour: Color=DYES[id]
			if i<steps:colour=g.MINT
			if i==steps:g.draw_rect(Rect2(x-27,mid-20,54,37),colour,false,1.9)
			g.text_ink(NOTES[id] if i>=steps else "✓",Vector2(x,mid+7),21,colour,54,true)
		var copy: String="Step on the notes in order." if ghost<=0. else "Try "+NOTES[score[steps]]+" next."
		g.text_ink(copy,Vector2(middle,mid+42),17,g.CREAM,width-7,true)
		return
	if mode=="valve":
		var screen_hero: Vector2=view.camera.unproject_position(walk.hero.position+Vector3.UP*1.18)
		var side:=signf(screen_hero.x-float(view.target_pixels.x)*.5)
		var c:=Vector2(middle-side*size.y*.085,size.y*.504)
		var r:=minf(size.y*.212,157.)
		g.draw_arc(c,r,0.,TAU,96,panel_color,16.,true)
		g.draw_arc(c,r,desired-margin(),desired+margin(),32,g.GOLD,13.,true)
		var pos:=c+Vector2.RIGHT.rotated(angle())*r
		g.diamond(pos,20.,g.MINT if aligned() else g.CREAM)
		for i in 2:g.diamond(Vector2(c.x-16.+32.*i,c.y-r-35.),9.,g.MINT if steps>i else g.CREAM,i<steps)
	elif mode=="mirror":
		var c:=Vector2(middle,size.y*.44)
		var direction:=mirror_error()
		g.draw_arc(c,40.,.0,TAU,60,panel_color,5.,true)
		g.draw_arc(c,40.,.0,TAU,60,g.MINT if aligned() else g.GOLD,2.4,true)
		g.draw_circle(c,3.,g.CREAM)
		if not aligned():
			var sign_x: float=-signf(direction)
			var end:=c+Vector2(sign_x*80.,0.)
			g.draw_colored_polygon(PackedVector2Array([end,end+Vector2(-sign_x*14.,9.),end+Vector2(-sign_x*14.,-9.)]),g.GOLD)
		var side_text: String="Drag right side to turn" if walk.touch else "Right drag or J / L to turn"
		g.draw_rect(Rect2(middle-172,155,344,39),panel_color)
		var mark: Array=plan[stop][3]
		g.text_ink(NAMES[mark[2]]+"   ·   "+side_text,Vector2(middle,181),16,g.CREAM,338,true)
