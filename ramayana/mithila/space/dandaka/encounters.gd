extends "res://mithila/space/kosala/actions.gd"
# An objective owns one encounter. Retry the missed move in a loaded arena.
# The next route checkpoint is committed only after the closing performance.
const ARMS=preload("res://mithila/space/dandaka/armaments.gd")
const BOW=preload("res://scripts/bow.gd")
const ARROW=preload("res://scripts/arrow.gd")
const ESCORT=preload("res://mithila/space/dandaka/escort.gd")
const IN_SCENE:={"wing":[2,"trustwing"],"listenbow":[0,"cavewatch"],"homev":[2,"springwater"]}
const WORK:={"harvest":preload("res://mithila/space/dandaka/harvest.gd"),"springwater":preload("res://mithila/space/dandaka/springwater.gd"),"cavewatch":preload("res://mithila/space/dandaka/cavewatch.gd"),"trustwing":preload("res://mithila/space/dandaka/trustwing.gd"),"watchroad":preload("res://mithila/space/dandaka/watchroad.gd"),"soar":preload("res://mithila/space/dandaka/soar.gd"),"silk":preload("res://mithila/space/dandaka/silk.gd"),"seat":preload("res://mithila/space/dandaka/seat.gd"),"snare":preload("res://mithila/space/dandaka/snare.gd"),"tracks":preload("res://mithila/space/dandaka/tracking.gd"),"oath":preload("res://mithila/space/dandaka/teaching.gd"),"timber":preload("res://mithila/space/dandaka/framewood.gd"),"bough":preload("res://mithila/space/dandaka/rescue.gd"),"knots":ESCORT,"reeds":ESCORT}
var service
const TARGETS:={
	"harvest":["The changing field",3,.0],
	"springwater":["The first rain at home",3,.0],
	"cavewatch":["Listen from the cave",2,.0],
	"trustwing":["A friend of Dasharatha",1,.0],
	"watchroad":["Keep the grove open after dark",3,.0],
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
	"grip":["Break free and pin Viradha",4,.0],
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
	"rearm":["Recover Agastya’s bow",2,.0],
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
	"rearm":preload("res://mithila/space/dandaka/rearm.gd"),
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
const CHALLENGE=preload("res://mithila/space/promise/challenge.gd")
var hearts:=3
var harm:=.0
var resistance:=CHALLENGE.new()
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
var drawing=preload("res://mithila/space/dandaka/draw.gd").new()
var ward=preload("res://mithila/space/dandaka/ward.gd").new()
var arrow
var path=preload("res://mithila/space/dandaka/trajectory.gd").new()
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
var missed_shots:=0
var retrying:=.0
var failed:=""
var resume_step:=0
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
	if mode=="fourteen":sweep.remember(w.chosen)
	missed_shots=0
	attempts=0
	resume_step=0
	failed=""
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
	bow_ready=not service and (mode=="club" or mode not in CLOSE+PASSAGE+["barrage","rearm"])
	if mode=="wheel":w.props.plate.discard()
	if bow_ready:
		if w.area=="khara" and w.leg>=1:w.props.heirloom.fit(w.archery.bow)
		if mode=="last":w.props.heirloom.indra(w.archery.bow.arrow)
		w.props.armoury.carried[0].hide()
		w.hero.travel_kit.draw_from_bag(true)
		w.archery.bow.show()
		w.archery.yaw=PI
	if not service and mode not in PASSAGE+["build"]:
		enemy=ARMS.new()
		enemy.create(w,"barrage" if mode=="rearm" else mode,base)
		if mode=="captains":enemy.army.prepare()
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
	release()
	ward.reset(self)
	sweep.reset()
	if mode in ASTRA.LIGHT:astra.disarm()
	w.hero.stop()
	w.hero.rolling=false
	w.hero.position=base
	w.hero.rotation.y=PI
	age=.0
	cycle=.0
	count=resume_step
	hearts=3
	harm=.0
	resistance.damage=.0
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
	hit_count=resume_step
	if mode in PASSAGE:w.props.flood.reset(mode)
	if service:
		if in_scene():w.hero.transform=saved[w.view.lead][0]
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
		if enemy.army and count==0:enemy.army.fallen=.0
		if enemy.rider:
			if count==0:
				enemy.rider.reset()
				if not enemy.fighters.is_empty():enemy.fighters[0].weapon.show()
			else:enemy.rider.next_pass()
		if enemy.herd and count==0:enemy.herd.reset()
		if mode=="antlers" and count>0:enemy.herd.active=-1
		focus=enemy.animate(.0,.0,.0,count,.0)
	frame(.0,true)

func release() -> void:
	drawing.clear(self)
	ward.clear()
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

func debris():
	if enemy and enemy.rider:return enemy.rider.wreck
	return null

func prompt() -> String:
	if ward.blade:
		return "Strike" if ward.close(self) else "Guard" if duel.phase=="windup" else "Ready"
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

func offer_warning() -> bool:
	if service or mode in PASSAGE+["build","vines",""] or end_in>=.0:return false
	return patient or attempts>0 or hearts<3 or missed_shots>=2

func advice() -> String:
	if retrying>.0:return failed
	if end_in>=.0:return ""
	if show_for>.0:return result
	if ward.blade:return ward.hint(self)
	if drawing.latched:return "Tap again to release when the ring fills."
	if salvos:return salvos.advice(self)
	if service:return service.help(w.touch)
	if duel:return duel.advice(self)
	if mode in PASSAGE:return w.props.flood.help(w.touch)
	if mode=="build":return cottage.NEED[cottage.step]
	if bearing_down():
		if cycle<.417:return "The horses are turning. Wait for the driver to commit."
		if cycle<.694:return "Sidestep the charge or roll clear as they close."
		return "Roll sideways now!"
	var wreck=debris()
	if wreck and mode=="axle" and not aligned():
		if wreck.shelter and wreck.prior in ["bow","rim"]:return "Shoot from the left edge of the cart."
		if wreck.prior=="bow":return "Cross left to break his bow, or wait behind the cart."
	if mode=="captains" and not enemy.army.committed:
		return "Move toward either outer standard. The centre will follow."
	if not aligned():return movement_help()
	if mode=="captains" and enemy.army.disrupted(count) and cycle<.512:
		return "Shoot now. Their ranks are broken." if window() else "Your first shot scattered this wing. Take the early opening."
	if wreck and wreck.hidden:return "Wood blocks the shot. Track him past the edge."
	if mode=="fourteen" and count==0:
		if not sweep.active:return "Sight the raised lances before you shoot."
		if sweep.marked<7:return sweep.sweep_help(w)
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
	if count>0:demand=TACTICS.mark(mode,order(count)).distance_to(TACTICS.mark(mode,order(count-1)))
	return span*CHALLENGE.reaction(w)+maxf(.0,(demand-2.57)*.252)+minf(1.65,.392*attempts)+(1.54 if charged_shot() else .0)

func ring_start() -> float:
	var onset:=TACTICS.opening(mode,attempts)
	if mode=="captains" and enemy.army.disrupted(count):return maxf(.234,onset-.178)
	return onset

func window() -> bool:
	if mode=="vines":return w.props.snag.opening()
	if salvos:return salvos.opening(self)
	if service:return service.open()
	if duel:return duel.opening()
	if bearing_down() or mode=="barrage":return cycle>.733
	if debris() and debris().hidden:return false
	if mode in PASSAGE:return true
	if mode=="build":return cottage.centered
	if mode=="fourteen" and count==0:return sweep.marked==7 and cycle<.997
	if charged_shot() and not astra.drawn():return false
	var start:=ring_start()
	if start>.0:return cycle>=start and cycle<.981
	return true

func aligned() -> bool:
	if CHALLENGE.guided(w) and mode not in ["build","vines"]:return true
	if salvos:return salvos.alignment()
	if bearing_down():return true
	if duel:return duel.phase!="open" or duel.close_enough()
	if not mode in TACTICS.FLOW:return true
	var to:Vector2=footing()-w.at()
	var tolerance:=minf(1.72,1.13+.164*attempts)
	if mode=="vines" and count==2:tolerance=.558
	return absf(to.x)<tolerance*CHALLENGE.target(w) and absf(to.y)<tolerance*1.06*CHALLENGE.target(w)

func order(i:int) -> int:
	return enemy.army.slot(i) if mode=="captains" else i

func movement_help() -> String:
	if mode=="fourteen":return sweep.move_help(count)
	return TACTICS.help(mode,order(count))

func mark_for_attack() -> Vector2:
	if mode=="fourteen":return sweep.foot(count)
	var wreck=debris()
	if wreck:return wreck.edge(self)
	return TACTICS.mark(mode,order(count))

func footing() -> Vector2:
	return Vector2(base.x,base.z)+mark_for_attack()

func note(line:String,span:=.9) -> void:
	result=line
	show_for=span

func sample(data:Dictionary) -> void:
	var u:=cursor()
	var mark:=mark_for_attack()
	data.activity={"mode":mode,"phase":cycle,"count":count,"total":total(),"hearts":hearts,
		"goal":[u.x,u.y],"footing":[mark.x,mark.y],"open":window(),"aligned":aligned(),"ready":ready(),"aim":[aim.x,aim.y],
		"rail":rail,"x":w.hero.position.x-base.x,"z":w.hero.position.z-base.z,"age":age,
		"attempts":attempts,"resume":resume_step,"retry":retrying,"dodges":dodges,"hits":hit_count,"shots":shots,"focus":drawing.focused,
		"aiming":drawing.aim_source,"drawing":drawing.source,"held":drawing.holding,"latched":drawing.latched}
	if mode=="captains":
		data.activity.wing={"chosen":enemy.army.committed,"first":order(0),"active":order(count),
			"broken":enemy.army.disrupted(count),"other":[TACTICS.mark(mode,order(1)).x,TACTICS.mark(mode,order(1)).y]}
	if mode in ward.DUELS:
		data.activity.guard={"sword":ward.blade,"active":ward.edge>.0,"near":ward.close(self),"parries":ward.stops,"answers":ward.answers}
	if duel:
		var seek:Vector2=duel.input_target()
		data.activity.melee={"state":duel.phase,"seek":[seek.x,seek.y],"deflections":duel.hits}
		if mode in ["commanders","triple","mace","last","grip"]:data.activity.melee.progress=duel.attack
		if mode=="grip":
			data.activity.melee.balanced=duel.planted
			if duel.ground:
				var partner:Vector3=duel.ground.brother.position-duel.ground.site
				data.activity.melee.partner=[duel.ground.next,partner.x,partner.y,partner.z]
			data.activity.melee.heel=duel.ground.heel_gap if duel.ground else .0
			data.activity.melee.held=duel.ground.weight if duel.ground else .0
		if mode=="commanders":data.activity.melee.trap=duel.ground.sample(duel)
		if mode=="triple":data.activity.melee.evaded=duel.slipped
		if mode=="rearm":
			data.activity.melee.progress=duel.attack
			data.activity.change={"hand":duel.hand_error,"reach":duel.reach_error,"set":duel.committed.is_finite(),"binding":duel.collected,"seconds":duel.age}
		if mode=="barrage":
			data.activity.melee.progress=duel.attack
			data.activity.salvo={"side":duel.touch,"roll":duel.dodge,"launched":duel.released,"past":duel.landed,"sent":duel.mesh.visible_instance_count,"safe":duel.close_enough()}
		if mode=="intercept":data.activity.grasp=[duel.contact,duel.grasp]
	if mode=="fourteen" and count==0:
		var end:=sweep.project(w,sweep.lane(enemy.army,1.))
		var right:=sweep.project(w,sweep.lane(enemy.army,.0 if sweep.axis<.0 else 1.))
		data.activity.arc={"active":sweep.active,"marked":sweep.marked,"right":[right.x,right.y],
			"end":[end.x,end.y],"axis":sweep.axis,"prepared":sweep.planted}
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
		var wreck=debris()
		if wreck:
			data.activity.cover={"masked":wreck.hidden,"lost":wreck.lost,"held":wreck.covered,"shelter":wreck.shelter,"early":wreck.early,
				"blocked":wreck.blocked,"lee":[wreck.LEE.x,wreck.LEE.y]}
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
	if not ready() or drawing.source!="" and not drawing.owned:return
	recent=.73
	if ward.blade:
		ward.respond(self)
		return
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
		var wreck=debris()
		if wreck and mode=="axle" and wreck.prior=="bow" and not wreck.shelter and wreck.hidden:
			shoot()
			return
		note(movement_help(),.55)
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
	var pin:Vector2=aim if pinned_aim and not CHALLENGE.guided(w) else spot
	aim=pin
	pinned_aim=false
	shots+=1
	w.archery.aim=aim
	w.archery.marks.assign([focus])
	w.archery.shoulder=w.view.camera.position
	w.archery.release_time=.0
	w.archery.pull=1.
	w.archery.pose(.0)
	w.archery.footing.clear()
	var rig=w.archery
	w.props.armoury.carried[0].hide()
	rig.bow.show()
	flight_from=rig.bow.to_global(rig.bow.nock)
	var dist:float=((pin-spot)*Vector2(w.size)).length()
	hits=dist<=clampf(w.size.y*.085,47.,91.)*w.director.profile.aim_assist*CHALLENGE.target(w) and window()
	flight_end=focus if hits else rig.aim_on_plane(focus.z)
	if mode=="antlers" and count==2 and hits:enemy.herd.loose(self)
	arrow=ARROW.new()
	w.district.root.add_child(arrow)
	arrow.get_child(0).material_override=w.props.shafts
	if mode=="last":w.props.heirloom.indra(arrow)
	arrow.position=flight_from
	path.start(self)
	release_at=.0
	cooldown=.48
	w.director.audio.effect("loose",-8.)

func tick_arrow(dt:float) -> void:
	if release_at<.0:return
	release_at+=dt
	if not arrow:return
	var u:=minf(1.,release_at/flight_time)
	var cart:bool=enemy!=null and enemy.rider!=null
	var delta:=flight_end-flight_from
	var travel:Vector3=path.advance(self,dt)
	var tangent:Vector3=(delta+Vector3.UP*(4.905*flight_time*flight_time*(1.-2.*u))).normalized()
	if path.stopped or path.landed:u=1.
	if u>=1.:
		hits=path.landed
		if cart:enemy.rider.shot_lock=false
	arrow.align_from(travel-tangent*ARROW.LENGTH,tangent)
	if charged_shot():astra.flight(u,flight_end)
	if u>=1.:
		var pinned:bool=cart and hits and enemy.rider.lodge(arrow,focus,tangent)
		if cart and path.stopped:enemy.rider.wreck.embed(enemy,travel,tangent,true)
		if not pinned:arrow.queue_free()
		arrow=null
		if hits:
			if mode=="vines":w.foley.play("leaves",-13.)
			if mode=="spear" and count==0:w.impact("iron",-13.,1.46)
			if mode=="rescue":w.impact("swing",-13.,1.28)
			strike()
		else:
			missed_shots+=1
			if charged_shot():astra.disarm()
			if cart and path.stopped:
				note("Your arrow struck the cart. Find a clear line.",.98)
				return
			note("Wait for the ring to close." if not window() else "Wide. Try the marked point.",.62)

func strike(committed:=false) -> void:
	if mode in ["steel","grip","spear","rescue","club"] and not resistance.strike(w):
		cycle=.0
		note("His guard is weakening. Strike again.",1.1)
		return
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
		elif mode=="captains":w.chosen.first_standard=1 if enemy.army.first_right else -1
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

# Walking, drawing and evading use the same floor. The rocks beneath the
# third vine extend farther out only at the narrow end of the path.
func ground_limits(local_x:float) -> Rect2:
	var half:=4.3
	var north:=-2.94
	var south:=1.26
	match mode:
		"club","steel":
			half=5.
			north=-5.2
			south=1.67
		"commanders":north=-7.79
		"last":south=4.461
		"intercept":north=-3.92
		"vines":
			if count==2:
				var entry:=1.-smoothstep(.663,1.592,absf(local_x-.426))
				north=lerpf(-3.391,-4.632,entry)
	return Rect2(base.x-half,base.z+north,2.*half,south-north)

func keep_ground() -> void:
	var p:Vector3=w.hero.position
	var floor_box:=ground_limits(p.x-base.x)
	w.hero.position.x=clampf(p.x,floor_box.position.x,floor_box.end.x)
	w.hero.position.z=clampf(p.z,floor_box.position.y,floor_box.end.y)

# Clip the leading edge of the rectangle to the first contact on the
# requested ray. A diagonal roll must stop in front of a fallen wheel.
func stop_before(box:Rect2,axis:Vector2,point:Vector3,radius:float) -> Rect2:
	var from:Vector2=w.at()
	var delta:=Vector2(point.x,point.z)-from
	var along:=axis.dot(delta)
	var normal:=axis.cross(delta)
	if along<=.0 or absf(normal)>=radius:return box
	var distance:=maxf(.0,along-sqrt(radius*radius-normal*normal)-.013)
	var stop:=from+axis*distance
	var low:=box.position
	var high:=box.end
	if absf(axis.x)>=absf(axis.y):
		if axis.x<.0:low.x=maxf(low.x,stop.x)
		else:high.x=minf(high.x,stop.x)
	else:
		if axis.y<.0:low.y=maxf(low.y,stop.y)
		else:high.y=minf(high.y,stop.y)
	return Rect2(low,high-low)

func evade() -> void:
	if service or mode in ["grip","intercept"] or not ready() or (mode in PASSAGE+CLOSE and not duel) or sweep.active:return
	if duel and duel.phase not in ["closing","windup","open","recover"]:return
	# The kingfisher perch and the narrow end of this bank have no
	# roll lane. Match the touch controls throughout the three cuts.
	if mode=="vines":return
	var axis:Vector2=w.manual_move if w.test_move else w.view.movement()
	if axis.length()<.16:axis=Vector2.LEFT if w.hero.position.x>=base.x else Vector2.RIGHT
	else:axis=axis.normalized()
	drawing.clear(self)
	ward.clear()
	var bounds:=ground_limits(w.hero.position.x-base.x)
	if mode in ["club","steel"]:
		bounds=stop_before(bounds,axis,duel.actor.position,1.113 if duel.giant else .798)
		if duel.rim:bounds=stop_before(bounds,axis,duel.rim.global_position,1.011)
	elif mode=="commanders":
		bounds=stop_before(bounds,axis,duel.actors[duel.index].position,1.483)
	if w.hero.start_roll(Vector3(axis.x,.0,axis.y),bounds,w.clock):
		w.director.audio.effect("promise-tumble",-11.)
		dodges+=1
		recent=1.
	elif w.hero.brace_until>w.clock:note("No room to dodge. Bracing.",1.1)

func last_threat() -> String:
	match mode:
		"steel","spear","rescue":return "Viradha caught you. Step outside his reach."
		"grip":return "The grip slipped. Pull with your brother."
		"antlers":return "The charge got through. Watch the antlers."
		"fourteen":return "A lance got through. Follow the raised points."
		"flank","gandharva","storm","captains":return "Caught in the volley. Watch for the gap."
		"club":return "The bar caught you. Step inside the swing."
		"commanders":return ["The trident reached you. Guard or roll.","The sword caught you. Move across the shield.","The axe came down. Step off his line."][count]
		"axle","circuit","wheel":return "The team hit you. Move as the driver commits." if bearing_down() else "The arrow got through. Leave the marked line."
		"barrage","triple","rearm":return "Caught by the flight. Wait for the release."
		"mace":return "The mace got through. Shoot it in flight."
		"tree":return "The trunk swept you away. Split it in the air."
		"last":return "Khara closed the gap. Make room to draw."
	return "Find your footing. Try that move again."

func hurt() -> void:
	harm+=CHALLENGE.incoming(w)
	hearts=CHALLENGE.hearts(harm)
	w.foley.play("breath",-8.)
	if hearts==0:
		failed=last_threat()
		resume_step=count if mode not in PASSAGE+["last","intercept"] else 0
		release()
		attempts+=1
		retrying=1.476
		if arrow:
			arrow.queue_free()
			arrow=null
	elif mode in TACTICS.ERRORS:note(TACTICS.ERRORS[mode],1.1)
	elif mode in PASSAGE:note("Steady yourself, then steer back to the gold line.",1.)
	else:note("Move off the line or roll before impact.",1.)

func motion(dt:float) -> void:
	if mode in ["build","grip"] or sweep.active:return
	var p:Vector3=w.hero.position
	var stance=w.archery.footing
	if w.hero.rolling:
		stance.clear()
		w.hero.walk(Vector3.ZERO,dt,w.paths.LIMITS,w.clock)
		return
	var wish:=Vector3(input.x,.0,input.y)
	if mode=="intercept":wish.z=minf(wish.z,.0)
	# Stay in the shooting pose throughout the step, including the transfer
	# to the standing foot. The last shot at Khara requires stillness.
	var drawn:bool=bow_ready and not arrow and mode!="last" and (drawing.source!="" or charged_shot() and astra.active())
	if drawn:
		if move_time>.0:w.hero.stop()
		move_time=.0
		stance.advance(w.hero,wish.limit_length(1.)*(1.34 if w.view.lead=="lakshmana" else .91),dt,w.paths.LIMITS,w.paths)
	else:
		stance.clear()
		if wish.length()>.028:
			w.hero.walk(wish*3.61,dt,w.paths.LIMITS,w.clock)
			move_time=.227
		elif move_time>.0:w.hero.walk(Vector3.ZERO,dt,w.paths.LIMITS,w.clock)
	keep_ground()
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
		# The pair waits at the left rail during Venu's rescue. Rejoin in
		# order as Rama passes instead of doubling back past each other.
		if w.props.flood.state=="safe" and i<2:
			var hold_at:float=.61-(1-i)*1.481
			if goal.z>hold_at:
				goal=Vector3(base.x+w.props.crossing_offset(rope,hold_at)-.84,.0,hold_at)
		if age<.11:actor.position=goal
		var seek:Vector3=(goal-actor.position)*5.
		actor.walk(seek.limit_length(2.79),dt,Rect2(base.x-3.,-12.,6.,27.),w.clock)
		w.view.sync_shadow(w.acting.companions[i])
	w.props.flood.approach(self,dt)
	if local.z< -18.73 and retrying<=.0:
		end_in=.26
		w.hero.stop()

func frame(dt:float,instant:=false) -> void:
	if bow_ready:path.observe(self,dt)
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
	if drawing.locking>.001 and drawing.available(self):
		# Preserve the lane underfoot. A narrower angle gives moving
		# parts more screen space without obscuring incoming marks.
		var shift:=smoothstep(.0,1.,drawing.locking)
		if w.director.profile.reduce_motion:shift*=.277
		var shoulder:Vector3=heel+Vector3(1.34,2.387,3.721)
		eye=eye.lerp(shoulder,shift*.861)
		center=center.lerp(focus,shift*.674)
		w.view.frame(eye,center,47.-6.49*shift,dt,instant)
	elif mode=="last" and duel:
		var shot:Array=duel.lens(self)
		w.view.frame(shot[0],shot[1],shot[2],dt,instant)
	else:w.view.frame(eye,center,49. if mode in CLOSE else 47.,dt,instant)
	if ward.blade:
		ward.pose(self,dt)
	elif bow_ready:
		var show_bow:bool=not hero.rolling and move_time<=.0
		w.archery.bow.visible=show_bow
		w.props.armoury.carried[0].visible=not show_bow
		if show_bow:
			w.archery.shoulder=w.view.camera.position
			w.archery.marks.assign([focus])
			w.archery.aim=aim if pinned_aim else cursor()
			w.archery.pull=smoothstep(.0,.4,age) if release_at<.0 else smoothstep(.28,.62,release_at)
			if charged_shot() and not arrow:w.archery.pull=astra.amount()
			elif drawing.active() and not arrow:w.archery.pull=smoothstep(.0,drawing.PULL,drawing.holding)
			w.archery.release_time=release_at if release_at<.4 else -1.
			w.archery.pose(dt)
	elif not hero.rolling and move_time<=.0:
		hero.rotation.y=PI
		var clip:String="promise/Protect" if mode in CLOSE else hero.rest_clip
		if not hero.player.has_animation(clip):clip=hero.rest_clip
		hero.acting(clip,dt,age,w.clock,{},.0,"resolve",focus,true)

func tick(dt:float) -> void:
	input=w.manual_move if w.test_move else w.view.movement()
	drawing.tick(self,dt)
	ward.tick(self,dt)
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
		w.archery.footing.clear()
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
	if period()>.0:cycle+=warning(dt,cycle)/period()
	if mode=="captains":enemy.army.choose(self)
	if cycle<.42:aim_x=w.hero.position.x
	if enemy:
		var pulse:=cycle
		if mode=="fourteen" and count==0 and sweep.marked<7:pulse=cycle*.53
		focus=enemy.animate(dt,age,pulse,count,aim_x-base.x)
		if drawing.focused and debris() and debris().hidden:
			drawing.focused=false
			drawing.locking=.0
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
		if mode=="axle" and enemy.rider.shaft_down:
			# Dushana cannot fire after losing his bow. Missing a pass
			# brings the chariot back around instead of a phantom arrow.
			if bearing_down():
				if not evaded and not debris().screen(self):hurt()
				enemy.rider.returning=false
			else:
				enemy.rider.returning=true
				note("The horses are turning back. Get clear.",.913)
		elif not evaded and debris() and debris().screen(self):
			if bearing_down():strike()
		elif evaded and (mode=="barrage" or bearing_down()):strike()
		elif not evaded:hurt()
		else:note("Clear. Answer the next attack.",.86)
		cycle=.0
		aim_x=w.hero.position.x

func in_scene() -> bool:
	return w.passage in IN_SCENE and mode==IN_SCENE[w.passage][1]

func finish() -> void:
	if w.replay_goal and not w.replay_goal.continues(self):
		w.replay_goal.concluded=true
		return
	var finish_pos:Vector3=w.hero.position if mode in PASSAGE+["knots","reeds","tracks"] else base
	if service:
		service.clear(w)
		service=null
	if enemy:
		if mode=="axle" and debris():w.chosen["wheel_line"]="right" if debris().early else "left"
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
	if in_scene():
		release()
		mode=""
		w.finish_insert()
		return
	if mode=="rearm":
		w.chosen.erase("broken_bow")
		w.chosen.rearm=true
		duel=null
		release()
		mode=""
		w.finish_insert()
		return
	w.hero.position=finish_pos
	w.hero.rotation.y=PI
	w.chosen[mode]=true
	duel=null
	salvos=null
	ward.blade=false
	ward.hand=null
	release()
	w.view.has_shown=false
	mode=""
	if w.replay_goal:
		var health:=hearts
		var injury:=harm
		w.leg+=1
		w.choose_objective(true)
		start(w.target.task)
		hearts=health
		harm=injury
		return
	w.resolve()

func aim_at(point:Vector2) -> void:
	pinned_aim=true
	aim=(point/w.size).clamp(Vector2(.02,.05),Vector2(.98,.94))

func handle(event:InputEvent) -> void:
	if mode=="snare" and service.state=="approach" and (event is InputEventKey and event.keycode==KEY_C or event is InputEventJoypadButton and event.button_index==JOY_BUTTON_LEFT_SHOULDER):
		if event.pressed and not event.is_echo():service.change_height(self)
		return
	if ward.handle(self,event) or drawing.handle(self,event):return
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
			if mode!="timber" and not choosing and not (mode=="trustwing" and service.hits(event.position)) and w.director.profile.stick_side(event.position,w.size) and event.position.distance_to(mark)>95.:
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
