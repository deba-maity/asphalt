extends RefCounted

# Each brother knows only what reached his side of the cave. The two
# accounts use the same stone, entrance and outlook in opposite directions.
const STONE=preload("res://mithila/space/dandaka/carving.gd")
const RUST:=Color("853328")
var body
var rock:Node3D
var foot:MeshInstance3D
var soil:ShaderMaterial
var base:=Vector3.ZERO
var outside:=true
var direction:=1.
var activity:=""
var aim:=0
var trail:Array[Vector3]=[]
var stains:Node3D
var inspected:=[]
var time:=.0
var auto_move:=false
var speed:=.0
var rolled:=.0
var pressure:=.0
var gate:=Vector3.ZERO
var voice:=""
var signalled:=false
var lifted:=false

func grotto(world,stage:Node3D,origin:Vector3,at:Vector3) -> Node3D:
	var scenery=world.district.scenery
	scenery.prop(stage,"MayaGrotto",origin)
	scenery.prop(stage,"MayaBranches",origin).material_override=world.props.leaves_in_view()
	soil=ShaderMaterial.new()
	soil.shader=preload("res://mithila/space/scenery/mayavi.gdshader")
	soil.render_priority=-9
	soil.set_shader_parameter("rock",world.district.ground.get_shader_parameter("road"))
	soil.set_shader_parameter("earth",world.district.ground.get_shader_parameter("courtyard"))
	soil.set_shader_parameter("dusk",world.view.pigments.sunset)
	scenery.prop(stage,"MayaSoil",origin).material_override=soil
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	shade.set_shader_parameter("floor_height",.006)
	scenery.prop(stage,"MayaShade",origin).material_override=shade
	# The weight on the soil follows the stone but never rotates with it.
	foot=scenery.prop(stage,"SealShade",at.slide(Vector3.UP))
	foot.material_override=shade
	return scenery.prop(stage,"SealStone",at)

func start(p) -> void:
	base=p.base
	outside=p.seen[-1]==0
	direction=1. if outside else -1.
	voice="Sugriva" if outside else "Vali"
	body=p.actors[voice.to_lower()]
	rock=p.boulder
	gate=p.mouth
	rock.position=gate+Vector3.RIGHT*(2.16 if outside else .0)
	rock.rotation.z=-1.71 if outside else .0
	foot.position.x=rock.position.x
	soil.set_shader_parameter("slide",rock.position.x-gate.x)
	body.position=base+Vector3(-.88 if outside else .88,.0,-1.093 if outside else -8.579)
	body.rotation.y=PI if outside else .0
	trail.clear()
	inspected.clear()
	if outside:
		trail.append(base+Vector3(-.796,.0,-2.726))
		trail.append(base+Vector3(.65,.0,-2.29))
	else:
		trail.append(base+Vector3(.88,.0,-6.81))
		trail.append(base+Vector3(-.462,.0,-5.464))
	if is_instance_valid(stains):stains.queue_free()
	if outside:
		var traces:=STONE.new()
		for j in 21:
			var off:=Vector3(.048*sin(j*.92)+.017*j,.017,.082*j)
			traces.oval(Vector3(-1.041,.0,-4.041)+off,Vector3(.071+.011*sin(j),.018,.084),RUST,6)
		traces.oval(Vector3(-.777,.011,-2.413),Vector3(.218,.021,.146),RUST,7)
		stains=traces.finish(p.stage,base)
	aim=0
	activity="search"
	time=.0
	auto_move=false
	rolled=.0
	pressure=.0
	signalled=false
	lifted=false
	p.say(voice,"For a year I stood at this entrance." if outside else "Mayavi is dead. Where is my brother?",3.18)

static func through(previous:Vector3,at:Vector3) -> Vector3:
	# The jamb flares into the chamber and the seal rests to the
	# right of the opening. Slide along it at the normal walking speed.
	var clearance:=clampf((-4.919-at.z)/.401,.0,1.)
	var step:=previous.distance_to(at)
	at.x=clampf(at.x,lerpf(-.326,-1.08,clearance),lerpf(.105,1.93,clearance))
	return previous.move_toward(at,step)

func walk(dt:float,dest:Vector3,wish:Vector2=Vector2.ZERO) -> bool:
	var toward:Vector3=dest-body.position
	if toward.length()<.267:
		body.face_direction(Vector3(.0,.0,-direction),dt,8.6)
		body.play(time,dt,"ready",gate)
		return true
	var thrust:=Vector3(wish.x*direction,.0,wish.y*direction).limit_length(1.)
	var departing:=not outside and activity=="depart"
	if auto_move:
		# Complete the sidestep away from the boulder before aiming
		# outside. The original straight line crossed through the seal.
		if departing and body.position.z<=base.z-5.219 and absf(toward.x)>.249:
			toward.z=.0
		thrust=(toward*1.9).limit_length(1.)
	var delta:=thrust*2.526
	var previous:Vector3=body.position
	body.position+=delta*dt
	body.position.x=clampf(body.position.x,base.x-1.08,base.x+1.93)
	if outside:body.position.z=clampf(body.position.z,base.z-3.077,base.z-.719)
	else:body.position.z=clampf(body.position.z,base.z-9.1,base.z-(.72 if activity=="depart" else 5.32))
	if departing:
		body.position=base+through(previous-base,body.position-base)
		if dt>.0:thrust=(body.position-previous)/(dt*2.526)
	if thrust.length()>.097:
		body.face_direction(thrust,dt,8.16)
		body.play(time,dt,"run",dest,delta.length()/5.128)
	else:body.play(time,dt,"ready",gate)
	return false

func evidence(p) -> void:
	if aim in inspected:return
	if outside:
		p.say(voice,"Blood has reached the outer stones. Whose blood?" if aim==0 else "A great shout. I hear the others, yet no sound from Vali.",3.31)
		if inspected.is_empty():p.w.chosen.v_first_sign="blood" if aim==0 else "voices"
	else:
		p.say(voice,"Sugriva! I am alive. Open the way!" if aim==0 else "No daylight. The stone is against the outer lip.",3.086)
		if inspected.is_empty():p.w.chosen.v_first_answer="call" if aim==0 else "stone"
	inspected.append(aim)
	auto_move=false
	activity="hear"
	time=.0

func after_trace() -> void:
	if inspected.size()<2:
		activity="search"
		aim=1-aim
	else:
		activity="place"
		trail.clear()
		trail.append(base+Vector3(1.849,.0,-2.786) if outside else base+Vector3(.203,.0,-5.349))
		aim=0
		time=.0

func work(p,dt:float,axis:Vector2) -> void:
	# Both camera cuts put screen left at the destination of the stone.
	var push:=maxf(.0,-axis.x) if absf(axis.x)>.14 else 1. if lifted else .0
	var before:=rolled
	if outside:
		speed=move_toward(speed,push,.989*dt)
		rolled=clampf(rolled+speed*dt*.754,.0,1.)
	else:
		pressure=maxf(.0,pressure-dt*.71)
		if push>.341 and not signalled:
			pressure=1.
			signalled=true
		if pressure<.42 and lifted:
			lifted=false
			signalled=false
		if push<.14:signalled=false
		rolled=minf(1.,rolled+maxf(.0,pressure-.37)*2.08*dt)
	var fraction:=1.-rolled if outside else rolled
	rock.position=gate+Vector3.RIGHT*(2.16*fraction)
	rock.position.y+=.108*sin(PI*rolled)
	foot.position.x=rock.position.x
	soil.set_shader_parameter("slide",rock.position.x-gate.x)
	rock.rotation.z=-1.71*fraction
	body.position.x=rock.position.x+(.21 if outside else -.427)
	body.face_direction(rock.position-body.position,dt,10.11)
	if outside:body.play(time,dt,"guard",rock.position,.54+speed*.455)
	else:body.play(time,dt,"strike",rock.position,pressure)
	if before==.0 and rolled>.0:p.w.foley.play("timber",-12.)
	if before<.65 and rolled>=.65:p.w.impact("splinter",-16.,.78)
	if rolled>=1.:
		auto_move=false
		activity="depart"
		time=.0
		trail[0]=base+Vector3(-.136,.0,-1.097)
		p.say(voice,"Mayavi cannot get past that stone." if outside else "The way is open. I will ask Sugriva myself.",2.563)

func tick(p,dt:float,axis:Vector2) -> void:
	time+=dt
	var focus:=gate
	if axis.length()>.16:
		auto_move=false
		lifted=false
	match activity:
		"search","place","depart":
			if activity=="search" and inspected.is_empty():
				if absf(axis.x)>.415:aim=0 if axis.x<.0 else 1
			if walk(dt,trail[aim],axis):
				if activity=="search":evidence(p)
				elif activity=="place":
					auto_move=false
					speed=.0
					time=.0
					activity="stone"
					p.say(voice,"Roll it under the arch." if outside else "One blow at the edge. Then another.",2.97)
				else:
					activity="listen"
					body.face_direction(gate-body.position,dt,8.)
		"listen":
			body.play(time,dt,"talk",gate)
			if p.caption_time<=.0:
				p.tell("outside" if outside else "inside","accounts")
				return
		"hear":
			body.face_direction(gate-body.position,dt,8.)
			body.play(time,dt,"crouch" if outside and aim==0 else "talk",gate)
			if time>3.37 and p.caption_time<=.0:after_trace()
		"stone":work(p,dt,axis)
	focus=gate.lerp(body.position+Vector3.UP*.84,.45)
	p.lens(gate+Vector3(.418,1.81,5.91 if outside else -7.23),focus,45.7,dt)

func act() -> void:
	match activity:
		"search","place","depart":auto_move=true
		"hear":
			if time>.21:after_trace()
		"stone":
			if outside:lifted=true
			elif pressure<.46:
				lifted=true
				signalled=false

func point(p,screen:Vector2) -> void:
	if activity=="search" and inspected.is_empty():
		var first:Vector2=p.w.guide.projected(trail[0])
		var second:Vector2=p.w.guide.projected(trail[1])
		aim=0 if first.distance_to(screen)<second.distance_to(screen) else 1
	act()

func prompt() -> String:
	match activity:
		"search":
			if outside:return "Look down" if aim==0 else "Listen"
			return "Call out" if aim==0 else "Find the exit"
		"hear":return "Continue"
		"place":return "Approach"
		"stone":return "Roll" if outside else "Strike"
	return "Leave"

func advice() -> String:
	match activity:
		"search":return "As Sugriva, check the rocks and listen at the entrance." if outside else "As Vali, find the mouth of the cave and call to Sugriva."
		"place":return "Go to the stone beside the entrance." if outside else "Go to the stone blocking the exit."
		"stone":return "Move left to roll the stone across the opening." if outside else "Strike twice from inside. Wait for your arm to come back."
		"depart":return "Leave the entrance." if outside else "Move through the gap into daylight."
	return ""

func draw(g) -> void:
	if activity in ["search","place","depart"]:
		for i in trail.size():
			if activity=="search" and i in inspected:continue
			var pos:Vector2=g.projected(trail[i]+Vector3.UP*.146)
			g.diamond(pos,14. if i==aim else 10.,g.GOLD if i==aim else g.CREAM,true)
	elif activity=="stone":
		var p:Vector2=g.projected(rock.position)
		g.draw_arc(p,32.,.0,TAU,35,g.INK,6.,true)
		g.draw_arc(p,32.,-.5*PI,TAU*maxf(.01,rolled)-.5*PI,35,g.GOLD,3.1,true)

func report(data:Dictionary) -> void:
	data.memory=activity
	data.stone=rolled
	data.outside=outside
	data.saw=inspected
