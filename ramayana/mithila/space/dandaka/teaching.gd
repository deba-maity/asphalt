extends RefCounted
# At the hermitage the archer learns the draw without loosing a shaft.
# Everything on the stand can be studied. The tension and glow are the same
# ones Rama will need for the Gandharva weapon and the shot against Khara.
const BOW=preload("res://scripts/bow.gd")
const HAND=preload("res://scripts/chapter_hand.gd")
const ASTRA=preload("res://mithila/space/dandaka/astra.gd")
const TITLES:=["Vishnu’s bow","The two quivers","The sword","The arrow"]
const DETAILS:=[
	"Set your grip. Turn the upper limb towards the sky.",
	"Reach over either shoulder. Neither quiver runs dry.",
	"A sword in a blue sheath, given with the bow.",
	"A single shaft with a point of bright steel."]
var w
var relic
var state:="gifts"
var bow
var spark:=ASTRA.new()
var effects:Node3D
var focus:=0
var wait:=.0
var t:=.0
var age:=.0
var amount:=.0
var settle:=.0
var manual:=false
var selected:=[true,false,false,false]
var center:=Vector3.ZERO
var sight:Vector3

func setup(a) -> void:
	w=a.w
	relic=w.props.heirloom
	effects=w.props.bundle(w.district.root,a.base)
	w.hero.position=a.base+Vector3(1.37,.0,2.081)
	w.hero.rotation.y=PI
	for id in w.view.actors:
		var actor=w.view.actors[id]
		w.acting.showing(id,false)
		actor.stop()
	var rig=w.hero.rig
	if not w.hero.player.has_animation_library("range"):
		w.hero.player.add_animation_library("range",preload("res://mithila/space/archery.res"))
	bow=BOW.new()
	rig.add_child(bow)
	bow.hide()
	w.props.dress_bow(bow)
	relic.fit(bow)
	relic.gift.transform=relic.rack
	relic.gift.show()
	relic.display.show()
	spark.build(w,effects,"last")
	sight=w.hero.eye_position()+Vector3(.0,.593,-14.4)
	w.hero.acting(w.hero.rest_clip,.0,.0,w.clock,{},.0,"resolve",sight,true)
	w.props.armoury.carried[0].hide()
	render(a,.0,true)

func station(j:int) -> Vector3:
	match j:
		0:return relic.gift.global_position
		1:return relic.display.global_position+Vector3(-.067,.656,.014)
		2:return relic.display.global_position+Vector3(-.036,.315,.157)
		_:return relic.display.global_position+Vector3(.63,.81,.12)

func open() -> bool:return state=="gifts" or state=="draw" and amount>=.994
func prompt() -> String:
	if state=="gifts":return "Take bow"
	if state=="draw":return "Ease string" if open() else "Draw"
	return "Lower bow"

func help(touch:bool) -> String:
	if state=="gifts":return "Tap a gift to inspect it or take the bow." if touch else "%s to inspect the gifts. Take the bow when ready."%w.steer_keys()
	if state=="draw":
		if open():return "Full draw. Ease the string without firing."
		if manual:return "Wait for the light to settle, then ease the string."
		return "Push up to draw or press Draw." if touch else "Hold %s or press %s to draw the string."%[w.key_label(KEY_W),w.key_label(KEY_E)]
	return "The bow is yours."

func sample(data:Dictionary) -> void:
	data.gift={"state":state,"index":focus,"ready":open(),"strength":amount,"considered":selected,
		"bow":bow.visible,"quivers":relic.display.visible,"assisted":manual,"points":[]}
	for j in 4:
		var uv:Vector2=w.view.camera.unproject_position(station(j))/Vector2(w.view.viewport.size)
		data.gift.points.append([uv.x,uv.y])

func point(a,p:Vector2) -> void:
	if state!="gifts":return
	var nearest:=INF
	for j in 4:
		var projected:Vector2=w.view.camera.unproject_position(station(j))/Vector2(w.view.viewport.size)*w.size
		var d:=p.distance_to(projected)
		if d<nearest:
			focus=j
			nearest=d
	selected[focus]=true

func act(a) -> void:
	if state=="gifts":
		state="draw"
		a.count=1
		w.acting.showing(w.view.lead,true)
		bow.show()
		relic.gift.hide()
		t=.0
		w.foley.play("bangle",-16.)
		render(a,.0,true)
		return
	if state!="draw":return
	if open():
		w.director.audio.effect("bow-creak",-16.,.813)
		state="ease"
		a.count=2
		t=.0
	else:manual=true

func tick(a,dt:float) -> void:
	t+=dt
	age+=dt
	if state=="gifts":
		wait-=dt
		if absf(a.input.x)<.113:wait=.0
		elif absf(a.input.x)>.352 and wait<=.0:
			focus=posmod(focus+(1 if a.input.x>.0 else -1),4)
			inspect()
			wait=.354
	elif state=="draw":
		if manual or a.input.y<-.117:
			if not spark.active():spark.draw(w)
			spark.charge(w,dt,bow)
			amount=spark.amount()
		if amount>.993:
			if settle==.0:w.director.audio.effect("promise-arrival",-17.,.693)
			settle+=dt
	elif state=="ease":
		amount=1.-smoothstep(.0,.971,t)
		spark.age=ASTRA.FULL*amount
		if t<.756:spark.charge(w,.0,bow)
		else:spark.disarm()
		if t>1.317:
			a.finish()
			return
	render(a,dt)

func inspect() -> void:
	selected[focus]=true
	w.director.audio.effect("leaf-step",-19.,1.17)

func render(a,dt:float,instant:=false) -> void:
	if state=="gifts":
		a.focus=station(focus)
		var shelf:Vector3=relic.display.global_position
		center=(shelf+Vector3(.0,.973,.0)).lerp(a.focus,.157)
		w.view.frame(center+Vector3(.303*sin(age*.71),.391,3.04),center,41.,dt,instant)
		return
	var hero=w.hero
	var duration:=1.043+.676*amount
	hero.acting("range/Shoot",dt,duration,w.clock,{},.0,"resolve",sight,true)
	var wrist:Transform3D=hero.rig.get_bone_global_pose(hero.wrist_l)
	var left:=wrist*HAND.marker(HAND.FIELD_RADIUS)
	var right:Vector3=hero.rig.get_bone_global_pose(hero.wrist_r)*Vector3(.0,.084,.018)
	var cant:=wrist.basis.orthonormalized()*HAND.on_handle(Basis.IDENTITY).transposed()
	bow.pose(left,right,cant,smoothstep(.62,1.62,duration),.0,right,duration,Vector3.FORWARD)
	bow.arrow.hide()
	a.focus=bow.to_global(bow.nock)
	var target:Vector3=hero.position+Vector3(-.124,1.377,-.177)
	var edge:=Vector3(-2.846,.183,-.634-.512*amount)
	w.view.frame(target+edge,target,38.,dt,instant)

func overlay(g,a) -> void:
	if state=="gifts":
		for i in 4:
			var at:Vector2=g.projected(station(i))
			g.diamond(at,10. if focus==i else 6.,g.MINT if focus==i else g.GOLD,focus==i)
		var centre:=Vector2(g.size.x*.5,g.size.y-74.)
		g.strip(Rect2(centre-Vector2(289.,51.),Vector2(578.,99.)))
		g.text_ink(TITLES[focus],centre+Vector2.UP*9.,23,g.CREAM,559.,true,true)
		g.text_ink(DETAILS[focus],centre+Vector2.DOWN*25.,17,g.GOLD,559.,true)
	elif state=="draw":
		var at:=Vector2(153.,g.size.y*.568)
		g.draw_arc(at,57.,.0,TAU,50,g.INK,9.,true)
		g.draw_arc(at,57.,-.5*PI,-.5*PI+TAU*maxf(.003,amount),50,g.MINT if open() else g.GOLD,6.,true)
		g.diamond(at,13.,g.MINT if open() else g.CREAM,open())
		if w.touch:g.piloting()

func clear(_walk) -> void:
	relic.display.hide()
	relic.gift.hide()
	relic.replace_carried(false)
	w.props.armoury.carried[0].show()
	bow.queue_free()
	effects.queue_free()
