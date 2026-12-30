extends "res://mithila/space/borrowed/hunt_field.gd"

# Move under the boughs first or steady one to send Lakshmana ahead.
# Kabandha reaches the exposed side first, changing who pins the wrist.
const HANDS=preload("res://mithila/space/kosala/grip.gd")
const GAP:=2.08
var grip:=HANDS.new()
var stems:Array[Node3D]=[]
var lower:=.0
var brother
var gap:=1.
var aid:=false
var lifted:=false
var reach_time:=.0
var bounds:=Rect2()
var grip_point:=Vector3.ZERO

func setup() -> void:
	w.hero.walk_clearance=null
	brother=w.view.actors.lakshmana
	brother.walk_clearance=null
	brother.position=base+Vector3(.873,.0,.811)
	brother.rotation.y=PI
	w.acting.showing("prince",false)
	bounds=Rect2(base.x-3.13,base.z-7.73,6.26,9.43)
	var rock:=FORM.new()
	for i in 7:
		var p:=Vector3(.13*sin(i),.131,-1.997-i*.513)
		rock.oval(p,Vector3(1.17,.91+.221*sin(i),.781),Color("766a54"),9)
	rock.finish(stage,base)
	for side:float in [-1.,1.]:
		var branch:=FORM.new()
		branch.rod(Vector3.ZERO,Vector3(-side*2.35,-.184,.0),.083,.022,Color("6a503e"),9)
		for i in 16:
			var p:=Vector3(-side*.145*i,-.009*i,.0)
			var t:=p+Vector3(-side*.177,.167+.148*cos(i),.227*sin(i))
			branch.rod(p,t,.022,.008,Color("71583b"),5)
			branch.oval(t,Vector3(.161,.118,.196),Color("5f8349").lightened(.17*sin(i)),6)
		stems.append(branch.finish(stage,base+Vector3(side*3.351,1.281,-2.705)))
		choices.append(base+Vector3(side*GAP,1.307,-2.565))
	change("trail",true)
	say("Lakshmana","The branches are shaking, but only here.",3.623)

func approach(who,dest:Vector3,speed:float,dt:float) -> bool:
	var delta:Vector3=dest-who.position
	delta.y=.0
	if delta.length()<.14:
		listen(who,dt,base+Vector3(.0,1.45,-12.))
		return true
	move(who,(delta*3.).limit_length(1.)*speed,dt,bounds)
	return false

func direct() -> void:
	if state=="trail":moving_to=base+Vector3(gap*GAP,.0,-2.06)
	elif state=="bough":
		if lifted:return
		lifted=true
		w.chosen.v_signal_path="brother" if aid else "rama"
		w.chosen.v_gap="left" if gap<.0 else "right"
		say("Lakshmana","I will take the first watch." if aid else "Go on. I am close behind you.",2.371)
		w.foley.play("leaves",-13.)
	elif state=="beyond":moving_to=base+Vector3(gap*GAP,.0,-6.711)

func act() -> void:direct()

func alternate() -> void:
	if state=="trail":
		gap*=-1.
		direct()
	elif state=="bough" and not lifted:
		aid=true
		direct()

func point(p:Vector2) -> void:
	if state=="trail":gap=-1. if nearest(p)==0 else 1.
	direct()

func update(dt:float,axis:Vector2) -> void:
	grip.restore()
	w.props.family.restore()
	if state=="trail":
		var right:bool=w.hero.position.x>base.x
		if absf(axis.x)>.151 or not moving_to.is_finite():gap=1. if right else -1.
		var zone:=bounds
		zone.position.y=base.z-2.113 if absf(w.hero.position.x-base.x)>1.571 else base.z-1.32
		zone.size.y=base.z+1.42-zone.position.y
		walk(axis,dt,3.36,zone)
		approach(brother,w.hero.position+Vector3(.0,.0,.992),2.481,dt)
		if w.hero.position.z<base.z-1.847 and absf(w.hero.position.x-base.x)>1.53:
			change("bough")
			gap=1. if right else -1.
			grip_point=base+Vector3(gap*GAP,.0,-2.137)
			say("Lakshmana","Shall I go first?",2.26)
	var side:=0 if gap<.0 else 1
	for i in 2:
		var sway:=sin(w.clock*8.1+i*1.3)*(.063+.07*sin(w.clock*3.+i))
		var rise:=smoothstep(.0,.526,lower) if side==i else .0
		stems[i].rotation.z=(1. if i==0 else -1.)*(sway+.841*rise)
	if state=="bough":
		var actor=w.hero if aid else brother
		var other=brother if aid else w.hero
		if lifted:
			lower+=dt
			var holding:=grip_point+Vector3(gap*.392,.0,.093)
			var headstart:=grip_point+Vector3(-gap*.266,.0,-2.157)
			if approach(actor,holding,3.11,dt):
				reach_time+=dt
				var contact:=.9*smoothstep(.0,.408,reach_time)
				grip.touch(actor,gap>.0,holding+Vector3(.152*gap,1.27+.48*smoothstep(.0,.53,lower),-.391),Vector3.UP,Vector3.RIGHT,contact,.32)
			if lower>.447 and approach(other,headstart,2.517,dt):
				change("beyond")
				if not aid:moving_to=base+Vector3(gap*GAP,.0,-6.711)
		else:
			listen(w.hero,dt,choices[side])
			approach(brother,grip_point+Vector3(.0,.0,.884),2.994,dt)
	elif state=="beyond":
		var lane:=Rect2(base.x+gap*GAP-.846,base.z-7.7,1.692,5.731)
		walk(axis,dt,3.71,lane)
		var dest:Vector3=base+Vector3(gap*GAP,.0,-7.341) if aid else w.hero.position+Vector3(.0,.0,.91)
		approach(brother,dest,3.31,dt)
		if w.hero.position.z<base.z-3.642:lower=move_toward(lower,.0,dt*2.6)
		if w.hero.position.z<base.z-6.227 and brother.position.z<base.z-4.841:w.tasks.complete()
	var at:Vector3=w.hero.position.lerp(brother.position,.21)
	lens(at+Vector3(.0,2.981,4.511),at+Vector3(.0,.919,-1.38),51.,dt)

func prompt() -> String:
	if state=="trail":return "Right gap" if gap>.0 else "Left gap"
	if state=="bough":return "" if lifted else "Go first"
	return "Cross over"

func secondary() -> String:
	if state=="trail":return "Other side"
	if state=="bough" and not lifted:return "Lift for him"
	return ""

func advice() -> String:
	match state:
		"trail":return "Find a gap beside the rocks. Approach the low branch."
		"bough":return "Steady the branch for Lakshmana or let him lift it for you."
	return "Pass under the branch and stay on the same side."

func overlay(g) -> void:
	if state=="trail":
		for i in 2:
			var chosen:bool=i==(0 if gap<.0 else 1)
			ring(g,choices[i],23.,g.GOLD if chosen else g.CREAM,chosen)

func report(data:Dictionary) -> void:
	data.gap=gap
	data.lifted=lifted

func end() -> void:
	grip.restore()
	w.props.family.restore()
