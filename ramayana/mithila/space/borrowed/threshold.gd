extends "res://mithila/space/borrowed/hunt_field.gd"
# Sita chooses how to leave evidence. There is no escape timer and no
# branch in which a different offering would have prevented the attack.
const GUEST=preload("res://mithila/space/borrowed/signwork.gd")
const KING=preload("res://mithila/space/borrowed/king.gd")
const FLOWERS=preload("res://mithila/space/borrowed/hunt_flowers.gd")
const FIT=preload("res://mithila/space/kosala/grip.gd")
const STONE:=Vector3(-7.76,.0,-9.77)
const REED:=Vector3(-9.714,.0,-8.139)
const FIELD:=Rect2(-11.884,-10.993,5.392,4.63)
var grip:=FIT.new()
var details:=GUEST.new()
var crown:=KING.new()
var guest
var plate:Node3D
var bowl:Node3D
var ribbon:Node3D
var stain:Node3D
var wrist:Node3D
var staff:Node3D
var twine:Node3D
var item:Node3D
var water:=true
var stop:=Vector3.ZERO
var knot:=false
var light:=.0
var offset:=.0
var pointer:=-1.
var reveal:=.0
var root:=Vector3.ZERO
var angle_default:=.0

func setup() -> void:
	w.tasks.keep_position=false
	water=w.chosen.get("hospitality","water")=="water"
	var disguise:=mode=="threshold_hand"
	for id in w.view.actors:
		w.acting.showing(id,id=="sita" or id==("vasishtha" if disguise else "warden"))
		w.view.actors[id].walk_clearance=null
	guest=w.view.actors.vasishtha if disguise else w.view.actors.warden
	guest.position=base+Vector3(.697,.0,.05)
	guest.rotation.y=-1.662
	w.hero.position=base+Vector3(-.628,.0,-.086)
	w.hero.rotation.y=1.46
	ribbon=FLOWERS.put_on(w,stage)
	var mat:Node3D=w.props.part("reed_mat",stage,base+Vector3(.58,.012,.519),1.414,false)
	mat.scale=Vector3(.69,1.,.72)
	bowl=details.bowl(stage,base+Vector3(-.31,.032,.57))
	plate=w.props.part("small_tray",stage,base+Vector3(-.41,.025,-.58),.87,false)
	fruit_tray()
	item=bowl if water else plate
	item.position=base+Vector3(.234,.032,.228)
	if disguise:
		change("wrist",true)
		stop=base+Vector3(.03,.778,.13)
		const MOUNT=preload("res://mithila/space/company/offering_mount.gd")
		MOUNT.mount(item,MOUNT)
		item.bearer=w.hero
		item.rim=.094 if water else .14
		# A pale welt and a worn strip mark the bow arm. The guest
		# turns it away from the light as he reaches for the offering.
		var mark:=FORM.new()
		for j in 2:
			var p:=Vector3(.0,.017*j,.0)
			mark.rod(p,p+Vector3.UP*.011,.038,.038,Color("843c2e") if j else Color("c08160"),18)
		wrist=mark.finish(stage)
		preload("res://mithila/space/company/hand_prop.gd").mount(wrist,preload("res://mithila/space/company/wrist_mark.gd"))
		wrist.wearer=guest
		if guest.pilgrim and is_instance_valid(guest.pilgrim.walking_stick) and guest.pilgrim.walking_stick.visible:
			staff=guest.pilgrim.walking_stick
			staff.hide()
		light=-.347 if water else .349
		offset=.331 if water else -.346
		if w.chosen.get("iv_plea","help")=="wait":
			say("Sita","I can see you from the door. Please, sit in the light.",2.842)
		else:say("Sita","Your hand. Have you been hurt?",2.336)
	else:
		change("sign",true)
		guest.scale*=KING.REVEAL_SCALE
		crown.build(guest)
		guest.position+=Vector3(.567,.0,1.414)
		knot=w.chosen.get("iv_lookout","stones")=="thicket"
		var branch:=FORM.new()
		branch.rod(REED,REED+Vector3(.0,1.443,.0),.074,.026,Color("885025"),6)
		branch.rod(REED+Vector3.UP*.752,REED+Vector3(-.387,1.226,.039),.032,.019,Color("84432b"),5)
		branch.finish(stage)
		choices.assign([REED+Vector3.UP*.879,STONE+Vector3.UP*.152])
		item.position=STONE+Vector3.UP*.027
		var tie:=FORM.new()
		for j in 3:tie.rod(Vector3.UP*(j*.024),Vector3.UP*(j*.024+.023),.074,.072,Color("af3132"),7)
		tie.rod(Vector3.ZERO,Vector3(.173,-.392,.048),.022,.016,Color("be2c34"),4)
		twine=tie.finish(stage)
		twine.hide()
		var spill:=FORM.new()
		for j in 9:
			spill.oval(Vector3(.093*j,.011,.157*sin(j*.74)),Vector3(.169,.012,.095),Color("618282") if water else Color("8b342b"),5)
		stain=spill.finish(stage,STONE)
		stain.hide()
		say("Sita","Rama will come looking for me. He must know where I stood.",3.725)

func reach() -> Vector3:return REED+Vector3.RIGHT*.432 if knot else STONE+Vector3.FORWARD*.426
func distance() -> float:return w.hero.position.distance_to(reach())
func visible_mark() -> bool:return absf(offset-light)<.136
func ready() -> bool:return reveal>.21 and visible_mark()

func prompt() -> String:
	if state=="wrist":return "Examine" if ready() else "Catch light"
	if state=="sign":
		if distance()>.71:return "Go closer"
		return "Tie thread" if knot else "Tip bowl" if water else "Crush fruit"
	return ""

func advice() -> String:
	if state=="wrist":
		if ready():return "Look at the two marks across the wrist."
		return "Shift the bowl until the wrist catches the light." if water else "Move the fruit into the light to see his wrist."
	if state=="sign":return "Tie thread on the post or leave a stain by the prints."
	return ""

func point(p:Vector2) -> void:
	if state=="wrist":
		offset=clampf((p.x/w.size.x-.5)/.367,-.506,.506)
		if ready():act()
	elif state=="sign":
		knot=nearest(p)==0
		act()

func act() -> void:
	if state=="wrist":
		if not ready():
			pointer=.998
			mistakes+=1
			return
		w.chosen.iv_wrist="string"
		change("seen")
		say("Sita","That is the mark of a bowstring. Who carries a bow beneath these robes?",3.713)
	elif state=="sign":
		if distance()>.71:
			moving_to=reach()
			return
		w.hero.stop()
		w.chosen.iv_sign="thread" if knot else "water" if water else "fruit"
		root=item.position
		angle_default=item.rotation.z
		change("place")
		if knot:twine.show()
		else:stain.show()

func display(dt:float,axis:Vector2) -> void:
	pointer-=dt
	if state=="wrist":
		if absf(axis.x)>.16:
			offset=clampf(offset+axis.x*dt*.723,-.507,.507)
			pointer=-1.
		elif pointer>.0:offset=move_toward(offset,light,dt*.937)
		playing=absf(axis.x)>.16 or pointer>.0
		reveal=move_toward(reveal,1. if visible_mark() else .0,dt*2.318)
	else:
		reveal=move_toward(reveal,1.,dt*2.64)
		# Let the last warm light die as Sita recognises the bowstring.
		w.district.grade.set_shader_parameter("dread",.68*smoothstep(.44,3.35,time))
		if time>3.72 and remaining<=.0:w.tasks.complete()
	item.position=stop+Vector3(.0,.058*sin(time*2.11),offset)
	var toward:=item.position+Vector3.UP*.137
	var elbow:=toward+Vector3(.083,.048,.0)
	guest.position.y=base.y-.207
	w.hero.position.y=base.y-.19
	listen(w.hero,dt,toward,"look")
	listen(guest,dt,w.hero.eye_position(),"warn")
	grip.touch(guest,true,elbow,Vector3.UP,Vector3.LEFT,1.,.43)
	grip.touch(w.hero,false,item.position-Vector3(item.rim,.018,.0),Vector3.UP,Vector3.RIGHT,1.,.31)
	wrist.visible=reveal>.091
	var aim:=stop+Vector3(.147,.198,.0)
	var eye:=aim+Vector3(-.824,.695,1.081)
	var focus:=aim.lerp(wrist.global_position,.822*reveal) if wrist.visible and wrist.global_position.distance_to(aim)<.872 else aim
	lens(eye,focus,39.-reveal*12.1,dt)
	w.view.sync_shadow("vasishtha")

func signpost(dt:float,axis:Vector2) -> void:
	crown.restore()
	if state=="sign":
		if absf(axis.x)>.174:knot=axis.x<.0
		walk(axis,dt,2.648,FIELD,guest.eye_position())
	else:
		var t:=smoothstep(.0,1.16,time)
		var target:Vector3=choices[0 if knot else 1]
		listen(w.hero,dt,target,"resolve")
		grip.touch(w.hero,true,target,Vector3.UP,Vector3.LEFT,sin(t*PI),.432)
		if knot:
			twine.position=w.hero.palm(true).lerp(target,t)
			twine.scale=Vector3.ONE*(.314+.686*t)
		else:
			var spin:=2.729 if water else .552
			item.rotation.z=angle_default+spin*t
			item.position=root+Vector3(-.035*t,(.116 if water else .031)*t+.087*sin(PI*t),.041*t)
			stain.scale=Vector3.ONE*maxf(.016,smoothstep(.244,.987,t))
		if time>1.39:w.tasks.complete()
	listen(guest,dt,w.hero.eye_position(),"resolve")
	crown.pose(time)
	var center:=Vector3(-8.09,1.118,-9.184)
	lens(center+Vector3(.16,3.048,4.963),center,47.6,dt)
	w.view.sync_shadow("warden")

func update(dt:float,axis:Vector2) -> void:
	grip.restore()
	if state in ["wrist","seen"]:display(dt,axis)
	else:signpost(dt,axis)
	FLOWERS.follow(w,ribbon)

func overlay(g) -> void:
	if state=="wrist":
		var center:=Vector2(g.size.x*.5,g.size.y*.701)
		var band:float=g.size.x*.367
		var target:=center+Vector2.RIGHT*band*light
		var cursor_point:=center+Vector2.RIGHT*band*offset
		g.draw_line(center-Vector2.RIGHT*band*.506,center+Vector2.RIGHT*band*.506,g.INK,9.,true)
		g.draw_line(target-Vector2.RIGHT*.136*band,target+Vector2.RIGHT*.136*band,g.GOLD,6.,true)
		g.diamond(cursor_point,12.,g.MINT if ready() else g.CREAM)
		if ready():ring(g,wrist.global_position,32.,g.GOLD)
	elif state=="sign":
		for i in 2:
			var active:bool=knot==(i==0)
			ring(g,choices[i],26. if active else 17.,g.GOLD if active else g.CREAM)

func report(data:Dictionary) -> void:
	data.hand=ready()
	data.offset=light-offset
	data.knot=knot
	data.distance=distance()
	var delta:Vector3=reach()-w.hero.position
	data.seek=[delta.x,delta.z]

func end() -> void:
	w.district.grade.set_shader_parameter("dread",.0)
	grip.restore()
	if is_instance_valid(staff):staff.show()
	if mode!="threshold_hand":crown.end()

# The visitor's offering is seen from inches away. Use the orchard finish
# without loading a second location's scenery or five separate materials.
func fruit_tray() -> void:
	var fruit:=FORM.new()
	fruit.surface.set_uv(Vector2.ZERO)
	var peel:=preload("res://mithila/space/borrowed/homegrove.gd").finish(w.district.scenery,false)
	var tint:=[Color("ed9d35"),Color("ac3833"),Color("ddc443"),Color("c66328"),Color("8ead31")]
	for i in tint.size():
		var a:=i*TAU/5.+.33
		var hold:=Vector3(.091*cos(a),.091+.006*sin(3.*a),.089*sin(a))
		var pose:=Basis(Vector3.UP,-a)*Basis(Vector3.FORWARD,.27+.42*sin(4.*a))
		var stem:=hold+pose.y*.061
		fruit.rod(stem-pose.y*.011,stem+pose.y*.014,.005,.003,Color("597132"),6)
		var ink:Color=tint[i]
		ink.a=.842 # harvest.gdshader, mango skin
		var width:=.041+.004*cos(a*2.)
		for j in 9:
			for k in 16:
				for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
					var u:=(k+corner.x)/16.
					var angle:=(j+corner.y)*PI/9.
					var t:=.5-.5*cos(angle)
					var r:=width*sin(angle)*(1.183-.404*t)
					var point:=Vector3(r*sin(TAU*u)+.022*t*t-.011*t,.061-.122*t,.896*r*cos(TAU*u))
					fruit.surface.set_uv(Vector2(u,t))
					fruit.surface.set_color(ink)
					fruit.surface.add_vertex(hold+pose*point)
	fruit.finish(plate).material_override=peel
