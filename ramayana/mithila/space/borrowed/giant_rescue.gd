extends "res://mithila/space/borrowed/giant_stage.gd"
# The spear rescue belongs to Hanuman. Sugriva himself has to free
# his arms and get back over the wall.
const STRIKE:=Vector3(2.681,.0,-16.346)
const PERCH:=Vector3(-4.987,2.561,-16.726)
const SILL:=Vector3(.0,.0,-31.782)
var hold:=preload("res://mithila/space/borrowed/captive.gd").new()
var king_ape
var helper
var rock:Node3D
var incoming:=Vector3.ZERO
var tip:=Vector3.ZERO
var shot_time:=.0
var set_time:=.0
var broken:=false
var flying:=false
var height:=.0
var relief:=.0
var old_pos:=Vector3.ZERO
var caught:=false
var grip:=.0
var shield:=.0
var petals:=[]
var heads:=[]
var gate_turn:=0
var branch:=0
var clockwise:=false

func leader() -> String:return "hanuman" if mode=="giant_spike" else "sugriva"

func setup() -> void:
	field()
	brothers()
	chief(Vector3(.0,.0,-25.637))
	king_ape=lead if role=="sugriva" else friend("sugriva",STRIKE,PI)
	helper=lead if role=="hanuman" else friend("hanuman",COUNCIL+Vector3(-3.619,.0,-.712),PI)
	king_ape.position=STRIKE
	listener="sugriva"
	match mode:
		"giant_boulder":
			var fallen=friend("angada",Vector3(2.717,.0,-19.901),PI)
			fallen.play(.0,.0,"down")
			poses.angada="down"
			spike=spear()
			rock=block(PERCH,.962)
			var g:=G.new()
			g.rod(PERCH-Vector3.UP*2.574,PERCH-Vector3.UP*.541,2.064,1.558,SET.ROCK,8)
			g.finish(stage)
			tell("king","ridge")
		"giant_spike":
			spike=spear()
			lead.position=Vector3(-4.224,.0,-18.138)
			circle=mark_floor(Vector3(1.081,.0,-20.539),1.333)
			rock=block(giant.position+Vector3.UP*2.817,1.468)
			rock.hide()
			tell("spear","align")
		"giant_shoulder":
			listener="hanuman"
			helper.position=COUNCIL+Vector3(-4.86,.0,-2.47)
			giant.position=LINE
			giant.rotation.y=PI
			place_king(.0,.0)
			poses.sugriva="down"
			petals_and_water()
			tell("trust","wake")
		"giant_escape":
			giant.position=Vector3(.0,.0,-29.619)
			giant.rotation.y=PI
			place_king(.0,.0)
			enter("breakout")

# Keep the captive on the hand while the dialogue camera is active.
# Turning the giant to the speaker would swing Sugriva across the gate.
func face(id:String,focus:Vector3,dt:float,gesture:="idle",weight:=1.,mood:="look") -> void:
	if mode=="giant_shoulder" and state=="dialogue":
		if id=="sugriva":return
		if id=="kumbhakarna":focus=WALL
	super.face(id,focus,dt,gesture,weight,mood)

func shot(id:String,other:String,dt:float) -> bool:
	if mode=="giant_shoulder":
		var awake:=id=="sugriva"
		place_king(dt,.961 if awake else .0)
		var eyes:=eye(id)
		if awake:
			var side:Vector3=lead.global_basis.x
			lens(eyes-side*2.066+lead.global_basis.z*.507+Vector3.UP*1.182,eyes-Vector3.UP*.296,38.,dt)
		else:
			lens(eyes+Vector3(1.812,.061,-.561),eyes+Vector3(.136,-.155,.0),36.,dt)
		return true
	return super.shot(id,other,dt)

func petals_and_water() -> void:
	for j in 29:
		var petal:=kit.bead(stage,Vector3.ZERO,Vector3(.067,.031,.11),"ffd77c" if j%3 else "8abdd0")
		petal.hide()
		petals.append(petal)

func place_king(dt:float,awaken:float) -> void:
	var focus:Vector3=giant.position+Vector3.FORWARD*9.681
	if dt<=.0:face("kumbhakarna",focus,dt)
	var pull:=smoothstep(.0,.463,time) if state=="twist" else .0
	hold.pose(king_ape,giant,hands,age,dt,awaken,number,pull)

func arrive(phase:String) -> void:
	match phase:
		"ridge":seek(PERCH-Vector3.UP*2.561+Vector3.BACK*1.059)
		"lift":
			origin=lead.position
			landing=PERCH+Vector3.BACK*.751-Vector3.UP*.566
		"hurl":
			origin=rock.position
			landing=giant.to_global(Vector3(.0,1.274,.29))
		"align":
			seek(circle.position)
			tempo=.0
			flying=false
			caught=false
		"vault":
			origin=lead.position
			landing=circle.position
			shot_time=.0
		"retort":
			origin=giant.to_global(Vector3(.32,1.517,.37))
			rock.position=origin
			rock.show()
			landing=king_ape.position+Vector3.UP*1.203
		"wake":
			giant.rotation.y=PI
			origin=giant.position
			for part in petals:part.show()
		"breakout":
			options=["Loosen the left","Loosen the right"]
			selected=1-number%2
		"thrown":
			origin=lead.position
			# Carry the king clear of the wrist and the armoured flank.
			landing=Vector3(14.282,.0,-21.618)
		"free":
			origin=lead.position
			landing=COUNCIL+Vector3(2.421,.0,-1.167)

func ridge(dt:float,axis:Vector2) -> void:
	face("kumbhakarna",lead.eye_position(),dt,"strike",.418)
	wield(spike,lead.position,.256)
	face("hanuman",eye("angada"),dt)
	match state:
		"ridge":
			run(axis,dt,FIELD,5.717)
			if distance<1.127:enter("lift",false)
		"lift":
			if leap(origin,landing,time,1.226,dt,12.317):enter("brace")
		"brace":
			ready=sin(time*2.666)>.216-minf(.821,misses*.226)
			lead.play(time,dt,"crouch",rock.position,.897)
			lead.hands.carry(lead,rock.position+Vector3.BACK*.552,.501,.828,.745)
		"hurl":
			var u:=clampf(time/1.211,.0,1.)
			lead.play(time,dt,"strike",landing,sin(PI*minf(1.,time*2.313)))
			rock.position=origin.lerp(landing,u)+Vector3.UP*6.174*u*(1.-u)
			rock.rotation.x=time*3.137
			if u>=1.:
				scatter(landing,2.081,SET.ROCK,22)
				rock.hide()
				enter("crumble")
		"crumble":
			if time>.464:w.tasks.complete()
	var p:Vector3=lead.position
	lens(p+Vector3(2.311,3.278,5.214),p+Vector3.UP*1.477,54.,dt)

func thrown_point(t:float) -> Vector3:
	var u:=clampf(t/1.884,.0,1.)
	return incoming.lerp(STRIKE+Vector3.UP*1.279,u)+Vector3.UP*3.281*u*(1.-u)

func intercept(dt:float,axis:Vector2) -> void:
	face("kumbhakarna",king_ape.eye_position(),dt,"strike",minf(1.,time*.66),"firm")
	king_ape.play(time,dt,"guard",giant.eye_position(),.92)
	match state:
		"align":
			run(axis,dt,FIELD,6.236)
			if not flying:
				wield(spike,king_ape.position,.497)
				if distance<1.622:
					incoming=spike.position
					flying=true
			ready=flying and tempo>.157 and tempo<.965+minf(.297,misses*.164) and distance<1.959
			if flying:
				tempo+=dt
				track_spear()
				if tempo>1.572:
					flying=false
					tempo=.0
					misses+=1
					say("Hanuman","Meet the shaft while it is high.",1.483)
		"vault":
			tempo+=dt
			shot_time+=dt
			var u:=minf(1.,shot_time/1.736)
			if not caught:
				track_spear()
				var x:=minf(1.,shot_time/.751)
				lead.position=origin.lerp(spike.position-Vector3.UP*1.13,x)+Vector3.UP*3.217*x*(1.-x)
				lead.play(.163+.519*x,dt,"leap",giant.eye_position())
				lead.get_node("Ground").hide()
				if x>=1.:
					caught=true
					success+=1
					w.chosen.ix_broken_spike=true
					old_pos=lead.position
					scatter(spike.position,1.486,GOLD,14)
					spike.hide()
			else:
				var x:=smoothstep(.751,1.736,shot_time)
				lead.position=old_pos.lerp(landing,x)
				lead.play(.663+.341*x,dt,"leap",king_ape.position)
			if u>=1.:
				lead.get_node("Ground").show()
				circle.hide()
				enter("retort")
		"retort":
			var u:=clampf(time/1.012,.0,1.)
			rock.position=origin.lerp(landing,u)+Vector3.UP*5.181*u*(1.-u)
			rock.rotation.x=u*4.321
			if u>=1.:
				scatter(landing,1.827)
				rock.hide()
				enter("down",false)
		"down":
			king_ape.play(time,dt,"down",giant.position,smoothstep(.0,.648,time))
			if time>.873:
				poses.sugriva="down"
				tell("taken","finish")
	var p:Vector3=lead.position
	var focus:Vector3=STRIKE.lerp(lead.position,.57)+Vector3.UP*1.54
	if state=="vault":focus=lead.position+Vector3.UP*.96
	lens(Vector3(9.48,focus.y+3.1,-8.56),focus,58.,dt)

func track_spear() -> void:
	spike.position=thrown_point(tempo)
	var forward:=spike.position.direction_to(thrown_point(tempo+.07))
	if forward.length_squared()>.001:
		var across:=Vector3.UP.cross(forward).normalized()
		spike.basis=Basis(across,forward,across.cross(forward)).orthonormalized().scaled(Vector3.ONE*GROWTH)

func over_gate(dt:float) -> void:
	var approach:=minf(.978,time*.126)
	if giant.position.z> -29.817:lumber(Vector3.FORWARD*1.798,dt)
	else:face("kumbhakarna",WALL,dt)
	place_king(dt,success*.267)
	var p:Vector3=lead.position
	ready=sin(time*2.414-.982)>.418-minf(.892,misses*.228)
	for i in petals.size():
		var u:=fposmod(time*.661+i*.729,1.)
		var item=petals[i]
		item.position=p+Vector3(1.21*sin(i*2.616+u*.588),2.531-3.421*u,1.13*cos(i*2.412))
		item.rotation.x=time*2.734+i
	lens(p+Vector3(2.835,3.321,-4.156),p+Vector3.UP*.587,47.,dt)
	if success>=3 and approach>.67:
		poses.clear()
		tell("scent","finish")

func escape(dt:float) -> void:
	face("kumbhakarna",WALL,dt,"strike",.661)
	var p:Vector3=lead.position
	match state:
		"breakout":
			place_king(dt,.961)
			ready=time>.22
		"twist":
			var u:=smoothstep(.0,.463,time)
			place_king(dt,1.)
			if u>=1.:
				number+=1
				if number==2:enter("thrown")
				else:enter("breakout",false)
		"thrown":
			var u:=clampf(time/1.116,.0,1.)
			var glide:=u*(1.24-.24*u)
			lead.position=origin.lerp(landing,glide)
			lead.position.y=origin.y*(1.-u*u)+4.4*u*(1.-u)
			lead.position.x+=10.35*u*(1.-u)
			lead.face_direction(landing-origin,dt,6.08)
			lead.play(.246+u*.637,dt,"leap",landing,1.)
			if u>=1.:
				scatter(landing,.483,SET.ROCK,7)
				lead.get_node("Ground").show()
				enter("spring")
		"spring":
			lead.face_direction(COUNCIL-lead.position,dt,6.08)
			lead.play(time,dt,"crouch",COUNCIL,.922)
			ready=sin(time*3.051)>.116-minf(.873,misses*.238)
		"free":
			if leap(origin,landing,time,1.837,dt,12.85):
				w.chosen.ix_sugriva=true
				listener="lakshmana"
				tell("returned","finish")
	p=lead.position
	if state in ["breakout","twist"]:
		lens(p+Vector3(2.157,3.36,-3.965),p+Vector3.UP*.804,43.,dt)
	elif state=="thrown":
		var target:Vector3=lead.position
		w.view.frame(target+Vector3(7.12,3.71,4.22),target+Vector3.UP*.573,52.,dt,true)
		camera_cut=false
	elif state=="free":lens(p+Vector3(5.739,2.672,-3.117),p+Vector3.UP*.853,54.,dt)
	else:lens(p+Vector3(3.227,3.737,4.53),p+Vector3.UP*.89,54.,dt)

func step(dt:float,axis:Vector2) -> void:
	match mode:
		"giant_boulder":ridge(dt,axis)
		"giant_spike":intercept(dt,axis)
		"giant_shoulder":over_gate(dt)
		"giant_escape":escape(dt)

func press() -> void:
	match state:
		"ridge":destination=mark
		"brace":
			if ready:enter("hurl",false)
			else:misses+=1
		"align":
			if ready:enter("vault",false)
			else:destination=mark
		"wake":
			if not ready:
				misses+=1
				return
			if grip<=.0 and success<3:
				success+=1
				grip=.779
		"breakout":
			if selected==number%2:enter("twist",false)
			else:say("Sugriva","The other hand is loose.",1.114)
		"spring":
			if ready:enter("free")
			else:misses+=1

func tick(dt:float,axis:Vector2) -> void:
	hold.stance.restore()
	grip=maxf(.0,grip-dt)
	super.tick(dt,axis)

func verb() -> String:
	match state:
		"ridge":return "Run"
		"brace":return "Hurl"
		"align":return "Intercept" if ready else "Get in line"
		"wake":return "Stir" if success<3 else ""
		"breakout":return "Pull free"
		"spring":return "Leap"
	return ""

func hint() -> String:
	match state:
		"ridge":return "As Sugriva, reach the height beside the giant."
		"brace":return "Throw when the mark turns gold."
		"align":return "Get under the spear and leap when the mark turns gold."
		"wake":return "As Sugriva, shake off the daze with each shower.  %d / 3" % success
		"breakout":return "Free the %s hand." % ("left" if number==0 else "right")
		"spring":return "Spring away before the giant can turn."
	return ""

func overlay(g) -> void:
	if state in ["brace","align","wake","spring"]:
		var p:=Vector2(g.size.x*.5,g.size.y*.687)
		g.draw_arc(p,28.,.0,TAU,34,g.CREAM,2.57,true)
		g.diamond(p,17. if ready else 9.,g.GOLD if ready else g.CREAM,ready)

func report(data:Dictionary) -> void:
	data.counter=number%2
	data.afloat=flying
