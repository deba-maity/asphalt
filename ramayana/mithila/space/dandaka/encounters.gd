extends "res://mithila/space/kosala/actions.gd"
# An objective owns one encounter. Defeat retries that encounter in place.
# The next route checkpoint is committed only after the closing performance.
const ARMS=preload("res://mithila/space/dandaka/armaments.gd")
const BOW=preload("res://scripts/bow.gd")
const ARROW=preload("res://scripts/arrow.gd")
const ESCORT=preload("res://mithila/space/dandaka/escort.gd")
const WORK:={"soar":preload("res://mithila/space/dandaka/soar.gd"),"silk":preload("res://mithila/space/dandaka/silk.gd"),"seat":preload("res://mithila/space/dandaka/seat.gd"),"snare":preload("res://mithila/space/dandaka/snare.gd"),"tracks":preload("res://mithila/space/dandaka/tracking.gd"),"oath":preload("res://mithila/space/dandaka/teaching.gd"),"timber":preload("res://mithila/space/dandaka/framewood.gd"),"bough":preload("res://mithila/space/dandaka/rescue.gd"),"knots":ESCORT,"reeds":ESCORT}
var service
const TARGETS:={
	"soar":["Watch the river as Jatayu",4,.0],
	"silk":["Anasuya’s gift",1,.0],
	"seat":["Bring the seat to the fire",3,.0],
	"snare":["Free the doe",3,.0],
	"tracks":["Follow the doe and fawn",3,.0],
	"bough":["Bring Venu down from the fig",2,.0],
	"timber":["Choose the cottage timbers",3,.0],
	"oath":["The gifts of Agastya",2,.0],
	"knots":["Guide Sita past the column",3,.0],
	"reeds":["Guide Sita past the column",3,.0],
	"rescue":["Force Viradha to release Sita",1,3.7],
	"spear":["Break his spear before he lunges",2,3.1],
	"steel":["Close with Viradha",2,.0],
	"grip":["Break free together",3,.0],
	"antlers":["Meet the three charging deer",3,3.15],
	"vines":["Cut the three bindings",3,.0],
	"build":["Fit the house together",3,.0],
	"intercept":["Step between Shurpanakha and Sita",2,.0],
	"fourteen":["Break the lances, then counter",2,2.97],
	"flank":["Break through the flights",3,2.87],
	"gandharva":["Release the Gandharva weapon",1,2.91],
	"axle":["Stop Dushana’s chariot",4,2.83],
	"club":["Get inside Dushana’s swing",2,.0],
	"commanders":["Defeat the three commanders",3,2.71],
	"storm":["Send one arrow into the five thousand",1,2.6],
	"captains":["Break the three lines of standards",3,2.49],
	"circuit":["Stop Trishira’s chariot",4,2.81],
	"triple":["Answer Trishira’s three arrows",6,.0],
	"barrage":["Survive Khara’s opening volleys",4,2.4],
	"wheel":["Bring down Khara’s chariot",5,2.62],
	"mace":["Shatter the mace in flight",3,.0],
	"tree":["Split the falling sala tree",1,2.63],
	"last":["Meet the charge with Indra’s arrow",3,.0]}
const TACTICS=preload("res://mithila/space/dandaka/tactics.gd")
const DEFLECT=TACTICS.OPEN
const PASSAGE:=["fordrope","fordstone"]
const CLOSE:=["intercept","grip","club","steel","build"]
const CLOSE_FIGHT=preload("res://mithila/space/dandaka/clash.gd")
const DUELS:={
	"steel":CLOSE_FIGHT,"club":CLOSE_FIGHT,
	"barrage":preload("res://mithila/space/dandaka/crossfire.gd"),
	"intercept":preload("res://mithila/space/dandaka/intercept.gd"),
	"grip":preload("res://mithila/space/dandaka/pin.gd"),
	"commanders":preload("res://mithila/space/dandaka/commanders.gd"),
	"triple":preload("res://mithila/space/dandaka/replies.gd"),
	"mace":preload("res://mithila/space/dandaka/mace.gd"),
	"last":preload("res://mithila/space/dandaka/last.gd")}
var duel
const SALVOS=preload("res://mithila/space/dandaka/salvos.gd")
var salvos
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
var end_span:=.69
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
var sweep:=preload("res://mithila/space/dandaka/sweep.gd").new()
var cottage:=preload("res://mithila/space/dandaka/cottage.gd").new()

func setup(owner_walk) -> void:
	super.setup(owner_walk)
	var used:=false
	for row in w.rows:
		if row.get("task","") in TARGETS and row.task not in CLOSE+["barrage"] and row.task not in WORK:used=true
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
	duel=null
	salvos=null
	service=WORK[mode].new() if mode in WORK else null
	bow_ready=not service and (mode=="club" or mode not in CLOSE+PASSAGE+["barrage"])
	if bow_ready:
		if w.area=="khara" and w.leg>=1:w.props.heirloom.fit(w.archery.bow)
		if mode=="last":w.props.heirloom.indra(w.archery.bow.arrow)
		w.props.armoury.carried[0].hide()
		w.hero.travel_kit.draw_from_bag(true)
		w.archery.bow.show()
		w.archery.yaw=PI
	if not service and mode not in PASSAGE+["build"]:
		enemy=ARMS.new()
		enemy.create(w,mode,base)
		if mode in ASTRA.LIGHT:
			astra=ASTRA.new()
			astra.build(w,enemy.stage,mode)
		if mode in DUELS:
			duel=DUELS[mode].new()
			duel.setup(self)
		elif mode in SALVOS.METHODS:
			salvos=SALVOS.new()
			salvos.setup(self)
	reset()

func reset() -> void:
	sweep.reset()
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
	if mode in PASSAGE:w.props.flood.reset(mode)
	if service:
		service.setup(self)
		return
	if salvos:
		salvos.reset(self)
		return
	if duel:
		duel.reset(self)
		return
	if mode=="build":
		if w.props.porter:w.props.porter.lower()
		w.props.home.show()
		for item in w.props.cabin:item.hide()
		cottage.prepare(w)
	if enemy:
		if enemy.army:enemy.army.fallen=.0
		if enemy.rider:enemy.rider.reset()
		if enemy.herd:enemy.herd.reset()
		focus=enemy.animate(.0,.0,.0,0,.0)
	frame(.0,true)

func release() -> void:
	super.release()
	input=Vector2.ZERO

func total() -> int:
	if duel:return int(TARGETS[mode][1])
	if mode in PASSAGE:return 1
	if mode in TACTICS.FLOW:return TACTICS.count(mode)
	return int(TARGETS[mode][1])

func heading() -> String:
	if mode=="triple":return "Turn aside three arrows" if count<3 else "Answer Trishira"
	if mode in PASSAGE:return "Lead everyone across the "+("bridge" if mode=="fordrope" else "ledge")
	return TARGETS[mode][0]

func charged_shot() -> bool:return mode in ASTRA.LIGHT and count==total()-1

func bearing_down() -> bool:
	return enemy and enemy.rider and enemy.rider.current=="charge"

func prompt() -> String:
	if salvos and salvos.reply>=.0:return "Stay clear"
	if service:return service.prompt()
	if duel:return duel.prompt()
	if mode=="fourteen" and count==0:
		if not sweep.active:return "Sight"
		return "Volley" if sweep.marked==7 else "Sweep"
	if charged_shot() and not astra.active():return "Draw"
	if mode=="vines" and w.props.snag.perched():return "Tap the wood"
	if mode=="intercept":return "Shield Sita"
	if mode=="club":return "Counter"
	if mode=="build":return ["Set posts","Fit walls","Bind roof"][mini(2,count)]
	if mode in PASSAGE:return w.props.flood.prompt()
	if mode=="barrage" or bearing_down():return "Evade"
	return "Shoot"

func advice() -> String:
	if retrying>.0:return "Regain your footing   ·   This encounter will restart"
	if end_in>=.0:return ""
	if show_for>.0:return result
	if salvos:return salvos.advice(self)
	if service:return service.help(w.touch)
	if duel:return duel.advice(self)
	if mode in PASSAGE:return w.props.flood.help(w.touch)
	if mode=="build":return cottage.NEED[cottage.step]
	if bearing_down():
		if cycle<.417:return "The horses are turning. Wait for the driver to commit."
		if cycle<.694:return "Sidestep the charge or roll clear as they close."
		return "Roll sideways now!"
	if not aligned():return TACTICS.help(mode,count)
	if mode=="fourteen" and count==0:
		if not sweep.active:return "Sight the raised lances before you shoot."
		if sweep.marked<7:return "Sweep right over both ranks with the stick or a drag." if w.touch else "Hold D or drag right across both ranks."
		return "Release the volley now."
	if charged_shot():
		if not astra.active():return "Draw once. Shoot again when the light fills the ring."
		if not astra.drawn():return "Stand steady while the bow gathers light."
		if not window():return "Hold until the rings meet."
		return "Shoot now. The arrow is ready."
	if mode=="barrage":
		if count==2:return "A wide spread. Roll as the arrows reach you."
		return "Roll sideways after the arrows leave the bow."
	if enemy and enemy.rider:
		if cycle<.3:return TACTICS.help(mode,count)
		if not window():return "Track the moving chariot. Shoot when the rings meet."
		return {"pennant":"Bring down the standard.","bow":"Shoot his drawn bow.","pin":"Strike the pin.","strap":"Sever the harness.","rim":"Break the bronze rim.","axle":"Shoot out the axle."}.get(enemy.rider.current,"Shoot now.")
	if mode=="vines":
		if w.props.snag.perched():return "Tap the wood. Give the kingfisher room to fly."
		if not window():return "Watch the trunk turn with the current."
		return "The binding is clear. Take the shot."
	if mode in DEFLECT:
		if window():return TACTICS.ARMOUR.get(mode,"Release now. The line is clear.")
		return "Hold your ground. Shoot when the rings meet."
	if mode in CLOSE:return "Act as soon as the rings meet."
	return "Aim at the marked point or shoot from a steady stance."

func period() -> float:
	if salvos:return salvos.span(self)
	if mode in PASSAGE:return 3.2
	if bearing_down():return 2.936+minf(1.32,.41*attempts)
	if mode=="fourteen" and count==0:return 3.45 if sweep.marked==7 else 9.116
	var span:float=TARGETS[mode][2]
	if span<=.0:return .0
	var demand:=.0
	if count>0:demand=TACTICS.mark(mode,count).distance_to(TACTICS.mark(mode,count-1))
	return span+maxf(.0,(demand-2.57)*.252)+minf(1.65,.392*attempts)+(1.54 if charged_shot() else .0)

func window() -> bool:
	if mode=="vines":return w.props.snag.opening()
	if salvos:return salvos.opening(self)
	if service:return service.open()
	if duel:return duel.opening()
	if bearing_down() or mode=="barrage":return cycle>.733
	if mode in PASSAGE:return true
	if mode=="build":return cottage.centered
	if mode=="fourteen" and count==0:return sweep.marked==7 and cycle<.997
	if charged_shot() and not astra.drawn():return false
	var start:=TACTICS.opening(mode,attempts)
	if start>.0:return cycle>=start and cycle<.981
	return true

func aligned() -> bool:
	if salvos:return salvos.alignment()
	if bearing_down():return true
	if duel:return duel.phase!="open" or duel.close_enough()
	if not mode in TACTICS.FLOW:return true
	var to:Vector2=footing()-w.at()
	var tolerance:=minf(1.72,1.13+.164*attempts)
	if mode=="vines" and count==2:tolerance=.558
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
	if duel:
		var seek:Vector2=duel.input_target()
		data.activity.melee={"state":duel.phase,"seek":[seek.x,seek.y],"deflections":duel.hits}
		if mode in ["commanders","triple","mace","last","grip"]:data.activity.melee.progress=duel.attack
		if mode=="triple":data.activity.melee.evaded=duel.slipped
		if mode=="barrage":
			data.activity.melee.progress=duel.attack
			data.activity.salvo={"side":duel.touch,"roll":duel.dodge,"launched":duel.released,"past":duel.landed,"sent":duel.mesh.visible_instance_count,"safe":duel.close_enough()}
		if mode=="intercept":data.activity.grasp=[duel.contact,duel.grasp]
	if mode=="fourteen" and count==0:
		var right:=sweep.project(w,sweep.lane(enemy.army,1.))
		data.activity.arc={"active":sweep.active,"marked":sweep.marked,"right":[right.x,right.y]}
	if charged_shot():
		data.activity.need_draw=not astra.active()
		data.activity.tension=astra.amount()
	if mode=="vines":
		var snag=w.props.snag
		data.activity.snag={"perched":snag.perched(),"away":snag.ready,"cut":snag.cut,"free":snag.released}
	if salvos:salvos.sample(data.activity)
	if service:service.sample(data.activity)
	if mode in PASSAGE:w.props.flood.sample(data.activity)
	if enemy and enemy.herd:data.activity.herd={"down":enemy.herd.struck.size(),"escaping":enemy.herd.turn>=.0,"miss":enemy.herd.rest}
	if enemy and enemy.rider:
		data.activity.chariot={"target":enemy.rider.current,"charge":bearing_down(),"broken":enemy.rider.gone.keys(),"rolling":enemy.rider.speed}
	if enemy and enemy.storm:
		data.activity.flight={"amount":enemy.storm.count,"impacts":enemy.storm.sound,"progress":enemy.storm.at}
	if mode=="build":
		data.activity.adjust=[cottage.gap().x,cottage.gap().y]
		data.activity.contact=cottage.residuals
	elif mode in ["grip","rescue","spear"] and enemy:
		data.activity.grasp=[enemy.struggle.error,enemy.struggle.grasp]

func cursor() -> Vector2:
	if mode in PASSAGE or mode=="build":return Vector2(.5,.5)
	return w.view.camera.unproject_position(focus)/Vector2(w.view.viewport.size)

func ready() -> bool:
	return end_in<.0 and retrying<=.0 and sweep.elapsed<.0 and cooldown<=.0 and not arrow and not w.hero.rolling

func act() -> void:
	if not ready():return
	recent=.73
	if service:
		service.act(self)
		return
	if salvos:
		salvos.act(self)
		return
	if duel:
		duel.act(self)
		return
	if mode in PASSAGE:
		if w.props.flood.state=="back":w.props.flood.grab(self)
		dexterity=1.
		return
	if mode=="barrage" or bearing_down():
		evade()
		return
	if not aligned():
		note(TACTICS.help(mode,count),.55)
		return
	if mode=="vines" and not window():
		if w.props.snag.perched():w.props.snag.tap(self)
		else:note("Watch for the next clear line.",.38)
		pinned_aim=false
		return
	if mode=="fourteen" and count==0 and sweep.marked<7:
		if not sweep.active:
			sweep.sight(w)
			pinned_aim=false
			move_time=.0
			cycle=.0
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
	w.props.armoury.carried[0].hide()
	rig.bow.show()
	flight_from=rig.bow.to_global(rig.bow.nock)
	var dist:float=((pin-spot)*Vector2(w.size)).length()
	hits=dist<=clampf(w.size.y*.085,47.,91.) and window()
	flight_end=focus if dist<80. else rig.aim_on_plane(focus.z)
	if mode=="antlers" and count==2 and hits:enemy.herd.loose(self)
	arrow=ARROW.new()
	w.district.root.add_child(arrow)
	arrow.get_child(0).material_override=w.props.shafts
	if mode=="last":w.props.heirloom.indra(arrow)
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
	if hits and not (mode=="antlers" and count==2):flight_end=focus
	var delta:=flight_end-flight_from
	var travel:=flight_from.lerp(flight_end,u)+Vector3.UP*(4.905*flight_time*flight_time*u*(1.-u))
	var tangent:Vector3=(delta+Vector3.UP*(4.905*flight_time*flight_time*(1.-2.*u))).normalized()
	arrow.align_from(travel-tangent*ARROW.LENGTH,tangent)
	if charged_shot():astra.flight(u,flight_end)
	if u>=1.:
		arrow.queue_free()
		arrow=null
		if hits:
			if mode!="antlers":w.director.audio.effect("stone-step",-6.,.68)
			strike()
		else:
			if charged_shot():astra.disarm()
			note("Wait for the ring to close." if not window() else "Wide. Try the marked point.",.62)

func strike(committed:=false) -> void:
	if salvos and not committed:
		if charged_shot():salvos.strike(self)
		else:salvos.hit(self)
		return
	if duel and mode in ["commanders","triple","mace","last"]:
		duel.hit(self)
		return
	if mode=="vines":w.props.snag.sever(count)
	if mode=="antlers":enemy.herd.contact(self,count)
	count+=1
	if mode!="antlers" or count<3:hit_count+=1
	cycle=.0
	aim_x=w.hero.position.x
	if mode=="build" and count==3:cottage.complete()
	if enemy and enemy.rider:enemy.rider.damage(enemy,count>=total())
	if mode=="tree":
		enemy.sala.strike(count==1)
		w.impact("splinter",-11. if count==1 else -5.,1.31 if count==1 else .89)
	if count>=total():
		if mode=="mace":w.impact("iron",-5.,.64)
		elif mode=="spear":w.impact("splinter",-7.,1.43)
		end_in=1.44 if mode in ["storm","gandharva","fourteen","captains"] else .69
		if enemy and enemy.rider and mode!="barrage":end_in=enemy.rider.DESTRUCTION
		if mode=="vines":end_in=w.props.snag.SPAN
		if mode=="antlers":end_in=enemy.herd.ESCAPE
		if enemy and enemy.storm:
			enemy.storm.release(enemy,focus)
			end_in=enemy.storm.SPAN
		end_span=end_in
		if mode in ["last","storm","gandharva"]:w.director.audio.effect("bow-thunder",-8.,.94)
		return
	if mode=="fourteen":
		sweep.cut(enemy)
		note("Fourteen lances cut down. Counter the charge.",.94)
	elif mode=="antlers":note("Watch the other side.")
	else:show_for=.0

func evade() -> void:
	if service or mode in ["grip","intercept"] or not ready() or (mode in PASSAGE+CLOSE and not duel) or sweep.active:return
	if duel and duel.phase not in ["closing","windup","open","recover"]:return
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
	if mode in ["build","grip"] or sweep.active:return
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
	var limit:=-3.92 if mode=="intercept" else -2.94
	if mode=="vines" and count==2:
		var entry:=1.-smoothstep(.663,1.592,absf(local.x-.426))
		limit=lerpf(-3.391,-4.632,entry)
	local.z=clampf(local.z,limit,4.461 if mode=="last" else 1.26)
	w.hero.position=base+local
	if p.distance_to(w.hero.position)>.001:recent=.5

func crossing(dt:float) -> void:
	if w.props.flood.state in ["back","lift"]:
		w.props.flood.tick(self,dt)
		return
	var rope:=mode=="fordrope"
	var local:Vector3=w.hero.position-base
	rail=w.props.crossing_offset(rope,w.hero.position.z)
	var footing:=smoothstep(3.,5.,-local.z)*(1.-smoothstep(14.,17.,-local.z))
	var current:=.87*sin(age*1.87) if rope else 1.12+.61*sin(age*2.9)
	var drift:=current*footing*(1.-.93*dexterity)
	dexterity=move_toward(dexterity,.0,dt*.65)
	var v:=Vector3(input.x*2.51+drift,.0,input.y*1.99)
	if input.length()>.06:recent=.69
	w.hero.walk(v,dt,Rect2(base.x-3.,-12.,6.,22.4),w.clock)
	local=w.hero.position-base
	local.z=clampf(local.z,-20.,.0)
	rail=w.props.crossing_offset(rope,base.z+local.z)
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
		var x:float=w.props.crossing_offset(rope,base.z+pos)
		var goal:=base+Vector3(x,.0,pos)
		if age<.11:actor.position=goal
		var seek:Vector3=(goal-actor.position)*5.
		actor.walk(seek.limit_length(2.79),dt,Rect2(base.x-3.,-12.,6.,27.),w.clock)
		w.view.sync_shadow(w.acting.companions[i])
	w.props.flood.approach(self,dt)
	if local.z< -18.73 and retrying<=.0:
		end_in=.26
		w.hero.stop()

func frame(dt:float,instant:=false) -> void:
	var hero=w.hero
	var heel:Vector3=hero.position
	if mode in PASSAGE:
		w.props.flood.frame(self,dt,instant)
		return
	if mode=="build":
		cottage.update(dt,count,input)
		return
	var elevation:=3.46 if mode in CLOSE else 3.03
	var distance:=5.52 if mode in CLOSE else 5.33
	if salvos:
		elevation=3.937
		distance=6.561
	var center:Vector3=base+Vector3(0,1.119,-5.89)
	if mode in ["grip","rescue","spear"]:center.y=1.94
	var eye:=base+Vector3(.7+(heel.x-base.x)*.73,elevation,distance)
	if mode=="vines":
		eye.y=3.196
		eye.z=heel.z+4.351
		center=base+Vector3((heel.x-base.x)*.482,.867,-6.12)
	eye.z=maxf(heel.z+2.23,eye.z)
	if mode=="last" and duel:
		var shot:Array=duel.lens(self)
		w.view.frame(shot[0],shot[1],shot[2],dt,instant)
	else:w.view.frame(eye,center,49. if mode in CLOSE else 47.,dt,instant)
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
	if sweep.elapsed>=.0:
		sweep.split(enemy,dt)
		if sweep.elapsed<.0:show_for=.67
		return
	if end_in>=.0:
		end_in-=dt
		if enemy:
			if bow_ready and release_at>=.0 and w.archery.bow.visible and not duel:
				release_at+=dt
				w.archery.release_time=release_at
				w.archery.aim=cursor()
				w.archery.pose(dt)
			for shaft:Node3D in enemy.shots:
				if shaft.visible and mode!="antlers":
					shaft.position+=shaft.basis.z*dt*7.6
					if shaft.position.z>2.:shaft.hide()
			if mode in ASTRA.LIGHT:
				var span:=end_span
				astra.burst(clampf(1.-end_in/span,.0,1.))
			if enemy.rider and mode!="barrage":enemy.rider.collapse(enemy,clampf(1.-end_in/end_span,.0,1.),dt)
			elif enemy.army and enemy.volley:enemy.release_flight(clampf(1.-end_in/end_span,.0,1.))
			elif mode=="rescue":enemy.release_grip(clampf(1.-end_in/.69,.0,1.),age+(.69-end_in))
			elif mode=="tree":enemy.sala.burst(clampf(1.-end_in/.69,.0,1.))
			elif mode=="spear":enemy.tool.position.y-=dt*4.7
			elif mode=="antlers":enemy.herd.escape(enemy,dt)
			elif mode=="vines":w.props.snag.release(dt,clampf(1.-end_in/end_span,.0,1.))
		if end_in<=.0:finish()
		return
	if input.length()>.07 or recent>.0 or arrow or w.hero.rolling:
		w.director.played_seconds+=dt
		played+=dt
	age+=dt
	if service:
		service.tick(self,dt)
		return
	if salvos:
		salvos.tick(self,dt)
		return
	if duel:
		duel.tick(self,dt)
		return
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
	if enemy:
		var pulse:=cycle
		if mode=="fourteen" and count==0 and sweep.marked<7:pulse=cycle*.53
		focus=enemy.animate(dt,age,pulse,count,aim_x-base.x)
		if sweep.active and sweep.marked<7:
			focus=sweep.move(w,enemy.army,dt,input.x)
			if sweep.marked==7:
				pinned_aim=false
				cycle=.496
				focus=enemy.army.root.to_global(enemy.army.stations[3]+Vector3.UP*1.37)
	frame(dt)
	if charged_shot() and not arrow:astra.charge(w,dt)
	tick_arrow(dt)
	if cycle>=1. and end_in<.0 and not (arrow and hits):
		var evaded:bool=w.hero.rolling or absf(w.hero.position.x-aim_x)>1.31
		if mode in ["intercept","grip"]:evaded=false
		if mode=="fourteen" and count==0:sweep.reset()
		if charged_shot():astra.disarm()
		if evaded and (mode=="barrage" or bearing_down()):strike()
		elif not evaded:hurt()
		else:note("Clear. Answer the next attack.",.86)
		cycle=.0
		aim_x=w.hero.position.x

func finish() -> void:
	var finish_pos:Vector3=w.hero.position if mode in PASSAGE+["knots","reeds","tracks"] else base
	if service:
		service.clear(w)
		service=null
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
	duel=null
	salvos=null
	release()
	w.view.has_shown=false
	mode=""
	w.resolve()

func aim_at(point:Vector2) -> void:
	pinned_aim=true
	aim=(point/w.size).clamp(Vector2(.02,.05),Vector2(.98,.94))

func handle(event:InputEvent) -> void:
	var choosing:bool=mode=="silk" or mode=="oath" and service.state=="gifts" or mode=="tracks" and service.state=="compare"
	if sweep.active and sweep.marked<7:
		if event is InputEventScreenDrag or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0):
			sweep.drag(w,enemy.army,event.position)
			return
		if event is InputEventScreenTouch or event is InputEventMouseButton:
			if event.pressed and not w.guide.hits_button(event.position):sweep.drag(w,enemy.army,event.position)
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_R:evade()
		elif event.keycode in [KEY_SPACE,KEY_E,KEY_ENTER]:act()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_B:evade()
		elif event.button_index==JOY_BUTTON_A:act()
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not w.guide.hits_button(event.position):
			if service:
				service.point(self,event.position)
				if choosing:return
			elif bow_ready:aim_at(event.position)
			act()
	elif event is InputEventScreenTouch:
		if event.pressed:
			if w.guide.hits_button(event.position):return
			var mark:Vector2=cursor()*w.size
			if mode!="timber" and not choosing and event.position.x<w.size.x*.43 and event.position.distance_to(mark)>95.:
				w.view.move_finger=event.index
				w.view.touch_origin=event.position
			else:
				if service:
					service.point(self,event.position)
					if choosing:return
				elif bow_ready:aim_at(event.position)
				act()
		elif w.view.move_finger==event.index:
			w.view.move_finger=-1
			w.view.touch_axes=Vector2.ZERO
	elif event is InputEventScreenDrag and event.index==w.view.move_finger:
		w.view.touch_axes=((event.position-w.view.touch_origin)/81.).limit_length(1.)
