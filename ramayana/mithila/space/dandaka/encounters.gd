extends "res://mithila/space/kosala/actions.gd"
# An objective owns one encounter. Defeat retries that encounter in place.
# The next route checkpoint is committed only after the closing performance.
const ARMS=preload("res://mithila/space/dandaka/armaments.gd")
const BOW=preload("res://scripts/bow.gd")
const ARROW=preload("res://scripts/arrow.gd")
const TARGETS:={
	"rescue":["Force Viradha to release Sita",1,3.7],
	"spear":["Break his spear before he lunges",2,3.1],
	"grip":["Break free together",2,3.1],
	"antlers":["Meet the three charging deer",3,3.15],
	"vines":["Cut the three bindings",3,.0],
	"build":["Fit the house together",3,.0],
	"intercept":["Step between Shurpanakha and Sita",1,3.3],
	"fourteen":["Break the lances, then counter",2,2.97],
	"flank":["Open the left flank",3,2.87],
	"gandharva":["Release the Gandharva weapon",1,2.91],
	"axle":["Shoot through the turning wheels",2,2.83],
	"club":["Get inside Dushana’s swing",1,2.77],
	"commanders":["Defeat the three commanders",3,2.71],
	"storm":["Send one arrow into the five thousand",1,2.6],
	"captains":["Break the three lines of standards",3,2.49],
	"circuit":["Stop Trishira’s chariot",2,2.81],
	"triple":["Answer Trishira’s three arrows",3,2.35],
	"barrage":["Survive Khara’s opening volleys",2,2.4],
	"wheel":["Bring down Khara’s chariot",2,2.62],
	"mace":["Shatter the mace in flight",1,2.891],
	"tree":["Split the falling sala tree",1,2.63],
	"last":["Meet the charge with Indra’s arrow",1,3.22]}
const TACTICS=preload("res://mithila/space/dandaka/tactics.gd")
const DEFLECT=TACTICS.OPEN
const PASSAGE:=["fordrope","fordstone"]
const CLOSE:=["intercept","grip","club","build"]
var age:=.0
var cycle:=.0
var count:=0
var hearts:=3
var attempts:=0
var focus:=Vector3.ZERO
var aim:=Vector2(.5,.5)
var aim_x:=.0
var pinned_aim:=false
var dexterity:=.0
var result:=""
var show_for:=.0
var cooldown:=.0
var end_in:=-1.
var release_at:=-1.
var base:=Vector3.ZERO
var input:=Vector2.ZERO
var arrow
var flight_from:=Vector3.ZERO
var flight_end:=Vector3.ZERO
var flight_time:=.0
var hits:=false
var saved:Dictionary={}
var enemy
var bow_ready:=false
var rail:=.0
var move_time:=.0
var recent:=.0
var played:=.0
var dodges:=0
var hit_count:=0
var shots:=0
var retrying:=.0
const ASTRA=preload("res://mithila/space/dandaka/astra.gd")
var astra:=ASTRA.new()
var cottage:=preload("res://mithila/space/dandaka/cottage.gd").new()

func setup(owner_walk) -> void:
	super.setup(owner_walk)
	var used:=false
	for row in w.rows:
		if row.get("task","") in TARGETS and row.task not in CLOSE+["barrage"]:used=true
	if not used:return
	var rig=w.archery
	rig.w=w
	rig.hero=w.hero
	if not w.hero.player.has_animation_library("range"):
		w.hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
	rig.bow=BOW.new()
	w.hero.rig.add_child(rig.bow)
	rig.bow.hide()
	w.props.dress_bow(rig.bow)
	rig.shaft_ink=w.props.shafts

func start(which:String) -> void:
	w.view.hold()
	w.view.resume_render()
	w.view.manual_camera=false
	w.toast_clock=.0
	release()
	mode=which
	attempts=0
	base=w.place(w.target_point)
	if which=="build":base+=Vector3.BACK*1.13
	saved.clear()
	for id in w.view.actors:
		var person=w.view.actors[id]
		saved[id]=[person.transform,person.visible]
		# The crossing controls the footing until everyone steps ashore.
		if mode in PASSAGE:person.walk_clearance=null
	bow_ready=mode not in CLOSE+PASSAGE+["barrage"]
	if bow_ready:
		w.props.armoury.carried[0].hide()
		w.hero.travel_kit.draw_from_bag(true)
		w.archery.bow.show()
		w.archery.yaw=PI
	if mode not in PASSAGE+["build"]:
		enemy=ARMS.new()
		enemy.create(w,mode,base)
		if mode in ASTRA.LIGHT:
			astra=ASTRA.new()
			astra.build(w,enemy.stage,mode)
	reset()

func reset() -> void:
	if mode in ASTRA.LIGHT:astra.disarm()
	w.hero.stop()
	w.hero.rolling=false
	w.hero.position=base
	w.hero.rotation.y=PI
	age=.0
	cycle=.0
	count=0
	hearts=3
	show_for=.0
	end_in=-1.
	cooldown=.0
	release_at=-1.
	pinned_aim=false
	aim_x=base.x
	aim=Vector2(.5,.5)
	move_time=.0
	retrying=.0
	rail=.0
	dodges=0
	hit_count=0
	if mode=="build":
		w.props.home.show()
		for item in w.props.cabin:item.hide()
		cottage.prepare(w)
	if enemy:
		if enemy.army:enemy.army.fallen=.0
		focus=enemy.animate(.0,.0,.0,0,.0)
	frame(.0,true)

func release() -> void:
	super.release()
	input=Vector2.ZERO

func total() -> int:
	if mode in PASSAGE:return 1
	if mode in TACTICS.FLOW:return TACTICS.count(mode)
	return int(TARGETS[mode][1])

func heading() -> String:
	if mode in PASSAGE:return "Lead everyone across the "+("bridge" if mode=="fordrope" else "ledge")
	return TARGETS[mode][0]

func charged_shot() -> bool:return mode in ASTRA.LIGHT and count==total()-1

func prompt() -> String:
	if charged_shot() and not astra.active():return "Draw"
	if mode=="grip":return "Pull"
	if mode=="intercept":return "Shield Sita"
	if mode=="club":return "Counter"
	if mode=="build":return ["Set posts","Fit walls","Bind roof"][mini(2,count)]
	if mode in PASSAGE:return "Brace"
	if mode=="barrage":return "Evade"
	return "Shoot"

func advice() -> String:
	if retrying>.0:return "Regain your footing   ·   This encounter will restart"
	if end_in>=.0:return ""
	if show_for>.0:return result
	if mode in PASSAGE:
		return "Move forward and steer into the current. Brace to steady yourself."
	if mode=="build":return cottage.NEED[cottage.step]
	if not aligned():return TACTICS.help(mode,count)
	if charged_shot():
		if not astra.active():return "Draw once. Shoot again when the light fills the ring."
		if not astra.drawn():return "Stand steady while the bow gathers light."
		if not window():return "Hold until the rings meet."
		return "Shoot now. The arrow is ready."
	if mode=="grip":return "Pull with Lakshmana when the ring closes."
	if mode=="barrage":return "Roll sideways after the arrows leave the bow."
	if mode=="vines":return "Aim at each coil or use Shoot to line up the next one."
	if mode in DEFLECT:
		if window():return TACTICS.ARMOUR.get(mode,"Release now. The line is clear.")
		return "Hold your ground. Shoot when the rings meet."
	if mode in CLOSE:return "Act as soon as the rings meet."
	return "Aim at the marked point or shoot from a steady stance."

func period() -> float:
	if mode in PASSAGE:return 3.2
	var span:float=TARGETS[mode][2]
	if span<=.0:return .0
	var demand:=.0
	if count>0:demand=TACTICS.mark(mode,count).distance_to(TACTICS.mark(mode,count-1))
	return span+maxf(.0,(demand-2.57)*.252)+minf(1.65,.392*attempts)+(1.54 if charged_shot() else .0)

func window() -> bool:
	if mode in PASSAGE:return true
	if mode=="build":return cottage.centered
	if charged_shot() and not astra.drawn():return false
	var start:=TACTICS.opening(mode,attempts)
	if start>.0:return cycle>=start and cycle<.981
	return true

func aligned() -> bool:
	if not mode in TACTICS.FLOW:return true
	var to:Vector2=footing()-w.at()
	var tolerance:=minf(1.72,1.13+.164*attempts)
	return absf(to.x)<tolerance and absf(to.y)<tolerance*1.06

func footing() -> Vector2:
	return Vector2(base.x,base.z)+TACTICS.mark(mode,count)

func note(line:String,span:=.9) -> void:
	result=line
	show_for=span

func sample(data:Dictionary) -> void:
	var u:=cursor()
	var mark:=TACTICS.mark(mode,count)
	data.activity={"mode":mode,"phase":cycle,"count":count,"total":total(),"hearts":hearts,
		"goal":[u.x,u.y],"footing":[mark.x,mark.y],"open":window(),"aligned":aligned(),"ready":ready(),"aim":[aim.x,aim.y],
		"rail":rail,"x":w.hero.position.x-base.x,"z":w.hero.position.z-base.z,"age":age,
		"attempts":attempts,"dodges":dodges,"hits":hit_count,"shots":shots}
	if charged_shot():
		data.activity.need_draw=not astra.active()
		data.activity.tension=astra.amount()
	if mode=="build":data.activity.adjust=[cottage.gap().x,cottage.gap().y]
	elif mode in ["grip","rescue","spear"] and enemy:
		data.activity.grasp=[enemy.struggle.error,enemy.struggle.grasp]

func cursor() -> Vector2:
	if mode in PASSAGE or mode=="build":return Vector2(.5,.5)
	return w.view.camera.unproject_position(focus)/Vector2(w.view.viewport.size)

func ready() -> bool:
	return end_in<.0 and retrying<=.0 and cooldown<=.0 and not arrow and not w.hero.rolling

func act() -> void:
	if not ready():return
	recent=.73
	if mode in PASSAGE:
		dexterity=1.
		return
	if mode=="barrage":
		evade()
		return
	if not aligned():
		note(TACTICS.help(mode,count),.55)
		return
	if charged_shot():
		if not astra.active():
			astra.draw(w)
			cooldown=.293
			pinned_aim=false
			return
		if not astra.drawn():
			note("Wait for the light to fill the ring.",.43)
			return
	if mode in CLOSE:
		cooldown=.23
		if not window():
			note("Move the diamond into the brass ring." if mode=="build" else "Match the closing ring.",.73)
		else:
			w.foley.play("timber" if mode=="build" else "wade",-12.)
			strike()
		return
	shoot()

func shoot() -> void:
	var spot:=cursor()
	var pin:Vector2=aim if pinned_aim else spot
	aim=pin
	pinned_aim=false
	shots+=1
	w.archery.aim=aim
	w.archery.marks.assign([focus])
	w.archery.shoulder=w.view.camera.position
	w.archery.release_time=.0
	w.archery.pull=1.
	w.archery.pose(.0)
	var rig=w.archery
	flight_from=rig.bow.to_global(rig.bow.nock)
	var dist:float=((pin-spot)*Vector2(w.size)).length()
	hits=dist<=clampf(w.size.y*.085,47.,91.) and window()
	flight_end=focus if dist<80. else rig.aim_on_plane(focus.z)
	arrow=ARROW.new()
	w.district.root.add_child(arrow)
	arrow.get_child(0).material_override=w.props.shafts
	arrow.position=flight_from
	flight_time=maxf(.081,flight_from.distance_to(flight_end)/41.)
	release_at=.0
	cooldown=.48
	w.director.audio.effect("loose",-8.)

func tick_arrow(dt:float) -> void:
	if release_at<.0:return
	release_at+=dt
	if not arrow:return
	var u:=minf(1.,release_at/flight_time)
	if hits:flight_end=focus
	var delta:=flight_end-flight_from
	var travel:=flight_from.lerp(flight_end,u)+Vector3.UP*(4.905*flight_time*flight_time*u*(1.-u))
	var tangent:Vector3=(delta+Vector3.UP*(4.905*flight_time*flight_time*(1.-2.*u))).normalized()
	arrow.align_from(travel-tangent*ARROW.LENGTH,tangent)
	if charged_shot():astra.flight(u,flight_end)
	if u>=1.:
		arrow.queue_free()
		arrow=null
		if hits:
			w.director.audio.effect("stone-step",-6.,.68)
			strike()
		else:
			if charged_shot():astra.disarm()
			note("Wait for the ring to close." if not window() else "Wide. Try the marked point.",.62)

func strike() -> void:
	count+=1
	hit_count+=1
	cycle=.0
	aim_x=w.hero.position.x
	if mode=="build" and count==3:cottage.complete()
	if mode=="tree":
		enemy.sala.strike(count==1)
		w.foley.play("timber",-7.)
	if count>=total():
		end_in=1.44 if mode in ["storm","gandharva","fourteen","captains"] else .69
		if mode in ["last","storm","gandharva"]:w.director.audio.effect("bow-thunder",-8.,.94)
		return
	if mode=="fourteen":note("The lances are broken. Answer the line.",.81)
	elif mode=="grip":note("Once more. Together.")
	elif mode=="antlers":note("Watch the other side.")
	else:show_for=.0

func evade() -> void:
	if not ready() or mode in PASSAGE+CLOSE:return
	var toward:=signf(input.x)
	if toward==.0:toward=-1. if w.hero.position.x>=base.x else 1.
	if w.hero.start_roll(Vector3.RIGHT*toward,Rect2(base.x-5.,base.z-4.,10.,8.),w.clock):
		w.director.audio.effect("promise-tumble",-11.)
		dodges+=1
		recent=1.

func hurt() -> void:
	hearts-=1
	w.foley.play("breath",-8.)
	if hearts==0:
		attempts+=1
		retrying=.93
		if arrow:
			arrow.queue_free()
			arrow=null
	elif mode in TACTICS.ERRORS:note(TACTICS.ERRORS[mode],1.1)
	elif mode in PASSAGE:note("Steady yourself, then steer back to the gold line.",1.)
	else:note("Move off the line or roll before impact.",1.)

func motion(dt:float) -> void:
	if mode in ["build","grip"]:return
	var p:Vector3=w.hero.position
	if w.hero.rolling:
		w.hero.walk(Vector3.ZERO,dt,w.paths.LIMITS,w.clock)
		return
	var wish:=Vector3(input.x,.0,input.y)*3.61
	if mode=="intercept":wish.z=minf(wish.z,.0)
	if wish.length()>.1:
		w.hero.walk(wish,dt,w.paths.LIMITS,w.clock)
		move_time=.227
	elif move_time>.0:w.hero.walk(Vector3.ZERO,dt,w.paths.LIMITS,w.clock)
	var local:Vector3=w.hero.position-base
	local.x=clampf(local.x,-4.3,4.3)
	local.z=clampf(local.z,-3.92 if mode=="intercept" else -2.94,1.26)
	w.hero.position=base+local
	if p.distance_to(w.hero.position)>.001:recent=.5

func crossing(dt:float) -> void:
	var rope:=mode=="fordrope"
	var local:Vector3=w.hero.position-base
	rail=.45*sin((4.6-local.z)/1.55*.7) if rope else .74*sin((4.6-local.z)/1.55*1.18)
	rail*=smoothstep(.0,4.,-local.z)*(1.-smoothstep(15.,19.,-local.z))
	var footing:=smoothstep(3.,5.,-local.z)*(1.-smoothstep(14.,17.,-local.z))
	var current:=.87*sin(age*1.87) if rope else 1.12+.61*sin(age*2.9)
	var drift:=current*footing*(1.-.93*dexterity)
	dexterity=move_toward(dexterity,.0,dt*.65)
	var v:=Vector3(input.x*2.51+drift,.0,input.y*1.99)
	if input.length()>.06:recent=.69
	w.hero.walk(v,dt,Rect2(base.x-3.,-12.,6.,22.4),w.clock)
	local=w.hero.position-base
	local.z=clampf(local.z,-20.,.0)
	var offset:=absf(local.x-rail)
	if offset>(1.28 if rope else 1.46) and footing>.067 and cooldown<=.0:
		w.foley.play("wade",-8.)
		local.x=rail
		local.z+=.78
		cooldown=1.1
		hurt()
	local.x=clampf(local.x,-1.93,1.93)
	w.hero.position=base+local
	for i in w.acting.companions.size():
		var actor=w.view.actors[w.acting.companions[i]]
		var delay:float=1.23+i*1.27
		var pos:=clampf(local.z+delay,-20.,3.91)
		var x:=.45*sin((4.6-pos)/1.55*.7) if rope else .74*sin((4.6-pos)/1.55*1.18)
		var goal:=base+Vector3(x,.0,pos)
		if age<.11:actor.position=goal
		var seek:Vector3=(goal-actor.position)*5.
		actor.walk(seek.limit_length(2.79),dt,Rect2(base.x-3.,-12.,6.,27.),w.clock)
		w.view.sync_shadow(w.acting.companions[i])
	if local.z< -18.73 and retrying<=.0:
		end_in=.26
		w.hero.stop()

func frame(dt:float,instant:=false) -> void:
	var hero=w.hero
	var heel:Vector3=hero.position
	if mode in PASSAGE:
		w.view.frame(heel+Vector3(.0,4.93,4.31),heel+Vector3(0.,.0,-1.76),49.,dt,instant)
		return
	if mode=="build":
		cottage.update(dt,count,input)
		return
	if mode=="grip":
		var center:=base+Vector3(.0,2.13,-3.113)
		var shoulder:=center+Vector3(.66-.91*count,-.438,4.91)
		w.view.frame(shoulder,center,42.,dt,instant)
		return
	var elevation:=3.46 if mode in CLOSE else 2.73
	var distance:=5.02 if mode in CLOSE else 4.17
	var center:Vector3=base+Vector3(0,1.28,-5.89)
	if mode in ["grip","rescue","spear"]:center.y=1.94
	var eye:=base+Vector3(.7+(heel.x-base.x)*.73,elevation,distance)
	eye.z=maxf(heel.z+2.23,eye.z)
	w.view.frame(eye,center,49. if mode in CLOSE else 46.,dt,instant)
	if bow_ready:
		var drawing:bool=not hero.rolling and move_time<=.0
		w.archery.bow.visible=drawing
		w.props.armoury.carried[0].visible=not drawing
		if drawing:
			w.archery.shoulder=w.view.camera.position
			w.archery.marks.assign([focus])
			w.archery.aim=aim if pinned_aim else cursor()
			w.archery.pull=smoothstep(.0,.4,age) if release_at<.0 else smoothstep(.28,.62,release_at)
			if charged_shot() and not arrow:w.archery.pull=astra.amount()
			w.archery.release_time=release_at if release_at<.4 else -1.
			w.archery.pose(dt)
	elif not hero.rolling and move_time<=.0:
		hero.rotation.y=PI
		var clip:String="promise/Protect" if mode in CLOSE else hero.rest_clip
		if not hero.player.has_animation(clip):clip=hero.rest_clip
		hero.acting(clip,dt,age,w.clock,{},.0,"resolve",focus,true)

func tick(dt:float) -> void:
	input=w.manual_move if w.test_move else w.view.movement()
	show_for-=dt
	cooldown-=dt
	move_time-=dt
	recent-=dt
	if retrying>.0:
		retrying-=dt
		if retrying<=.0:reset()
		return
	if end_in>=.0:
		end_in-=dt
		if enemy:
			if mode in ASTRA.LIGHT:
				var span:=.69 if mode=="last" else 1.44
				astra.burst(clampf(1.-end_in/span,.0,1.))
			if enemy.army and enemy.volley:enemy.release_flight(clampf(1.-end_in/1.44,.0,1.))
			elif mode in ["grip","rescue"]:enemy.release_grip(clampf(1.-end_in/.69,.0,1.),age+(.69-end_in))
			elif mode=="tree":enemy.sala.burst(clampf(1.-end_in/.69,.0,1.))
			elif mode in ["mace","spear"]:enemy.tool.position.y-=dt*4.7
			elif mode in ["last","club","triple","commanders"]:enemy.enemy.rotation.x=-1.48*smoothstep(.69,.0,end_in)
			elif mode=="antlers":enemy.deer[-1].deer.position+=Vector3(7.,.0,1.)*dt
			elif mode=="vines":w.props.logjam.rotation.y+=dt*1.41
		if end_in<=.0:finish()
		return
	if input.length()>.07 or recent>.0 or arrow or w.hero.rolling:
		w.director.played_seconds+=dt
		played+=dt
	age+=dt
	if mode in PASSAGE:
		crossing(dt)
		frame(dt)
		return
	motion(dt)
	if charged_shot() and astra.active() and not arrow and (w.hero.rolling or not aligned()):
		astra.disarm()
		note("The draw broke. Take a steady stance.",.64)
	if period()>.0:cycle+=dt/period()
	if cycle<.42:aim_x=w.hero.position.x
	if enemy:focus=enemy.animate(dt,age,cycle,count,aim_x-base.x)
	frame(dt)
	if charged_shot() and not arrow:astra.charge(w,dt)
	tick_arrow(dt)
	if cycle>=1. and end_in<.0 and not (arrow and hits):
		var evaded:bool=w.hero.rolling or absf(w.hero.position.x-aim_x)>1.31
		if mode in ["intercept","grip"]:evaded=false
		if charged_shot():astra.disarm()
		if evaded and mode=="barrage":strike()
		elif not evaded:hurt()
		else:note("Clear. Answer the next attack.",.86)
		cycle=.0
		aim_x=w.hero.position.x

func finish() -> void:
	var finish_pos:Vector3=w.hero.position if mode in PASSAGE else base
	if enemy:
		enemy.clear()
		enemy=null
	if bow_ready:
		w.archery.bow.hide()
		w.hero.travel_kit.draw_from_bag(false)
		w.props.armoury.carried[0].show()
	for id in saved:
		var who=w.view.actors[id]
		who.rolling=false
		who.stop()
		who.transform=saved[id][0]
		who.walk_clearance=w.paths
		w.acting.showing(id,saved[id][1])
	w.hero.position=finish_pos
	w.hero.rotation.y=PI
	w.chosen[mode]=true
	release()
	w.view.has_shown=false
	mode=""
	w.resolve()

func aim_at(point:Vector2) -> void:
	pinned_aim=true
	aim=(point/w.size).clamp(Vector2(.02,.05),Vector2(.98,.94))

func handle(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_R:evade()
		elif event.keycode in [KEY_SPACE,KEY_E,KEY_ENTER]:act()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_B:evade()
		elif event.button_index==JOY_BUTTON_A:act()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not w.guide.hits_button(event.position):
			if bow_ready:aim_at(event.position)
			act()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if w.guide.hits_button(event.position):return
			var mark:Vector2=cursor()*w.size
			if event.position.x<w.size.x*.43 and event.position.distance_to(mark)>95.:
				w.view.move_finger=event.index
				w.view.touch_origin=event.position
			else:
				if bow_ready:aim_at(event.position)
				act()
		elif w.view.move_finger==event.index:
			w.view.move_finger=-1
			w.view.touch_axes=Vector2.ZERO
	elif event is InputEventScreenDrag and event.index==w.view.move_finger:
		w.view.touch_axes=((event.position-w.view.touch_origin)/81.).limit_length(1.)
