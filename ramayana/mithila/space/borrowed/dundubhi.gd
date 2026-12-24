extends "res://mithila/space/borrowed/alliance_stage.gd"

# The enclosure of Matanga lies beyond the trees. Rama has to judge
# where to send the remains before he demonstrates his strength.
const IVORY:=Color("d4bf91")
const DUST:=Color("a68767")
const HORN:=Color("69544a")
const GRAVITY:=9.81
var body:Node3D
var start:=Vector3.ZERO
var yaw:=.0
var speed:=.0
var pitch:=.0
var approach:=INF
var impulse:=Vector3.ZERO
var safe:=false
var pole:=Vector3.ZERO
var duration:=.0
var flick:=.0

func setup() -> void:
	add("sugriva",Vector3(2.91,.0,-1.763),-.972)
	actors.lakshmana.position=base+Vector3(-2.786,.0,.135)
	w.hero.position=base+Vector3(.04,.0,.076)
	start=base+Vector3(-.128,.407,-1.625)
	var bones:=G.new()
	# The skull faces down the slope. The low spine ends beside Rama.
	bones.oval(Vector3(.0,.134,-.616),Vector3(.424,.312,.493),IVORY,9)
	bones.oval(Vector3(.0,-.034,-.991),Vector3(.219,.211,.343),DUST.lightened(.276),8)
	bones.rod(Vector3(.0,.107,-.296),Vector3(.0,-.178,1.208),.114,.067,IVORY,9)
	for side:float in [-1.,1.]:
		bones.oval(Vector3(side*.269,.163,-.879),Vector3(.083,.109,.138),HORN,7)
		bones.oval(Vector3(side*.091,-.017,-1.281),Vector3(.036,.046,.068),HORN,6)
		var prev:=Vector3(side*.226,.208,-.636)
		for j in 10:
			var t:=(j+1.)*.1
			var next:=Vector3(side*(.226+sin(t*1.961)*.764),.208-.234*sin(t*PI)+.416*t*t,-.636+.387*t)
			bones.rod(prev,next,.137*(1.1-t),.132*(1.019-t),HORN.lightened(.225*t),7)
			prev=next
		for j in 7:
			var n:=j*.146
			var top:=Vector3(.0,.1-.241*n,-.194+n)
			var edge:=top+Vector3(side*(.436-.13*n),-.042,.107)
			var last:=edge+Vector3(-side*.042,-.281+.139*n,.044)
			bones.rod(top,edge,.046,.04,IVORY,6)
			bones.rod(edge,last,.04,.023,DUST.lightened(.259),6)
			bones.oval(top,Vector3(.112,.112,.068),IVORY,6)
	body=bones.finish(stage,start)
	for j in 5:
		var p:=base+Vector3((j-2)*1.04,.0,-9.59+.214*sin(j*2.))
		var tree:Node3D=w.props.part("shyama",stage,p,j*1.27,false)
		tree.scale=Vector3(.37,.529,.37)
	var ridge:=G.new()
	for side:float in [-1.,1.]:
		for j in 7:
			var p:=Vector3(side*(3.227+j*.688),-.033,-9.69+.351*cos(j))
			var height:=1.114 if side<.0 else 1.839
			ridge.oval(p,Vector3(.826,height+.215*sin(j),.736),DUST.darkened(.24),8)
	ridge.finish(stage,base)
	tell("dundubhi","direction")

func arrive(phase:String) -> void:
	match phase:
		"direction":
			say("Sugriva","Those trees mark the path to Matanga’s grove. Keep them clear.",3.64)
		"weight":
			pitch=.704 if yaw<.0 else .592
			speed=.0
		"kick":
			var velocity:=14.794+speed*3.917
			impulse=aim()*cos(pitch)*velocity+Vector3.UP*sin(pitch)*velocity
			duration=impulse.y*2./GRAVITY
			w.chosen.v_dundubhi="low" if yaw<.0 else "high"
		"flight":w.impact("swing",-9.,.72)
		"proof":
			w.chosen.v_clear=true
			w.foley.play("timber",-16.)
			say("Sugriva","With a touch of his toe!",2.882)

func aim() -> Vector3:return Vector3(sin(yaw),.0,-cos(yaw))

func sight(dt:float,axis:Vector2) -> void:
	if absf(axis.x)>.098:
		approach=INF
		yaw=clampf(yaw+axis.x*dt*.547,-.648,.648)
	elif is_finite(approach):
		yaw=move_toward(yaw,approach,dt*.741)
		if is_equal_approx(yaw,approach):approach=INF
	pole=start+aim()*(8.014/maxf(.71,cos(yaw)))
	pole.y=base.y+(1.7 if yaw<.0 else 2.449)
	safe=absf(pole.x-base.x)>3.31
	playing=is_finite(approach) or absf(axis.x)>.1
	if state=="weight":
		speed=clampf(speed+dt*(.763 if yaw<.0 else .631),.0,1.)
		pitch=.704 if yaw<.0 else .592
		playing=true
	stance(dt,.0)
	var center:=base+Vector3(.0,1.824,-5.74)
	lens(base+Vector3(.26,2.636,3.828),center,48.2,dt)

func stance(dt:float,kick:float) -> void:
	var hero=w.hero
	var rig:Skeleton3D=hero.rig
	var pose=w.props.family.body(hero)
	var right:=rig.find_bone("foot_r")
	var stand:=rig.find_bone("foot_l")
	var focus:=start+aim()*2.55
	hero.rotation.y=PI-yaw*.466
	hero.acting(hero.rest_clip,dt,w.clock,w.clock,{},.0,"resolve",focus,true)
	var rear:=rig.get_bone_global_pose(right).origin
	var other:=rig.get_bone_global_pose(stand).origin
	var power:=speed if state=="weight" else 1. if state=="kick" else .0
	var toes:=base+Vector3(-.114,.124,.05)
	var q:=smoothstep(.0,.288,kick)
	var back:=smoothstep(.35,.794,kick)
	var height:=.47*sin(PI*.718*q)
	var foot:=toes.lerp(start+Vector3(.0,-.296,1.217)+aim()*.106,q)
	foot.y+=height
	foot=foot.lerp(toes,back)
	foot.z+=.187*power*(1.-q)
	pose.bow(.121*power-.128*sin(q*PI))
	pose.leg(true,other,.0,rig.to_local(base+Vector3(.158,.126,.07)),.967)
	pose.leg(false,rear,-.088-.464*q*(1.-back),rig.to_local(foot),.996)

func step(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	face("lakshmana",body.position,dt)
	face("sugriva",body.position,dt)
	match state:
		"direction","weight":sight(dt,axis)
		"kick":
			stance(dt,time)
			lens(base+Vector3(1.875,.771,-.854),base+Vector3(-.108,.241,-.425),39.,dt)
			if time>.198:
				flick=time
				enter("flight",true)
		"flight":
			flick+=dt
			stance(dt,flick)
			var t:=minf(duration,time)
			body.position=start+impulse*t-Vector3.UP*.5*GRAVITY*t*t
			body.rotation=Vector3(-TAU*t/duration,yaw*t/duration,0.)
			var eye_at:=body.position+Vector3(.0,1.597,5.159)-aim()*1.016
			lens(eye_at,body.position+aim()*1.086,47.,dt)
			if t>=duration:enter("proof")
		"proof":
			face("rama",eye("sugriva"),dt)
			lens(base+Vector3(2.432,1.702,2.91),base+Vector3(1.4,1.11,-.894),43.,dt)
			if time>2.91:enter("finish")

func press() -> void:
	match state:
		"direction":
			if safe:enter("weight",false)
			else:
				approach=-.526 if yaw<=.0 else .526
				say("Rama","Beyond the rocks. The trees are in the way here.",2.772)
		"weight":
			if not safe:
				approach=-.526 if yaw<=.0 else .526
				say("Lakshmana","Clear the grove first.",2.446)
			elif speed<(.54 if yaw<.0 else .79):
				say("Lakshmana","A little higher to clear the ridge.",2.47)
			else:enter("kick")
		"proof":enter("finish")

func tap(p:Vector2) -> void:
	if state=="direction":
		if safe and signf(p.x-w.size.x*.5)==signf(yaw):act()
		else:approach=-.526 if p.x<w.size.x*.5 else .526
	elif state=="weight" and signf(p.x-w.size.x*.5)!=signf(yaw):
		approach=-.526 if p.x<w.size.x*.5 else .526
	else:act()

func verb() -> String:
	match state:
		"direction":return "Set foot" if safe else "Find gap"
		"weight":return "Flick"
		"proof":return "Continue"
	return ""

func hint() -> String:
	match state:
		"direction":return "Aim left past the low rocks or right over the high ridge."
		"weight":return "Flick once the gold bar reaches the marker."
	return ""

func overlay(g) -> void:
	if state not in ["direction","weight"]:return
	var pos:Vector2=g.projected(pole)
	g.draw_arc(pos,19.,.0,TAU,36,g.INK,5.,true)
	g.draw_arc(pos,19.,.0,TAU,36,g.MINT if safe else Color("e78252"),2.6,true)
	if state=="weight":
		var bar:=Vector2(g.size.x*.5-141.,g.size.y*.694)
		g.draw_rect(Rect2(bar,Vector2(282.,13.)),g.INK)
		g.draw_rect(Rect2(bar,Vector2(282.*speed,13.)),g.GOLD)
		var x:=bar+Vector2(282.*(.54 if yaw<.0 else .79),.0)
		g.draw_line(x-Vector2.UP*19.,x+Vector2.UP*7.,g.CREAM,3.)

func report(data:Dictionary) -> void:
	data.angle=yaw
	data.safe=safe
	data.ready=safe and speed>=(.54 if yaw<.0 else .79)
	data.flight=duration
