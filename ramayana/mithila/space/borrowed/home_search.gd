extends "res://mithila/space/borrowed/hunt_field.gd"
# The same basket and the screen Rama called toward. A player can check
# either place first or ask Lakshmana what Sita said before he left.
const FLOWER=preload("res://mithila/space/borrowed/hunt_flowers.gd")
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const LIMIT:=Rect2(-13.136,-11.699,11.362,8.19)
const SCREEN:=Vector3(-10.42,.0,-7.476)
const TRAY:=Vector3(-4.826,.0,-6.151)
const BANK:=Vector3(-1.11,.0,-3.21)
var brother
var pages:Array[Node3D]=[]
var hands:=GRIP.new()
var tray:Node3D
var stem:Node3D
var opening:=.0
var recalled:=false
var white:=false
var sign_side:=0
var requested:=false
var searched:=[false,false]

func setup() -> void:
	w.hero.rotation.y=.0
	brother=w.view.actors.lakshmana
	w.acting.showing("lakshmana",true)
	brother.position=base+Vector3(1.611,.0,.212)
	w.hero.walk_clearance=null
	brother.walk_clearance=null
	white=w.chosen.get("iv_blossom","amber")=="white"
	sign_side=0 if w.chosen.get("iv_sign","thread")=="thread" else 1
	selected=0 if w.chosen.get("iv_home_choice","trunk")!="trunk" else 1
	choices.assign([SCREEN+Vector3.UP*1.1,TRAY+Vector3.UP*.29])
	for i in 2:
		var flap:=FORM.new()
		var direction:=1. if i==0 else -1.
		for j in 8:
			var root:=Vector3(j*.151*direction,.0,.104*cos(j*3.46))
			var leaf:=root+Vector3(.174*direction,1.792+.217*sin(4.183*j),.027)
			flap.rod(root,leaf,.017,.011,Color("7d8a42"),5)
			for k in 9:
				var mid:=root.lerp(leaf,.172+.098*k)
				var side:=1. if (k+j)%2 else -1.
				var tip:=mid+Vector3(side*(.154+.081*cos(4.*k)),.108*sin(j+k*2.91)-.102,.124*sin(2.71*j+k))
				var ridge:=mid.lerp(tip,.48)+Vector3.FORWARD*.038
				var edge:=Vector3(.019*side,.064+.016*sin(j*6.+k),.0)
				var tint:=Color("526537").lerp(Color("8b9e49"),.45+.39*sin(j*1.62+k))
				flap.section(mid,ridge+edge,tip,ridge,tint,tint.lightened(.13))
				flap.section(mid,ridge,tip,ridge-edge,tint,tint.darkened(.23))
				flap.rod(mid,ridge,.004,.002,Color("a1a451"),4)
		pages.append(flap.finish(stage,SCREEN+Vector3.LEFT*1.17*direction))
	tray=w.props.part("small_tray",stage,TRAY+Vector3.UP*.03,.417,false)
	var fruit:=FORM.new()
	for i in 8:
		fruit.oval(Vector3(cos(i*1.973)*.123,.075,.07*sin(i*3.61)),Vector3(.104,.078,.084),Color("e4be66") if i%2 else Color("b87137"),5)
	fruit.finish(tray)
	var sprig:=FORM.new()
	FLOWER.flower(sprig,Vector3.ZERO,white)
	stem=sprig.finish(stage,TRAY+Vector3(.021,.171,-.03))
	change("seek",true)

func site() -> Vector3:return (SCREEN if selected==0 else TRAY)+Vector3.FORWARD*.76
func at_site() -> bool:return site().distance_to(w.hero.position)<.823

func prompt() -> String:
	if state=="seek":
		if at_site():return "Part leaves" if selected==0 else "Look inside"
		return "Search"
	if state=="open":return "Part leaves" if selected==0 else "Turn stem"
	if state=="recall":return "Show me"
	if state=="clue":return "Look down"
	return ""

func secondary() -> String:
	if state=="seek" and not recalled:return "Ask him"
	if state=="clue" and not searched.has(false):return ""
	return "Keep looking" if state=="clue" else ""

func alternate() -> void:
	if state=="seek" and not recalled:
		recalled=true
		w.hero.stop()
		change("recall")
		if w.chosen.get("iv_plea","help")=="wait":
			say("Lakshmana","She said she would stay at the door. Try the post by the leaves.",4.26)
		else:
			say("Lakshmana","She asked me to bring you back. She was here, beside the bowl.",4.08)
	elif state=="clue" and searched.has(false):
		selected=1-selected
		change("seek")

func advice() -> String:
	if state=="seek":return "Check the screen of leaves or look in Sita’s basket."
	if state=="open":return "Draw the leaves apart." if selected==0 else "Turn the sprig to see how she bound it."
	if state=="clue":return "Follow the sign to the last footprints, or search the other side." if searched.has(false) else "Follow the sign to the last footprints."
	return ""

func point(p:Vector2) -> void:
	if state=="seek":
		selected=nearest(p)
		act()
	elif state=="open":
		opening=maxf(opening,clampf(absf(p.x/w.size.x-.5)*3.72,.0,1.))
		act()
	else:act()

func act() -> void:
	match state:
		"seek":
			if not at_site():
				moving_to=site()
				return
			w.hero.stop()
			change("open",true)
			opening=.0
			requested=false
		"open":requested=true
		"recall":
			if time<.299:return
			selected=sign_side
			change("seek")
			moving_to=site()
		"clue":
			if time<.629:return
			w.chosen.iv_home_search="screen" if selected==0 else "basket"
			w.chosen.iv_last_words=recalled
			w.chosen.iv_inspected_both=not searched.has(false)
			w.tasks.complete()

func find(dt:float,axis:Vector2) -> void:
	if absf(axis.x)>.192 and absf(axis.x)>absf(axis.y)*.499:selected=0 if axis.x>.0 else 1
	walk(-axis,dt,3.678,LIMIT)
	if w.hero.position.distance_to(SCREEN)<.612:
		var delta:Vector3=w.hero.position-SCREEN
		w.hero.position=SCREEN+delta.normalized()*.619 if delta.length()>.01 else SCREEN+Vector3.FORWARD*.619
	var middle:Vector3=w.hero.position.lerp(SCREEN.lerp(TRAY,.5),.464)
	lens(middle+Vector3(.27,6.806,-3.628),middle+Vector3(.0,.725,-.194),56.7,dt)

func open(dt:float,axis:Vector2) -> void:
	if state=="open":
		if requested or axis.length()>.131:
			opening=minf(1.,opening+dt*(1.17 if requested else axis.length()*1.412))
			playing=true
		else:playing=false
	if opening>.996 and state=="open":
		searched[selected]=true
		change("clue")
		w.foley.play("leaves",-16.)
		if selected==0:
			say("Rama","A thread from her flowers. She tied it on the post." if sign_side==0 else "No one. Something has stained the ground near the door.",3.61)
		else:
			say("Rama","Her basket. The stems are cut at an angle, like the flowers I gave her.",3.816)
	var mark:Vector3=choices[selected]
	listen(w.hero,dt,mark,"grief")
	if selected==0:
		for j in 2:
			var bank:float=1. if j==0 else -1.
			pages[j].rotation.y=-bank*opening*1.41
			var hand:=pages[j].to_global(Vector3(.891*bank,1.166,.0))
			hands.touch(w.hero,j==1,hand,Vector3.UP,Vector3.RIGHT,opening,.69)
		lens(SCREEN+Vector3(1.772,1.788,-1.067),SCREEN+Vector3(.0,1.097,-.128),42.7,dt)
	else:
		stem.rotation.z=opening*PI
		stem.position.y=TRAY.y+.166+opening*.083
		hands.touch(w.hero,true,stem.position,Vector3.UP,Vector3.RIGHT,opening,.681)
		lens(TRAY+Vector3(.391,1.19,-.347),stem.position,29.81,dt)

func update(dt:float,axis:Vector2) -> void:
	hands.restore()
	if state=="seek":find(dt,axis)
	elif state=="recall":
		listen(w.hero,dt,brother.eye_position(),"grief")
		var focus_view:Vector3=w.hero.eye_position().lerp(brother.eye_position(),.511)
		lens(focus_view+Vector3(.0,.6,-4.91),focus_view,50.11,dt)
		if time>4.28:act()
	else:open(dt,axis)
	var goal:Vector3=w.hero.position+Vector3(1.147,.0,.571) if state=="recall" else BANK
	if brother.position.distance_to(goal)>.2:move(brother,(goal-brother.position).limit_length(3.797),dt,Rect2(-13.,-11.71,13.,10.2))
	else:listen(brother,dt,w.hero.eye_position())
	w.view.sync_shadow("lakshmana")

func overlay(g) -> void:
	if state=="seek":
		for i in 2:
			var p:Vector2=g.projected(choices[i])
			g.diamond(p.clamp(Vector2(58.,155.),g.size-Vector2(61.,122.)),14. if selected==i else 9.,g.MINT if searched[i] else g.GOLD)
	elif state=="open":
		var p:Vector2=g.size*Vector2(.5,.49)
		g.draw_arc(p,68.,.0,TAU,46,g.INK,6.,true)
		g.draw_arc(p,68.,-.5*PI,-.5*PI+TAU*opening,46,g.GOLD,3.28,true)

func report(data:Dictionary) -> void:
	data.asked=recalled
	data.near=at_site()
	data.visits=searched
	data.opening=opening
	var delta:Vector3=w.hero.position-site()
	data.seek=[delta.x,delta.z]

func end() -> void:hands.restore()
