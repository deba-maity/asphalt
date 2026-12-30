extends RefCounted
# Sutikshna has asked Rama to keep the approaches open. Venu can set
# a guide line across the current. Mala can screen a lamp from the road
# and light a sequence of stones for people coming in after dusk.
const BANK=preload("res://mithila/space/dandaka/watch_bank.gd")
const START:=Vector2(.0,11.39)
const WEST:=Vector2(-4.03,9.39)
const EAST:=Vector2(3.789,9.717)
const POST:=Vector2(-3.07,2.916)
const HOME:=Vector2(3.682,2.62)
const ROLES:=["rama","lakshmana","sita","potter","pilot","bharadvaja"]
const PLACES:=[START,Vector2(-2.334,1.61),Vector2(2.766,1.53),Vector2(1.679,12.563),Vector2(-1.514,12.24),Vector2(.0,-.72)]
const LIMIT:=1.075
var w
var field
var state:="choose"
var path:=""
var progress:=0
var loc:=START
var aim:=.0
var ready:=false
var stride:=.0
var crossing:=.0
var tension:=.0
var grip:=Vector3.ZERO
var household:=[0,0]
var since:=.0
var voice:=""
var words:=""
var left:=.0

func setup(a) -> void:
	w=a.w
	field=w.props.watch_bank
	field.show_route("")
	for id in w.view.actors:
		var actor=w.view.actors[id]
		w.acting.showing(id,id in ROLES)
		if id not in ROLES:continue
		actor.stop()
		actor.walk_clearance=null
		actor.position=at(PLACES[ROLES.find(id)])
		actor.rotation.y=.0 if id in ["sita","lakshmana","bharadvaja"] else PI
	quote("Sutikshna","Families still come after dark. How will they cross?")
	render(a,.0,true)

func at(p:Vector2,h:=.0)->Vector3:return BANK.ORIGIN+BANK.v(p,h)
func local(actor) -> Vector2:
	var v:Vector3=actor.position-BANK.ORIGIN
	return Vector2(v.x,v.z)

func choosing() -> bool:return state=="choose"
func west() -> bool:return loc.x<.0
func step() -> Vector2:return BANK.EAST[mini(2,progress)]

func destination() -> Vector2:
	if choosing():return WEST if west() else EAST
	if state=="carry" or state=="brace":return POST
	if state=="beam":return step()
	return HOME

func heading() -> float:
	var dir:=step()-BANK.LAMP
	return atan2(dir.x,-dir.y)

func beam_error() -> float:
	return absf(heading()-aim)*BANK.LAMP.distance_to(step())

func lamp_open() -> bool:
	var tolerance:=clampf(float(w.director.profile.aim_assist),.78,1.34)
	return beam_error()<.748*tolerance

func open() -> bool:
	if state=="beam":return lamp_open()
	if state=="brace":return tension>=.914
	return state in ["choose","carry","return"] and loc.distance_to(destination())<LIMIT

func prompt() -> String:
	if state=="choose":
		if not open():return "Choose"
		return "Take line" if west() else "Use lamp"
	if state=="carry":return "Tie line"
	if state=="brace":return "Anchor"
	if state=="beam":return "Signal"
	if state=="return":return "Call Mala"
	return "Crossing"

func help(_touch:bool) -> String:
	if state=="choose":
		if open():return "Guide Venu over the west ford." if west() else "Guide Mala by light hidden from the road."
		return "Go left to Venu’s rope or right to Mala’s lamp."
	if state=="carry":
		if open():return "Tie the end around the fork."
		return "Walk upstream against the pull. Reach the far post."
	if state=="brace":
		if open():return "The rope is taut. Anchor it now."
		return "Lean back, away from the water, to take up the slack."
	if state=="beam":
		if open():return "The light catches a flat stone. Signal the step."
		return "Turn the hood left or right to light the next step."
	if state=="return":return "Cross the lit stones. Call Mala from the bank."
	return "Keep the crossing open for the next family."

func quote(name:String,caption:String) -> void:
	voice=name
	words=caption
	left=3.117

func advance(next:String) -> void:
	state=next
	since=.0
	w.hero.stop()

func point(_a,p:Vector2) -> void:
	if state!="beam":return
	var hit:Vector2=w.view.camera.unproject_position(at(step(),.123))/Vector2(w.view.viewport.size)*w.size
	if hit.distance_to(p)<72.:aim=heading()

func act(a) -> void:
	if state=="safe":return
	if not open():
		if state=="beam":a.note("The light misses the stone. Turn the hood.",.811)
		elif state=="brace":a.note("Keep pulling until the rope is straight.",.811)
		else:a.note("Come closer to the marker.",.627)
		return
	a.show_for=.0
	w.foley.play("leaves",-12.)
	match state:
		"choose":
			path="line" if west() else "lamp"
			a.count=1
			advance("carry" if west() else "beam")
			if west():quote("Venu","A knot at each bend. Even in the dark I can follow those.")
			else:quote("Mala","Turn the clay shield. From the road they’ll see nothing.")
		"carry":
			advance("brace")
			a.count=2
			quote("Lakshmana","I have the post. Pull against me.")
		"brace":
			a.count=3
			advance("safe")
			field.stretch(field.far_end())
			quote("Venu","I’ll mark the rock path the same way.")
		"beam":
			progress+=1
			if progress==3:
				a.count=2
				advance("return")
				quote("Mala","Go ahead. I can see the steps now.")
			w.director.audio.effect("stone-step",-17.,.88+.13*progress)
		"return":
			a.count=3
			advance("safe")
			quote("Mala","I’ll keep a lamp ready for anyone still on the road.")

func current(p:Vector2) -> float:
	var offset:=p.y-.39*sin(p.x*.54)
	return smoothstep(4.43,5.38,offset)*(1.-smoothstep(7.14,8.17,offset))

func tug() -> Vector2:return (POST-WEST).normalized()

func walk(a,dt:float) -> void:
	var axis:Vector2=a.input
	var raw:=axis*3.673
	if state=="carry":
		var wet:=current(loc)
		raw.x+=wet*(1.19+.634*sin(a.age*3.14))
		raw.y+=wet*.493
		raw*=.92-.17*wet
	var past:=loc
	w.hero.walk(BANK.v(raw),dt,w.paths.LIMITS,w.clock)
	loc=local(w.hero)
	var zone:=Rect2(-7.,8.583,14.,4.537) if choosing() else Rect2(-6.9,1.72,5.83,9.832) if path=="line" else Rect2(1.18,1.652,5.968,10.317)
	loc=loc.clamp(zone.position,zone.end)
	if state=="return" and loc.y>=4.53 and loc.y<7.743:
		# The shallow lip at the edge of each stone guides a misplaced foot.
		var lane:=BANK.EAST[0].lerp(BANK.EAST[1],smoothstep(7.68,6.19,loc.y)) if loc.y>6.19 else BANK.EAST[1].lerp(BANK.EAST[2],smoothstep(6.19,4.52,loc.y))
		loc.x=clampf(loc.x,lane.x-.565,lane.x+.565)
	var foot:=at(loc)
	if state=="return":
		for stone:Vector2 in BANK.EAST:
			foot.y=maxf(foot.y,.144*(1.-smoothstep(.436,.817,loc.distance_to(stone))))
	w.hero.position=foot
	stride+=past.distance_to(loc)
	if stride>.767:
		stride=.0
		if state=="carry" and current(loc)>.2:w.foley.play("leaves",-13.)
		else:w.director.audio.effect("stone-step",-17.,.931+.083*sin(a.age))
	if state=="carry":hold_line(w.hero,dt)

func hold_line(actor,dt:float) -> void:
	var point:Vector3=actor.position+actor.basis.z*.324+Vector3.UP*1.071
	grip=w.props.hands.balance(actor,point,.131)
	w.props.hands.carry(actor,grip,.129,1.,.913)
	var hang:float=.711*(1.-tension) if state=="brace" else .0
	var end:=grip-BANK.ORIGIN-Vector3.UP*hang*.13
	field.stretch(end)
	if state=="brace":w.props.family.body(actor).bow(.264*tension)

func face(person,focus:Vector3,dt:float,pose:="") -> void:
	var delta:Vector3=focus-person.position
	person.rotation.y=rotate_toward(person.rotation.y,atan2(delta.x,delta.z),dt*5.711)
	var take:String=pose if pose!="" and person.player.has_animation(pose) else person.rest_clip
	person.acting(take,dt,w.clock,w.clock,{},.0,"resolve",focus,true)

func work(a,dt:float) -> void:
	if state=="brace":
		face(w.hero,at(WEST,.78),dt,"promise/Protect")
		var effort:float=a.input.dot(tug())
		tension=clampf(tension+dt*(.817*smoothstep(.18,.853,effort)-.829*smoothstep(.31,1.,-effort)),.0,1.)
		hold_line(w.hero,dt)
	elif state=="beam":
		var sweep:float=a.input.x*1.321
		if lamp_open() and absf(sweep)>.0:sweep*=.61
		aim=clampf(aim+dt*sweep,-.896,.911)
		face(w.hero,at(BANK.LAMP,1.227),dt,"promise/Indicate")
		field.shine(aim,progress+int(lamp_open()))
		w.props.hands.touch(w.hero,true,at(BANK.LAMP,1.327)+Vector3.LEFT*.21,Vector3.UP,Vector3.RIGHT,.96,.46)
	elif state=="safe":
		# The action can be accepted at the lip of the last stone.
		# Finish the stride onto the bank so both travellers can pass.
		var clear:=HOME+Vector2.LEFT*.382-local(w.hero)
		if path=="lamp" and clear.length()>.139:
			w.hero.walk(BANK.v(clear*4.91).limit_length(2.87),dt,w.paths.LIMITS,w.clock)
			loc=local(w.hero)
		else:face(w.hero,w.view.actors.potter.eye_position(),dt,"promise/Indicate")
	else:walk(a,dt)

func stops(index:int) -> Array:
	var o:Vector2=PLACES[index+3]
	if path=="":return [o]
	var p:=WEST if path=="line" else EAST
	var start:=p+Vector2(-1.097 if path=="line" else -.533,.825+index*1.02)
	var way:Array=[start]
	if path=="line":
		if state!="safe":return way
		way.append(BANK.NEAR.lerp(BANK.FAR,.49)+Vector2.LEFT*.43)
		way.append(BANK.FAR+Vector2.LEFT*.41)
		if index==1:way.append(BANK.FAR+Vector2(-1.612,-.146))
	else:
		for j in maxi(0,progress-index):
			way.append(BANK.EAST[j])
		if state!="safe":return way
		if index==1:way.append(BANK.EAST.back())
	var bank:=Vector2(-4.492,1.563) if path=="line" else Vector2(5.354,2.16)
	way.append(bank+Vector2(-.97*index if path=="line" else .94*(1-index),-.513*index))
	return way

func family(dt:float) -> bool:
	var arrived:=true
	var focal:=at(destination(),.941)
	for i in 2:
		var person=w.view.actors["potter" if i==0 else "pilot"]
		var route:=stops(i)
		var index:int=household[i]
		var goal:Vector2=route[index]
		var delta:=goal-local(person)
		if delta.length()<.196 and index+1<route.size() and (not i or household[0]>index+1 or state=="safe" and since>1.17):
			index+=1
			household[i]=index
			delta=route[index]-local(person)
		if delta.length()>.193:
			person.walk(BANK.v(delta*4.87).limit_length(2.64),dt,w.paths.LIMITS,w.clock)
		else:face(person,focal,dt)
		arrived=arrived and index==route.size()-1 and delta.length()<.196
		if path=="lamp":
			var height:=.0
			for stone:Vector2 in BANK.EAST:
				height=maxf(height,.148*(1.-smoothstep(.367,.836,local(person).distance_to(stone))))
			person.position.y=height
		elif path=="line" and state=="safe" and index in [1,2]:
			# Both cross on the west side. Slide the nearer hand along
			# the fixed strand and release before turning on the far bank.
			var line:Vector2=BANK.FAR-BANK.NEAR
			var here:=local(person)
			var along:=line.normalized()
			var dist:=along.dot(here-BANK.NEAR)
			var hold:=smoothstep(-.35,.27,dist)*(1.-smoothstep(line.length()-.66,line.length()-.19,dist))
			var hand:=at(BANK.NEAR+along*clampf(dist+.127,.04,line.length()-.04),1.079)
			w.props.hands.touch(person,false,hand,BANK.v(along),Vector3.RIGHT,hold,.74)
	for id in ["sita","lakshmana","bharadvaja"]:
		var target:Vector3=w.hero.eye_position() if choosing() else w.view.actors.potter.eye_position()
		face(w.view.actors[id],target,dt,"promise/HearCall" if id=="sita" else "")
	return arrived

func tick(a,dt:float) -> void:
	since+=dt
	left-=dt
	work(a,dt)
	var arrived:=family(dt)
	if state=="safe" and arrived:
		w.chosen.sages_watch=path
		a.finish()
		return
	render(a,dt)

func render(a,dt:float,instant:=false) -> void:
	var aim_at:=Vector2(.0,7.51) if choosing() else Vector2(-4.03,5.618) if path=="line" else Vector2(4.263,5.93)
	var height:=7.38 if choosing() else 6.66
	a.focus=at(destination(),.772 if state!="beam" else .149)
	var look:=at(aim_at,.613)
	w.view.frame(look+Vector3(.0,height,7.441),look,54.,dt,instant)
	for id in ROLES:w.view.sync_shadow(id)

func seek() -> Vector2:
	if state=="beam":return Vector2(signf(heading()-aim),.0)
	if state=="brace":return tug()
	if state=="safe":return Vector2.ZERO
	return destination()-loc

func sample(data:Dictionary) -> void:
	var v:=seek()
	var l:=WEST-loc
	var r:=EAST-loc
	data.watch={"state":state,"route":path,"lit":progress,"seek":[v.x,v.y],"west":[l.x,l.y],"east":[r.x,r.y],"tension":tension,"safe":household.duplicate(),"ready":open()}

func overlay(g,_a) -> void:
	if state=="choose":
		for p in [WEST,EAST]:
			var dot:Vector2=g.projected(at(p,.82))
			var active:bool=loc.distance_to(p)<LIMIT
			g.diamond(dot,15.,g.MINT if active else g.GOLD,active)
			var label:="Venu’s line" if p==WEST else "Mala’s lamp"
			g.strip(Rect2(dot+Vector2(-78.,-58.),Vector2(156.,38.)))
			g.text_ink(label,dot-Vector2(.0,32.),18,g.CREAM,153.,true)
	elif state=="beam":
		var beam:=BANK.LAMP+Vector2(sin(aim),-cos(aim))*BANK.LAMP.distance_to(step())
		var pivot:Vector2=g.projected(at(BANK.LAMP,1.278))
		var end:Vector2=g.projected(at(beam,.152))
		g.draw_line(pivot,end,Color(1.,.788,.278,.438),13.,true)
		g.diamond(end,8.,g.GOLD,true)
		g.diamond(g.projected(at(step(),.152)),18.,g.MINT if open() else g.GOLD,open())
		g.text_ink("%d / 3"%(progress+1),pivot+Vector2(43.,.0),18,g.CREAM,77.,true)
	elif state=="brace":
		var mid:=Vector2(g.size.x*.5,g.size.y*.69)
		g.draw_arc(mid,43.,.0,TAU,40,g.INK,13.,true)
		g.draw_arc(mid,43.,-PI*.5,-PI*.5+TAU*tension,40,g.MINT if open() else g.GOLD,7.,true)
		g.arrow(tug(),31.,mid,g.CREAM)
	elif state!="safe":
		var dot:Vector2=g.projected(at(destination(),.613))
		g.diamond(dot,16.,g.MINT if open() else g.GOLD,open())
		g.arrow(seek(),31.,Vector2(72.,174.),g.GOLD)
	if left>.0:
		var width:=minf(559.,g.size.x-541.)
		var pos:=Vector2(g.size.x*.5,g.size.y-88.)
		g.strip(Rect2(pos-Vector2(width*.5,45.),Vector2(width,97.)))
		g.text_ink(voice,pos-Vector2(.0,16.),18,g.GOLD,width-16.,true)
		g.draw_multiline_string(ThemeDB.fallback_font,pos+Vector2(-width*.5+12.,12.),words,HORIZONTAL_ALIGNMENT_CENTER,width-24.,19,2,g.CREAM)
	if w.touch:g.piloting()

func clear(world) -> void:
	world.props.hands.restore()
	field.show_route(world.chosen.get("sages_watch",""))
