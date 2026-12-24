extends "res://mithila/space/borrowed/hunt_field.gd"
# The same gesture as in the forest where Rama and Jatayu first met.
# No shot, timer, score, or risk of missing the bird's last words.
const BIRD=preload("res://mithila/space/borrowed/vulture.gd")
const BOW=preload("res://mithila/space/dandaka/descent.gd")
var bird:=BIRD.new()
var bow:=BOW.new()
var old:Node3D
var brother
var relax:=.0
var guided:=false
var place:=Vector3.ZERO
var approach:=.0
var focus:=Vector3.ZERO
var father:=false

func setup() -> void:
	change("lower",true)
	w.tasks.keep_position=true
	brother=w.view.actors.lakshmana
	w.acting.showing("lakshmana",true)
	w.hero.walk_clearance=null
	brother.walk_clearance=null
	old=w.district.root.get_node_or_null("Sign_vulture")
	if old:old.hide()
	place=Vector3(1.,.0,57.)
	bird.build(stage)
	bird.root.position=place
	bird.root.rotation.y=PI
	w.hero.rotation.y=.0
	brother.position=base+Vector3(-.984,.0,-.441)
	bow.bow=w.props.part("surya_bow",stage,Vector3.ZERO,.0,false)
	w.props.armoury.carried[0].hide()
	choices.assign([place+Vector3(.842,.0,-.882),place+Vector3(-.793,.0,-1.247)])
	selected=0 if w.chosen.get("iv_sight","feather")=="silk" else 1

func ready_here() -> bool:return w.hero.position.distance_to(choices[selected])<.531

func prompt() -> String:
	match state:
		"lower":return "Lower bow"
		"approach":return "Kneel" if ready_here() else "Approach"
		"address":return "Speak"
	return ""

func advice() -> String:
	match state:
		"lower":return "Draw down to lower Rama’s bow."
		"approach":return "Come close enough to hear him."
		"address":return "What will Jatayu hear first? Choose left or right."
	return ""

func point(p:Vector2) -> void:
	if state=="address":selected=0 if p.x<w.size.x*.5 else 1
	elif state=="approach":selected=nearest(p)
	act()

func act() -> void:
	match state:
		"lower":guided=true
		"approach":
			if not ready_here():
				moving_to=choices[selected]
				return
			w.hero.stop()
			change("address")
			selected=1 if w.chosen.get("iv_taken",false) else 0
		"address":
			change("speak")
			father=selected==0
			w.chosen.iv_jatayu_message="father" if father else "sita"
			w.chosen.iv_lowered=true
			say("Rama","I am here, my father’s friend." if father else "Sita knew you would come to her.",2.311)

func update(dt:float,axis:Vector2) -> void:
	w.props.hands.restore()
	w.props.family.restore()
	bird.testimony(time,false)
	focus=bird.eye_position()
	if state=="lower":
		var lowering:=maxf(axis.y,1. if guided else .0)
		relax=clampf(relax+dt*lowering*.927,.0,1.)
		playing=lowering>.0
		listen(w.hero,dt,focus,"warn")
		bow.hold(w,smoothstep(.0,1.,relax))
		if relax>=1.:
			bow.bow.hide()
			w.props.armoury.carried[0].show()
			w.foley.play("leaves",-16.)
			change("approach")
	elif state=="approach":
		if absf(axis.x)>.232:selected=0 if axis.x<.0 else 1
		walk(-axis,dt,1.614,Rect2(-1.927,52.137,6.612,4.161),focus)
	else:
		if state=="address":cycle(axis,2,dt)
		approach=move_toward(approach,1.,dt*1.49)
		listen(w.hero,dt,focus,"grief")
		w.props.family.body(w.hero).lower(approach,.437,true,false)
		if state=="speak" and time>2.32:w.tasks.complete()
	var destination:=place+Vector3(-1.569,.0,-1.319)
	if brother.position.distance_to(destination)>.126:
		move(brother,((destination-brother.position)*3.21).limit_length(1.946),dt,Rect2(-2.,51.,7.,7.),focus)
	else:listen(brother,dt,focus,"grief")
	w.view.sync_shadow("lakshmana")
	var mid:Vector3=w.hero.eye_position().lerp(focus,.611)
	var eye:Vector3=mid+Vector3(2.614,1.491,-4.67)
	if state=="approach":eye=mid+Vector3(.17,2.138,-4.322)
	elif state in ["address","speak"]:
		eye=mid+Vector3(1.74 if w.hero.position.x>place.x else -1.74,.813,-2.38)
	lens(eye,mid,43.17,dt)

func overlay(g) -> void:
	if state=="lower":
		var middle:=Vector2(g.size.x*.5,g.size.y*.676)
		g.draw_arc(middle,41.,.0,TAU,38,g.INK,9.,true)
		g.draw_arc(middle,41.,-PI*.5,-PI*.5+TAU*relax,38,g.GOLD,5.,true)
		g.arrow(Vector2.DOWN,24.,middle,g.CREAM)
	elif state=="approach":
		for i in 2:g.diamond(g.projected(choices[i]),12. if selected==i else 8.,g.GOLD if selected==i else g.CREAM)
	elif state=="address":
		for i in 2:
			var middle:=Vector2(g.size.x*.5+(i-.5)*314.,g.size.y*.716)
			var box:=Rect2(middle-Vector2(151.,44.),Vector2(302.,88.))
			g.strip(box)
			if selected==i:g.draw_rect(box,g.GOLD,false,2.87)
			g.text_ink("My father’s friend" if i==0 else "Sita trusted you",middle+Vector2.DOWN*7.,21,g.GOLD if selected==i else g.CREAM,281.,true)

func report(data:Dictionary) -> void:
	data.lower=relax
	data.near=ready_here()
	data.error=bow.error
	var delta:Vector3=w.hero.position-choices[selected]
	data.seek=[delta.x,delta.z]

func end() -> void:
	w.props.hands.restore()
	w.props.family.restore()
	w.props.armoury.carried[0].show()
	if old:old.show()
