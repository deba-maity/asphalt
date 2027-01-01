extends RefCounted

# Rama refuses a blind shot. From the shade he sees two silhouettes
# exchange places. Sugriva then has to get back beyond the boundary.
const BROOK=preload("res://mithila/space/scenery/brook.gd")
var focus:=1
var seen:=[]
var lowering:=.0
var withdraw:=false
var time:=.0
var route:Array[Vector3]=[]
var approach:=false
var leg:=0
var shelter:=false
var advantage:=.0
var alarm:=.0
var protected:=false
var stone:Node3D
var recovering:=.0
var breath:=.0
var avoid:=.0
var stream:ShaderMaterial

func vine(world,stage:Node3D,base:Vector3) -> void:
	BROOK.hedge(world,stage,"MarkVine",base+Vector3(-.364,.0,-5.753),-.187)

func boundary(world,stage:Node3D,base:Vector3) -> void:
	var scenery=world.district.scenery
	scenery.prop(stage,"SanctuaryRidge",base)
	scenery.prop(stage,"MatangaClay",base).material_override=world.district.ground
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	shade.set_shader_parameter("floor_height",.006)
	scenery.prop(stage,"MatangaShade",base).material_override=shade
	stream=BROOK.water(world.view.pigments.sunset)
	stream.set_shader_parameter("bend",true)
	scenery.prop(stage,"MatangaBend",base).material_override=stream

func watch(p) -> void:
	p.w.hero.position=p.base+Vector3(.176,.0,1.487)
	p.w.hero.rotation.y=PI
	p.actors.lakshmana.position=p.base+Vector3(-1.625,.0,1.637)
	p.bow.equip(p.w,p.stage)
	p.bow.draw()
	p.friend.regalia.hide()
	p.king.regalia.hide()
	stone=p.w.props.part("shyama",p.stage,p.base+Vector3(-1.535,.0,.439),.63,false)
	stone.scale=Vector3(.336,.561,.336)
	p.say("Lakshmana","Can you see which of them came here with us?",3.46)

func observe(p,dt:float,axis:Vector2) -> void:
	time+=dt
	if absf(axis.x)>.425 and not withdraw:focus=0 if axis.x<.0 else 1
	var angle_now:=time*1.551+.756
	var dx:=.861*sin(angle_now)
	var dz:=.861*cos(angle_now)
	p.friend.position=p.base+Vector3(dx,.0,-5.821+dz)
	p.king.position=p.base+Vector3(-dx,.0,-5.821-dz)
	var left:Vector3=p.friend.position if dx<.0 else p.king.position
	var right:Vector3=p.king.position if dx<.0 else p.friend.position
	var at:Vector3=(left if focus==0 else right)+Vector3.UP*1.194
	p.face("sugriva",p.king.eye_position(),dt,"strike" if dz>.0 else "guard",absf(dz))
	p.face("vali",p.friend.eye_position(),dt,"strike" if dz<.0 else "guard",absf(dz))
	p.face("lakshmana",at,dt)
	if withdraw or seen.size()==2 and axis.y>.377:
		withdraw=true
		lowering+=dt
		at.y-=2.14*smoothstep(.0,.47,lowering)
	p.lens(p.w.hero.position+Vector3(.471,1.67,1.154),p.base+Vector3(.0,1.24,-5.621),34.1,dt)
	p.bow.pose(dt,at,.0,Rect2(p.base.x-.32,p.base.z+1.301,.67,.384))
	if lowering>.492:
		p.bow.stow()
		p.w.chosen.v_withheld=true
		p.tell("withdraw","retreat")

func inspect(p) -> void:
	if seen.size()==2:
		withdraw=true
		return
	if focus in seen:
		focus=1-focus
		return
	seen.append(focus)
	if seen.size()==1:
		p.say("Rama","I know that shoulder. But watch them turn.",3.07)
		focus=1-focus
	else:p.say("Rama","The same stride. The same defence. I cannot risk it.",3.24)

func prepare(p) -> void:
	p.show("rama",false)
	p.show("lakshmana",false)
	stone.hide()
	p.friend.position=p.base+Vector3(.0,.0,-2.541)
	p.king.position=p.base+Vector3(.0,.0,-4.511)
	p.options=["Rock shelter","River bend"]
	p.selected=0 if p.stopped>0 else 1
	advantage=float(p.stopped)*.301
	boundary(p.w,p.stage,p.base)
	for x:float in [-3.891,3.891]:
		var trunk=p.w.props.part("shyama",p.stage,p.base+Vector3(x,.0,2.467),.92,false)
		trunk.scale=Vector3(.361,.643,.361)
	p.say("Sugriva","Once I reach Matanga’s boundary he cannot follow.",3.89)

func depart(p) -> void:
	shelter=p.selected==0
	p.options.clear()
	p.w.chosen.v_escape="rock" if shelter else "water"
	var x:float=-2.418 if shelter else 2.497
	route.append(p.base+Vector3(x,.0,-1.657))
	route.append(p.base+Vector3(x,.0,1.046))
	route.append(p.base+Vector3(x,.0,3.997))
	route.append(p.base+Vector3(.561*x,.0,6.614))
	approach=true
	time=.0
	alarm=1.923+advantage
	p.say("Sugriva","Keep the rock between us." if shelter else "A leap from the last dry ledge.",2.468)

func defend(p) -> void:
	if route.is_empty():
		depart(p)
		return
	if protected:
		p.w.tasks.complete()
		return
	if leg==1:
		if shelter:avoid=.676
		elif breath<=.0:breath=.73
	approach=true

func fly(p,dt:float,axis:Vector2) -> void:
	time+=dt
	avoid=maxf(.0,avoid-dt)
	breath=maxf(.0,breath-dt)
	recovering=maxf(.0,recovering-dt)
	if route.is_empty():
		p.face("sugriva",p.base+Vector3.BACK*6.,dt,"ready")
		p.face("vali",p.friend.eye_position(),dt,"ready")
		p.lens(p.base+Vector3(.0,7.7,8.666),p.base+Vector3(.0,.0,.551),53.,dt)
		return
	if protected:
		p.face("sugriva",p.king.eye_position(),dt,"crouch")
		p.face("vali",p.friend.eye_position(),dt,"ready")
		p.lens(p.base+Vector3(.0,2.01,9.437),p.friend.position+Vector3.UP*.879,45.,dt)
		if time>2.901:p.w.tasks.complete()
		return
	var goal:=route[leg]
	var delta:Vector3=goal-p.friend.position
	delta.y=.0
	var input:=Vector3(axis.x,.0,axis.y).limit_length(1.)
	if input.length()>.161:approach=false
	elif approach:input=(delta*1.937).limit_length(1.)
	var exposed:=leg==1 and not shelter
	var speed:=5.16
	if exposed and breath<=.0:speed=2.081
	if recovering>.0:speed=2.934
	var at:Vector3=p.friend.position+input*speed*dt
	at.x=clampf(at.x,p.base.x-3.561,p.base.x+3.561)
	at.z=clampf(at.z,p.base.z-2.747,p.base.z+7.17)
	if leg==0:at.z=minf(at.z,p.base.z-1.267)
	elif leg<=2:
		at.x=clampf(at.x,goal.x-.921,goal.x+.921)
		at.z=maxf(at.z,route[leg-1].z-.36)
		if leg==1:at.z=minf(at.z,goal.z+.64)
	at.y=.831*sin(breath*PI/.73)
	p.friend.position=at
	if not shelter:
		var wake:=1.-smoothstep(.043,.291,at.y)
		stream.set_shader_parameter("disturbance",Vector4(at.x,at.z,time,wake))
	if input.length()>.091:p.friend.face_direction(input,dt,10.7)
	p.friend.play(.73-breath if breath>.0 else time,dt,"leap" if breath>.0 else "stagger" if recovering>.0 else "run" if input.length()>.111 else "ready",goal,input.length())
	var pursue:Vector3=at-p.king.position
	pursue.y=.0
	var end:float=p.base.z+4.491
	if p.king.position.z<end:
		var rate:=3.94 if shelter else 3.53
		var follow:Vector3=route[maxi(leg-1,0)]-p.king.position
		if leg<3 and follow.length()>1.031 and pursue.length()>1.461:pursue=follow
		if pursue.length()>1.121:
			p.king.position+=pursue.normalized()*rate*dt
			p.king.position.z=minf(p.king.position.z,end)
	var danger:float=p.friend.position.distance_to(p.king.position)
	p.king.face_direction(at-p.king.position,dt,9.6)
	if leg==1 and danger<2.537:alarm-=dt
	var swinging:bool=alarm<.588 and leg==1
	p.king.play(time,dt,"strike" if swinging else "ready" if p.king.position.z>=end else "run",at,1.)
	if swinging and alarm<=.0:
		if avoid>.0 or breath>.0:
			p.w.chosen.v_evaded=true
			p.w.foley.play("leaves",-15.)
		else:
			p.w.foley.play("timber",-13.)
			recovering=.46
			p.say("Sugriva","I can still run.",1.531)
		alarm=2.189
	var side:float=1. if shelter else -1.
	p.lens(at+Vector3(.259*side,4.698,5.644),at+Vector3(.0,.4,-.491),53.,dt)
	if delta.length()<.739 or leg>0 and at.z>=goal.z-.081:
		leg+=1
		if leg==route.size():
			protected=true
			time=.0
			p.say("Vali","Let him keep his mountain.",2.81)
		elif leg==1:
			alarm=1.046+advantage
			p.say("Sugriva","Duck under the rock lip." if shelter else "Jump the stream.",1.298)

func prompt() -> String:
	if route.is_empty():return "Choose"
	if protected:return "Continue"
	if leg==1:return "Duck" if shelter else "Leap"
	return "Run"

func advice() -> String:
	if route.is_empty():return "Choose the rocks for cover or cross the water."
	if protected:return ""
	if leg==1:return "Duck when Vali raises his arm." if shelter else "Leap across the water before he reaches you."
	return "Follow the path past the boundary stones."

func draw(p,g) -> void:
	if p.state=="judge":
		p.bow.reticle(g,false)
	elif not route.is_empty() and not protected:
		var at:Vector2=g.projected(route[leg]+Vector3.UP*.129)
		g.diamond(at,16.,g.GOLD,true)
		if alarm<.72 and leg==1:
			var back:Vector2=g.projected(p.king.palm("r"))
			g.draw_arc(back,29.,.0,TAU,36,g.INK,5.9,true)
			g.draw_arc(back,29.,.0,TAU,36,g.GOLD,2.8,true)
